#pragma once
#include <string.h>
typedef enum { HIDDEN, YES, NO, TIE, WAIT, PICK_Y, PICK_N } View;
typedef struct { int total, balance; } Count;
static void countVote(Count *c,const char *turn,const char *data){
    if(!data || !*turn || strncmp(data,turn,strlen(turn))) return;
    const char *v=data+strlen(turn);
    if(!strcmp(v,"Y")) { c->total++; c->balance++; }
    if(!strcmp(v,"N")) { c->total++; c->balance--; }
}
static View result(Count c){
    return !c.total ? HIDDEN : c.balance>0 ? YES : c.balance<0 ? NO : TIE;
}
static View selection(char choice){
    return choice=='Y'?PICK_Y:choice=='N'?PICK_N:WAIT;
}
