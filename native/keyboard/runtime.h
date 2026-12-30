#ifndef F4_KEYBOARD_RUNTIME_H
#define F4_KEYBOARD_RUNTIME_H
#include "keyboard.h"
#include "evdev_input.h"
#include "layer_panel.h"
#include "shm_buffer.h"
typedef struct {
    F4Keyboard keyboard;
    F4Evdev input;
    F4LayerPanel panel;
    F4ShmBuffer buffers[2];
    uint64_t now;
} F4KeyboardRuntime;
static inline void f4_runtime_event(void *ctx,F4Control key,int pressed) {
    F4KeyboardRuntime *r=ctx;
    f4_keyboard_event(&r->keyboard,key,pressed,r->now);
}
/* Caller owns Wayland dispatch, anonymous fds and device selection.
 * Buffers must match the configured panel dimensions. */
static inline int f4_runtime_step(F4KeyboardRuntime *r,uint64_t now) {
    if(!r)return -1;
    r->now=now;
    if(r->panel.closed) f4_keyboard_hide(&r->keyboard);
    if(!r->keyboard.visible) {
        if(r->panel.surface) f4_panel_destroy(&r->panel);
        f4_evdev_close(&r->input);
        return 0;
    }
    if(r->input.fd>=0) f4_evdev_poll(&r->input,f4_runtime_event,r);
    if(!r->keyboard.visible) {
        if(r->panel.surface) f4_panel_destroy(&r->panel);
        f4_evdev_close(&r->input);
        return 0;
    }
    f4_keyboard_tick(&r->keyboard,now);
    if(!r->panel.configured || (!r->keyboard.dirty && !r->panel.redraw))return 1;
    for(unsigned i=0;i<2;i++){
        F4ShmBuffer *b=&r->buffers[i];
        if(b->busy || !b->surface)continue;
        if(cairo_image_surface_get_width(b->surface)!=(int)r->panel.width ||
           cairo_image_surface_get_height(b->surface)!=(int)r->panel.height)continue;
        cairo_t *cr=cairo_create(b->surface);
        f4_keyboard_render(&r->keyboard,cr,r->panel.width,r->panel.height);
        cairo_status_t status=cairo_status(cr);
        cairo_destroy(cr);
        if(status==CAIRO_STATUS_SUCCESS && f4_shm_present(b,r->panel.surface)){
            r->panel.redraw=0;return 1;
        }
        r->keyboard.dirty=1;
    }
    return 1;
}
#endif
