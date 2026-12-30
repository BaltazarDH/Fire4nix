#ifndef FIRE4NIX_KEYBOARD_RENDER_H
#define FIRE4NIX_KEYBOARD_RENDER_H
#include <cairo.h>
#include "navigation.h"

typedef struct {
    const char *const *labels;
    size_t count;
} F4KeyRow;

static inline void f4_keyboard_draw(cairo_t *cr, double width, double height,
                                    const F4KeyRow *rows, size_t count,
                                    F4KeyFocus focus)
{
    if (!cr || !rows || !count || width < 32 || height < 32) return;
    cairo_save(cr);
    cairo_rectangle(cr, 0, 0, width, height);
    cairo_clip(cr);
    cairo_set_source_rgb(cr, .07, .09, .12);
    cairo_paint(cr);
    const double gap = 4;
    double rh = (height - 2*gap) / count;
    cairo_select_font_face(cr, "sans", CAIRO_FONT_SLANT_NORMAL,
                           CAIRO_FONT_WEIGHT_NORMAL);
    for (size_t r=0; r<count; ++r) {
        if (!rows[r].count || !rows[r].labels) continue;
        double cw = (width - 2*gap) / rows[r].count;
        if (cw <= gap || rh <= gap) continue;
        for (size_t c=0; c<rows[r].count; ++c) {
            double x=gap+c*cw, y=gap+r*rh;
            int selected = r==focus.row && c==focus.col;
            cairo_save(cr);
            cairo_rectangle(cr,x,y,cw-gap,rh-gap);
            cairo_clip(cr);
            if (selected) cairo_set_source_rgb(cr,.18,.42,.58);
            else cairo_set_source_rgb(cr,.14,.17,.21);
            cairo_paint(cr);
            const char *label=rows[r].labels[c];
            if (label) {
                cairo_text_extents_t e;
                double font = rh*.40;
                if (font>18) font=18;
                cairo_set_font_size(cr,font);
                cairo_text_extents(cr,label,&e);
                if (e.width>cw-2*gap && e.width>0) {
                    cairo_set_font_size(cr,font*(cw-2*gap)/e.width);
                    cairo_text_extents(cr,label,&e);
                }
                cairo_set_source_rgb(cr,.94,.96,.98);
                cairo_move_to(cr,x+(cw-gap-e.width)/2-e.x_bearing,
                                y+(rh-gap-e.height)/2-e.y_bearing);
                cairo_show_text(cr,label);
            }
            cairo_restore(cr);
        }
    }
    cairo_restore(cr);
}
#endif
