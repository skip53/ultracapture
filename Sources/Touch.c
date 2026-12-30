#include "Touch.h"
#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdatomic.h>
#include <math.h>
typedef const void *Device;
typedef struct {
    int frame; double time; int id,state,finger,hand;
    float x,y,vx,vy,quality; int unused; float angle,major,minor;
    float absolute[4]; int misc[2]; float density;
} Contact;
_Static_assert(sizeof(Contact)==96,"Unexpected ABI");
typedef void (*Callback)(Device,Contact*,int,double,int);
static CFArrayRef (*list)(void);
static int (*start)(Device,int),(*stop)(Device),(*family)(Device,int*),(*sizeOfSurface)(Device,int*,int*);
static bool (*builtin)(Device);
static void (*attach)(Device,Callback),(*detach)(Device,Callback);
static _Atomic(Device) devices[2];
static _Atomic(Receiver) sink;
static void frame(Device d,Contact *p,int count,double t,int index) {
    Receiver receive=sink;
#ifdef PROBE
    static atomic_int frames; if(count>0 && p && atomic_fetch_add(&frames,1)<4)fprintf(stderr,"raw contacts=%d state=%d\n",count,p->state);
#endif
    int k=d==devices[0]?0:d==devices[1]?1:-1;
    if (!receive || k<0 || count<0 || count>32 || (count&&!p)) return;
    PointSample points[32]; int n=0;
    for(int i=0;i<count;i++){
        Contact c=p[i];
        if(c.state!=4 && c.state!=3) continue;
        if(!isfinite(c.x)||!isfinite(c.y)||c.x<-.05||c.x>1.05||c.y<-.05||c.y>1.05)return;
        points[n++]=(PointSample){c.id,c.x,c.y};
    }
    receive(k,points,n,t);
}
void touchStop(void){
    sink=NULL;
    for(int i=0;i<2;i++){
        Device d=atomic_exchange(&devices[i],NULL);
        if(d){detach(d,frame);stop(d);CFRelease(d);}
    }
}
int touchStart(Receiver receiver){
    touchStop();
    static void *lib;
    if(!lib)lib=dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",RTLD_NOW);
    if(!lib)return -1;
#define LOAD(f,name) if(!(f=dlsym(lib,"MT" #name))){fprintf(stderr,"missing %s\n",#name);return -1;}
    LOAD(list,DeviceCreateList)
    LOAD(start,DeviceStart)
    LOAD(stop,DeviceStop)
    LOAD(family,DeviceGetFamilyID)
    LOAD(builtin,DeviceIsBuiltIn)
    LOAD(attach,RegisterContactFrameCallback)
    LOAD(detach,UnregisterContactFrameCallback)
    sizeOfSurface=dlsym(lib,"MTDeviceGetSensorSurfaceDimensions");
    CFArrayRef all=list(); if(!all)return 0;
    sink=receiver;
    int mask=0;
    for(int i=0;i<CFArrayGetCount(all);i++){
        Device d=CFArrayGetValueAtIndex(all,i);
        int f=-1,w=0,h=0; family(d,&f);
        if(sizeOfSurface)sizeOfSurface(d,&w,&h);
        fprintf(stderr,"built-in=%d family=%d surface=%dx%d\n",builtin(d),f,w,h);
        int k=builtin(d)?0:(f==112 || f==113 || (f==114 && h>w))?1:-1;
        if(k<0||devices[k])continue;
        devices[k]=CFRetain(d);attach(d,frame);
        int result=start(d,0);
        fprintf(stderr,"device=%d start=%d\n",k,result);
        if(!result)mask|=1<<k;
        else{devices[k]=NULL;detach(d,frame);CFRelease(d);}
    }
    CFRelease(all);return mask;
}

#include <IOKit/IOKitLib.h>
static IONotificationPortRef port;
static io_iterator_t added,removed;
static void (*notifyChange)(void);
static void drained(void *ctx,io_iterator_t iterator) {
    io_object_t item; bool changed=false;
    while((item=IOIteratorNext(iterator))){IOObjectRelease(item);changed=true;}
    if(changed && notifyChange)notifyChange();
}
void watchDevices(void (*changed)(void)){
    port=IONotificationPortCreate(kIOMainPortDefault);
    if(!port)return;
    IONotificationPortSetDispatchQueue(port,dispatch_get_main_queue());
    IOServiceAddMatchingNotification(port,kIOFirstMatchNotification,IOServiceMatching("AppleMultitouchDevice"),drained,NULL,&added);
    IOServiceAddMatchingNotification(port,kIOTerminatedNotification,IOServiceMatching("AppleMultitouchDevice"),drained,NULL,&removed);
    if(added)drained(NULL,added);
    if(removed)drained(NULL,removed);
    notifyChange=changed;
}
