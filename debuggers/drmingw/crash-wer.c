
#define UNICODE
#define _UNICODE

#include <windows.h>


static void crash_now(int left, int right, const char *label) {
    int sum = left + right;
    int *slot = &sum;

    *(volatile int *)0 = sum + (slot ? 0 : 1) + (label ? 0 : 1);
}


static LRESULT CALLBACK wnd_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    int code = 42;
    const char *name = "boom";

    switch ( msg ) {
    case WM_CREATE: {
        SetTimer(hwnd, 1, 400, NULL);

        return 0;
    }

    case WM_TIMER: {
        KillTimer(hwnd, 1);
        crash_now(code, 7, name);

        return 0;
    }

    case WM_DESTROY: {
        PostQuitMessage(0);

        return 0;
    }

    default:
        break;
    }

    return DefWindowProcW(hwnd, msg, wp, lp);
}


int WINAPI WinMain(HINSTANCE inst, HINSTANCE prev, LPSTR cmd, int show) {
    WNDCLASSW wc;
    HWND hwnd;
    MSG msg;

    (void)prev;
    (void)cmd;
    (void)show;

    SetErrorMode(0);

    ZeroMemory(&wc, sizeof wc);
    wc.lpfnWndProc = wnd_proc;
    wc.hInstance = inst;
    wc.hCursor = LoadCursor(NULL, IDC_ARROW);
    wc.hbrBackground = (HBRUSH)(COLOR_WINDOW + 1);
    wc.lpszClassName = L"crash-wer";
    if ( !RegisterClassW(&wc) ) {
        return 1;
    }

    hwnd = CreateWindowExW(
         0
        ,L"crash-wer"
        ,L"sample"
        ,WS_OVERLAPPEDWINDOW | WS_VISIBLE
        ,CW_USEDEFAULT
        ,CW_USEDEFAULT
        ,480
        ,240
        ,NULL
        ,NULL
        ,inst
        ,NULL
    );
    if ( !hwnd ) {
        return 1;
    }
    UpdateWindow(hwnd);

    while ( GetMessageW(&msg, NULL, 0, 0) ) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }

    return 0;
}
