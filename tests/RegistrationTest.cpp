#define PALMSHIFT_TEST
#include "Registration.cpp"
#include <cassert>
#include <string>
namespace {
Guid storeKey{0x80000000,0,1,1},garageKey{0x80000000,0,1,2},linkKey{0x80000000,0,1,3},
     homeKey{0x80000000,0,1,4},vehicleKey{0x80000000,0,1,5};
bool outside=false,invalidSetup=false,full=false,allowed=true,fail=false;
U step=0,actor=42,propertyId=12,occupied=0,requested=slots[0];
std::string reply;
void VISE_CALL logger(void*,vise_log_level_t,vise_str_view_t){}
vise_status_t VISE_CALL emit(void*,vise_str_view_t,vise_str_view_t value,U){
    reply.assign(value.data,value.len);return VISE_OK;
}
vise_status_t VISE_CALL target(void*,vise_target_image_info_v1* info){
    info->build=sv("1.0.2.1");info->image_size=184995840;info->coff_timestamp=0x6AF783D4;return VISE_OK;
}
vise_status_t VISE_CALL call(void*,Q hash,vise_native_ctx_v1* c){
    auto a=c->args;
    auto& out=c->returns[0];
    out=1;
    if(hash==0x6471F11FF69D8A77ULL)return VISE_OK;
    if(hash==0x5C09919CEC2DCB5DULL){out=actor;return VISE_OK;}
    if(hash==0x6D2FBEBBFE02252CULL)return VISE_OK;
    if(hash==0x985DA88A988D57C3ULL){*reinterpret_cast<Q*>(a[2])=allowed?freeCost:1;return VISE_OK;}
    if(hash==0xECAB6CD21D966CC2ULL){assert(a[0]==123);if(invalidSetup)out=0;return VISE_OK;}
    if(hash==0xCB47A028930DA6E8ULL)return VISE_OK;
    assert(a[0]==42);
    if(hash==0x4FC0409EFDA5E4E0ULL){out=Q(live->data.data());return VISE_OK;}
    if(hash==0x3B546F7668FF1710ULL||hash==0xD4C7C4BB3265B7A0ULL){
        Guid g{};memcpy(&g,reinterpret_cast<void*>(a[1]),16);
        bool child=hash==0xD4C7C4BB3265B7A0ULL;
        Item x{};
        if(child && g==garageKey && propertyId==towerId){
            if(a[2]>=occupied){out=0;return VISE_OK;}
            x={vehicleKey,items[0],g,slots[a[2]]};
        }else if(child){
            if(a[2] || (g==garageKey && !full) || (g==storeKey&&!step)){out=0;return VISE_OK;}
            x={vehicleKey,items[0],g,slots[0]};
        }else if(g==garageKey)x={g,propertyId==towerId?0x87d55cdeu:0xb614395bu,linkKey,0};
        else if(g==linkKey)x={g,11,homeKey,outside?0xbbaa729fu:0x8d67a626u};
        else if(g==homeKey)x={g,propertyId,{},0};
        else if(g==storeKey)x={g,0x9d966c16,{},0};
        else if(g==vehicleKey)x={g,items[0],step==3?garageKey:storeKey,step==3?requested:slots[0]};
        else assert(false);
        memcpy(reinterpret_cast<void*>(a[child?3:2]),&x,sizeof(x));return VISE_OK;
    }
    auto b=reinterpret_cast<Q*>(a[1]);
    if(hash==add){
        assert(!step && !b[7] && (b[3]>>32)==freeCost && (b[2]>>32)==items[0]);
        auto places=reinterpret_cast<Q*>(reinterpret_cast<Q*>(b[5])[6]);
        assert(!memcmp(places+5,storeKey.data(),16)&&places[7]==slots[0]);
        if(fail)out=0;
    }else if(hash==equip){
        assert(step==1 && b[5] && !(b[4]>>32) && live->data[5]==propertyId && live->data[4]==((Q(32)<<32)|123));
    }else if(hash==moveItem){
        assert(step==2 && !memcmp(reinterpret_cast<char*>(b)+36,garageKey.data(),16));
        assert((b[6]>>32)==requested&&b[7]==1);
    }else assert(false);
    ++step;return VISE_OK;
}
void command(char op,const char* expected){
    char msg[110];sprintf_s(msg,"\"%c000000010000002A%08X8000000000000000000000010000000180000000000000000000000100000002%08X%08X\"",op,items[0],requested,op=='P'?0:123);
    reply.clear();onEvent(nullptr,{},sv(msg));assert(reply.find(expected)!=std::string::npos);
}
}
int main(){
    vise_host_api_v1 host{};
    host.invoke_native=call;host.target_image=target;host.log=logger;host.emit_event=emit;api=&host;
    command('B',"reject");
    allowed=false;command('P',"cost");allowed=true;
    command('P',"ready");full=true;command('B',"reject");full=false;
    outside=true;command('P',"reject");outside=false;
    invalidSetup=true;command('P',"ready");command('B',"reject");invalidSetup=false;
    assert(!step);
    command('P',"ready");command('B',"");assert(step==1);
    for(int i=0;i<15;++i)tick(nullptr,.016);
    assert(step==3 && !live && reply.find("done")!=std::string::npos);
    command('B',"reject");
    step=0;propertyId=towerId;requested=slots[117];
    command('P',"reject");
    towerLoaded=true;
    for(U slot:slots){requested=slot;command('P',"ready");}
    occupied=117;command('P',"ready");occupied=118;command('B',"reject");
    assert(step==0);command('P',"reject");
    occupied=117;command('P',"ready");command('B',"");
    for(int i=0;i<15;++i)tick(nullptr,.016);
    assert(step==3 && !live && reply.find("done")!=std::string::npos);
    propertyId=12;step=0;command('P',"reject");requested=slots[0];
    puts("PASS native tower slots 1-118, preview race, plugin absent and regular limits");
    step=0;fail=true;command('P',"ready");command('B',"review");
    assert(step==1 && blocked);command('B',"busy");
    puts("PASS native transaction layouts, garage conflict, duplicate, missing cost and uncertain result");
}
