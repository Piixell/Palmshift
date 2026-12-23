// Palmshift 2.0.0-beta.2. Script record layouts adapted from Leering/PandaMart
// shop.rs 1927c7ea (MIT, Copyright (c) 2026 Leering). See LICENSE-PANDA.txt.
// No process patches. Only VISE script-thread invocations on the matched build.
#define NOMINMAX
#include <windows.h>
#include "vise.h"
#include <array>
#include <algorithm>
#include <charconv>
#include <cstdio>
#include <cstring>
#include <string_view>
#include <cstdint>
#include "InventoryItems.h"

namespace {
using U=uint32_t;
using Q=uint64_t;
using Guid=std::array<U,4>;
using Block=std::array<Q,16>;
#include "GarageSlots.h"
static_assert(std::size(slots)==118);
constexpr U towerId=0x7647a500;
#ifdef PALMSHIFT_TEST
bool towerLoaded=false;
bool viceGarage(){return towerLoaded;}
#else
bool viceGarage(){return GetModuleHandleW(L"ViceGarage.asi")!=nullptr;}
#endif
constexpr U freeCost=0x82f1e033;
constexpr Q add=0xFE42D314AE5BFD32ULL, equip=0x14CF9C31606769B5ULL, moveItem=0x6B17F62D4AAF7658ULL;
const vise_host_api_v1* api=nullptr;
vise_handle_t eventHandle{},tickHandle{};
vise_str_view_t sv(const char* x){return {x,strlen(x)};}
struct Invalid{};
void require(bool ok){if(!ok)throw Invalid{};}
template<class... A> Q invoke(Q hash,A... args){
    vise_native_ctx_v1 c{};
    c.size=sizeof(c);
    ((c.args[c.arg_count++]=Q(args)),...);
    require(api->invoke_native(api->ctx,hash,&c)==VISE_OK);
    return c.returns[0];
}
struct Item{Guid key; U type; Guid parent; U slot;};
static_assert(sizeof(Item)==40);
struct Plan{
    U tag,inv,item;
    Guid storage,garage;
    U slot;
};
static_assert(sizeof(Plan)==48);
struct State {
    Plan p{};
    U savedKey{},property{},temporary{},age{},phase{};
    Guid bought{};
    std::array<Guid,16> previous{};
    size_t count{};
    Block descriptor{},places{},destinations{},request{},dataKind{},data{},equipKind{},park{},moveKind{},transfer{};
};
// Keep payloads alive across asynchronous requests. Never reuse a sent payload.
State pool[256];
size_t used=0;
State* live=nullptr;
State preview{};
bool ready=false,blocked=false;
U ttl=0;
void report(const Plan& p,const char* result,Guid g={}){
    char json[128];
    sprintf_s(json,"\"%08X:%s:%08X%08X%08X%08X\"",p.tag,result,g[0],g[1],g[2],g[3]);
    api->log(api->ctx,VISE_LOG_INFO,sv(json));
    api->emit_event(api->ctx,sv("Palmshift.Inventory9.result"),sv(json),VISE_EVENT_EMIT_DEFERRED);
}
void identity(U inventory){
    vise_native_ctx_v1 ctx{};
    ctx.size=sizeof(ctx);
    require(api->invoke_native(api->ctx,0x6471F11FF69D8A77ULL,&ctx)==VISE_OK);
    require((ctx.returns[0]||ctx.returns[1]) && inventory && inventory!=UINT32_MAX);
    require(U(invoke(0x5C09919CEC2DCB5DULL,ctx.returns[0],ctx.returns[1]))==inventory);
}
Item get(U id,Guid guid){
    alignas(16) Block key{},out[2]{};
    memcpy(key.data(),guid.data(),16);
    require((invoke(0x3B546F7668FF1710ULL,id,key.data(),out,0)&255)!=0);
    Item item{}; memcpy(&item,out,sizeof(item));
    require(item.key==guid && guid[0]==0x80000000);
    return item;
}
template<class F> void children(U id,Guid parent,F visit,U limit=16){
    for(U i=0;i<limit;++i){
        alignas(16) Block key{},out[2]{};
        memcpy(key.data(),parent.data(),16);
        if(!(invoke(0xD4C7C4BB3265B7A0ULL,id,key.data(),i,out)&255))return;
        Item item{}; memcpy(&item,out,sizeof(item));
        require(item.key[0]==0x80000000 && item.parent==parent);
        visit(item);
    }
    throw Invalid{};
}
void garageFree(State& s){
    const auto& p=s.p;
    auto garage=get(p.inv,p.garage);
    int cap=garage.type==0xb614395b?1:garage.type==0x87d55cde?2:garage.type==0xfb904456?3:0;
    auto container=get(p.inv,garage.parent);
    require(container.slot==0x8d67a626);
    auto property=get(p.inv,container.parent).type;
    require(property!=0x6b73f22b && property!=0xa5e222d4);
    require(property && (!s.property || s.property==property));
    const bool tower=property==towerId;
    if(tower){
        require(garage.type==0x87d55cde && viceGarage());
        cap=118;
    }
    require(std::find(slots,slots+cap,p.slot)!=slots+cap);
    s.property=property;
    children(p.inv,p.garage,[&](Item x){
        require(x.slot!=p.slot);
        if(tower)require(std::find(slots,slots+cap,x.slot)!=slots+cap);
    },tower?119:16);
}
bool preflight(State& s){
    const auto& p=s.p;
    identity(p.inv);
    require(std::find(std::begin(items),std::end(items),p.item)!=std::end(items));
    require(get(p.inv,p.storage).type==0x9d966c16);
    garageFree(s);
    bool taken[2]{};
    children(p.inv,p.storage,[&](Item x){
        s.previous[s.count++]=x.key;
        for(int i=0;i<2;++i)if(x.slot==slots[i])taken[i]=true;
    });
    require(!taken[0]||!taken[1]);
    s.temporary=slots[taken[0]?1:0];
    U n=U(invoke(0x6D2FBEBBFE02252CULL,p.item,0));
    require(n<=32);
    for(U i=0;i<n;++i){
        alignas(16) Q out[64]{};
        if((invoke(0x985DA88A988D57C3ULL,p.item,i,out,0,0)&255) && U(out[0])==freeCost)return true;
    }
    return false;
}
void submit(State& s,Q hash,Block& request){
    ++s.phase; s.age=0;
    U ticket=U(invoke(hash,s.p.inv,request.data()));
    char line[96]; sprintf_s(line,"[PalmshiftInventory] phase=%u request=%08X",s.phase,ticket);
    api->log(api->ctx,VISE_LOG_INFO,sv(line));
    require(ticket!=0 && ticket!=UINT32_MAX);
}
void start(State& s){
    s.descriptor[2]=0xf6d4fcb9b1a6f05fULL;
    s.places[1]=s.destinations[1]=0x100000001ULL;
    s.places[2]=20; s.destinations[2]=16;
    memcpy(&s.places[5],s.p.storage.data(),16);
    s.places[7]=s.temporary;
    s.destinations[6]=Q(s.places.data());
    s.request[0]=Q(s.descriptor.data()); s.request[1]=0x05a6c39d;
    s.request[2]=Q(s.p.item)<<32; s.request[3]=(Q(freeCost)<<32)|1;
    s.request[5]=Q(s.destinations.data());
    submit(s,add,s.request);
}
void prepare(State& s){
    s.dataKind={0,0x1a1,0x97d4e296cbede33aULL,0x09728d110abcULL};
    s.data[0]=Q(s.dataKind.data()); s.data[1]=Q(s.p.slot)<<32;
    s.data[2]=Q(s.bought[3]^0x5bd1e995)<<32;
    require(s.savedKey && s.savedKey!=UINT32_MAX);
    s.data[4]=(Q(32)<<32)|s.savedKey;
    s.data[5]=s.property; s.data[6]=Q(1)<<32;
    s.equipKind[2]=Q(0)-0x79458ebd7706446fULL;
    s.park[0]=Q(s.equipKind.data()); s.park[1]=0x5fc0cebb;
    s.park[2]=0x74b31be3; memcpy(reinterpret_cast<char*>(s.park.data())+20,s.bought.data(),16);
    s.park[5]=Q(s.data.data());
    submit(s,equip,s.park);
}
// The attached data is a borrowed return from VISE, read only during this call.
// Never follow nested pointers or retain a pointer into the game.
bool attached(State& s){
    alignas(16) Block key{};
    memcpy(key.data(),s.bought.data(),16);
    auto at=invoke(0x4FC0409EFDA5E4E0ULL,s.p.inv,key.data());
    if(at<65536 || at>>47)return false;
    __try{
        auto bytes=reinterpret_cast<const U*>(at);
        return bytes[3]==s.p.slot && bytes[5]==U(s.data[2]>>32) && bytes[8]==s.savedKey && (bytes[9]&32) && bytes[10]==s.property;
    }__except(1){return false;}
}
void transfer(State& s){
    s.moveKind[2]=0x9d558bedbaf47087ULL;
    auto& b=s.transfer;
    b[0]=Q(s.moveKind.data()); b[1]=0xdfadcfb3; b[2]=0x74b31be3;
    memcpy(reinterpret_cast<char*>(b.data())+20,s.bought.data(),16);
    memcpy(reinterpret_cast<char*>(b.data())+36,s.p.garage.data(),16);
    b[6]|=Q(s.p.slot)<<32; b[7]=1;
    submit(s,moveItem,b);
}
void uncertain(){
    auto s=live;live=nullptr;blocked=true;
    if(s)report(s->p,"review",s->bought);
}
void VISE_CALL tick(void*,double){
    if(ready && ++ttl>7200)ready=false;
    if(!live)return;
    try{
        auto& s=*live;
        if(++s.age%5)return;
        require(s.age<=600);
        auto& p=s.p;
        identity(p.inv);
        if(s.phase==1){
            Guid found{};
            children(p.inv,p.storage,[&](Item x){
                if(std::find(s.previous.begin(),s.previous.begin()+s.count,x.key)!=s.previous.begin()+s.count)return;
                require(!found[0] && x.type==p.item && x.slot==s.temporary);
                found=x.key;
            });
            if(!found[0])return;
            s.bought=found;
            garageFree(s);
            prepare(s);
        }else{
            auto item=get(p.inv,s.bought);
            require(item.type==p.item);
            if(s.phase==2){
                require(item.parent==p.storage && item.slot==s.temporary);
                if(!attached(s))return;
                garageFree(s);
                transfer(s);
            }else if(item.parent==p.garage && item.slot==p.slot && attached(s)){
                live=nullptr;
                report(p,"done",s.bought);
            }
        }
    }catch(...){uncertain();}
}
void VISE_CALL onEvent(void*,vise_str_view_t,vise_str_view_t payload){
    if(!payload.data)return;
    if(std::string_view(payload.data,payload.len)=="\"tower?\""){
        api->emit_event(api->ctx,sv("Palmshift.Inventory9.result"),sv(viceGarage()?"\"tower118\"":"\"towerOff\""),VISE_EVENT_EMIT_DEFERRED);
        return;
    }
    if(payload.len!=107)return;
    const char* a=payload.data;
    if(a[0]!='"'||a[106]!='"'||(a[1]!='P'&&a[1]!='B'))return;
    U words[13]{};
    for(size_t j=0;j<13;++j){
        const char* begin=a+2+j*8;
        auto r=std::from_chars(begin,begin+8,words[j],16);
        if(r.ec!=std::errc{}||r.ptr!=begin+8)return;
    }
    Plan p{};memcpy(&p,words,sizeof(p));
    if(blocked||live||used>=std::size(pool)){report(p,"busy");return;}
    try{
        vise_target_image_info_v1 info{};info.size=sizeof(info);
        require(api->target_image(api->ctx,&info)==VISE_OK && info.build.data &&
            std::string_view(info.build.data,info.build.len)=="1.0.2.1" &&
            info.image_size==184995840 && info.coff_timestamp==0x6AF783D4);
        State s{};s.p=p;
        if(a[1]=='P'){
            ready=false;
            require(!words[12]);
            if(!preflight(s)){report(p,"cost");return;}
            preview=s;ready=true;ttl=0;report(p,"ready");return;
        }
        require(ready && memcmp(&p,&preview.p,sizeof(p))==0);
        ready=false;
        require(preflight(s) && s.previous==preview.previous && s.property==preview.property && s.temporary==preview.temporary);
        s.savedKey=words[12];
        require(s.savedKey && s.savedKey!=UINT32_MAX);
        U baked=U(invoke(0xECAB6CD21D966CC2ULL,s.savedKey));
        require(baked && baked!=UINT32_MAX);
        invoke(0xCB47A028930DA6E8ULL,baked);
        live=&pool[used++]; *live=s;
        start(*live);
    }catch(...){if(live)uncertain();else report(p,"reject");}
}
}
VISE_PLUGIN_ENTRY(const vise_host_api_v1* host,vise_plugin_info_v1* info){
    if(!vise_host_compatible(host)||!info||!host->invoke_native||!host->subscribe_event||
       !host->emit_event||!host->target_image||!host->register_tick)return VISE_ERR_ABI_MISMATCH;
    api=host;
    *info={sizeof(*info),1,5,sv("PalmshiftInventory"),sv("2.0.0-beta.2"),sv("Palmshift")};
    auto result=api->subscribe_event(api->ctx,sv("Palmshift.Inventory9.command"),onEvent,nullptr,&eventHandle);
    if(result!=VISE_OK)return result;
    result=api->register_tick(api->ctx,tick,nullptr,&tickHandle);
    if(result!=VISE_OK)api->unsubscribe_event(api->ctx,eventHandle);
    return result;
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host){
    host->unsubscribe_event(host->ctx,eventHandle);
    host->unregister_tick(host->ctx,tickHandle);
}
