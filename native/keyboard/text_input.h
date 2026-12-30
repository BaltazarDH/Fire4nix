#ifndef F4_KEYBOARD_TEXT_INPUT_H
#define F4_KEYBOARD_TEXT_INPUT_H
#include <stddef.h>
#include <string.h>
typedef enum { F4_TEXT_INSERT, F4_TEXT_BACKSPACE, F4_TEXT_ENTER } F4TextAction;
typedef int (*F4TextSink)(void *context,F4TextAction action,const char *utf8);
static inline int f4_utf8_valid(const char *s) {
    if (!s || !*s) return 0;
    const unsigned char *p=(const unsigned char *)s;
    while (*p) {
        unsigned c=*p++, n=0, min=0;
        if (c<0x80) continue;
        if (c>=0xc2 && c<=0xdf) { n=1; c&=31; min=0x80; }
        else if (c>=0xe0 && c<=0xef) { n=2; c&=15; min=0x800; }
        else if (c>=0xf0 && c<=0xf4) { n=3; c&=7; min=0x10000; }
        else return 0;
        while(n--) { if ((*p&0xc0)!=0x80) return 0; c=(c<<6)|(*p++&63); }
        if(c<min || c>0x10ffff || (c>=0xd800 && c<=0xdfff)) return 0;
    }
    return 1;
}
static inline int f4_text_dispatch(F4TextSink sink,void *context,F4TextAction action,const char *utf8) {
    if (!sink) return 0;
    if (action==F4_TEXT_INSERT) return f4_utf8_valid(utf8)?sink(context,action,utf8):0;
    if (action==F4_TEXT_BACKSPACE || action==F4_TEXT_ENTER) return sink(context,action,NULL);
    return 0;
}
/* Local address editor only: remove one Unicode code point, not a grapheme. */
static inline int f4_text_backspace(char *s,size_t capacity) {
    if (!s || !capacity) return 0;
    size_t n=0;
    while(n<capacity && s[n]) ++n;
    if (!n || n==capacity || !f4_utf8_valid(s)) return 0;
    do { --n; } while(n && (((unsigned char)s[n]&0xc0)==0x80));
    s[n]=0;
    return 1;
}
#endif
