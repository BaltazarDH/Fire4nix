#include <assert.h>
#include "../native/keyboard/navigation.h"
int main(void) {
    const size_t widths[] = {10,10,6};
    F4KeyFocus f = {0,0};
    assert(f4_key_move(&f,widths,3,-1,0) && f.col==9);
    assert(f4_key_move(&f,widths,3,1,0) && f.col==0);
    assert(!f4_key_move(&f,widths,3,0,-1));
    f.col=9;
    assert(f4_key_move(&f,widths,3,0,1) && f.row==1);
    assert(f4_key_move(&f,widths,3,0,1) && f.row==2 && f.col==5);
    assert(!f4_key_move(&f,widths,3,0,1));
    assert(!f4_key_move(&f,widths,3,1,1));
    assert(!f4_key_move(&f,widths,3,2,0));
    f.col=99;
    assert(!f4_key_move(&f,widths,3,1,0));
    return 0;
}
