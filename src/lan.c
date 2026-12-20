#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include "ballot.h"
static View view;
static HMODULE instance;
static char pending;
static int active(void){
    HWND w=GetForegroundWindow();
    DWORD pid=0;
    if(!w || IsIconic(w))return 0;
    GetWindowThreadProcessId(w,&pid);
    return pid==GetCurrentProcessId();
}
#include <stdint.h>
typedef struct { DWORD magic,key,epoch,seq,seat,value; } Packet;
typedef struct { DWORD seen,seq,value; struct sockaddr_in addr; } Peer;
typedef struct {
    SOCKET fd; struct sockaddr_in server;
    DWORD key,seat,epoch,seq,seen,acked,choice;
    int automatic;
    DWORD probeTime,probeSeq;
    int hosting; Peer peers[64];
} Room;
#define MAGIC 0x32564d53
#define TTL 2400
static int same(struct sockaddr_in a,struct sockaddr_in b){
    return a.sin_addr.s_addr==b.sin_addr.s_addr && a.sin_port==b.sin_port;
}
static int localIP(DWORD net){
    DWORD ip=ntohl(net);
    return (ip>>24)==10 || (ip>>24)==127 || (ip>>20)==0xac1 || (ip>>16)==0xc0a8
        || (ip>>22)==0x191 || (ip>>24)==25 || (ip>>16)==0xa9fe;
}
static int openRoom(Room *r,int hosting,const wchar_t *ip,int port){
    struct sockaddr_in a={0};a.sin_family=AF_INET;a.sin_port=htons(port);
    if(*ip && (InetPtonW(AF_INET,ip,&a.sin_addr)!=1 || !localIP(a.sin_addr.s_addr)))return 0;
    int automatic=!hosting && !*ip;
    SOCKET fd=socket(AF_INET,SOCK_DGRAM,IPPROTO_UDP);
    if(fd==INVALID_SOCKET)return 0;
    u_long yes=1;
    if(ioctlsocket(fd,FIONBIO,&yes) ||
       (automatic && setsockopt(fd,SOL_SOCKET,SO_BROADCAST,(const char*)&yes,sizeof yes)) ||
       (hosting && bind(fd,(SOCKADDR*)&a,sizeof a))){
        closesocket(fd);return 0;
    }
    r->fd=fd;r->hosting=hosting;r->server=a;
    r->automatic=automatic;
    return 1;
}
static void reset(Room *r,DWORD key,DWORD seatIndex,DWORD epoch){
    memset(r->peers,0,sizeof r->peers);
    r->key=key;r->seat=seatIndex;r->epoch=r->hosting?(epoch?epoch:1):0;
    r->seq=r->acked=r->seen=r->choice=r->probeTime=r->probeSeq=0;
    if(r->automatic)r->server.sin_addr.s_addr=0;
}
// Only ask about the active turn. A discovery datagram never carries a ballot.
static void discover(Room *r,DWORD now){
    if(r->probeSeq && now-r->probeTime<900)return;
    r->probeTime=now;r->probeSeq=++r->seq;
    Packet hello={MAGIC,r->key,0,r->probeSeq,r->seat,0};
    struct sockaddr_in to=r->server;
#ifdef SOMVOTE_LOCAL_TEST
    to.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
    sendto(r->fd,(char*)&hello,sizeof hello,0,(SOCKADDR*)&to,sizeof to);
#else
    INTERFACE_INFO interfaces[64];DWORD used=0;
    if(WSAIoctl(r->fd,SIO_GET_INTERFACE_LIST,NULL,0,interfaces,sizeof interfaces,&used,NULL,NULL))return;
    for(unsigned i=0;i<used/sizeof(INTERFACE_INFO);i++){
        INTERFACE_INFO *iface=&interfaces[i];
        if(!(iface->iiFlags&IFF_UP) || !(iface->iiFlags&IFF_BROADCAST) || (iface->iiFlags&IFF_LOOPBACK))continue;
        DWORD addr=iface->iiAddress.AddressIn.sin_addr.s_addr;
        DWORD mask=iface->iiNetmask.AddressIn.sin_addr.s_addr;
        if(!localIP(addr) || !mask || ntohl(mask)>=0xfffffffeu)continue;
        to.sin_addr.s_addr=addr | ~mask;
        if(localIP(to.sin_addr.s_addr))
            sendto(r->fd,(char*)&hello,sizeof hello,0,(SOCKADDR*)&to,sizeof to);
    }
#endif
}
static View tally(Room *r,DWORD now){
    Count c={0};
    for(int i=0;i<64;i++){
        Peer *p=&r->peers[i];
        if(i==(r->key&63) || now-p->seen>TTL || !p->value)continue;
        c.total++; c.balance+=p->value==YES?1:-1;
    }
    return result(c);
}
static View step(Room *r,DWORD now,char input){
    DWORD asker=r->key&63;
    if(r->seat!=asker && input)r->choice=input=='Y'?YES:NO;
    if(r->hosting){
        Peer *mine=r->peers+r->seat;
        mine->seen=now;mine->value=r->choice;
    }else{
        if(r->seen && now-r->seen>TTL){
            r->epoch=r->seen=r->choice=r->acked=r->probeSeq=0;
            if(r->automatic)r->server.sin_addr.s_addr=0;
        }
        if(r->automatic && !r->server.sin_addr.s_addr)discover(r,now);
        else{
            Packet q={MAGIC,r->key,r->epoch,++r->seq,r->seat,r->choice};
            sendto(r->fd,(char*)&q,sizeof q,0,(SOCKADDR*)&r->server,sizeof r->server);
        }
    }
    for(int i=0;i<96;i++){
        Packet q;struct sockaddr_in src={0};int len=sizeof src;
        int n=recvfrom(r->fd,(char*)&q,sizeof q,0,(SOCKADDR*)&src,&len);
        if(n<0)break;
        if(n!=sizeof q || !localIP(src.sin_addr.s_addr) || q.magic!=MAGIC || q.key!=r->key || q.seat>=64)continue;
        if(r->hosting){
            if(q.seat==r->seat || q.value>NO || !q.seq)continue;
            Peer *p=&r->peers[q.seat];
            if(p->seen && now-p->seen<=TTL && (!same(src,p->addr) || q.seq<=p->seq))continue;
            if(q.epoch==r->epoch){
                p->seen=now;p->addr=src;p->seq=q.seq;p->value=q.seat==asker?0:q.value;
            }
            q.epoch=r->epoch;q.value=q.seat==asker?tally(r,now):HIDDEN;
            sendto(r->fd,(char*)&q,sizeof q,0,(SOCKADDR*)&src,sizeof src);
        }else if(q.seat==r->seat && q.seq>r->acked && q.seq<=r->seq && q.epoch && q.value<=TIE){
            if(r->automatic && !r->server.sin_addr.s_addr && src.sin_port==r->server.sin_port &&
               r->probeSeq && q.seq==r->probeSeq)r->server=src;
            if(!same(src,r->server))continue;
            if(r->epoch!=q.epoch)r->choice=0;
            r->epoch=q.epoch;r->seen=now;r->acked=q.seq;
            r->peers[asker].value=q.value;
        }
    }
    if(!r->hosting && !r->seen)return HIDDEN;
    if(r->seat!=asker)return selection(r->choice==YES?'Y':r->choice==NO?'N':0);
    return r->hosting?tally(r,now):(View)r->peers[asker].value;
}
#define EXPORT __declspec(dllexport) int
static Room room;
static DWORD building,indexSelf;
static int owner,playing,started;
static wchar_t ini[MAX_PATH];
EXPORT beginKey(void *L){building=indexSelf=owner=0;return 0;}
EXPORT zero(void *L){building<<=1;return 0;}
EXPORT one(void *L){building=(building<<1)|1;return 0;}
EXPORT seat(void *L){indexSelf++;return 0;}
EXPORT host(void *L){owner=1;return 0;}
EXPORT idle(void *L){
    if(playing)closesocket(room.fd);
    playing=0;view=HIDDEN;pending=0;
    return 0;
}
static int start(int asking){
    idle(NULL);
    if(!started || indexSelf>=64 || ((building&63)==indexSelf)!=asking)return 0;
    wchar_t address[64];
    GetPrivateProfileStringW(L"LAN",owner?L"BindIP":L"HostIP",L"",address,64,ini);
    int port=GetPrivateProfileIntW(L"LAN",L"Port",39471,ini);
    if(port<1024 || port>65535 || !openRoom(&room,owner,address,port))return 0;
    reset(&room,building,indexSelf,GetTickCount());
    playing=1;return 0;
}
EXPORT ask(void *L){return start(1);}
EXPORT vote(void *L){return start(0);}
EXPORT tick(void *L){
    if(!started){
        WSADATA wsa;
        if(WSAStartup(MAKEWORD(2,2),&wsa))return 0;
        GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS|GET_MODULE_HANDLE_EX_FLAG_PIN,(LPCWSTR)&tick,&instance);
        DWORD len=GetModuleFileNameW(instance,ini,MAX_PATH);
        if(!len || len>=MAX_PATH-16 || !wcsrchr(ini,L'\\'))return 0;
        wcscpy(wcsrchr(ini,L'\\')+1,L"SOMVote.ini");
        started=1;
    }
    if(playing){
        view=step(&room,GetTickCount(),active()?pending:0);
        pending=0;
    }
    return 0;
}
// Lua supplies six arguments. Returning the top N lets Lua read the
// number of results without depending on a particular Lua runtime DLL.
EXPORT readView(void *L){return (int)view;}
EXPORT chooseY(void *L){if(playing && view>=WAIT && active()) pending='Y';return 0;}
EXPORT chooseN(void *L){if(playing && view>=WAIT && active()) pending='N';return 0;}
EXPORT sampleKeys(void *L){
    static int down=1;
    if(!playing || view<WAIT || !active()){down=1;return 0;}
    int keys=(GetAsyncKeyState('Y')&0x8001?1:0)|(GetAsyncKeyState('N')&0x8001?2:0);
    if(!down && (keys==1 || keys==2) && !(GetAsyncKeyState(VK_CONTROL)&0x8000)
       && !(GetAsyncKeyState(VK_MENU)&0x8000))pending=keys==1?'Y':'N';
    down=keys;
    return 0;
}
