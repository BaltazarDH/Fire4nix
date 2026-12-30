#ifndef F4_KEYBOARD_SHM_BUFFER_H
#define F4_KEYBOARD_SHM_BUFFER_H
#include <wayland-client.h>
#include <cairo.h>
#include <sys/mman.h>
#include <unistd.h>
#include <stdlib.h>
#include <stdint.h>

typedef struct {
    struct wl_buffer *buffer;
    cairo_surface_t *surface;
    void *pixels;
    size_t size;
    int busy;
} F4ShmBuffer;

static inline void f4_shm_release(void *data, struct wl_buffer *buffer) {
    (void)buffer;
    ((F4ShmBuffer *)data)->busy = 0;
}
static const struct wl_buffer_listener f4_shm_listener = {f4_shm_release};

/* Caller supplies an anonymous writable fd and keeps b at a stable address. */
static inline int f4_shm_init(F4ShmBuffer *b, struct wl_shm *shm,
                              int fd, int width, int height) {
    if (!b || !shm || fd < 0 || width < 1 || height < 1 ||
        width > 4096 || height > 4096) return 0;
    *b = (F4ShmBuffer){0};
    int stride = cairo_format_stride_for_width(CAIRO_FORMAT_ARGB32,width);
    if (stride < 0) return 0;
    size_t size = (size_t)stride * height;
    if (ftruncate(fd,(off_t)size)) return 0;
    void *pixels = mmap(NULL,size,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0);
    if (pixels == MAP_FAILED) return 0;
    struct wl_shm_pool *pool = wl_shm_create_pool(shm,fd,(int)size);
    if (!pool) { munmap(pixels,size); return 0; }
    b->buffer = wl_shm_pool_create_buffer(pool,0,width,height,stride,WL_SHM_FORMAT_ARGB8888);
    wl_shm_pool_destroy(pool);
    b->surface = cairo_image_surface_create_for_data(pixels,CAIRO_FORMAT_ARGB32,width,height,stride);
    if (!b->buffer || cairo_surface_status(b->surface)!=CAIRO_STATUS_SUCCESS) {
        if (b->buffer) wl_buffer_destroy(b->buffer);
        cairo_surface_destroy(b->surface);
        munmap(pixels,size);
        *b=(F4ShmBuffer){0};
        return 0;
    }
    b->pixels=pixels; b->size=size;
    wl_buffer_add_listener(b->buffer,&f4_shm_listener,b);
    return 1;
}
static inline int f4_shm_present(F4ShmBuffer *b, struct wl_surface *surface) {
    if (!b || !surface || !b->buffer || b->busy) return 0;
    cairo_surface_flush(b->surface);
    b->busy=1;
    wl_surface_attach(surface,b->buffer,0,0);
    wl_surface_damage(surface,0,0,INT32_MAX,INT32_MAX);
    wl_surface_commit(surface);
    return 1;
}
/* Destroy only after compositor release or display shutdown. */
static inline int f4_shm_destroy(F4ShmBuffer *b) {
    if (!b || b->busy) return 0;
    if (b->buffer) wl_buffer_destroy(b->buffer);
    if (b->surface) cairo_surface_destroy(b->surface);
    if (b->pixels) munmap(b->pixels,b->size);
    *b=(F4ShmBuffer){0};
    return 1;
}
#endif
