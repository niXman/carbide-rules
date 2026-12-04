#include <stdio.h>

#include <windows.h>


static void crash_now(int left, int right, const char *label)
{
    int sum = left + right;
    int *slot = &sum;

    *(volatile int *)0 = sum + (slot ? 0 : 1) + (label ? 0 : 1);
}


static int drmingw_beside_exe(wchar_t *path, DWORD cap)
{
    wchar_t *slash;
    DWORD n = GetModuleFileNameW(NULL, path, cap);

    if (n == 0 || n >= cap) {
        return 0;
    }
    slash = wcsrchr(path, L'\\');
    if (!slash) {
        return 0;
    }
    if ((DWORD)(slash - path) + 13 >= cap) {
        return 0;
    }
    wcscpy(slash + 1, L"drmingw.exe");

    return GetFileAttributesW(path) != INVALID_FILE_ATTRIBUTES;
}


int main(void)
{
    int code = 42;
    const char *name = "boom";
    wchar_t exe[MAX_PATH];
    wchar_t cmd[1024];
    SECURITY_ATTRIBUTES inherit;
    STARTUPINFOW startup;
    PROCESS_INFORMATION process;
    HANDLE event;
    DWORD pid;
    DWORD wait;

    if (!drmingw_beside_exe(exe, MAX_PATH)) {
        fprintf(stderr, "drmingw.exe was not found beside this program\n");
        return 1;
    }

    inherit.nLength = sizeof inherit;
    inherit.lpSecurityDescriptor = NULL;
    inherit.bInheritHandle = TRUE;
    event = CreateEventW(&inherit, TRUE, FALSE, NULL);
    if (!event) {
        fprintf(stderr, "CreateEvent failed: %lu\n", GetLastError());
        return 1;
    }

    pid = GetCurrentProcessId();
    _snwprintf(cmd, sizeof cmd / sizeof cmd[0], L"\"%s\" -p %lu -e %lu", exe, pid,
               (unsigned long)(ULONG_PTR)event);

    ZeroMemory(&startup, sizeof startup);
    startup.cb = sizeof startup;
    ZeroMemory(&process, sizeof process);
    if (!CreateProcessW(NULL, cmd, NULL, NULL, TRUE, 0, NULL, NULL, &startup, &process)) {
        fprintf(stderr, "CreateProcess failed: %lu\n", GetLastError());
        return 1;
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);

    wait = WaitForSingleObject(event, 15000);
    CloseHandle(event);
    if (wait != WAIT_OBJECT_0) {
        fprintf(stderr, "Dr. Mingw did not attach\n");
        return 1;
    }

    printf("crash-window: raising an access violation\n");
    fflush(stdout);
    crash_now(code, 7, name);

    return 0;
}
