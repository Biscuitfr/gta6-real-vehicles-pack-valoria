/*
 * VODKA-CarPacks: car packs (cars\<pack>\patches.txt) for a stock VODKA,
 * as a mod in its mods\ folder. No change to vodka.exe.
 *
 * The manifest format and the matching are VIda LARP 1.3's LARP_RPF_PATCH
 * (Zelbrad, GPL-3.0, github.com/Zelbrad/VIda-R34). This file is GPL-3.0-or-later.
 *
 * How it works:
 *  - VODKA loads this DLL before it maps the game. A worker thread waits for
 *    the game image (larp-image-*.dll) and for its imports to be bound.
 *  - It calls VODKA's DStorageGetFactory through the game's own import slot,
 *    makes one queue of its own to find the queue method table that every
 *    queue shares, and replaces its EnqueueRequest slot with ours. Then it
 *    closes that queue.
 *  - Our EnqueueRequest: a file read whose (offset, size) and archive name a
 *    manifest lists is rewritten into a read from memory (the replacement
 *    file's bytes, uncompressed) and passed on. Everything else is passed on
 *    as it came. The archives on disk are never touched.
 *
 * LARP More Better 0.9 and later run the game as larp.exe itself, with no
 * larp-image-*.dll: there the same DStorageGetFactory is taken from the
 * engine's own larp_hal.dll once its storage layer is registered. The queue
 * method table and the requests are the same as before, but its file objects
 * hold Microsoft's DirectStorage files, not Windows handles: an archive is
 * known there by its exact size, which the object carries.
 *
 * The native engines (Tequila Native, Vodka Continued Native) have no
 * DirectStorage at all: they read the archives themselves and unpack each
 * block from its stored bytes. There the engine's own imports of ReadFile and
 * NtReadFile are replaced: after a real read, the part of it that holds a
 * listed block is overwritten with that block's stored form, car\<offset>.z,
 * a zlib stream of exactly the stored size that the installer made on this PC
 * (sound banks are stored as they are). The same is the fallback in the other
 * engines, for a listed block that is read past their DirectStorage.
 *
 * Matching, as VIda: a read at that offset producing that many bytes (a plain
 * read's source size, a compressed read's destination size) of a file whose
 * name ends with the manifest's archive suffix.
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <psapi.h>
#include <locale.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define CARPACKS_VERSION "1.2.1"

/* ---- VODKA's DirectStorage emulation (crates/larp-hle/src/modules/dstorage.rs) ---- */

#define OPT_ZLIB 1ull
#define OPT_BCPACK (0xfull << 1)
#define OPT_MEMORY_SOURCE (1ull << 22)

/* A read request as the title builds it, 0x48 bytes. */
typedef struct Request {
    uint64_t options;
    void *destination;
    uint64_t page_offset;
    uint32_t destination_size;
    uint32_t pad0;
    const void *source; /* VODKA's file object, or with OPT_MEMORY_SOURCE an address */
    uint64_t offset;
    uint32_t source_size;
    uint32_t intermediate_size;
    uint64_t tag;
    const char *name;
} Request;

typedef struct QueueDesc {
    uint64_t source_type;
    uint16_t capacity;
    int8_t priority;
    const char *name;
    uint64_t unknown;
} QueueDesc;

typedef long(__stdcall *GetFactoryFn)(const GUID *, void **);
typedef long(__stdcall *CreateQueueFn)(void *, const QueueDesc *, const GUID *, void **);
typedef void(__stdcall *EnqueueFn)(void *, const Request *);
typedef void(__stdcall *QueueFn)(void *);

static const GUID FACTORY_IID = {0x62959d11, 0xd45f, 0x4884, {0xa0, 0xa3, 0xf7, 0x86, 0x2e, 0xa2, 0x43, 0xae}};

#define FACTORY_SLOT_CREATE_QUEUE 10 /* 0x50 */
#define QUEUE_SLOT_RELEASE 2         /* 0x10 */
#define QUEUE_SLOT_ENQUEUE 3         /* 0x18 */
#define QUEUE_SLOT_CLOSE 8           /* 0x40 */

/* VODKA's file objects: Instance<File> { Object { vtable, &str }, refs, File }.
 * File's field order is the compiler's, so the handle's place is found once,
 * by looking for a handle to the archive a manifest names. */
#define FILE_SCAN_FROM 0x18
#define FILE_SCAN_TO 0x200

/* ---- log ---- */

static HMODULE g_self;
static int g_native; /* an engine that reads the archives itself */
static CRITICAL_SECTION g_log_lock;
static wchar_t g_log_path[MAX_PATH];

static void say(const char *fmt, ...) {
    char line[1024];
    SYSTEMTIME t;
    va_list args;
    int n;
    FILE *f;
    GetLocalTime(&t);
    n = _snprintf_s(line, sizeof line, _TRUNCATE, "%02d:%02d:%02d ", t.wHour, t.wMinute, t.wSecond);
    if (n < 0) n = 0;
    va_start(args, fmt);
    _vsnprintf_s(line + n, sizeof line - n, _TRUNCATE, fmt, args);
    va_end(args);
    EnterCriticalSection(&g_log_lock);
    if (_wfopen_s(&f, g_log_path, L"a") == 0 && f) {
        fputs(line, f);
        fputs("\n", f);
        fclose(f);
    }
    LeaveCriticalSection(&g_log_lock);
}

/* ---- manifests ---- */

typedef struct Entry {
    uint64_t offset;
    uint32_t size;
    uint64_t archive_size;  /* LARP More Better 0.9+: the archive's size, ~0 if unknown; else 0 */
    char suffix[128];       /* lower case, backslashes */
    wchar_t path[MAX_PATH]; /* the replacement */
    void *volatile bytes;   /* loaded on first use, kept */
    volatile LONG failed;
    uint32_t stored;        /* its bytes in the archive; 0 if there is no stored form */
    int raw;                /* stored as it is: the stored form is the replacement itself */
    void *volatile packed;  /* the stored form, loaded on first use, kept */
    volatile LONG packed_failed;
    uint32_t order;         /* as loaded: of two packs with the same block the first one counts */
} Entry;

static Entry *g_entries;
static size_t g_count, g_cap;
static uint32_t g_max_stored;

static void lower_slashes(char *s) {
    for (; *s; s++) {
        if (*s == '/') *s = '\\';
        else if (*s >= 'A' && *s <= 'Z') *s = (char)(*s - 'A' + 'a');
    }
}

static char *trim(char *s) {
    char *e;
    while (*s == ' ' || *s == '\r' || *s == '\n') s++;
    e = s + strlen(s);
    while (e > s && (e[-1] == ' ' || e[-1] == '\r' || e[-1] == '\n')) *--e = 0;
    return s;
}

/* car\<offset>.bin -> car\<offset>.z */
static int packed_path(const Entry *e, wchar_t *out) {
    wchar_t *dot;
    wcscpy_s(out, MAX_PATH, e->path);
    dot = wcsrchr(out, L'.');
    if (!dot || _wcsicmp(dot, L".bin") != 0) return 0;
    wcscpy_s(dot, MAX_PATH - (dot - out), L".z");
    return 1;
}

/* 1: an entry; 0: nothing in this line; -1: a line that makes no sense, or a path that is too long. */
static int add_line(char *line, const wchar_t *dir) {
    char *parts[4];
    char *ctx = NULL, *p, *rest = line;
    int i;
    Entry e;
    wchar_t wfile[MAX_PATH];
    line = trim(line);
    if (!*line || *line == '#') return 0;
    rest = line;
    for (i = 0; i < 4; i++) {
        p = strchr(rest, '\t');
        if (i < 3) {
            if (!p) return -1;
            *p = 0;
        }
        parts[i] = trim(rest);
        rest = p ? p + 1 : rest + strlen(rest);
    }
    (void)ctx;
    memset(&e, 0, sizeof e);
    if (!*parts[0] || strlen(parts[0]) >= sizeof e.suffix) return -1;
    strcpy_s(e.suffix, sizeof e.suffix, parts[0]);
    lower_slashes(e.suffix);
    p = parts[1];
    if (p[0] == '0' && (p[1] == 'x' || p[1] == 'X')) p += 2;
    e.offset = _strtoui64(p, &rest, 16);
    if (rest == p || *rest) return -1;
    e.size = (uint32_t)strtoul(parts[2], &rest, 10);
    if (rest == parts[2] || *rest || !e.size) return -1;
    if (!MultiByteToWideChar(CP_UTF8, 0, parts[3], -1, wfile, MAX_PATH)) return -1;
    if ((wfile[0] && wfile[1] == L':') || (wfile[0] == L'\\' && wfile[1] == L'\\'))
        wcscpy_s(e.path, MAX_PATH, wfile);
    else if (swprintf_s(e.path, MAX_PATH, L"%s\\%s", dir, wfile) < 0)
        return -1;
    e.raw = strcmp(e.suffix, "audio.rpf") == 0;
    if (e.raw) e.stored = e.size;
    else {
        WIN32_FILE_ATTRIBUTE_DATA info;
        wchar_t packed[MAX_PATH];
        if (packed_path(&e, packed) && GetFileAttributesExW(packed, GetFileExInfoStandard, &info) && !info.nFileSizeHigh) e.stored = info.nFileSizeLow;
    }
    if (e.stored > g_max_stored) g_max_stored = e.stored;
    if (g_count == g_cap) {
        size_t cap = g_cap ? g_cap * 2 : 256;
        Entry *grown = (Entry *)realloc(g_entries, cap * sizeof(Entry));
        if (!grown) return -1;
        g_entries = grown;
        g_cap = cap;
    }
    e.order = (uint32_t)g_count;
    g_entries[g_count++] = e;
    return 1;
}

static int by_offset(const void *a, const void *b) {
    const Entry *x = (const Entry *)a, *y = (const Entry *)b;
    if (x->offset != y->offset) return x->offset < y->offset ? -1 : 1;
    if (x->size != y->size) return x->size < y->size ? -1 : 1;
    return x->order < y->order ? -1 : x->order > y->order;
}

/* A block that several packs have: only the first pack's stays, so that every
 * engine shows the same one, and never one car made of two packs' blocks. */
static void drop_doubles(void) {
    size_t i, k, kept = 0;
    for (i = 0; i < g_count; i++) {
        for (k = kept; k > 0 && g_entries[k - 1].offset == g_entries[i].offset && g_entries[k - 1].size == g_entries[i].size; k--)
            if (strcmp(g_entries[k - 1].suffix, g_entries[i].suffix) == 0) break;
        if (k > 0 && g_entries[k - 1].offset == g_entries[i].offset && g_entries[k - 1].size == g_entries[i].size) continue;
        g_entries[kept++] = g_entries[i];
    }
    if (kept != g_count) say("%u of these reads are also in a pack listed before, which is the one used", (unsigned)(g_count - kept));
    g_count = kept;
}

/* Loads every pack of `cars`, except those `other` (loaded before) also has. */
static int load_folder(const wchar_t *cars, const wchar_t *other) {
    wchar_t pattern[MAX_PATH], dir[MAX_PATH], manifest[MAX_PATH];
    WIN32_FIND_DATAW fd;
    HANDLE find;
    swprintf_s(pattern, MAX_PATH, L"%s\\*", cars);
    find = FindFirstFileW(pattern, &fd);
    if (find == INVALID_HANDLE_VALUE) return 0;
    do {
        FILE *f;
        char line[2048];
        size_t before = g_count, k;
        unsigned bare = 0, bad = 0, first = 1;
        if (!(fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) continue;
        if (fd.cFileName[0] == L'.' || fd.cFileName[0] == L'_' || fd.cFileName[0] == L'-') continue;
        if (other) {
            swprintf_s(manifest, MAX_PATH, L"%s\\%s\\patches.txt", other, fd.cFileName);
            if (GetFileAttributesW(manifest) != INVALID_FILE_ATTRIBUTES) continue;
        }
        swprintf_s(dir, MAX_PATH, L"%s\\%s", cars, fd.cFileName);
        swprintf_s(manifest, MAX_PATH, L"%s\\patches.txt", dir);
        if (_wfopen_s(&f, manifest, L"rb") != 0 || !f) {
            say("folder %ls: no patches.txt in it that can be read; skipped", fd.cFileName);
            continue;
        }
        for (; fgets(line, sizeof line, f); first = 0) {
            char *text = line;
            if (first && memcmp(line, "\xEF\xBB\xBF", 3) == 0) text += 3; /* a byte order mark */
            if (first && (memcmp(line, "\xFF\xFE", 2) == 0 || memcmp(line, "\xFE\xFF", 2) == 0)) {
                say("pack %ls: its patches.txt is saved as UTF-16, it has to be UTF-8; skipped", fd.cFileName);
                break;
            }
            bad += add_line(text, dir) < 0;
        }
        fclose(f);
        for (k = before; k < g_count; k++) bare += !g_entries[k].stored;
        say("pack %ls: %u reads listed", fd.cFileName, (unsigned)(g_count - before));
        if (bad) say("  %u lines of its patches.txt were not understood, or have a path that is too long", bad);
        if (bare && g_native) say("  %u of them have no .z file, which this native engine needs: install this pack again with the Valoria installer", bare);
    } while (FindNextFileW(find, &fd));
    FindClose(find);
    return 1;
}

/* The cars folder beside this DLL's mods folder, then the one beside the exe
 * (the same folder, except when LARP runs from bin with its mods one level up). */
static void load_manifests(void) {
    wchar_t mine[MAX_PATH], exe[MAX_PATH];
    wchar_t *slash;
    int i, found, same;
    GetModuleFileNameW(g_self, mine, MAX_PATH);
    for (i = 0; i < 2; i++) {
        slash = wcsrchr(mine, L'\\');
        if (slash) *slash = 0;
    }
    GetModuleFileNameW(NULL, exe, MAX_PATH);
    slash = wcsrchr(exe, L'\\');
    if (slash) *slash = 0;
    wcscat_s(mine, MAX_PATH, L"\\cars");
    wcscat_s(exe, MAX_PATH, L"\\cars");
    same = _wcsicmp(mine, exe) == 0;
    found = load_folder(mine, NULL);
    if (!same) found |= load_folder(exe, found ? mine : NULL);
    if (!found) say("no cars folder beside the exe or the mods folder (%ls); nothing to do", mine);
    else if (!g_count) say("no car pack in the cars folder (%ls); nothing to do", mine);
    if (g_count) {
        qsort(g_entries, g_count, sizeof(Entry), by_offset);
        drop_doubles();
    }
}

/* First entry with this offset, or NULL. */
static Entry *find_offset(uint64_t offset) {
    size_t lo = 0, hi = g_count;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        if (g_entries[mid].offset < offset) lo = mid + 1;
        else hi = mid;
    }
    return lo < g_count && g_entries[lo].offset == offset ? &g_entries[lo] : NULL;
}

static int ends_with(const char *s, const char *suffix) {
    size_t a = strlen(s), b = strlen(suffix);
    return a >= b && memcmp(s + a - b, suffix, b) == 0;
}

/* ---- which archive a file object reads ---- */

static volatile LONG g_handle_at = -1; /* offset of the handle in VODKA's file object */

static int handle_name(HANDLE h, char *out, size_t cap) {
    wchar_t wide[MAX_PATH * 2];
    DWORD n;
    if (!h || ((uintptr_t)h & 3) || (uintptr_t)h > 0x10000000) return 0;
    if (GetFileType(h) != FILE_TYPE_DISK) return 0;
    n = GetFinalPathNameByHandleW(h, wide, MAX_PATH * 2, FILE_NAME_NORMALIZED);
    if (!n) { /* a drive Windows' mount manager does not know (some RAM and network drives): the path without the drive */
        union {
            FILE_NAME_INFO info;
            wchar_t room[MAX_PATH * 2];
        } u;
        if (!GetFileInformationByHandleEx(h, FileNameInfo, &u, sizeof u)) return 0;
        n = u.info.FileNameLength / sizeof(wchar_t);
        memcpy(wide, u.info.FileName, n * sizeof(wchar_t));
        wide[n] = 0;
    }
    if (n >= MAX_PATH * 2) return 0;
    if (!WideCharToMultiByte(CP_UTF8, 0, wide, -1, out, (int)cap, NULL, NULL)) return 0;
    lower_slashes(out);
    return 1;
}

static HANDLE handle_at(const void *object, LONG at) {
    HANDLE h = NULL;
    __try {
        h = *(HANDLE const *)((const char *)object + at);
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        h = NULL;
    }
    return h;
}

/* Whether the file object's archive has a name that ends with `suffix`. (Asked anew
 * for every listed read: an object's address and handle may have been another file's.) */
static int archive_is(const void *object, const char *suffix) {
    LONG at = g_handle_at;
    char name[MAX_PATH * 3];
    if (at < 0) {
        /* Not known yet: find the handle that names an archive a manifest lists. */
        LONG o;
        for (o = FILE_SCAN_FROM; o < FILE_SCAN_TO; o += 8) {
            if (handle_name(handle_at(object, o), name, sizeof name) && ends_with(name, suffix)) {
                InterlockedCompareExchange(&g_handle_at, o, -1);
                say("file objects: handle found at +0x%lx (%s)", o, name);
                break;
            }
        }
        at = g_handle_at;
        if (at < 0) return 0;
    }
    return handle_name(handle_at(object, at), name, sizeof name) && ends_with(name, suffix);
}

/* LARP More Better 0.9+: the listed archives' sizes, from the game folder the
 * engine uses (LARP_GAME_DIR, else the text file its setup writes). */
static int read_game_dir(wchar_t *dir) {
    static const wchar_t *const NAMES[] = {L"larp-game-dir.txt", L"native-vi-game-dir.txt"};
    wchar_t exe[MAX_PATH], path[MAX_PATH];
    char text[MAX_PATH * 3 + 1];
    wchar_t *slash;
    DWORD n = GetEnvironmentVariableW(L"LARP_GAME_DIR", dir, MAX_PATH);
    int i;
    if (n && n < MAX_PATH) return 1;
    GetModuleFileNameW(NULL, exe, MAX_PATH);
    slash = wcsrchr(exe, L'\\');
    if (slash) *slash = 0;
    for (i = 0; i < 2; i++) {
        FILE *f;
        size_t got;
        swprintf_s(path, MAX_PATH, L"%s\\%s", exe, NAMES[i]);
        if (_wfopen_s(&f, path, L"rb") != 0 || !f) continue;
        got = fread(text, 1, sizeof text - 1, f);
        fclose(f);
        while (got && (text[got - 1] == '\r' || text[got - 1] == '\n')) got--;
        text[got] = 0;
        if (got && MultiByteToWideChar(CP_UTF8, 0, text, -1, dir, MAX_PATH)) return 1;
    }
    wcscpy_s(dir, MAX_PATH, exe); /* as the engine does */
    return 1;
}

static void find_archive_sizes(void) {
    wchar_t dir[MAX_PATH], path[MAX_PATH];
    size_t i, k;
    if (!read_game_dir(dir)) return;
    for (i = 0; i < g_count; i++) {
        WIN32_FILE_ATTRIBUTE_DATA info;
        uint64_t size = 0;
        if (g_entries[i].archive_size) continue;
        swprintf_s(path, MAX_PATH, L"%s\\%hs", dir, g_entries[i].suffix);
        if (GetFileAttributesExW(path, GetFileExInfoStandard, &info))
            size = ((uint64_t)info.nFileSizeHigh << 32) | info.nFileSizeLow;
        if (size) say("archive %s: %llu bytes", g_entries[i].suffix, size);
        else say("archive %s not found in the game folder (%ls)", g_entries[i].suffix, dir);
        for (k = i; k < g_count; k++)
            if (!g_entries[k].archive_size && strcmp(g_entries[k].suffix, g_entries[i].suffix) == 0)
                g_entries[k].archive_size = size ? size : ~0ull;
    }
}

/* Whether the engine's file object carries this archive size. */
static int holds_size(const void *object, uint64_t size) {
    LONG o;
    for (o = 0x10; o < 0x100; o += 8)
        if ((uint64_t)(uintptr_t)handle_at(object, o) == size) return 1;
    return 0;
}

/* ---- replacement bytes ---- */

static void *load(const wchar_t *path, uint32_t size, void *volatile *kept, volatile LONG *failed) {
    void *bytes = *kept;
    HANDLE f;
    LARGE_INTEGER len;
    DWORD got = 0;
    if (bytes) return bytes;
    if (*failed) return NULL;
    f = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) {
        static volatile LONG held;
        DWORD error = GetLastError();
        if (error == ERROR_SHARING_VIOLATION) { /* an antivirus has it for a moment: not given up */
            if (InterlockedIncrement(&held) <= 5) say("%ls is held by another program just now; the archive's bytes are read this time", path);
        } else if (!InterlockedExchange(failed, 1)) say("cannot open %ls (error %lu); the archive's bytes are read", path, error);
        return NULL;
    }
    if (!GetFileSizeEx(f, &len) || len.QuadPart != size) {
        CloseHandle(f);
        if (!InterlockedExchange(failed, 1))
            say("%ls is %lld bytes, %u expected; the archive's bytes are read", path, len.QuadPart, size);
        return NULL;
    }
    bytes = VirtualAlloc(NULL, size, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!bytes || !ReadFile(f, bytes, size, &got, NULL) || got != size) {
        CloseHandle(f);
        if (bytes) VirtualFree(bytes, 0, MEM_RELEASE);
        if (!InterlockedExchange(failed, 1)) say("cannot read %ls; the archive's bytes are read", path);
        return NULL;
    }
    CloseHandle(f);
    if (InterlockedCompareExchangePointer(kept, bytes, NULL) != NULL) {
        VirtualFree(bytes, 0, MEM_RELEASE);
        bytes = *kept;
    }
    return bytes;
}

static void *bytes_of(Entry *e) { return load(e->path, e->size, &e->bytes, &e->failed); }

/* The block as the archive would store it. */
static void *stored_of(Entry *e) {
    wchar_t path[MAX_PATH];
    if (e->raw) return bytes_of(e);
    if (e->packed) return e->packed;
    return packed_path(e, path) ? load(path, e->stored, &e->packed, &e->packed_failed) : NULL;
}

/* ---- the hook ---- */

static EnqueueFn g_enqueue;
static volatile LONG g_replaced;
static volatile LONG g_seen, g_listed; /* for the log: file reads that came by, and those at a listed place */

static void __stdcall enqueue_hook(void *queue, const Request *r) {
    if (r && r->source && (r->options & ~(OPT_ZLIB | OPT_BCPACK)) == 0) {
        uint32_t size = (r->options & (OPT_ZLIB | OPT_BCPACK)) ? r->destination_size : r->source_size;
        Entry *e = size && size <= r->destination_size ? find_offset(r->offset) : NULL;
        InterlockedIncrement(&g_seen);
        for (; e && e < g_entries + g_count && e->offset == r->offset; e++) {
            void *bytes;
            Request m;
            LONG n;
            if (e->size != size) continue;
            InterlockedIncrement(&g_listed);
            /* the size is only set for engines whose objects carry it */
            if (!(e->archive_size && holds_size(r->source, e->archive_size)) && !archive_is(r->source, e->suffix)) {
                static volatile LONG told;
                if (InterlockedIncrement(&told) <= 5)
                    say("a listed read (0x%llx, %u bytes) came from a file that is not %s, or that could not be identified", r->offset, size, e->suffix);
                continue;
            }
            bytes = bytes_of(e);
            if (!bytes) break;
            m = *r;
            m.options = OPT_MEMORY_SOURCE;
            m.source = bytes;
            m.offset = 0;
            m.source_size = size;
            m.intermediate_size = 0;
            n = InterlockedIncrement(&g_replaced);
            if (n <= 40 || (n & 255) == 0)
                say("read %ld replaced: %s at 0x%llx, %u bytes <- %ls", n, e->suffix, r->offset, size, e->path);
            g_enqueue(queue, &m);
            return;
        }
    }
    g_enqueue(queue, r);
}

/* ---- native engines: the archives' own bytes ---- */

typedef struct IoStatus {
    union {
        LONG status;
        void *pointer;
    } u;
    ULONG_PTR information;
} IoStatus;
typedef BOOL(WINAPI *ReadFileFn)(HANDLE, LPVOID, DWORD, LPDWORD, LPOVERLAPPED);
typedef LONG(NTAPI *NtReadFileFn)(HANDLE, HANDLE, void *, void *, IoStatus *, void *, ULONG, LARGE_INTEGER *, ULONG *);
#define NT_PENDING 0x103L

static ReadFileFn g_read_file;
static void *g_base_read_file; /* the same function for a module that imports it from its API set */
static NtReadFileFn g_nt_read_file;
static volatile LONG g_overlaid;

/* First entry that may hold a byte at or after `at`. */
static size_t first_near(uint64_t at) {
    uint64_t from = at > g_max_stored ? at - g_max_stored : 0;
    size_t lo = 0, hi = g_count;
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        if (g_entries[mid].offset < from) lo = mid + 1;
        else hi = mid;
    }
    return lo;
}

/* Whether a read of these bytes of some file may hold a listed block. */
static int may_hold(uint64_t at, uint64_t len) {
    size_t k;
    for (k = first_near(at); k < g_count && g_entries[k].offset < at + len; k++)
        if (g_entries[k].stored && g_entries[k].offset + g_entries[k].stored > at) return 1;
    return 0;
}

/* `got` bytes of `file` from `at` on are in `out`: listed blocks go over them. */
static void overlay(HANDLE file, uint64_t at, uint8_t *out, uint64_t got) {
    char name[MAX_PATH * 3];
    size_t k;
    int named = 0;
    for (k = first_near(at); k < g_count && g_entries[k].offset < at + got; k++) {
        Entry *e = &g_entries[k];
        uint64_t from, to;
        const uint8_t *bytes;
        LONG n;
        if (!e->stored || e->offset + e->stored <= at) continue;
        if (!named) {
            if (!handle_name(file, name, sizeof name)) return;
            named = 1;
        }
        if (!ends_with(name, e->suffix)) continue;
        bytes = (const uint8_t *)stored_of(e);
        if (!bytes) continue;
        from = e->offset > at ? e->offset : at;
        to = e->offset + e->stored < at + got ? e->offset + e->stored : at + got;
        memcpy(out + (from - at), bytes + (from - e->offset), (size_t)(to - from));
        n = InterlockedIncrement(&g_overlaid);
        if (n <= 40 || (n & 255) == 0)
            say("stored read %ld replaced: %s at 0x%llx, %llu of %u bytes <- %ls", n, e->suffix, e->offset, to - from, e->stored, e->path);
    }
}

static int position_of(HANDLE file, uint64_t *at) {
    LARGE_INTEGER zero, now;
    zero.QuadPart = 0;
    if (!SetFilePointerEx(file, zero, &now, FILE_CURRENT)) return 0;
    *at = (uint64_t)now.QuadPart;
    return 1;
}

static BOOL WINAPI read_file_hook(HANDLE file, LPVOID out, DWORD len, LPDWORD got, LPOVERLAPPED ov) {
    uint64_t at = 0;
    int known = 0;
    DWORD n = 0, error;
    BOOL ok;
    if (ov) at = ((uint64_t)ov->OffsetHigh << 32) | ov->Offset, known = 1;
    ok = g_read_file(file, out, len, got, ov);
    if (len < 8 || !out) return ok;
    if (g_native) InterlockedIncrement(&g_seen);
    error = GetLastError();
    if (ok) {
        n = got ? *got : ov ? (DWORD)ov->InternalHigh : len;
        if (!known && n && position_of(file, &at) && at >= n) at -= n, known = 1;
    } else if (error == ERROR_IO_PENDING && ov && may_hold(at, len)) {
        while (!HasOverlappedIoCompleted(ov)) SwitchToThread();
        if (ov->Internal == 0) n = (DWORD)ov->InternalHigh;
    }
    if (n && known && may_hold(at, n)) overlay(file, at, (uint8_t *)out, n);
    SetLastError(error);
    return ok;
}

static LONG NTAPI nt_read_file_hook(HANDLE file, HANDLE event, void *apc, void *context, IoStatus *io, void *out, ULONG len, LARGE_INTEGER *offset,
                                    ULONG *key) {
    uint64_t at = 0;
    int known = 0;
    ULONG_PTR n = 0;
    LONG status;
    if (offset && offset->QuadPart >= 0) at = (uint64_t)offset->QuadPart, known = 1;
    status = g_nt_read_file(file, event, apc, context, io, out, len, offset, key);
    if (len < 8 || !out || !io) return status;
    if (g_native) InterlockedIncrement(&g_seen);
    if (status == 0) {
        DWORD error = GetLastError();
        n = io->information;
        if (!known && n && position_of(file, &at) && at >= n) at -= n, known = 1;
        SetLastError(error);
    } else if (status == NT_PENDING && known && may_hold(at, len)) {
        while (*(volatile LONG *)&io->u.status == NT_PENDING) SwitchToThread();
        if (io->u.status == 0) n = io->information;
    }
    if (n && known && may_hold(at, n)) {
        DWORD error = GetLastError();
        overlay(file, at, (uint8_t *)out, n);
        SetLastError(error);
    }
    return status;
}

static int patch_slot(void **slot, void *value);

/* Puts ours over a module's imports of the two read functions. */
static int hook_reads_of(HMODULE module) {
    uint8_t *base = (uint8_t *)module;
    IMAGE_NT_HEADERS64 *nt = (IMAGE_NT_HEADERS64 *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage, rva = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress;
    IMAGE_IMPORT_DESCRIPTOR *d;
    int hooked = 0;
    if (!rva || rva >= size) return 0;
    for (d = (IMAGE_IMPORT_DESCRIPTOR *)(base + rva); d->Name && d->FirstThunk; d++) {
        IMAGE_THUNK_DATA64 *names;
        void **slots = (void **)(base + d->FirstThunk);
        DWORD i;
        if (d->Name >= size || d->FirstThunk >= size || !d->OriginalFirstThunk || d->OriginalFirstThunk >= size) continue;
        names = (IMAGE_THUNK_DATA64 *)(base + d->OriginalFirstThunk);
        for (i = 0; names[i].u1.AddressOfData; i++) {
            const char *name;
            if ((names[i].u1.Ordinal & IMAGE_ORDINAL_FLAG64) || names[i].u1.AddressOfData >= size) continue;
            name = (const char *)((IMAGE_IMPORT_BY_NAME *)(base + names[i].u1.AddressOfData))->Name;
            if (strcmp(name, "ReadFile") == 0 && (slots[i] == (void *)g_read_file || (slots[i] && slots[i] == g_base_read_file))) hooked += patch_slot(&slots[i], (void *)read_file_hook);
            else if (strcmp(name, "NtReadFile") == 0 && slots[i] == (void *)g_nt_read_file) hooked += patch_slot(&slots[i], (void *)nt_read_file_hook);
        }
    }
    return hooked;
}

/* A native engine's library, by name: Tequila Native shows its exe under the
 * launcher's path while mods load, so the library is not "beside the exe" then. */
static int is_engine_library(const wchar_t *path) {
    const wchar_t *name = wcsrchr(path, L'\\');
    size_t n = wcslen(name = name ? name + 1 : path);
    return _wcsicmp(name, L"hustler_game.dll") == 0 || (n > 11 && _wcsicmp(name + n - 11, L"_native.dll") == 0);
}

/* The engine's own modules: the exe, the DLLs beside it and its library. Returns how many imports are ours now. */
static int hook_reads(void) {
    HMODULE mods[1024], exe = GetModuleHandleW(NULL);
    DWORD needed = 0, i;
    wchar_t dir[MAX_PATH], path[MAX_PATH];
    wchar_t *slash;
    size_t n;
    int all = 0;
    g_base_read_file = (void *)GetProcAddress(GetModuleHandleW(L"kernelbase.dll"), "ReadFile");
    g_read_file = (ReadFileFn)GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "ReadFile");
    g_nt_read_file = (NtReadFileFn)GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "NtReadFile");
    if (!g_read_file || !g_nt_read_file || !EnumProcessModules(GetCurrentProcess(), mods, sizeof mods, &needed)) return 0;
    GetModuleFileNameW(NULL, dir, MAX_PATH);
    slash = wcsrchr(dir, L'\\');
    if (!slash) return 0;
    slash[1] = 0;
    n = wcslen(dir);
    for (i = 0; i < needed / sizeof(HMODULE) && i < 1024; i++) {
        int hooked = 0;
        if (mods[i] == g_self || !GetModuleFileNameW(mods[i], path, MAX_PATH)) continue;
        if (mods[i] != exe && !is_engine_library(path) && (_wcsnicmp(path, dir, n) != 0 || wcschr(path + n, L'\\'))) continue;
        __try {
            hooked = hook_reads_of(mods[i]);
        } __except (EXCEPTION_EXECUTE_HANDLER) {
            hooked = 0;
        }
        if (hooked) say("archive reads of %ls: %d imports hooked", wcsrchr(path, L'\\') + 1, hooked);
        all += hooked;
    }
    return all;
}

/* Tequila Native, Vodka Continued Native and engines named like them. */
static int is_native_engine(void) {
    wchar_t exe[MAX_PATH];
    wchar_t *name;
    if (GetModuleHandleW(L"tequila_native.dll") || GetModuleHandleW(L"hustler_game.dll")) return 1;
    GetModuleFileNameW(NULL, exe, MAX_PATH);
    name = wcsrchr(exe, L'\\');
    name = name ? name + 1 : exe;
    _wcslwr_s(name, MAX_PATH - (name - exe));
    return wcsstr(name, L"-native.exe") != NULL || wcscmp(name, L"hustler.exe") == 0;
}

/* ---- finding VODKA's queue method table ---- */

/* The game's image in memory: larp-image-*.dll, in Suspect suspect-image-*.dll. */
static HMODULE find_game_image(void) {
    HMODULE mods[1024];
    DWORD needed = 0, i;
    char name[MAX_PATH];
    if (!EnumProcessModules(GetCurrentProcess(), mods, sizeof mods, &needed)) return NULL;
    for (i = 0; i < needed / sizeof(HMODULE) && i < 1024; i++) {
        const char *tag;
        if (!GetModuleBaseNameA(GetCurrentProcess(), mods[i], name, sizeof name)) continue;
        lower_slashes(name);
        tag = strstr(name, "-image-");
        if (tag && tag > name && tag - name < 16 && !memchr(name, '-', tag - name) && ends_with(name, ".dll")) return mods[i];
    }
    return NULL;
}

/* The game's import slot for DStorageGetFactory. VODKA points the image's
 * import directory at the descriptors' terminator and binds the slots
 * itself, so the descriptors are walked back from there. */
static void **factory_slot(HMODULE image) {
    uint8_t *base = (uint8_t *)image;
    IMAGE_NT_HEADERS64 *nt = (IMAGE_NT_HEADERS64 *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    DWORD rva = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress;
    IMAGE_IMPORT_DESCRIPTOR *d;
    int k;
    if (!rva || rva >= size) return NULL;
    d = (IMAGE_IMPORT_DESCRIPTOR *)(base + rva);
    for (k = 0; k < 512; k++) {
        IMAGE_THUNK_DATA64 *names;
        DWORD i;
        const char *dll;
        size_t len;
        d--;
        if ((uint8_t *)d < base + 0x1000) break;
        if (!d->Name || d->Name >= size - 64 || !d->FirstThunk || d->FirstThunk >= size ||
            d->OriginalFirstThunk >= size)
            break;
        /* Past the first descriptor: stop where the name is not a DLL's. */
        dll = (const char *)(base + d->Name);
        len = strnlen(dll, 64);
        if (len < 5 || len == 64 || _stricmp(dll + len - 4, ".dll") != 0) break;
        names = (IMAGE_THUNK_DATA64 *)(base + (d->OriginalFirstThunk ? d->OriginalFirstThunk : d->FirstThunk));
        for (i = 0; i < 4096 && (uint8_t *)&names[i + 1] <= base + size && names[i].u1.AddressOfData; i++) {
            IMAGE_IMPORT_BY_NAME *by;
            if (names[i].u1.Ordinal & IMAGE_ORDINAL_FLAG64) continue;
            if (names[i].u1.AddressOfData >= size - 64) break;
            by = (IMAGE_IMPORT_BY_NAME *)(base + names[i].u1.AddressOfData);
            if (strcmp((const char *)by->Name, "DStorageGetFactory") == 0)
                return (void **)(base + d->FirstThunk) + i;
        }
    }
    return NULL;
}

/* Committed, executable memory that is not the game image's. */
static int is_code_outside(const uint8_t *at, const uint8_t *lo, const uint8_t *hi) {
    MEMORY_BASIC_INFORMATION mbi;
    const DWORD exec = PAGE_EXECUTE | PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY;
    if ((uintptr_t)at < 0x10000 || (at >= lo && at < hi)) return 0;
    if (!VirtualQuery(at, &mbi, sizeof mbi)) return 0;
    return mbi.State == MEM_COMMIT && (mbi.Protect & exec) != 0;
}

static int patch_slot(void **slot, void *value) {
    DWORD old;
    if (!VirtualProtect(slot, sizeof(void *), PAGE_READWRITE, &old)) return 0;
    __try {
        InterlockedExchangePointer(slot, value);
    } __except (EXCEPTION_EXECUTE_HANDLER) { /* another mod made the page read-only again in between */
        return 0;
    }
    VirtualProtect(slot, sizeof(void *), old, &old);
    return 1;
}

/* ---- afterwards ---- */

static const wchar_t *owner_of(void *code, wchar_t *path) {
    HMODULE module;
    wchar_t *name;
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCWSTR)code, &module) ||
        !GetModuleFileNameW(module, path, MAX_PATH))
        return L"unknown";
    name = wcsrchr(path, L'\\');
    return name ? name + 1 : path;
}

/* Keeps our place in the queue method table (`slot`; NULL in a native engine), and
 * says now and then how it goes. VISE's hook, when it was there before ours, comes
 * back over it each time the game makes a queue: what is there then is what we pass
 * on to, so ours goes over it again. A hook that was put over ours later calls on to
 * us and is left alone. */
static void watch(void *volatile *slot) {
    static const DWORD MINUTES[] = {2, 10, 30};
    ULONGLONG began = GetTickCount64();
    unsigned lost = 0, told = 0;
    wchar_t path[MAX_PATH];
    while (slot || told < 3) {
        Sleep(slot ? 20 : 1000);
        if (slot && *slot == (void *)g_enqueue && patch_slot((void **)slot, (void *)enqueue_hook) && ++lost <= 3)
            say("another mod (%ls) took our place in the queue method table; taken back", owner_of((void *)g_enqueue, path));
        if (told == 3 || GetTickCount64() - began < MINUTES[told] * 60000ull) continue;
        say("after %lu minutes: %ld reads of files seen, %ld blocks replaced", MINUTES[told++], g_seen, g_replaced + g_overlaid);
        if (g_replaced + g_overlaid) continue;
        if (slot && *slot != (void *)enqueue_hook) say("  EnqueueRequest now leads to %ls", owner_of(*slot, path));
        if (!g_seen) say("  the game's reads do not come through here: another mod or this launcher reads in another way");
        else if (!g_listed && !g_native) say("  none was at a place the packs list: none of these cars has been near, or this is another build of the game");
    }
}

static DWORD WINAPI watch_native(LPVOID unused) {
    (void)unused;
    watch(NULL);
    return 0;
}

static DWORD WINAPI install(void);

static DWORD WINAPI worker(LPVOID unused) {
    (void)unused;
    load_manifests();
    if (!g_count) return 0;
    __try {
        return install();
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        say("a bad read (0x%08lx) while looking for VODKA's DirectStorage; car packs are off", GetExceptionCode());
        return 1;
    }
}

/* LARP More Better 0.9+: the factory function of the engine's HAL, once the
 * engine has registered its own behind it. */
static GetFactoryFn native_factory(HMODULE hal) {
    typedef int(__stdcall *RegisteredFn)(void);
    RegisteredFn registered = (RegisteredFn)GetProcAddress(hal, "nvi_hal_is_backend_registered");
    GetFactoryFn get = (GetFactoryFn)GetProcAddress(hal, "DStorageGetFactory");
    int i;
    if (!get) {
        say("the engine's HAL has no DStorageGetFactory; car packs are off");
        return NULL;
    }
    for (i = 0; i < 12000; i++) {
        void *factory = NULL;
        if ((!registered || registered()) && get(&FACTORY_IID, &factory) >= 0 && factory) return get;
        Sleep(10);
    }
    say("the engine's DirectStorage was never registered; car packs are off");
    return NULL;
}

static GetFactoryFn hosted_factory(HMODULE image);

static DWORD WINAPI install(void) {
    HMODULE image = NULL, hal = NULL;
    GetFactoryFn get_factory;
    void *factory = NULL, *queue = NULL;
    void ***table;
    QueueDesc desc;
    int i;
    for (i = 0; i < 9000 && !image && !hal; i++) { /* a minute, then half an hour more slowly */
        image = find_game_image();
        if (!image) hal = GetModuleHandleW(L"larp_hal.dll");
        if (!image && !hal) hal = GetModuleHandleW(L"native_vi_hal.dll");
        if (!image && !hal) Sleep(i < 6000 ? 10 : 600);
        if (i == 6000) say("the game (larp-image-*.dll or larp_hal.dll) is not there yet; still waiting");
    }
    if (!image && !hal) {
        say("the game (larp-image-*.dll or larp_hal.dll) never appeared; this launcher is not supported yet");
        return 1;
    }
    say(image ? "engine: game image loaded by the launcher" : "engine: native larp.exe (LARP More Better 0.9 or later)");
    get_factory = image ? hosted_factory(image) : native_factory(hal);
    if (!get_factory) return 1;
    if (hal) find_archive_sizes();
    if (image) hook_reads(); /* the fallback */
    if (get_factory(&FACTORY_IID, &factory) < 0 || !factory) {
        say("DStorageGetFactory failed; car packs are off");
        return 1;
    }
    memset(&desc, 0, sizeof desc);
    desc.capacity = 16;
    desc.name = "carpacks probe";
    desc.unknown = 1;
    if (((CreateQueueFn)(*(void ***)factory)[FACTORY_SLOT_CREATE_QUEUE])(factory, &desc, &FACTORY_IID, &queue) < 0 || !queue) {
        say("making a queue failed; car packs are off");
        return 1;
    }
    table = *(void ****)queue;
    g_enqueue = (EnqueueFn)table[QUEUE_SLOT_ENQUEUE];
    if (!patch_slot((void **)&table[QUEUE_SLOT_ENQUEUE], (void *)enqueue_hook)) {
        say("the queue method table could not be written; car packs are off");
        g_enqueue = NULL;
    } else {
        say("hooked EnqueueRequest (table %p); car packs are on, %u reads listed", (void *)table, (unsigned)g_count);
    }
    ((QueueFn)table[QUEUE_SLOT_CLOSE])(queue);
    ((QueueFn)table[QUEUE_SLOT_RELEASE])(queue);
    if (g_enqueue) watch((void *volatile *)&table[QUEUE_SLOT_ENQUEUE]);
    return 0;
}

static GetFactoryFn hosted_factory(HMODULE image) {
    void **slot;
    uint8_t *lo, *hi;
    IMAGE_NT_HEADERS64 *nt;
    GetFactoryFn get_factory;
    int i;
    slot = factory_slot(image);
    if (!slot) {
        say("the game's DStorageGetFactory import was not found; car packs are off");
        return NULL;
    }
    nt = (IMAGE_NT_HEADERS64 *)((uint8_t *)image + ((IMAGE_DOS_HEADER *)image)->e_lfanew);
    lo = (uint8_t *)image;
    hi = lo + nt->OptionalHeader.SizeOfImage;
    /* Until VODKA binds it, the slot holds the name's RVA (a small number). */
    get_factory = NULL;
    for (i = 0; i < 12000 && !get_factory; i++) {
        uint8_t *at = (uint8_t *)*(void *volatile *)slot;
        if (is_code_outside(at, lo, hi)) get_factory = (GetFactoryFn)at;
        else Sleep(5);
    }
    if (!get_factory) {
        say("the game's imports were never bound; car packs are off");
        return NULL;
    }
    return get_factory;
}

/* A path that does not fit makes the *_s functions fail, not end the game. */
static void on_bad_argument(const wchar_t *a, const wchar_t *b, const wchar_t *c, unsigned d, uintptr_t e) { (void)a; (void)b; (void)c; (void)d; (void)e; }

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID reserved) {
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        wchar_t *slash;
        wchar_t exe[MAX_PATH];
        DWORD n = MAX_PATH;
        SYSTEMTIME now;
        HANDLE t;
        g_self = self;
        _set_invalid_parameter_handler(on_bad_argument); /* only this DLL's: it has a C library of its own */
        setlocale(LC_CTYPE, ".UTF8"); /* so that the log has every letter of a path */
        DisableThreadLibraryCalls(self);
        InitializeCriticalSection(&g_log_lock);
        GetModuleFileNameW(self, g_log_path, MAX_PATH);
        slash = wcsrchr(g_log_path, L'.');
        if (slash) wcscpy_s(slash, MAX_PATH - (slash - g_log_path), L".log");
        DeleteFileW(g_log_path);
        GetLocalTime(&now);
        g_native = is_native_engine();
        if (!QueryFullProcessImageNameW(GetCurrentProcess(), 0, exe, &n)) wcscpy_s(exe, MAX_PATH, L"?");
        say("VODKA-CarPacks " CARPACKS_VERSION ", %04d-%02d-%02d, in %ls%s", now.wYear, now.wMonth, now.wDay, exe, g_native ? " (native engine)" : "");
        if (g_native) { /* now, before the engine's first read */
            load_manifests();
            if (g_count) {
                say("engine: native, it reads the archives itself");
                if (hook_reads()) say("car packs are on, %u reads listed", (unsigned)g_count);
                else say("none of the engine's file reads could be hooked, another mod may have them; car packs are off");
                t = CreateThread(NULL, 0, watch_native, NULL, 0, NULL);
                if (t) CloseHandle(t);
            }
            return TRUE;
        }
        t = CreateThread(NULL, 0, worker, NULL, 0, NULL);
        if (t) CloseHandle(t);
    }
    return TRUE;
}
