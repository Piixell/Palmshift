local callback,unload,key,reverse
local workshopLines={}
local screen,frame,sprites,display,freed,opened,launch=1,0,0,7,0,true,1
local delayed,pending,stale=false,nil,false
local reject,removed,missing,wrong=false,false,false,false
local saved,peak={},0
local balance,player,calls,failure=75000,42,0,nil
local stolen,inventoryId=false,77
local qty,reads=0,0
local seated=nil
local created=0
local nearby,marked,disposed={},0,0
local moving,scanFailed,noInventory=false,false,false
local function require(name)
    if name=="vehicle_helpers" then return {current_vehicle=function() return seated end} end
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
    if name=="ITEMSETS::CREATE_ITEMSET" then return 77 end
    if name=="ENTITY::_GET_ENTITIES_NEAR_POINT" then if scanFailed then error("scan failure") end return #nearby end
    if name=="ITEMSETS::GET_ITEMSET_SIZE" then return #nearby end
    if name=="ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then return a+1 end
    if name=="MISC::_GET_VEHICLE_FROM_INDEXED_ITEM" then return nearby[a] end
    if name=="ITEMSETS::DESTROY_ITEMSET" then disposed+=1 return end
    if name=="ENTITY::DOES_ENTITY_EXIST" then return table.find(nearby,a)~=nil end
    if name=="ENTITY::GET_ENTITY_MODEL" and sig=="h->u64" then return if a=="other" then "0xAA" else "0x0000ab" end
    if name=="ENTITY::GET_ENTITY_SPEED" then return if moving then 5 else 0 end
    if name=="ENTITY::GET_ENTITY_COORDS" and a~="player" then return 0,6,1 end
    if name=="VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER" then assert(a=="new" and b) marked+=1 return end
    if name=="VEHICLE::SET_VEHICLE_IS_CONSIDERED_BY_PLAYER" then assert(a=="new" and b) return end
    if name=="VEHICLE::SET_VEHICLE_IS_STOLEN" then assert(a=="new" and not b) stolen=false return end
    if name=="VEHICLE::IS_VEHICLE_STOLEN" then return stolen end
    if name=="ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY" then return a=="old" and b=="player" end
    if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" then return a=="old" end
    if name=="ENTITY::GET_ENTITY_SCRIPT" then return 123 end
    if name=="INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID" then return a==77 end
    if name=="VEHICLE::GET_VEHICLE_PLATE_TYPE" then return 7 end
    if name=="INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID" then
        assert(a==77 and sig=="i32,u32,b->u64" and c==false)
        reads+=1
        return if b==66 then qty else 0
    end
    if name=="INVENTORY::_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY" then return not noInventory end
    if name=="INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE" then return if noInventory then -1 else inventoryId end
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
    if name=="VISE::_CREATE_VEHICLE" then created+=1 table.insert(nearby,"new") return 1 end
    error(name)
end
local vise={mm3_64=function(s) return "0xAB" end,storage={get=function(k) return saved[k] end,set=function(k,v)
    if failure=="write" or (failure=="final" and not v:find("pending",1,true)) then return false end
    saved[k]=v return true end},native={available=function() return true end,handle_valid=function() return true end,call=native},
    on_tick=function(f) callback=f end,on_unload=function(f) unload=f end,joaat=function(k) return if k=="vehicle_trunk_storage_4" then 66 else 55 end,log=function(line)
        if line:find("ownership workshop",1,true) or line:find("ownership delta",1,true) then
            assert(#line<255)
            table.insert(workshopLines,line)
        end
        print(line)
    end,
    input={just_pressed=pressed,pad_just_pressed=pressed},
    gameui={picture_load=function(path) return path end,phone={is_open=function() return opened end,
    app_add=function() return 5 end,app_poll=function() local n=launch launch=0 return n end,
    app_remove=function() removed=true end}}}
-- KIT
local function runApplication()
-- APP
local function runTests()
local testFleet,simulateInventory
do
    local reads,scenario
    local fake={handle_valid=function() return true end}
    function fake.call(name,sig,a,b,c,d,e)
        if name=="PLAYER::PLAYER_PED_ID" then reads+=1 return "ped" end
        if sig=="h->i32" then return if scenario==3 and reads>1 then 2 else -50 end
        if sig=="i32->b" then return scenario~=4 end
        if sig=="i32,buf,u32,u32,buf->b" then
            buffer.writeu32(e,0,0x80000000)
            buffer.writeu32(e,12,c)
            return scenario~=2
        end
        assert(sig=="i32,buf,u32,buf->b")
        local parent=buffer.readu32(b,12)
        local count=if parent==0x9d966c16 then (if scenario==6 then 32 else 2)
            elseif scenario~=7 then 0 elseif parent==0xbad2e902 then 3
            elseif parent==102 then 2 else 3
        if c>=count then return false end
        buffer.writeu32(d,0,0x80000000)
        buffer.writeu32(d,12,if parent==0xbad2e902 then 100+c else parent*10%100000+c)
        buffer.writeu32(d,16,if parent==0xbad2e902 then 0xfb904456 else 55)
        if scenario~=5 then buffer.copy(d,20,b,0,16) end
        return true
    end
    for i,expected in {"letti 2","livello deposito","scartata","non disponibile","incoerente","limite","garage=3 record=8 | modelli riconosciuti=10"} do
        scenario,reads=i,0
        local result,sample=inspectStorage(fake) testFleet=sample assert(result:find(expected,1,true),expected.." / "..result)
    end
    assert(calls==0 and created==0 and next(saved)==nil)
    simulateInventory=fake.call
    local tree={
        [0xbad2e902]={{1,101},{2,102}},
        [1]={{3,103,0x8d67a626}},[2]={{4,104,0xbbaa729f}},
        [3]={{5,0xb614395b}},[4]={{6,0x87d55cde}},
        [5]={{7,0x00a63ca2}},[6]={{8,0xfb64cd11}},[7]={}
    }
    for i=1,17 do table.insert(tree[7],{10+i,200+i}) end
    function fake.call(name,sig,a,b,c,d,e)
        if sig~="i32,buf,u32,buf->b" then return simulateInventory(name,sig,a,b,c,d,e) end
        local child=(tree[buffer.readu32(b,12)] or {})[c+1]
        if not child then return false end
        buffer.writeu32(d,0,0x80000000)
        buffer.writeu32(d,12,child[1])
        buffer.writeu32(d,16,child[2])
        buffer.writeu32(d,36,child[3] or 0)
        buffer.copy(d,20,b,0,16)
        return true
    end
    local _,snapshot=inspectStorage(fake,true)
    assert(snapshot.entries[1].location.kind=="garage" and snapshot.entries[1].location.property==101)
    assert(snapshot.entries[2].location.kind=="outdoor" and snapshot.entries[2].location.property==102)
    assert(storageQueue[5]:find("children=17") and storageQueue[6]:find("children=0"))
    flushStorage() assert(storageIndex==6)
    flushStorage() assert(storageIndex==9)
    assert(storageQueue[7]:find("current=outdoor/00000066",1,true))
    tree[6]={}
    tree[0x9d966c16]={{8,0xfb64cd11}}
    inspectStorage(fake,true)
    assert(storageQueue[#storageQueue-1]:find("current=active sameGuid=true",1,true))
    tree[0x9d966c16]={}
    inspectStorage(fake,true)
    assert(storageQueue[#storageQueue-1]:find("current=absent",1,true))
    assert(bikeState({},true)=="partial")
    assert(bikeState({snapshot.entries[2],snapshot.entries[2]},false)=="multiple")
    previousBike=nil
    tree[0xbad2e902]={{1,towerId}}
    tree[3]={{5,0x87d55cde}}
    tree[5]={}
    tree[7]={}
    local _,regular=inspectStorage(fake)
    assert(regular.locations[1].capacity==2 and not nextSpot(regular))
    eventReply("tower118")
    for j=1,118 do tree[5][j]={j+100,55,baySlots[j]} end
    local _,all=inspectStorage(fake)
    assert(not all.partial and #all.entries==118 and not nextSpot(all))
    for j,v in all.entries do assert(v.bay==j and v.slot==baySlots[j]) end
    table.remove(tree[5],38)
    local _,gap=inspectStorage(fake)
    local _,_,slotId,bay=nextSpot(gap)
    assert(bay==38 and slotId==baySlots[38])
    eventReply("towerOff")
    print("PASS Tower capacity, all bay IDs and first gap")
    print("PASS Double-T inventory transitions")
    print("PASS property mapping, motorcycle children and log batching")
    print("PASS 7 inventory scenarios")
end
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
assert(display==23 and sprites>10 and #list==164)
assert(mode=="grid")
do
    local orig=N.call
    local action=0x65F9EC5B
    N.call=function(name,sig,a,b,...)
        if (reverse[name] or name)=="PAD::IS_CONTROL_JUST_PRESSED" then return b==action end
        return orig(name,sig,a,b,...)
    end
    step() assert(pos==2)
    action=0xAD7FCC5B step() assert(pos==1)
    action=0x43DBF61F step() assert(mode=="details")
    action=0x308588E6 step() assert(mode=="grid")
    action=0x4403F97F step() assert(pos==3)
    action=0x911CB09E step() assert(pos==1)
    action=nil
    step("CROSS") assert(mode=="details")
    step("SQUARE") assert(stars[car])
    step("SQUARE") assert(not stars[car])
    step("CIRCLE") assert(mode=="grid")
    vise.input.pad_is_down=function(k) return k=="DPAD_RIGHT" end
    step() step() assert(pos==2)
    vise.input.pad_is_down=nil
    step() step(37) assert(pos==1)
    N.call=orig
    print("PASS DualSense aliases, native action fallback and held edge")
end
assert(#testFleet.entries==10 and testFleet.active==2 and testFleet.parked==8)
testFleet.entries[1].model="toros"
testFleet.entries[2].model="elegy"
testFleet.entries[5].model="elegy"
testFleet.entries[9].model=nil
testFleet.entries[10].model="manchez"
assert(testFleet.entries[2].guid~=testFleet.entries[5].guid)
assert(byId.manchez and byId.zombieb)
local originalNative=N.call
N.call=function(name,sig,...)
    if sig=="i32,buf,u32,u32,buf->b" or sig=="i32,buf,u32,buf->b" or sig=="i32->b" then
        return simulateInventory(name,sig,...)
    end
    return originalNative(name,sig,...)
end
step(88) assert(mode=="fleet" and fleet and #fleet.entries==10)
step(88) assert(fleet.active==2 and fleet.parked==8)
step(39) assert(mode=="garage")
step(37) assert(mode=="fleet" and fleet)
N.call=originalNative
step(88) assert(fleet==nil and mode=="fleet")
fleet=testFleet go("fleet")
for j=1,10 do
    step(13) assert(mode=="registered" and row==j)
    step(8) assert(mode=="fleet" and row==j)
    step(40)
end
assert(row==1 and calls==0 and created==0)
print("PASS native garage, refresh, duplicate models and read-only details")
step(8) assert(mode=="grid")
for j=1,164 do assert(pos==j) step(39) end
step(13) step(40) step(13) assert(stars[1]) step(38) step(39) assert(mode=="slots")
step(40) step(13) assert(mode=="buy" and row==2 and cash==75000)
step(38) step(13) assert(cash==51000 and garage[2]==1 and mode=="purchased" and receipt.amount==-24000 and calls==1)
garage={0,0} cash=0 stars={}
sync() loadPreferences() assert(garage[2]==1 and cash==51000 and stars[1])
step(13) assert(mode=="delivery" and created==0)
step(8) step(88) assert(not stars[1]) step(88) assert(stars[1])
step(8) step(8) step("X") assert(mode=="fleet") step(39) step(40) step(13) step(13) assert(mode=="delivery" and created==0)
nearby={"old"}
step(38) step(13) step() step() assert(created==1 and marked==0)
step() step() assert(marked==0 and job==nil and watched[2].handle=="new" and calls==1)
assert(probeValue("ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY","h,h->b","old","player")=="true")
assert(probeValue("ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY","h,h->b","new","player")=="false")
assert(probeValue("missing","h->b","new")=="?")
assert(msg==T("deliveredUnverified"))
seated="old" step(0x77) seated=nil assert(marked==0 and calls==1)
noInventory=true assert(not inventoryProbe("new","test")) noInventory=false
local j=watched[2]
j.before={old=true}
nearby={"old","new","other","second"} assert(select(2,matchDelivery(j))=="ambiguous")
nearby={"old","other"} assert(matchDelivery(j)==nil)
nearby={"new"} moving=true assert(select(2,matchDelivery(j))=="moving") moving=false
scanFailed=true local oldCount=disposed assert(not pcall(scanVehicles,j,20) and disposed==oldCount+1) scanFailed=false
player=99 assert(not stillOurs(j)) player=42
assert(stillOurs(j) and marked==0)
assert(lastSample.relation=="baseline" and reads==7)
table.clear(workshopLines)
local samples={}
for i=1,14 do table.insert(samples,"sample"..i.."=0x0000000000000000->0x0000000000000001") end
logFields("ownership delta",samples)
assert(#workshopLines>1)
local joined=table.concat(workshopLines," ")
for _,field in samples do assert(joined:find(field,1,true)) end
seated="new" stolen=true step(0x77)
assert(lastSample.relation=="differentHandle" and stolen and marked==0)
qty=1 step(0x77)
assert(lastSample.relation=="sameHandleAndInventory" and #lastSample.changes==1)
assert(lastSample.changes[1]=="trunk4=0->1" and calls==1 and marked==0)
inventoryId=99 step(0x77)
assert(lastSample.relation=="inventoryChanged" and not watched[2] and reads==21)
player=99 inspectCurrent() assert(lastSample.relation=="baseline") player=42
inventoryId=77 seated=nil watched[2]=j
step(40) step(13) assert(mode=="sell")
step(38) step(13) assert(cash==75000 and garage[2]==0 and mode=="receipt" and calls==2)
assert(not matchesWatch(j))
step(8) step(38) step(13) assert(mode=="filters")
for _=1,5 do step(40) end
step(13) step(66) step(65) step(78) step(13) assert(query=="BAN" and #list>0 and #list<164)
step(40) step(13) step(8) assert(#list==164)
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
step(40) step(37) assert(pos==164) step(39) assert(pos==1)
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
car=garage[1] assert(commitLocal("sell")==nil and balance==75000 and calls==0 and receipt.kind=="removed")
sync() assert(garage[1]==0)
player=43 step() assert(garage[2]==0 and garage[1]==0 and owner=="43")
player=42 step() assert(garage[2]==2)
slot=2 car=2 assert(commitLocal("sell")==nil and balance==114000 and calls==1)
assert(commitLocal("sell")=="invalid" and calls==1)
resetData() car=byId.manchez
assert(commitLocal("buy")==nil and balance==66500)
sync() assert(garage[1]==byId.manchez and commitLocal("sell")==nil and balance==75000)
resetData() balance=100 sync() assert(commitLocal("buy")=="funds" and calls==0)
resetData() player=44 assert(commitLocal("buy")=="changed" and calls==0)
resetData() balance-=1 assert(commitLocal("buy")=="changed" and calls==0)
resetData() failure="offline" sync() assert(issue=="bank" and commitLocal("buy")=="bank" and calls==0)
resetData() failure="write" assert(commitLocal("buy")=="error" and calls==0)
for _,what in {"interrupt","switch","final","decline"} do
    resetData() failure=what
    assert(commitLocal("buy")=="review" and calls==1)
    failure=nil player=42 sync()
    assert(issue=="review" and saved.rt_garage_42:find("pending",1,true))
    assert(commitLocal("buy")=="review" and calls==1)
end
resetData()
saved.rt_garage_42="banshee:empty:99999:0"
sync() assert(issue=="review")
resetData() go("filters",9) step(39) assert(lang==2 and saved.rt_language==2)
step(39) assert(T("catalog")=="Catalog")
resetData() go("filters",10)
step(39) assert(pricePercent==110 and saved.rt_price_percent==110 and cars[byId.double][4]==15950)
step(37) assert(cars[byId.double][4]==14500)
applyPrices(50)
assert(cars[byId.banshee][4]==12000)
local oldGarage,oldPrice=decode("banshee:empty:24000:0")
assert(oldGarage[1]==byId.banshee and oldPrice[1]==24000)
assert(not decode("banshee:empty:99999:0"))
applyPrices(500) assert(cars[byId.double][4]==72500)
applyPrices(0) assert(pricePercent==100)
saved.rt_price_percent=50 loadPreferences() assert(pricePercent==50)
saved.rt_price_percent=nil loadPreferences() assert(pricePercent==100)
print("PASS prices, persistence and previous purchase values")
print("PASS BANK")
do
    local fake={call=function(_,sig,id,guid)
        assert(sig=="i32,buf->u64" and id==42 and buffer.len(guid)==64)
        return "0x0000000000010110"
    end}
    local data=buffer.create(60)
    vise.memory={read=function(_,size) assert(size==60) return data end}
    local r={guid=string.rep("A",16),garage=2,slot=0x2255fa35}
    assert(not readSetup(fake,42,r))
    buffer.writeu32(data,12,r.slot)
    assert(readSetup(fake,42,r).key==0)
    buffer.writeu32(data,32,0x12345678)
    buffer.writeu32(data,36,32)
    assert(readSetup(fake,42,r).key==0x12345678 and readSetup(fake,42,r).bits==32)
    vise.memory=nil
    assert(not readSetup(fake,42,r))
    resetData() go("slots") step(37)
    assert(mode=="slots" and msg==T("noPlugin") and calls==0)
    print("PASS read-only setup check, mismatch, missing key, valid key, unavailable API, missing plugin refused")
end
do
    resetData()
    local oldInspect=inspectStorage
    local guid=string.rep("k",16)
    local location={kind="garage",property=12,guid=string.rep("g",16),capacity=1,taken={}}
    local snap={inventory=42,personal=string.rep("p",16),entries={},active=0,parked=0,locations={
        {kind="outdoor"},{kind="garage",property=0x6b73f22b},location}}
    local v={model="double",item=55,garage=3,location=location,guid=guid,parent=location.guid,
        slot=0x2255fa35,ref=7,config={key=123,property=12,bits=32,serial=1}}
    inspectStorage=function() return "test",snap end
    local sent,removedCount,deleted=0,0,0
    local tracker,tracked=0xBCD8A25F,false
    listening=true
    vise.memory={read=function() end}
    vise.events={emit=function(channel,payload)
        assert(channel=="Palmshift.Inventory9.command" and #payload==105)
        local tag=payload:sub(2,9)
        if payload:sub(1,1)=="P" then
            eventReply(tag..":ready:"..string.rep("0",32))
        else
            sent+=1
            assert(payload:sub(-8)=="0000007B")
            snap.entries={v} snap.parked=1 location.taken[v.slot]=true
            eventReply(tag..":done:"..guidText(guid))
        end
    end}
    nearby={}
    N.call=function(name,sig,a,b,...)
        if name=="ENTITY::GET_ENTITY_COORDS" and a=="new" then return 0.375,-0.625,-17 end
        if name=="VISE::_CREATE_VEHICLE_TRACKED" then tracked=true table.insert(nearby,"new") return 1 end
        if name=="VISE::_CREATE_RESULT" then assert(tracked and a==1) return 2,"new" end
        if name=="VISE::_CREATE_RELEASE" then assert(tracked and a==1) tracked=false return end
        if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" and a=="new" then return true end
        if name=="VEHICLE::_GET_CURRENT_MOD_ITEM_IN_SLOT_ON_VEHICLE" then assert(a=="new" and b==0x8C570222) return tracker end
        if name=="VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE" then assert(a=="new" and b==tracker) tracker=0 return end
        if name=="VEHICLE::_ADD_VEHICLE_TO_STORED_STATES" then assert(a=="new" and b and tracker==0 and tracked) return 123 end
        if name=="VEHICLE::DELETE_VEHICLE" then assert(buffer.tostring(a)=="new") deleted+=1 nearby={} return end
        if name=="INVENTORY::_REMOVE_INVENTORY_ITEM_BY_GUID" then
            assert(a==42 and buffer.readstring(b,0,16)==guid)
            removedCount+=1 return 88
        end
        return originalNative(name,sig,a,b,...)
    end
    openCar(byId.double,"grid")
    location.taken[v.slot]=true
    step(13) assert(not registration and msg==T("full") and calls==0)
    location.taken={}
    step(13) step() assert(mode=="nativeBuy" and registration.ready and row==2)
    step(13) assert(not registration and sent==0)
    eventReply("tower118")
    location.capacity=118 location.tower=true location.property=towerId
    for i=1,117 do location.taken[baySlots[i]]=true end
    v.config.property=towerId v.slot=baySlots[118] v.bay=118
    step(13) step(38) assert(registration.bay==118)
    location.taken[v.slot]=true
    step(13) assert(not registration and calls==0 and sent==0)
    location.taken[v.slot]=nil
    step(13) step(38) step(13) assert(registration.sent and calls==0)
    for i=1,6 do step() end
    assert(sent==1 and deleted==1 and not registration and calls==1 and balance==60500 and mode=="fleet" and not tracked and tracker==0)
    assert(saved.rt_native9_42=="clear")
    step(13) step(88) assert(mode=="nativeSell" and row==2 and registration.bay==118)
    step(13) assert(mode=="registered" and removedCount==0)
    local duplicate=table.clone(v)
    duplicate.guid=string.rep("d",16) duplicate.config={key=456,serial=2,bits=32}
    duplicate.parent=string.rep("h",16)
    snap.entries={v,duplicate} snap.parked=2
    step(88) step(38) step(13) assert(removedCount==1 and calls==1)
    for i=1,4 do step() end
    assert(balance==60500)
    snap.entries={duplicate} snap.parked=1 location.taken={}
    for i=1,9 do step() end
    assert(calls==2 and balance==75000 and removedCount==1 and saved.rt_native9_42=="clear" and not registration)
    assert(fleet.entries[1]==duplicate and msg==T("sell").." +"..money(14500))
    print("PASS Tower bay 118 purchase, race and exact resale")
    v.garage=0 assert(not saleEligible(v)) v.garage=3
    v.config.bits=48 assert(saleEligible(v)) v.config.bits=32
    local banshee={model="banshee",garage=7,item=0x66a60ae5,ref=0xabcd1234,
        location={kind="garage",property=0x4035403b},
        config={key=0x1234abcd,serial=0x01234567,property=0x4035403b,bits=0x30}}
    assert(saleEligible(banshee))
    fleet={entries={banshee},active=0,parked=1} go("fleet")
    step(13) assert(mode=="registered" and saleFocus)
    step(40) assert(not saleFocus)
    step(38) step(13) assert(mode=="nativeSell" and row==2 and registration.price==cars[byId.banshee][4])
    step(13) assert(mode=="registered" and not registration and calls==2)
    banshee.location.property=0x6b73f22b
    assert(saleReason(banshee)=="saleSpecial")
    step(88) assert(msg==T("saleSpecial") and not registration)
    banshee.location.property=12 assert(saleReason(banshee)=="saleMismatch")
    fleet=snap
    print("PASS Banshee 0x30 preview, cancel, protected garage and mismatch")
    snap.entries={v} location.taken[v.slot]=true
    startSale(v)
    snap.entries={duplicate}
    confirmSale(registration)
    assert(removedCount==1 and calls==2 and not registration)
    snap.entries={} snap.parked=0 location.taken={} location.tower=false location.capacity=1 location.property=12 v.config.property=12 v.slot=baySlots[1] v.bay=nil eventReply("towerOff")
    openCar(byId.double,"grid") step(13) step(38) step(13)
    for i=1,10 do
        if sent==2 then v.config.key=0 end
        step()
    end
    assert(sent==2 and calls==2 and balance==75000 and saved.rt_native9_42~="clear")
    inspectStorage=oldInspect N.call=originalNative
    print("PASS garage choice, cancel, native purchase, exact sale, duplicate, 100% credit, stale and missing setup")
end
unload("reload") assert(freed==10 and display==7 and removed)
print("PASS",peak,sprites,"sprites")



end
runTests()

end
runApplication()
