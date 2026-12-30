#ifndef F4_NATIVE_KEYBOARD_SESSION_H
#define F4_NATIVE_KEYBOARD_SESSION_H
#include <wpe/webkit.h>
typedef struct F4NativeKeyboardSession F4NativeKeyboardSession;
F4NativeKeyboardSession *f4_native_keyboard_start(WebKitWebView *view,const char *device);
void f4_native_keyboard_stop(F4NativeKeyboardSession *session);
#endif
