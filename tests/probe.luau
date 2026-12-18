local tick,pressed,change,offline,results=nil,false,false,false,{}
local seated="car"
local worldId,worldValid=-1577057890,true
local function require(_) return {current_vehicle=function() return seated end} end
local hashes={vehiclespec_banshee_base_spec_item=0x66a60ae5,vehiclespec_toros_base_spec_item=0x383e3797,vehiclespec_comet7_base_spec_item=0x2c9fe006}
local unsafe=false
local function native(k,s,a,b,c)
    if k=="PLAYER::PLAYER_PED_ID" then return "ped" end
    if k=="INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED" then return -1073741821 end
    if k=="INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID" then return a==-1073741821 or worldValid end
    if k=="ENTITY::GET_ENTITY_MODEL" then return "0x4892BE1F9E76DE37" end
    if k=="INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE" then return worldId end
    if k=="INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID" then
        if offline then error("missing") end
        if a~=-1073741821 and not worldValid then unsafe=true end
        if c==true and b==0x66a60ae5 then return 2 end
        return if a==-1073741821 and b==0x66a60ae5 then 1 else 0
    end
    if k=="INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_IN_PATHSET" and c==0x545AA73A then return 500000 end
    if k=="VISE::_ADD_CASH" and b==0 and a==0x545AA73A then
        if change then seated=nil end
        return 110665
    end
    unsafe=true
    error(k)
end
local vise={native={available=function() return true end,handle_valid=function() return true end,call=native},
    input={just_pressed=function(k) return pressed and k==0x78 end},on_tick=function(f) tick=f end,
    joaat=function(s) return hashes[s] or 1 end,log=function(s) assert(#s<240) table.insert(results,s) end}
-- PROBE
tick() assert(#results==1)
pressed=true tick()
assert(results[3]:find("banshee character=1 characterTrue=2 vehicle=0",1,true))
assert(results[8]:find("pathsetRaw=500000 Palmshift=110665",1,true))
change=true tick() assert(#results==9 and results[9]:find("Discarded"))
change=false offline=true tick()
assert(results[11]:find("character=? characterTrue=? vehicle=?",1,true))
offline=false seated="car"
for _,case in {{-1,true,"sentinel:-1"},{0,true,"sentinel:0"},{-1577057890,false,"raw:-1577057890 valid:false"},{nil,false,"readFailed"}} do
    worldId,worldValid=case[1],case[2]
    table.clear(results)
    tick()
    assert(results[1]:find(case[3],1,true) and results[2]:find("vehicle=?",1,true))
end
assert(not unsafe)
print("PASS character probe, zero delta, unstable sample and unavailable reads")
