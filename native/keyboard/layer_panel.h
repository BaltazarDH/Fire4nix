#ifndef F4_LAYER_PANEL_H
#define F4_LAYER_PANEL_H
#include <stdint.h>
#include <wayland-client.h>
#include "wlr-layer-shell-unstable-v1-client-protocol.h"

typedef struct {
    struct wl_surface *surface;
    struct zwlr_layer_surface_v1 *layer;
    uint32_t width, height;
    int configured, closed, redraw;
} F4LayerPanel;

static inline void f4_panel_configure(void *data,
    struct zwlr_layer_surface_v1 *layer, uint32_t serial,
    uint32_t width, uint32_t height)
{
    F4LayerPanel *p=data;
    zwlr_layer_surface_v1_ack_configure(layer,serial);
    p->width=width?width:640;
    p->height=height?height:224;
    p->configured=1;
    p->redraw=1;
}
static inline void f4_panel_closed(void *data,
    struct zwlr_layer_surface_v1 *layer)
{
    (void)layer;
    ((F4LayerPanel *)data)->closed=1;
}
static const struct zwlr_layer_surface_v1_listener f4_panel_listener={
    f4_panel_configure,f4_panel_closed
};
static inline int f4_panel_init(F4LayerPanel *p,
    struct wl_compositor *compositor, struct zwlr_layer_shell_v1 *shell)
{
    if (!p || !compositor || !shell) return 0;
    *p=(F4LayerPanel){0};
    p->surface=wl_compositor_create_surface(compositor);
    if (!p->surface) return 0;
    p->layer=zwlr_layer_shell_v1_get_layer_surface(shell,p->surface,NULL,
        ZWLR_LAYER_SHELL_V1_LAYER_OVERLAY,"fire4nix-keyboard");
    if (!p->layer) { wl_surface_destroy(p->surface); p->surface=NULL; return 0; }
    zwlr_layer_surface_v1_add_listener(p->layer,&f4_panel_listener,p);
    zwlr_layer_surface_v1_set_anchor(p->layer,
        ZWLR_LAYER_SURFACE_V1_ANCHOR_BOTTOM |
        ZWLR_LAYER_SURFACE_V1_ANCHOR_LEFT |
        ZWLR_LAYER_SURFACE_V1_ANCHOR_RIGHT);
    zwlr_layer_surface_v1_set_size(p->layer,0,224);
    zwlr_layer_surface_v1_set_exclusive_zone(p->layer,0);
    /* Preserve browser keyboard focus; controller routing is separate. */
    zwlr_layer_surface_v1_set_keyboard_interactivity(p->layer,
        ZWLR_LAYER_SURFACE_V1_KEYBOARD_INTERACTIVITY_NONE);
    wl_surface_commit(p->surface);
    return 1;
}
static inline void f4_panel_destroy(F4LayerPanel *p)
{
    if (!p) return;
    if (p->layer) zwlr_layer_surface_v1_destroy(p->layer);
    if (p->surface) wl_surface_destroy(p->surface);
    *p=(F4LayerPanel){0};
}
#endif
