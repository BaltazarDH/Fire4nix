#ifndef F4_KEYBOARD_CONTROLLER_H
#define F4_KEYBOARD_CONTROLLER_H
#include <stdint.h>
#include "navigation.h"
typedef enum { F4_UP, F4_DOWN, F4_LEFT, F4_RIGHT, F4_ACCEPT, F4_CANCEL, F4_SHIFT, F4_ACCENT, F4_KEY_COUNT } F4Control;
typedef enum { F4_NONE, F4_REDRAW, F4_ACTIVATE, F4_CLOSE, F4_CHANGE_LAYER } F4Result;
typedef struct {
    F4KeyFocus focus;
    unsigned held;
    unsigned layer;
    uint64_t next_repeat[4];
} F4Controller;
static inline F4Result f4_direction(F4Controller *c,F4Control key,const size_t *widths,size_t rows) {
    return f4_key_move(&c->focus,widths,rows,
        (key==F4_RIGHT)-(key==F4_LEFT),
        (key==F4_DOWN)-(key==F4_UP)) ? F4_REDRAW : F4_NONE;
}
static inline F4Result f4_control_event(F4Controller *c,F4Control key,int pressed,
    uint64_t now,const size_t *widths,size_t rows) {
    if (!c || (unsigned)key>=F4_KEY_COUNT) return F4_NONE;
    unsigned mask=1u<<(unsigned)key;
    if (!pressed) { c->held &= ~mask; return F4_NONE; }
    if (c->held & mask) return F4_NONE;
    c->held |= mask;
    if (key<=F4_RIGHT) {
        c->next_repeat[key]=now+350;
        return f4_direction(c,key,widths,rows);
    }
    if (key==F4_ACCEPT) return F4_ACTIVATE;
    if (key==F4_CANCEL) { c->held=0; return F4_CLOSE; }
    c->layer=key==F4_SHIFT?(c->layer==1?0:1):(c->layer==2?0:2);
    c->focus=(F4KeyFocus){0,0};
    return F4_CHANGE_LAYER;
}
static inline F4Result f4_control_tick(F4Controller *c,uint64_t now,
    const size_t *widths,size_t rows) {
    if (!c) return F4_NONE;
    for (unsigned k=0;k<4;k++) {
        if ((c->held & (1u<<k)) && now>=c->next_repeat[k]) {
            c->next_repeat[k]=now+90;
            return f4_direction(c,(F4Control)k,widths,rows);
        }
    }
    return F4_NONE;
}
static inline void f4_control_release_all(F4Controller *c) {
    if (c) c->held=0;
}
#endif
