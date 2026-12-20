#define SOMVOTE_LOCAL_TEST
#include "../src/lan.c"
#include <assert.h>
#include <stdio.h>
int main(void){
    WSADATA w;assert(!WSAStartup(MAKEWORD(2,2),&w));
    Room h={0},a={0},b={0};
    assert(!openRoom(&a,0,L"invalid",0));
    assert(openRoom(&h,1,L"127.0.0.1",0));
    int len=sizeof h.server;
    assert(!getsockname(h.fd,(SOCKADDR*)&h.server,&len));
    assert(openRoom(&a,0,L"",ntohs(h.server.sin_port)));
    assert(openRoom(&b,0,L"127.0.0.1",ntohs(h.server.sin_port)));
    DWORD t=100;
    reset(&h,65,0,123);reset(&a,65,1,0);reset(&b,65,2,0);
    View x,y,z;
#define RUN(v,w) for(int j=0;j<8;j++){t+=20;x=step(&h,t,v);y=step(&a,t,'Y');z=step(&b,t,w);Sleep(3);}
    RUN(0,0);assert(x==WAIT && y==HIDDEN && z==WAIT && a.seen && a.automatic);
    RUN('Y',0);assert(x==PICK_Y && y==YES && z==WAIT);
    RUN(0,'N');assert(y==TIE && z==PICK_N);
    RUN('N',0);assert(y==NO && x==PICK_N);
    RUN(0,'Y');assert(y==TIE);
    Sleep(20);step(&h,++t,0);
    t+=2300;step(&h,t,0);assert(tally(&h,t)==TIE);
    t+=200;step(&h,t,0);assert(tally(&h,t)==NO);
    reset(&h,128,0,456);reset(&a,128,1,0);reset(&b,128,2,0);
    assert(step(&h,++t,0)==HIDDEN);
    for(int j=0;j<10;j++){step(&a,++t,'N');step(&b,t,0);x=step(&h,t,'Y');Sleep(4);}
    assert(x==NO);
    assert(step(&a,t+3000,0)==HIDDEN && !a.server.sin_addr.s_addr);
    t+=3000;RUN(0,0);assert(a.seen && a.server.sin_addr.s_addr);
    reset(&a,193,1,0);RUN(0,0);assert(!a.seen && !a.server.sin_addr.s_addr);
    closesocket(h.fd);closesocket(a.fd);closesocket(b.fd);
    puts("PASS UDP loopback: host + 2 clients, blank, tie, change, disconnect, rotate, host asks");
}
