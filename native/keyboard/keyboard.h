#ifndef F4_KEYBOARD_H
#define F4_KEYBOARD_H
#include "controller.h"
#include "text_input.h"
#include "render.h"
typedef struct { F4Controller control; F4TextSink sink; void *context; int visible; int dirty; } F4Keyboard;
static const char *const f4_lower[][10]={{"1","2","3","4","5","6","7","8","9","0"},{"q","w","e","r","t","y","u","i","o","p"},{"a","s","d","f","g","h","j","k","l","ç"},{"z","x","c","v","b","n","m",",",".","-"}};
static const char *const f4_upper[][10]={{"!","@","#","$","%","¨","&","*","(",")"},{"Q","W","E","R","T","Y","U","I","O","P"},{"A","S","D","F","G","H","J","K","L","Ç"},{"Z","X","C","V","B","N","M",";",":","_"}};
static const char *const f4_accent[][10]={{"á","à","â","ã","é","ê","í","ó","ô","õ"},{"ú","ü","Á","À","Â","Ã","É","Ê","Í","Ó"},{"Ô","Õ","Ú","Ü","ç","Ç","?","/","'","\""}};
static const char *const f4_actions[]={"Maiúsculas","Acentos","Espaço","Apagar","Confirmar","Fechar"};
static inline size_t f4_keyboard_rows(F4Keyboard *k,F4KeyRow *rows,size_t *widths){
    size_t n=k->control.layer==2?3:4;
    const char *const (*labels)[10]=k->control.layer==2?f4_accent:k->control.layer==1?f4_upper:f4_lower;
    for(size_t i=0;i<n;i++){rows[i]=(F4KeyRow){labels[i],10};widths[i]=10;}
    rows[n]=(F4KeyRow){f4_actions,6};widths[n]=6;return n+1;
}
static inline void f4_keyboard_show(F4Keyboard *k){k->control=(F4Controller){0};k->visible=1;k->dirty=1;}
static inline void f4_keyboard_hide(F4Keyboard *k){k->visible=0;k->dirty=1;f4_control_release_all(&k->control);}
static inline void f4_keyboard_result(F4Keyboard *k,F4Result result,F4KeyRow *rows,size_t n){
    if(result==F4_NONE)return;
    k->dirty=1;
    if(result==F4_CLOSE){f4_keyboard_hide(k);return;}
    if(result!=F4_ACTIVATE)return;
    size_t r=k->control.focus.row,c=k->control.focus.col;
    if(r>=n||c>=rows[r].count)return;
    if(r!=n-1){f4_text_dispatch(k->sink,k->context,F4_TEXT_INSERT,rows[r].labels[c]);return;}
    switch(c){
    case 0:case 1:{unsigned layer=(unsigned)c+1;k->control.layer=k->control.layer==layer?0:layer;k->control.focus=(F4KeyFocus){0,0};break;}
    case 2:f4_text_dispatch(k->sink,k->context,F4_TEXT_INSERT," ");break;
    case 3:f4_text_dispatch(k->sink,k->context,F4_TEXT_BACKSPACE,NULL);break;
    case 4:if(f4_text_dispatch(k->sink,k->context,F4_TEXT_ENTER,NULL))f4_keyboard_hide(k);break;
    case 5:f4_keyboard_hide(k);break;
    }
}
static inline void f4_keyboard_event(F4Keyboard *k,F4Control key,int pressed,uint64_t now){
    if(!k||!k->visible)return;
    F4KeyRow rows[5];size_t widths[5];size_t n=f4_keyboard_rows(k,rows,widths);
    F4Result result=f4_control_event(&k->control,key,pressed,now,widths,n);
    f4_keyboard_result(k,result,rows,n);
}
static inline void f4_keyboard_tick(F4Keyboard *k,uint64_t now){
    if(!k||!k->visible)return;
    F4KeyRow rows[5];size_t widths[5];size_t n=f4_keyboard_rows(k,rows,widths);
    f4_keyboard_result(k,f4_control_tick(&k->control,now,widths,n),rows,n);
}
static inline void f4_keyboard_render(F4Keyboard *k,cairo_t *cr,double w,double h){
    if(!k||!k->visible||!cr)return;
    F4KeyRow rows[5];size_t widths[5];size_t n=f4_keyboard_rows(k,rows,widths);
    f4_keyboard_draw(cr,w,h,rows,n,k->control.focus);k->dirty=0;
}
#endif
