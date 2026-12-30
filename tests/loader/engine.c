/* Stand-in for a launcher's engine, to test VODKA-CarPacks.dll without the game.
 * Built twice: with -DHAL as larp_hal.dll (the storage layer), otherwise as larp.exe.
 *   larp.exe native   DLL from <exe>\mods, game = the exe itself (LARP More Better 0.9+)
 *   larp.exe hosted   DLL from <exe>\..\mods or <exe>\mods, game = larp-image-test.dll
 * and with -DNATIVE as test-native.exe: an engine without DirectStorage, that reads the archive itself (Tequila Native, Vodka Continued Native).
 * With -DNATIVE -DLIB it is tequila_native.dll, which -DNATIVE_EXE (native\tequila.exe) starts: it shows its exe under the launcher's path while mods load, as Tequila Native does.
 * A third argument of larp.exe adds something to the run: rehook (another mod's hook comes back over ours when the game makes a queue, as VISE's does),
 * reuse (the archive's file object was another file's before), late (the engine starts long after its mods), twice (two copies of the DLL),
 * held (a replacement cannot be opened the first time).
 * Prints the bytes each read got. */
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef struct { uint64_t options; void *dst; uint64_t page; uint32_t dsize, pad; const void *src; uint64_t off; uint32_t ssize, isize; uint64_t tag; const char *name; } Request;
#ifdef HAL
static const GUID F = {0x62959d11, 0xd45f, 0x4884, {0xa0, 0xa3, 0xf7, 0x86, 0x2e, 0xa2, 0x43, 0xae}};
static ULONGLONG g_start;
typedef struct { void *const *vt; void *name; void *name2; uint64_t refs, id[40]; HANDLE file; } File; /* handle at +0x160: later than any engine seen */
static long __stdcall one(void *t) { (void)t; return 1; }
static void __stdcall enqueue(void *q, const Request *r) {
    (void)q;
    if (r->options & (1ull << 22)) { memcpy(r->dst, r->src, r->ssize); return; }
    if (r->options) { memset(r->dst, 'z', r->dsize); return; } /* "inflated" stock data */
    { OVERLAPPED o = {0}; DWORD n; o.Offset = (DWORD)r->off; ReadFile(((File *)r->src)->file, r->dst, r->ssize, &n, &o); }
}
static void *const FILE_VT[8] = {one, one, one};
static void *const QUEUE_VT[16] = {one, one, one, enqueue, one, one, one, one, one};
static long __stdcall open_file(void *f, const wchar_t *p, const GUID *g, void **out) {
    File *x = calloc(1, sizeof *x); (void)f; (void)g; x->vt = FILE_VT; memset(x->id, 0x11, sizeof x->id);
    x->file = CreateFileW(p, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL); *out = x; return x->file == INVALID_HANDLE_VALUE ? -1 : 0;
}
static long __stdcall create_queue(void *f, const void *d, const GUID *g, void **out) { void **q = calloc(4, 8); (void)f; (void)d; (void)g; q[0] = (void *)QUEUE_VT; *out = q; return 0; }
static void *const FACTORY_VT[16] = {one, one, one, one, open_file, one, one, one, one, one, create_queue};
static void *const FACTORY[4] = {(void *)FACTORY_VT};
__declspec(dllexport) int __stdcall nvi_hal_is_backend_registered(void) {
#ifdef READY
    return 1; /* the old engine binds the import only when it is ready */
#else
    return GetTickCount64() > g_start + 400;
#endif
}
__declspec(dllexport) long __stdcall DStorageGetFactory(const GUID *g, void **out) {
    if (!nvi_hal_is_backend_registered()) return 0x80004001; /* E_NOTIMPL, as the real stub */
    if (memcmp(g, &F, 16)) return 0x80004002;
    *out = (void *)FACTORY; return 0;
}
BOOL WINAPI DllMain(HINSTANCE h, DWORD r, LPVOID v) { (void)h; (void)v; if (r == 1) g_start = GetTickCount64(); return TRUE; }
#elif defined(NATIVE)
typedef struct { union { LONG s; void *p; } u; ULONG_PTR n; } Io;
__declspec(dllimport) LONG NTAPI NtReadFile(HANDLE, HANDLE, void *, void *, Io *, void *, ULONG, LARGE_INTEGER *, ULONG *);
#ifdef LIB
typedef struct { USHORT n, room; wchar_t *text; } Text;
static Text *g_name, g_real; /* the main module's FullDllName, in the loader's own list */
static void show_as(const wchar_t *path) {
    char *ldr = *(char **)(__readgsqword(0x60) + 0x18), *entry = *(char **)(ldr + 0x10); /* the first one is the exe's */
    g_name = (Text *)(entry + 0x48); g_real = *g_name; g_name->text = _wcsdup(path); g_name->n = (USHORT)(wcslen(path) * 2); g_name->room = g_name->n + 2;
}
__declspec(dllexport) int start(int c, wchar_t **v) {
#else
int wmain(int c, wchar_t **v) { /* v[1] an archive */
#endif
    wchar_t dir[MAX_PATH], p[MAX_PATH]; HANDLE f, g; int i; (void)c;
    GetModuleFileNameW(NULL, dir, MAX_PATH); *wcsrchr(dir, L'\\') = 0;
#ifdef LIB
    { wchar_t root[MAX_PATH]; wcscpy_s(root, MAX_PATH, dir); *wcsrchr(root, L'\\') = 0; wcscat_s(root, MAX_PATH, L"\\tequila.exe"); show_as(root); }
#endif
    swprintf_s(p, MAX_PATH, L"%s\\..\\mods\\VODKA-CarPacks.dll", dir);
    if (!LoadLibraryW(p)) { swprintf_s(p, MAX_PATH, L"%s\\mods\\VODKA-CarPacks.dll", dir); if (!LoadLibraryW(p)) return 8; }
#ifdef LIB
    *g_name = g_real;
#endif
    f = CreateFileW(v[1], GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
    g = CreateFileW(v[1], GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, NULL);
    if (f == INVALID_HANDLE_VALUE || g == INVALID_HANDLE_VALUE) return 7;
    for (i = 0; i < 6; i++) {
        char b[65] = {0}; DWORD n = 0; OVERLAPPED o = {0}; Io io = {0}; LARGE_INTEGER at;
        if (i == 0) { o.Offset = 0x40; ReadFile(f, b, 8, &n, &o); }                                             /* the block alone */
        if (i == 1) { o.Offset = 0x38; ReadFile(f, b, 0x30, &n, &o); }                                          /* two blocks and what is around them */
        if (i == 2) { o.Offset = 0x44; ReadFile(f, b, 8, &n, &o); }                                             /* its second half */
        if (i == 3) { at.QuadPart = 0x40; SetFilePointerEx(f, at, NULL, FILE_BEGIN); ReadFile(f, b, 8, &n, NULL); }   /* from the file's position */
        if (i == 4) { at.QuadPart = 0x40; NtReadFile(f, NULL, NULL, NULL, &io, b, 8, &at, NULL); }              /* as Rust's library reads */
        if (i == 5) { o.Offset = 0x40; o.hEvent = CreateEventW(NULL, TRUE, FALSE, NULL); if (!ReadFile(g, b, 8, NULL, &o) && GetLastError() == ERROR_IO_PENDING) GetOverlappedResult(g, &o, &n, TRUE); }
        printf(i ? "|%s" : "%s", b);
    }
    puts(""); fflush(stdout); TerminateProcess(GetCurrentProcess(), 0); return 0;
}
#elif defined(NATIVE_EXE)
int wmain(int c, wchar_t **v) { return ((int (*)(int, wchar_t **))GetProcAddress(LoadLibraryW(L"tequila_native.dll"), "start"))(c, v); }
#elif defined(IMAGE)
__declspec(dllimport) long __stdcall DStorageGetFactory(const GUID *, void **);
__declspec(dllexport) long __stdcall Game(const GUID *g, void **o) { return DStorageGetFactory(g, o); }
#else
typedef long(__stdcall *Get)(const GUID *, void **);
typedef void(__stdcall *Enqueue)(void *, const Request *);
static Enqueue g_engines;
static void __stdcall others(void *q, const Request *r) { g_engines(q, r); } /* another mod's hook: it only knows the engine's own function */
static void put(void **slot, void *f) { DWORD old; VirtualProtect(slot, 8, PAGE_READWRITE, &old); *slot = f; VirtualProtect(slot, 8, old, &old); }
int wmain(int c, wchar_t **v) {
    static const GUID F = {0x62959d11, 0xd45f, 0x4884, {0xa0, 0xa3, 0xf7, 0x86, 0x2e, 0xa2, 0x43, 0xae}};
    int hosted = c > 1 && wcscmp(v[1], L"native"), i; const wchar_t *more = c > 3 ? v[3] : L""; wchar_t dir[MAX_PATH], p[MAX_PATH]; char a[17] = {0}, b[17] = {0}, d[17] = {0};
    HMODULE mod, hal; Get get; void **f, *file, **q; Request r = {0};
    GetModuleFileNameW(NULL, dir, MAX_PATH); *wcsrchr(dir, L'\\') = 0;
    if (!wcscmp(more, L"late")) { swprintf_s(p, MAX_PATH, L"%s\\..\\mods\\VODKA-CarPacks.dll", dir); LoadLibraryW(p); Sleep(130000); }
    if (hosted) { /* the image is there, import directory moved to its end, as LARP does */
        uint8_t *m; IMAGE_NT_HEADERS64 *nt; IMAGE_IMPORT_DESCRIPTOR *t; DWORD old, *rva;
        swprintf_s(p, MAX_PATH, L"%s\\storage.dll", dir); hal = LoadLibraryW(p);
        swprintf_s(p, MAX_PATH, L"%s\\%s-image-test.dll", dir, wcscmp(v[1], L"suspect") ? L"larp" : v[1]); m = (uint8_t *)LoadLibraryW(p); if (!m) return 9;
        nt = (IMAGE_NT_HEADERS64 *)(m + ((IMAGE_DOS_HEADER *)m)->e_lfanew); rva = &nt->OptionalHeader.DataDirectory[1].VirtualAddress;
        t = (IMAGE_IMPORT_DESCRIPTOR *)(m + *rva); while (t->Name) t++;
        VirtualProtect(rva, 8, PAGE_READWRITE, &old); *rva = (DWORD)((uint8_t *)t - m);
    } else { swprintf_s(p, MAX_PATH, L"%s\\larp_hal.dll", dir); hal = LoadLibraryW(p); }
    get = (Get)GetProcAddress(hal, "DStorageGetFactory");
    if (!wcscmp(more, L"rehook")) { /* the other mod is there first */
        get(&F, (void **)&f); ((long(__stdcall *)(void *, const void *, const GUID *, void **))(*(void ***)f)[10])(f, &r, &F, (void **)&q);
        g_engines = (Enqueue)((void **)q[0])[3]; put(&((void **)q[0])[3], others);
    }
    swprintf_s(p, MAX_PATH, L"%s\\..\\mods\\VODKA-CarPacks.dll", dir);
    mod = hosted ? LoadLibraryW(p) : NULL;
    if (!mod) { swprintf_s(p, MAX_PATH, L"%s\\mods\\VODKA-CarPacks.dll", dir); mod = LoadLibraryW(p); }
    if (!mod || !hal) return 8;
    if (!wcscmp(more, L"twice")) { swprintf_s(p, MAX_PATH, L"%s\\mods\\VODKA-CarPacks.dll", dir); if (!LoadLibraryW(p) || GetModuleHandleW(p) == mod) return 4; }
    Sleep(1200);
    if (get(&F, (void **)&f) < 0) return 7;
    ((long(__stdcall *)(void *, const wchar_t *, const GUID *, void **))(*(void ***)f)[4])(f, v[2], &F, &file);
    ((long(__stdcall *)(void *, const void *, const GUID *, void **))(*(void ***)f)[10])(f, &r, &F, (void **)&q);
    if (!wcscmp(more, L"rehook")) { put(&((void **)q[0])[3], others); Sleep(600); } /* its hook on CreateQueue put it back */
#define READ(o, opt, at, n, to) r.options = opt; r.dst = to; r.dsize = n; r.src = file; r.off = at; r.ssize = o; ((void(__stdcall *)(void *, const Request *))((void **)q[0])[3])(q, &r)
    if (!wcscmp(more, L"held")) { /* an antivirus has a.bin open during the first read of it */
        HANDLE h; swprintf_s(p, MAX_PATH, L"%s\\..\\cars\\P\\a.bin", dir); h = CreateFileW(p, GENERIC_READ, 0, NULL, OPEN_EXISTING, 0, NULL); if (h == INVALID_HANDLE_VALUE) return 3;
        READ(6, 1, 0x40, 8, a); CloseHandle(h); if (a[0] != 'z') return 5;
    }
    if (!wcscmp(more, L"reuse")) { /* an object that was another file's before: same address, same handle */
        wchar_t other[MAX_PATH]; HANDLE *h, was; swprintf_s(other, MAX_PATH, L"%s.other", v[2]);
        READ(6, 1, 0x40, 8, a); /* the handle's place is known now */
        ((long(__stdcall *)(void *, const wchar_t *, const GUID *, void **))(*(void ***)f)[4])(f, other, &F, &file);
        READ(6, 1, 0x40, 8, a); if (a[0] != 'z') return 5;
        h = &((HANDLE *)file)[44]; was = *h; CloseHandle(was); *h = CreateFileW(v[2], GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
        if (*h != was) return 6;
    }
    READ(6, 1, 0x40, 8, a);  /* a compressed read the pack lists */
    READ(8, 0, 0x60, 8, b);  /* a plain read the pack lists */
    READ(8, 0, 0x50, 8, d);  /* a read nobody lists */
    printf("%s|%s|%s\n", a, b, d); (void)i; fflush(stdout); TerminateProcess(GetCurrentProcess(), 0); return 0;
}
#endif
