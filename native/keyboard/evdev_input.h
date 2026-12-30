#ifndef F4_EVDEV_INPUT_H
#define F4_EVDEV_INPUT_H
#include <linux/input.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include "controller.h"
typedef struct { int fd; int desynced; } F4Evdev;
typedef void (*F4EvdevSink)(void *,F4Control,int);
static inline int f4_evdev_open(F4Evdev *d,const char *path) {
    if (!d || !path || d->fd>=0) return 0;
    d->fd=open(path,O_RDONLY|O_NONBLOCK|O_CLOEXEC);
    d->desynced=0;
    return d->fd>=0;
}
static inline void f4_evdev_close(F4Evdev *d) {
    if (!d) return;
    if(d->fd>=0) close(d->fd);
    d->fd=-1; d->desynced=0;
}
static inline int f4_evdev_map(unsigned code,F4Control *out) {
    switch(code) {
    case BTN_DPAD_UP: *out=F4_UP; break;
    case BTN_DPAD_DOWN: *out=F4_DOWN; break;
    case BTN_DPAD_LEFT: *out=F4_LEFT; break;
    case BTN_DPAD_RIGHT: *out=F4_RIGHT; break;
    case BTN_SOUTH: *out=F4_ACCEPT; break;
    case BTN_EAST: *out=F4_CANCEL; break;
    case BTN_TL: *out=F4_SHIFT; break;
    case BTN_TR: *out=F4_ACCENT; break;
    default: return 0;
    }
    return 1;
}
/* Initialize with {.fd=-1}. Return -1 on disconnect; caller retries
 * the selected device path with backoff. No exclusive device grab. */
static inline int f4_evdev_poll(F4Evdev *d,F4EvdevSink sink,void *ctx) {
    if (!d || d->fd<0 || !sink) return -1;
    for (unsigned i=0;i<64;i++) {
        struct input_event e;
        ssize_t n=read(d->fd,&e,sizeof e);
        if(n<0 && errno==EINTR) continue;
        if(n<0 && (errno==EAGAIN || errno==EWOULDBLOCK)) return 0;
        if(n!=(ssize_t)sizeof e) {
            for(unsigned k=0;k<F4_KEY_COUNT;k++) sink(ctx,(F4Control)k,0);
            f4_evdev_close(d); return -1;
        }
        if(e.type==EV_SYN && e.code==SYN_DROPPED) {
            d->desynced=1;
            for(unsigned k=0;k<F4_KEY_COUNT;k++) sink(ctx,(F4Control)k,0);
        } else if(d->desynced) {
            if(e.type==EV_SYN && e.code==SYN_REPORT) d->desynced=0;
        } else if(e.type==EV_KEY && (e.value==0 || e.value==1)) {
            F4Control key;
            if(f4_evdev_map(e.code,&key)) sink(ctx,key,e.value);
        }
    }
    return 1;
}
#endif
