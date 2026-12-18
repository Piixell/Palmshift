-- Experimental delivery association. Keep handles in this session only.
-- Based on vise-trailer by bagelshootingvertigo (see NOTICE).
local function modelKey(hash)
    if type(hash)~="string" then return nil end
    local digits=hash:match("^0[xX](%x+)$")
    if not digits or #digits>16 or not digits:find("[^0]") then return nil end
    return string.rep("0",16-#digits)..digits:upper()
end

local function sameModel(h,hash)
    return valid(h) and N.call("ENTITY::DOES_ENTITY_EXIST","h->b",h)
        and modelKey(hash)~=nil and modelKey(N.call("ENTITY::GET_ENTITY_MODEL","h->u64",h))==modelKey(hash)
end

-- A failed or truncated scan is never an empty baseline.
local function scanVehicles(j,radius)
    local set=N.call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
    assert(type(set)=="number" and set~=0 and set~=-1,"vehicle set unavailable")
    local ok,result=pcall(function()
        local filled=N.call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",j.x,j.y,j.z,radius,set,2)
        local size=N.call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)
        assert(type(filled)=="number" and filled>=0 and size>=0 and size<=96,"invalid vehicle scan")
        local found={}
        for i=0,size-1 do
            local item=N.call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
            local h=N.call("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM","i32->h",item)
            if valid(h) then found[h]=true end
        end
        return found
    end)
    N.call("ITEMSETS::DESTROY_ITEMSET","i32->",set)
    if not ok then error(result) end
    return result
end

local function inventoryProbe(h,stage)
    local ok,can=pcall(N.call,"INVENTORY::_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY","h->b",h)
    local got,id=pcall(N.call,"INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE","h->i32",h)
    local known,stolen=pcall(N.call,"VEHICLE::IS_VEHICLE_STOLEN","h->b",h)
    log("ownership "..stage.." canHaveInventory="..tostring(if ok then can else "?")
        .." inventoryId="..tostring(if got then id else "?").." stolenFlag="..tostring(if known then stolen else "?"))
    return ok and can==true and got and type(id)=="number" and id~=0 and id~=-1,id
end

local function stillOurs(j)
    if identity()~=j.owner or N.call("PLAYER::PLAYER_PED_ID","->h")~=j.ped then return false end
    local saved=decode(store.get("rt_garage_"..j.owner))
    return saved~=nil and saved[j.slot]==j.model
end

local function matchDelivery(j)
    local candidate
    for h in scanVehicles(j,5) do
        if not j.before[h] and sameModel(h,j.hash) then
            local x,y,z=N.call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
            if (x-j.x)^2+(y-j.y)^2<=2.25 and math.abs(z-j.z)<2 then
                if candidate then return nil,"ambiguous" end
                candidate=h
            end
        end
    end
    if not candidate then return nil end
    local speed=N.call("ENTITY::GET_ENTITY_SPEED","h->f32",candidate)
    if type(speed)~="number" or not (speed>=0 and speed<1.5) then return nil,"moving" end
    return candidate
end

local watched={}
-- Workshop comparison must leave game state alone, including after re-entry.
local lastSample
local function matchesWatch(j)
    return stillOurs(j) and sameModel(j.handle,j.hash)
        and N.call("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE","h->i32",j.handle)==j.inventory
end

local function followDelivery(j,dt)
    j.poll-=dt
    if j.poll>0 then return end
    j.poll=0.15
    if not stillOurs(j) then
        log("ownership stopped: character or garage changed")
        releaseModel()
        return
    end
    if j.t>5 then
        log("ownership stopped: no unique match for "..cars[j.model][5])
        msg=T("unmatched")
        releaseModel()
        return
    end
    local h,reason=matchDelivery(j)
    if reason then
        log("ownership stopped: "..reason)
        msg=T("unmatched")
        releaseModel()
        return
    end
    if not h or j.last~=h then j.last=h return end
    if not stillOurs(j) then releaseModel() return end
    j.handle=h
    local available,id=inventoryProbe(h,"delivered "..cars[j.model][5])
    watched[j.slot]=nil
    if available then
        j.inventory,j.before=id,nil
        watched[j.slot]=j
    end
    msg=T("deliveredUnverified")
    releaseModel()
end
-- Optional read-only probes. A failed native must not look like a negative answer.
local function probeValue(...)
    local ok,value=pcall(call,...)
    if not ok or value==nil then return "?" end
    return tostring(value)
end
-- Candidate item names from Save Garage, engine/garage.py. Counts are raw
-- observations on the world inventory, not proof of storage or registration.
local function workshopSnapshot(h,ped,id)
    local data={
        vehiclePed=probeValue("ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY","h,h->b",h,ped),
        pedVehicle=probeValue("ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY","h,h->b",ped,h),
        mission=probeValue("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h),
        script=probeValue("ENTITY::GET_ENTITY_SCRIPT","h->i32",h),
        plateType=probeValue("VEHICLE::GET_VEHICLE_PLATE_TYPE","h->u32",h),
        stolenFlag=probeValue("VEHICLE::IS_VEHICLE_STOLEN","h->b",h),
        inventoryValid="?",
    }
    if type(id)=="number" and id~=0 and id~=-1 then
        data.inventoryValid=probeValue("INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID","i32->b",id)
    end
    local function quantity(item)
        if data.inventoryValid~="true" then return "?" end
        return probeValue("INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID","i32,u32,b->u64",id,vise.joaat(item),false)
    end
    for _,size in {2,4,6,10,16} do
        data["trunk"..size]=quantity("vehicle_trunk_storage_"..size)
    end
    data.advanced=quantity("vehiclemod_advanced_tracker")
    data.integrated=quantity("vehiclemod_integrated_tracker")
    return data
end

-- VISE truncates long log entries. Never split a field across lines.
local function logFields(label,fields)
    local line=label
    for _,field in fields do
        if #line+1+#field>200 then
            log(line)
            line=label.." (cont)"
        end
        line..=" "..field
    end
    log(line)
end

local function inspectCurrent()
    if not haveVeh then return end
    local ped=N.call("PLAYER::PLAYER_PED_ID","->h")
    if not valid(ped) then return end
    local h=vehicle.current_vehicle(ped)
    if not valid(h) then log("ownership comparison: enter a car first") return end
    local hash=modelKey(N.call("ENTITY::GET_ENTITY_MODEL","h->u64",h))
    local who=identity()
    if not hash or not who then log("ownership comparison: unavailable identity") return end
    local source="unmatched"
    for slot,j in watched do
        if not matchesWatch(j) then watched[slot]=nil
        elseif h==j.handle then source="delivery-"..slot end
    end
    local _,id=inventoryProbe(h,"comparison source="..source.." model="..hash)
    local data=workshopSnapshot(h,ped,id)
    local prev=lastSample
    local relation="baseline"
    if prev and prev.who==who and prev.ped==ped and prev.hash==hash then
        if prev.h~=h then relation="differentHandle"
        elseif type(id)~="number" or id==0 or id==-1 then relation="unknownInventory"
        elseif prev.id~=id then relation="inventoryChanged"
        else relation="sameHandleAndInventory" end
    end
    local fields,delta={},{}
    for k,v in data do
        table.insert(fields,k.."="..v)
        if relation=="sameHandleAndInventory" and prev.data[k]~=v then
            table.insert(delta,k.."="..prev.data[k].."->"..v)
        end
    end
    table.sort(fields)
    table.sort(delta)
    logFields("ownership workshop "..relation,fields)
    if relation=="sameHandleAndInventory" then
        logFields("ownership delta",if #delta==0 then {"none"} else delta)
    end
    lastSample={who=who,ped=ped,h=h,hash=hash,id=id,data=data,relation=relation,changes=delta}
end
