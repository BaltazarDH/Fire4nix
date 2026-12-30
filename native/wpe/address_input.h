#ifndef F4_WPE_ADDRESS_INPUT_H
#define F4_WPE_ADDRESS_INPUT_H
#include <wpe/webkit.h>
#include "../keyboard/text_input.h"
typedef struct {
    WebKitWebView *view;
    char text[2048];
} F4AddressInput;
/* Address bar only. Never inject JavaScript into arbitrary page fields. */
static inline int f4_address_sink(void *context,F4TextAction action,const char *utf8) {
    F4AddressInput *a=context;
    if(!a || !a->view) return 0;
    if(action==F4_TEXT_BACKSPACE) return f4_text_backspace(a->text,sizeof a->text);
    if(action==F4_TEXT_INSERT) {
        if(!f4_utf8_valid(utf8)) return 0;
        size_t n=strlen(a->text), m=strlen(utf8);
        if(m>=sizeof a->text-n) return 0;
        memcpy(a->text+n,utf8,m+1);
        return 1;
    }
    if(action!=F4_TEXT_ENTER || !a->text[0]) return 0;
    gchar *uri=NULL;
    if(g_str_has_prefix(a->text,"https://") || g_str_has_prefix(a->text,"http://"))
        uri=g_strdup(a->text);
    else {
        gchar *query=g_uri_escape_string(a->text,NULL,FALSE);
        uri=g_strconcat("https://duckduckgo.com/?q=",query,NULL);
        g_free(query);
    }
    webkit_web_view_load_uri(a->view,uri);
    g_free(uri);
    return 1;
}
#endif
