local callback,unload,key,reverse
local screen,frame,sprites,display,freed,opened,launch=1,0,0,7,0,true,1
local delayed,pending,stale=false,nil,false
local reject,removed,missing,wrong=false,false,false,false
local saved,peak={},0
local balance,player,calls,failure=75000,42,0,nil
local created=0
local function require(name)
    if name=="vehicle_helpers" then return {current_vehicle=function() return nil end} end
    if name=="world_nav" then return {resolve_ground_z=function() return 1,true end} end
    error(name)
end
local function pressed(k) return key==k end
local function native(name,sig,a,b,c,...)
    if name=="0x9F47B86CD5A28148" then sprites+=1 if screen~=23 then wrong=true end return end
    if name=="0x030EFF3E882056A7" then return frame end
    if name=="0x42128CC45D5AE796" then return true end
    if name=="0xE374C7EB303387C6" then return end
    name=reverse[name] or name
    if name=="INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED" then return player end
    if name=="VISE::_ADD_CASH" then
        assert(a==0x545AA73A and sig=="u32,i64->i64")
        if failure=="offline" then error("unavailable") end
        if b~=0 then
            calls+=1
            if failure=="decline" then return balance end
            balance+=b
            if failure=="interrupt" then error("interrupted") end
            if failure=="switch" then player+=1 end
        end
        return balance
    end
    if name=="PLAYER::PLAYER_PED_ID" then return "player" end
    if name=="MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED" or name=="ENTITY::GET_ENTITY_MODEL" then return 42 end
    if string.find(name,"ATTACHED_TO_PED") then return if missing then nil else "phone" end
    if name=="HUD::_GET_ENTITY_RENDER_TARGET_ID" then return if stale then 7 else display end
    if name=="GRAPHICS::_ALLOCATE_RENDER_TARGET" then assert(a==690 and b==1206) return 23 end
    if name=="GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY" then if delayed then pending=c elseif not reject then display=c end return 1 end
    if name=="GRAPHICS::_DEALLOCATE_RENDER_TARGET" then assert(display~=23 and a==23) freed+=1 return end
    if name=="HUD::SET_TEXT_RENDER_ID" then screen=a return end
    if name=="HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID" then return 1 end
    if name=="PAD::DISABLE_CONTROL_ACTION" then return end
    if name=="STREAMING::IS_MODEL_VALID" or name=="STREAMING::HAS_MODEL_LOADED" then return true end
    if name=="STREAMING::REQUEST_MODEL" or name=="STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED" then return end
    if name=="ENTITY::GET_ENTITY_COORDS" then return 0,0,1 end
    if name=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
    if name=="VISE::_CREATE_VEHICLE" then created+=1 return 1 end
    error(name)
end
local vise={mm3_64=function(s) return s end,storage={get=function(k) return saved[k] end,set=function(k,v)
    if failure=="write" or (failure=="final" and not v:find("pending",1,true)) then return false end
    saved[k]=v return true end},native={available=function() return true end,handle_valid=function() return true end,call=native},
    on_tick=function(f) callback=f end,on_unload=function(f) unload=f end,joaat=function() return 55 end,log=print,
    input={just_pressed=pressed,pad_just_pressed=pressed},
    gameui={picture_load=function(path) return path end,phone={is_open=function() return opened end,
    app_add=function() return 5 end,app_poll=function() local n=launch launch=0 return n end,
    app_remove=function() removed=true end}}}
-- KIT
-- APP
reverse={}
for k,v in nativeIds do reverse[v]=k end
local function step(k)
    local old=sprites frame+=1 key=k callback(0.1) key=nil peak=math.max(peak,sprites-old) assert(sprites-old<360,"sprite budget on page "..mode.." "..(sprites-old))
    assert(screen==1 and not wrong)
end
local function start()
    launch=1
    for _=1,4 do step() end
end
start()
assert(display==23 and sprites>10 and #list==155)
assert(mode=="grid")
for j=1,155 do assert(pos==j) step(39) end
step(13) step(40) step(13) assert(stars[1]) step(38) step("A") assert(mode=="slots")
step(40) step(13) assert(mode=="buy" and row==2 and cash==75000)
step(38) step(13) assert(cash==51000 and garage[2]==1 and mode=="purchased" and receipt.amount==-24000 and calls==1)
garage={0,0} cash=0 stars={}
sync() loadPreferences() assert(garage[2]==1 and cash==51000 and stars[1])
step(13) assert(mode=="delivery" and created==0)
step(8) step(88) assert(not stars[1]) step(88) assert(stars[1])
step(8) step(8) step("X") step(40) step(13) step(13) assert(mode=="delivery" and created==0)
step(38) step(13) step() step() assert(created==1)
step(40) step(13) assert(mode=="sell")
step(38) step(13) assert(cash==75000 and garage[2]==0 and mode=="receipt" and calls==2)
step(8) step(38) step(13) assert(mode=="filters")
for _=1,5 do step(40) end
step(13) step(66) step(65) step(78) step(13) assert(query=="BAN" and #list>0 and #list<155)
step(40) step(13) step(8) assert(#list==155)
step(8) assert(display==7 and freed==1)
step() step() reject=true start() step() assert(active) step(8) assert(not active and freed==2 and display==7)
step() step() reject=false start() opened=false step() assert(freed==3 and display==7)
opened=true start() missing=true step() assert(freed==4 and display==7)
missing=false step() step() start() step() display=55 step() assert(freed==5 and display==55)
step() step()
local originalBackend=kit.backend
kit.backend=function() return "overlay" end
local before=sprites
start() assert(not active and freed==6 and display==55 and sprites==before)
kit.backend=originalBackend
step() step() start()
local oldText=kit.text
kit.text=function() error("test draw failure") end
step() assert(freed==7 and display==55 and screen==1)
kit.text=oldText
step() step() start()
step(38)
for g=1,#categories do assert(group==g and #list>0) step("DPAD_RIGHT") end
step(40) step(37) assert(pos==155) step(39) assert(pos==1)
step(8) assert(freed==8 and display==55)
step() step() display=7 delayed=true start()
assert(active and display==7 and pending==23)
step() step() assert(active and freed==8)
display=pending pending=nil step() assert(confirmed)
step(8) assert(closing and pending==7 and freed==8)
display=pending pending=nil step() assert(freed==9 and not closing)
step() step() delayed=false stale=true start()
for i=1,35 do step() end
assert(active and display==23 and not confirmed)
for l=1,6 do
    language(l)
    go("filters") step()
    for g=1,#categories do
    group=g
    for o=1,8 do
        order=o
        grid()
        for j=1,#list,6 do pos=j step() assert(active) end
    end
end
end
language(2)
group,order=1,1
grid()
local noPic=kit.picture
kit.picture=function() return nil end
step() assert(active)
kit.picture=noPic
local function resetData()
    player,balance,calls,failure=42,75000,0,nil
    saved={} legacy={} priorCars=nil
    sync() grid() car=1 slot=1
end
resetData()
saved={market_demo_v1={first="carbonizzare",second="",fav="banshee"}}
legacy["42"]="empty:cavalcade3:0:39000"
sync() loadPreferences()
assert(garage[1]==byId.carbonizzare and paid[1]==0 and paid[2]==39000 and stars[1])
car=garage[1] assert(commit("sell")==nil and balance==75000 and calls==0 and receipt.kind=="removed")
sync() assert(garage[1]==0)
player=43 step() assert(garage[2]==0 and garage[1]==0 and owner=="43")
player=42 step() assert(garage[2]==2)
slot=2 car=2 assert(commit("sell")==nil and balance==114000 and calls==1)
assert(commit("sell")=="invalid" and calls==1)
resetData() balance=100 sync() assert(commit("buy")=="funds" and calls==0)
resetData() player=44 assert(commit("buy")=="changed" and calls==0)
resetData() balance-=1 assert(commit("buy")=="changed" and calls==0)
resetData() failure="offline" sync() assert(issue=="bank" and commit("buy")=="bank" and calls==0)
resetData() failure="write" assert(commit("buy")=="error" and calls==0)
for _,what in {"interrupt","switch","final","decline"} do
    resetData() failure=what
    assert(commit("buy")=="review" and calls==1)
    failure=nil player=42 sync()
    assert(issue=="review" and saved.rt_garage_42:find("pending",1,true))
    assert(commit("buy")=="review" and calls==1)
end
resetData()
saved.rt_garage_42="banshee:empty:99999:0"
sync() assert(issue=="review")
resetData() go("filters",9) step(39) assert(lang==2 and saved.rt_language==2)
step(39) assert(T("catalog")=="Catalog")
print("PASS BANK")
unload("reload") assert(freed==10 and display==7 and removed)
print("PASS",peak,sprites,"sprites")
