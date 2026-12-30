#ifndef F4_ADDRESS_BUFFER_H
#define F4_ADDRESS_BUFFER_H
#include "text_input.h"
/* Explicit local device selection. No /dev/input enumeration or grab. */
static inline int f4_event_device_path(const char *path) {
    const char prefix[] = "/dev/input/event";
    if (!path || strncmp(path,prefix,sizeof prefix-1)) return 0;
    path += sizeof prefix-1;
    if (!*path) return 0;
    for (;*path;path++) if (*path<'0' || *path>'9') return 0;
    return 1;
}
/* Validate destination termination before calculating free space. */
static inline int f4_address_insert(char *dst,size_t cap,const char *utf8) {
    if (!dst || !cap || !f4_utf8_valid(utf8)) return 0;
    size_t n=0;
    while(n<cap && dst[n]) ++n;
    if(n==cap || (n && !f4_utf8_valid(dst))) return 0;
    size_t m=strlen(utf8);
    if(m>=cap-n) return 0;
    memcpy(dst+n,utf8,m+1);
    return 1;
}
#endif
