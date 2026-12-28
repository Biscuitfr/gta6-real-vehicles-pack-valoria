/* Tests VODKA-CarPacks.dll against the storage layer of a real larp_runtime.dll
 * (LARP More Better 0.9+), without starting the game: real archives, read only.
 * With -DHAL: a larp_hal.dll whose DStorageGetFactory gives the runtime's own factory.
 * Else real.exe <game folder> <cars folder>: asks the storage layer for reads the packs
 * list, before and after the loader, and compares every byte with the packs' files. */
#include <windows.h>
#include <psapi.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#ifdef HAL
static void *g_factory;
/* static Object { vtable, "dstorage factory" }: found by its name. */
static void *find(void) {
    HMODULE m = GetModuleHandleW(L"larp_runtime.dll"); MODULEINFO mi; IMAGE_NT_HEADERS64 *nt; IMAGE_SECTION_HEADER *s; int i, k;
    uint8_t *base = (uint8_t *)m; const uint8_t *name = NULL;
    if (!m) return NULL;
    GetModuleInformation(GetCurrentProcess(), m, &mi, sizeof mi); nt = (void *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    for (k = 0; k < 2; k++) {
        s = IMAGE_FIRST_SECTION(nt);
        for (i = 0; i < nt->FileHeader.NumberOfSections; i++, s++) {
            uint8_t *p = base + s->VirtualAddress, *e = p + s->Misc.VirtualSize; MEMORY_BASIC_INFORMATION b;
            if (!VirtualQuery(p, &b, sizeof b) || (b.Protect & (PAGE_NOACCESS | PAGE_GUARD)) || e - p < 64) continue;
            if (!k) { for (; p + 16 < e; p++) if (*p == 'd' && !memcmp(p, "dstorage factory", 16)) { name = p; break; } if (name) break; }
            else for (p = (uint8_t *)(((uintptr_t)p + 7) & ~7ull); p + 24 <= e; p += 8) { uint64_t *q = (uint64_t *)p; if (q[1] == (uint64_t)name && q[2] == 16 && q[0] > (uint64_t)base && q[0] < (uint64_t)base + mi.SizeOfImage) return p; }
        }
        if (!name) return NULL;
    }
    return NULL;
}
__declspec(dllexport) int __stdcall nvi_hal_is_backend_registered(void) { if (!g_factory) g_factory = find(); return g_factory != NULL; }
__declspec(dllexport) long __stdcall DStorageGetFactory(const GUID *g, void **out) { (void)g; if (!nvi_hal_is_backend_registered()) return 0x80004001; *out = g_factory; return 0; }
#else
typedef struct { uint64_t options; void *dst; uint64_t page; uint32_t dsize, pad; const void *src; uint64_t off; uint32_t ssize, isize; uint64_t tag; const char *name; } Request;
typedef struct { uint64_t type; uint16_t capacity; int8_t priority; const char *name; uint64_t unknown; } QueueDesc;
typedef long(__stdcall *Get)(const GUID *, void **);
static const GUID F = {0x62959d11, 0xd45f, 0x4884, {0xa0, 0xa3, 0xf7, 0x86, 0x2e, 0xa2, 0x43, 0xae}};
#define SLOT(o, n) ((*(void ***)(o))[n])
static void **f, *q, *status;
/* one read, waited for; returns the engine's result */
static long read_one(void *file, uint64_t options, uint64_t off, uint32_t stored, uint32_t size, void *to) {
    Request r = {0}; int i;
    r.options = options; r.dst = to; r.dsize = size; r.src = file; r.off = off; r.ssize = stored;
    ((void(__stdcall *)(void *, const Request *))SLOT(q, 3))(q, &r);
    ((void(__stdcall *)(void *, void *, uint32_t))SLOT(q, 4))(q, status, 0);
    ((void(__stdcall *)(void *))SLOT(q, 6))(q);
    for (i = 0; i < 5000; i++) { long hr = ((long(__stdcall *)(void *, uint32_t))SLOT(status, 4))(status, 0); if (hr != (long)0x8000000A) return hr; Sleep(1); }
    return -1;
}
int wmain(int c, wchar_t **v) {
    wchar_t p[MAX_PATH], dir[MAX_PATH]; void *files[2]; const wchar_t *names[2] = {L"levels.rpf", L"audio.rpf"}; HANDLE plain[2]; int i, pass; Get get; QueueDesc d = {0};
    WIN32_FIND_DATAW fd; HANDLE h; HMODULE hal;
    if (c < 3) return 2;
    GetModuleFileNameW(NULL, dir, MAX_PATH); *wcsrchr(dir, L'\\') = 0;
    SetEnvironmentVariableW(L"LARP_PC_DSTORAGE", L"1"); SetEnvironmentVariableW(L"LARP_GAME_DIR", v[1]);
    if (!LoadLibraryW(L"larp_runtime.dll")) { printf("runtime: %lu\n", GetLastError()); return 3; }
    hal = LoadLibraryW(L"larp_hal.dll"); get = (Get)GetProcAddress(hal, "DStorageGetFactory");
    if (!get || get(&F, (void **)&f) < 0) { puts("no factory"); return 4; }
    for (i = 0; i < 2; i++) {
        swprintf_s(p, MAX_PATH, L"%s\\%s", v[1], names[i]);
        if (((long(__stdcall *)(void *, const wchar_t *, const GUID *, void **))SLOT(f, 4))(f, p, &F, &files[i]) < 0) { printf("open %ls failed\n", p); return 5; }
        plain[i] = CreateFileW(p, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
    }
    d.capacity = 64; d.name = "test"; d.unknown = 1;
    if (((long(__stdcall *)(void *, const QueueDesc *, const GUID *, void **))SLOT(f, 10))(f, &d, &F, &q) < 0) return 6;
    ((long(__stdcall *)(void *, uint32_t, const char *, const GUID *, void **))SLOT(f, 5))(f, 4, "test", &F, &status);
    for (pass = 0; pass < 2; pass++) {
        int asked = 0, ours = 0, failed = 0;
        if (pass) { swprintf_s(p, MAX_PATH, L"%s\\mods\\VODKA-CarPacks.dll", dir); if (!LoadLibraryW(p)) return 7; Sleep(1500); }
        swprintf_s(p, MAX_PATH, L"%s\\*", v[2]); h = FindFirstFileW(p, &fd);
        do {
            FILE *m; char line[1024]; int n = 0, good = 0;
            swprintf_s(p, MAX_PATH, L"%s\\%s\\patches.txt", v[2], fd.cFileName);
            if (fd.cFileName[0] == L'.' || _wfopen_s(&m, p, L"rb") || !m) continue;
            while (fgets(line, sizeof line, m)) {
                char arc[64], file[512]; unsigned long long off; unsigned size; uint8_t *got, *want, head[4] = {0}; FILE *b; OVERLAPPED o = {0}; DWORD rd; int a; long hr;
                if (sscanf_s(line, "%63[^\t]\t%llx\t%u\t%511[^\r\n]", arc, 64, &off, &size, file, 512) != 4) continue;
                a = strcmp(arc, "audio.rpf") == 0; got = VirtualAlloc(NULL, size, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE); want = malloc(size);
                swprintf_s(p, MAX_PATH, L"%s\\%s\\%hs", v[2], fd.cFileName, file); if (_wfopen_s(&b, p, L"rb") || !b) return 8; fread(want, 1, size, b); fclose(b);
                /* the block's own way of reading: zlib or stored */
                o.Offset = (DWORD)off; o.OffsetHigh = (DWORD)(off >> 32); ReadFile(plain[a], head, 2, &rd, &o);
                if (!a && head[0] == 0x78) { /* stored size is not in the manifest: enough bytes for the stream */
                    hr = read_one(files[a], 1, off, size + size / 100 + 4096, size, got);
                } else hr = read_one(files[a], 0, off, size, size, got);
                n++; asked++; if (hr) failed++; if (!hr && !memcmp(got, want, size)) { good++; ours++; }
                VirtualFree(got, 0, MEM_RELEASE); free(want);
            }
            fclose(m); printf("  %ls: %d reads, %d are the pack's\n", fd.cFileName, n, good);
        } while (FindNextFileW(h, &fd));
        FindClose(h); printf("%s the loader: %d reads, %d are the pack's, %d failed\n", pass ? "with" : "without", asked, ours, failed); fflush(stdout);
    }
    { /* reads nobody lists still give the game's bytes */
        uint8_t a[4096], b[4096]; OVERLAPPED o = {0}; DWORD n; long hr; o.Offset = 0x100000; ReadFile(plain[0], a, 4096, &n, &o);
        { uint8_t *g = VirtualAlloc(NULL, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE); hr = read_one(files[0], 0, 0x100000, 4096, 4096, g); memcpy(b, g, 4096); }
        printf("a read nobody lists: %s\n", !hr && !memcmp(a, b, 4096) ? "the game's bytes" : "WRONG");
    }
    fflush(stdout); TerminateProcess(GetCurrentProcess(), 0); return 0;
}
#endif
