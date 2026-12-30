#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include "../native/keyboard/address_buffer.h"
#include "../native/keyboard/evdev_input.h"

typedef struct { F4Controller c; unsigned calls; F4Result last; } State;
static void on_event(void *ctx,F4Control key,int pressed) {
    State *s=ctx; const size_t widths[]={10,10,6};
    s->calls++;
    s->last=f4_control_event(&s->c,key,pressed,100,widths,3);
}
static void emit(int fd,unsigned type,unsigned code,int value) {
    struct input_event e={0};
    e.type=type;e.code=code;e.value=value;
    assert(write(fd,&e,sizeof e)==sizeof e);
}
int main(void) {
    char a[9]="";
    assert(f4_address_insert(a,sizeof a,"café"));
    assert(!strcmp(a,"café"));
    assert(f4_text_backspace(a,sizeof a) && !strcmp(a,"caf"));
    assert(!f4_address_insert(a,sizeof a,"123456"));
    assert(!strcmp(a,"caf"));
    assert(!f4_address_insert(a,sizeof a,"\xc3"));
    char unterminated[3]={'a','b','c'};
    assert(!f4_address_insert(unterminated,sizeof unterminated,"d"));
    assert(f4_event_device_path("/dev/input/event3"));
    assert(f4_event_device_path("/dev/input/event123"));
    assert(!f4_event_device_path("/dev/input/event"));
    assert(!f4_event_device_path("/dev/input/event3/../event4"));
    assert(!f4_event_device_path("/dev/input/event-1"));
    assert(!f4_event_device_path(NULL));

    int p[2]; assert(pipe2(p,O_NONBLOCK|O_CLOEXEC)==0);
    F4Evdev d={.fd=p[0]}; State s={0};
    emit(p[1],EV_KEY,BTN_DPAD_RIGHT,1);
    emit(p[1],EV_KEY,BTN_DPAD_RIGHT,2); /* Linux autorepeat ignored */
    assert(f4_evdev_poll(&d,on_event,&s)==0);
    assert(s.calls==1 && s.c.focus.col==1 && s.last==F4_REDRAW);
    const size_t widths[]={10,10,6};
    assert(f4_control_tick(&s.c,449,widths,3)==F4_NONE);
    assert(f4_control_tick(&s.c,450,widths,3)==F4_REDRAW && s.c.focus.col==2);
    emit(p[1],EV_SYN,SYN_DROPPED,0);
    emit(p[1],EV_KEY,BTN_SOUTH,1); /* dropped before SYN_REPORT */
    emit(p[1],EV_SYN,SYN_REPORT,0);
    assert(f4_evdev_poll(&d,on_event,&s)==0 && s.c.held==0);
    emit(p[1],EV_KEY,BTN_SOUTH,1);
    assert(f4_evdev_poll(&d,on_event,&s)==0 && s.last==F4_ACTIVATE);
    close(p[1]);
    assert(f4_evdev_poll(&d,on_event,&s)==-1 && d.fd==-1 && s.c.held==0);
    puts("PASS address capacity/UTF-8/device and evdev repeat/drop/disconnect");
    return 0;
}
