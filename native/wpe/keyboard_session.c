#define _GNU_SOURCE
#include "keyboard_session.h"
#include "address_input.h"
#include "../keyboard/runtime.h"
#include <glib-unix.h>
#include <poll.h>
#include <signal.h>
#include <sys/mman.h>
#include <string.h>

/* Separate Wayland connection: the WPE backend keeps its own event queue.
 * Only an expressly selected event node is opened, never grabbed.
 * All objects are owned by the GLib main thread. */
struct F4NativeKeyboardSession {
    F4KeyboardRuntime runtime;
    F4AddressInput address;
    struct wl_display *display;
    struct wl_registry *registry;
    struct wl_callback *registry_sync;
    gint64 registry_deadline;
    int registry_ready;
    struct wl_compositor *compositor;
    struct wl_shm *shm;
    struct zwlr_layer_shell_v1 *shell;
    uint32_t compositor_id, shm_id, shell_id;
    int missing_global, failed, requested;
    gchar *device;
    guint timer, signal;
};
static const char *preview(void *context) {
    return ((F4AddressInput *)context)->text;
}
static void global_add(void *data, struct wl_registry *registry, uint32_t id,
                       const char *interface, uint32_t version) {
    F4NativeKeyboardSession *s=data;
    (void)version;
    if(!strcmp(interface,wl_compositor_interface.name) && !s->compositor) {
        s->compositor=wl_registry_bind(registry,id,&wl_compositor_interface,1);
        s->compositor_id=id;
    } else if(!strcmp(interface,wl_shm_interface.name) && !s->shm) {
        s->shm=wl_registry_bind(registry,id,&wl_shm_interface,1);
        s->shm_id=id;
    } else if(!strcmp(interface,zwlr_layer_shell_v1_interface.name) && !s->shell) {
        s->shell=wl_registry_bind(registry,id,&zwlr_layer_shell_v1_interface,1);
        s->shell_id=id;
    }
}
static void global_remove(void *data, struct wl_registry *registry,uint32_t id) {
    F4NativeKeyboardSession *s=data;
    (void)registry;
    if(id==s->compositor_id || id==s->shm_id || id==s->shell_id)
        s->missing_global=1;
}
static const struct wl_registry_listener registry_listener={global_add,global_remove};
static void registry_done(void *data,struct wl_callback *callback,uint32_t serial) {
    F4NativeKeyboardSession *s=data;
    (void)serial;
    wl_callback_destroy(callback);
    s->registry_sync=NULL;
    s->registry_ready=1;
}
static const struct wl_callback_listener registry_sync_listener={registry_done};

static int pump(F4NativeKeyboardSession *s) {
    struct wl_display *d=s->display;
    while(wl_display_prepare_read(d)!=0)
        if(wl_display_dispatch_pending(d)<0)return 0;
    if(wl_display_flush(d)<0 && errno!=EAGAIN) {
        wl_display_cancel_read(d); return 0;
    }
    struct pollfd fd={wl_display_get_fd(d),POLLIN,0};
    int ready=poll(&fd,1,0);
    if(ready<0 && errno!=EINTR) { wl_display_cancel_read(d);return 0; }
    if(ready>0 && (fd.revents&(POLLERR|POLLHUP|POLLNVAL))) {
        wl_display_cancel_read(d); return 0;
    }
    if(ready>0 && (fd.revents&POLLIN)) {
        if(wl_display_read_events(d)<0)return 0;
    } else wl_display_cancel_read(d);
    return wl_display_dispatch_pending(d)>=0;
}
static void hide(F4NativeKeyboardSession *s) {
    f4_keyboard_hide(&s->runtime.keyboard);
    if(s->runtime.panel.surface)f4_panel_destroy(&s->runtime.panel);
    f4_evdev_close(&s->runtime.input);
    s->requested=0;
}
static void disable(F4NativeKeyboardSession *s,const char *reason) {
    g_printerr("Fire4Nix: native keyboard unavailable (%s); browser remains active.\n",reason);
    hide(s);
    s->failed=1;
}
static int prepare_buffers(F4NativeKeyboardSession *s) {
    F4LayerPanel *panel=&s->runtime.panel;
    if(!panel->configured)return 1;
    /* The handheld panel is small: cap each ARGB buffer at 3.52 MiB. */
    if(panel->width>1920 || panel->height>480 || !panel->width || !panel->height)
        return 0;
    for(unsigned i=0;i<2;i++) {
        F4ShmBuffer *b=&s->runtime.buffers[i];
        if(b->busy)continue;
        if(b->surface && (cairo_image_surface_get_width(b->surface)!=(int)panel->width ||
                          cairo_image_surface_get_height(b->surface)!=(int)panel->height))
            f4_shm_destroy(b);
        if(!b->surface) {
            int fd=memfd_create("fire4nix-keyboard",MFD_CLOEXEC);
            if(fd<0)return 0;
            int ok=f4_shm_init(b,s->shm,fd,(int)panel->width,(int)panel->height);
            close(fd);
            if(!ok)return 0;
        }
    }
    return 1;
}
static gboolean step(gpointer data) {
    F4NativeKeyboardSession *s=data;
    if(!pump(s) || s->missing_global) {
        disable(s,"Wayland disconnect or required global removed");
        s->timer=0; return G_SOURCE_REMOVE;
    }
    if(!s->registry_ready) {
        if(g_get_monotonic_time()>=s->registry_deadline) {
            disable(s,"Wayland registry timeout");
            s->timer=0;return G_SOURCE_REMOVE;
        }
        return G_SOURCE_CONTINUE;
    }
    if(!s->compositor || !s->shm || !s->shell) {
        disable(s,"Wayland layer-shell, compositor or shm missing");
        s->timer=0;return G_SOURCE_REMOVE;
    }
    F4KeyboardRuntime *r=&s->runtime;
    if(!r->keyboard.visible && s->requested && s->compositor && s->shm && s->shell) {
        s->requested=0;
        if(!f4_evdev_open(&r->input,s->device)) {
            disable(s,"cannot open selected input node");
            s->timer=0;return G_SOURCE_REMOVE;
        }
        if(!f4_panel_init(&r->panel,s->compositor,s->shell)) {
            disable(s,"cannot create layer panel");
            s->timer=0;return G_SOURCE_REMOVE;
        }
        s->address.text[0]=0;
        f4_keyboard_show(&r->keyboard);
    }
    if(r->keyboard.visible) {
        if(!prepare_buffers(s)) {
            disable(s,"shared memory buffer creation");
            s->timer=0;return G_SOURCE_REMOVE;
        }
        f4_runtime_step(r,(uint64_t)(g_get_monotonic_time()/1000));
        if(r->keyboard.visible && r->input.fd<0) {
            /* Unplugged: never leave a noninteractive keyboard covering screen. */
            hide(s);
            g_printerr("Fire4Nix: input disconnected; reopen via SIGUSR1.\n");
        }
    }
    return G_SOURCE_CONTINUE;
}
static gboolean toggle(gpointer data) {
    F4NativeKeyboardSession *s=data;
    if(s->failed)return G_SOURCE_CONTINUE;
    if(s->runtime.keyboard.visible || s->requested)hide(s);
    else s->requested=1;
    return G_SOURCE_CONTINUE;
}
F4NativeKeyboardSession *f4_native_keyboard_start(WebKitWebView *view,const char *device) {
    if(!view || !f4_event_device_path(device))return NULL;
    F4NativeKeyboardSession *s=g_new0(F4NativeKeyboardSession,1);
    s->runtime.input.fd=-1;
    s->device=g_strdup(device);
    s->address.view=view;
    s->runtime.keyboard.sink=f4_address_sink;
    s->runtime.keyboard.context=&s->address;
    s->runtime.preview=preview;
    s->display=wl_display_connect(NULL);
    if(!s->display)goto fail;
    s->registry=wl_display_get_registry(s->display);
    if(!s->registry)goto fail;
    if(wl_registry_add_listener(s->registry,&registry_listener,s)<0)goto fail;
    /* Registry discovery is also asynchronous; a broken compositor must
     * not stall WPE. The sync callback marks the initial globals complete. */
    s->registry_sync=wl_display_sync(s->display);
    if(!s->registry_sync ||
       wl_callback_add_listener(s->registry_sync,&registry_sync_listener,s)<0)goto fail;
    s->registry_deadline=g_get_monotonic_time()+3000000;
    s->requested=1;
    s->signal=g_unix_signal_add(SIGUSR1,toggle,s);
    s->timer=g_timeout_add(16,step,s);
    return s;
fail:
    g_printerr("Fire4Nix: native keyboard disabled (Wayland layer-shell unavailable).\n");
    f4_native_keyboard_stop(s);
    return NULL;
}
void f4_native_keyboard_stop(F4NativeKeyboardSession *s) {
    if(!s)return;
    if(s->timer)g_source_remove(s->timer);
    if(s->signal)g_source_remove(s->signal);
    hide(s);
    /* Permanent connection shutdown: destroying a wl_buffer while the
     * compositor owns it is legal; never reuse its backing store afterwards.
     * The compositor has its own fd mapping. */
    for(unsigned i=0;i<2;i++) {
        F4ShmBuffer *b=&s->runtime.buffers[i];
        b->busy=0;
        f4_shm_destroy(b);
    }
    /* Bound at v1; the protocol destroy request was added in v3. */
    if(s->shell)wl_proxy_destroy((struct wl_proxy *)s->shell);
    if(s->shm)wl_shm_destroy(s->shm);
    if(s->compositor)wl_compositor_destroy(s->compositor);
    if(s->registry_sync)wl_callback_destroy(s->registry_sync);
    if(s->registry)wl_registry_destroy(s->registry);
    if(s->display)wl_display_disconnect(s->display);
    g_free(s->device);
    g_free(s);
}
