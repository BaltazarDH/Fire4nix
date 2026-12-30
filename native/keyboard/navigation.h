#ifndef FIRE4NIX_KEYBOARD_NAVIGATION_H
#define FIRE4NIX_KEYBOARD_NAVIGATION_H
#include <stddef.h>
typedef struct { size_t row, col; } F4KeyFocus;
/* Rows must be nonempty; invalid input leaves focus unchanged. */
static inline int f4_key_move(F4KeyFocus *f, const size_t *widths,
                              size_t rows, int dx, int dy)
{
    if (!f || !widths || !rows || f->row >= rows ||
        (dx && dy) || dx < -1 || dx > 1 || dy < -1 || dy > 1)
        return 0;
    size_t n = widths[f->row];
    if (!n || f->col >= n) return 0;
    if (dx < 0) f->col = f->col ? f->col - 1 : n - 1;
    if (dx > 0) f->col = f->col == n - 1 ? 0 : f->col + 1;
    if (dy) {
        if ((dy < 0 && !f->row) || (dy > 0 && f->row == rows - 1))
            return 0;
        size_t next = dy < 0 ? f->row - 1 : f->row + 1;
        if (!widths[next]) return 0;
        f->row = next;
        if (f->col >= widths[next]) f->col = widths[next] - 1;
    }
    return dx || dy;
}
#endif
