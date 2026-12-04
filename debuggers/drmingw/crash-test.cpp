#include <exchndl.h>

#include <cstdio>


namespace demo {

class crash_demo {
public:
    void fail(int left, int right, const char *label) {
        int sum = left + right;
        int *slot = &sum;

        *(volatile int *)0 = sum + (slot ? 0 : 1) + (label ? 0 : 1);
    }
};

} // namespace demo


int main() {
    int code = 42;
    const char *name = "boom";
    demo::crash_demo box;

    SetErrorMode(
        SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX);
    ExcHndlInit();
    std::printf("crash-cxx: raising an access violation\n");
    std::fflush(stdout);
    box.fail(code, 7, name);

    return 0;
}
