#include <stdio.h>

#include <windows.h>

#include <exchndl.h>

static void crash_now(int left, int right, const char *label)
{
    int sum = left + right;
    int *slot = &sum;

    *(volatile int *)0 = sum + (slot ? 0 : 1) + (label ? 0 : 1);
}

int main(void)
{
    int code = 42;
    const char *name = "boom";

    SetErrorMode(
        SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX);
    ExcHndlInit();
    printf("crash-test: raising an access violation\n");
    fflush(stdout);
    crash_now(code, 7, name);

    return 0;
}
