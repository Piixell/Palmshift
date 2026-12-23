-- Inventory path and layout from Leering/PandaMart, 1927c7ea, shop.rs (children, places).
-- Read only the value fields of the borrowed inventory data. Never retain the address.
local function readSetup(n,id,r)
    if not vise.memory or not vise.memory.read then return end
    local guid=buffer.create(64)
    buffer.writestring(guid,0,r.guid)
    local address=n.call("INVENTORY::_INVENTORY_GET_ITEM_DATA_WITH_GUID","i32,buf->u64",id,guid)
    if type(address)~="string" or not address:match("^0[xX]%x+$") then return end
    local ptr=tonumber(address:sub(3),16)
    if not ptr or ptr<65536 or ptr>=2^47 then return end
    local data=vise.memory.read(address,60)
    if not data or buffer.len(data)<60 then return end
    local function field(offset) return buffer.readu32(data,offset) end
    if r.garage>0 and field(12)~=r.slot then return end
    return {serial=field(20),key=field(32),bits=field(36),property=field(40),preset=field(48)}
end
local towerId,towerLoaded=0x7647a500,false
local storageQueue,storageIndex,sampleId={},1,0
local function flushStorage()
    for _=1,5 do
        local line=storageQueue[storageIndex]
        if not line then return end
        log("storage #"..sampleId.." | "..line)
        storageIndex+=1
    end
end

local function countParts(n,id,r)
    local key=buffer.create(64)
    buffer.writestring(key,0,r.guid)
    local out=buffer.create(256)
    for i=0,31 do
        if not n.call("INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD","i32,buf,u32,buf->b",id,key,i,out) then return tostring(i) end
        if buffer.readu32(out,0)~=0x80000000 or buffer.readstring(out,20,16)~=r.guid then return "?" end
    end
    return "32+"
end

local previousBike
local function bikeState(entries,partial)
    if partial then return "partial" end
    local bike
    for _,r in entries do
        if r.item==0xfb64cd11 then
            if bike then return "multiple" end
            bike=r
        end
    end
    if not bike then return "absent" end
    if bike.garage==0 then return "active",bike.guid end
    local g=bike.location
    return string.format("%s/%08X",g.kind,g.property or 0),bike.guid
end

local function inspectStorage(n,diagnostic)
    if diagnostic then
        storageQueue,storageIndex,sampleId={},1,sampleId+1
    end
    local function character()
        local ped = n.call("PLAYER::PLAYER_PED_ID","->h")
        if type(ped) ~= 'string' or not n.handle_valid(ped) then return nil end
        local id = n.call("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED","h->i32",ped)
        if type(id) ~= 'number' or id == 0 or id == -1 or not n.call("INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID","i32->b",id) then return nil end
        return id, ped
    end

    local id,ped = character()
    if not id then return "Personaggio non disponibile" end
    local function find(parent,item,slot)
        local out = buffer.create(256)
        if not n.call("INVENTORY::INVENTORY_GET_GUID_FROM_ITEMID","i32,buf,u32,u32,buf->b",
            id,parent,item,slot,out) or buffer.readu32(out,0) ~= 0x80000000 then return nil end
        local key=buffer.create(64)
        buffer.copy(key,0,out,0,16)
        return key
    end
    local root=find(buffer.create(64),0x48c58e62,0xa1212100)
    local group=root and find(root,0x87c367a9,0x54952067)
    local personal=group and find(group,0x9d966c16,0x55a21112)
    if not personal then return "Percorso non verificato al livello deposito" end
    local homes=find(root,0xbad2e902,0x7802a00f)
    local garages={[0xb614395b]=1,[0x87d55cde]=2,[0xfb904456]=3}
    local models={}
    for _,v in cars do
        models[bit32.band(vise.joaat("vehiclespec_"..v[5].."_base_spec_item"),0xffffffff)]=v[5]
    end
    local rows,seen,entries,locations={},{},{},{}
    local calls,active,parked,garageCount,matched=0,0,0,0,0
    local limited=false
    local function visit(parent,source,depth,parentItem,parentSlot,property)
        local tower=source and source~="deposito" and locations[garageCount].tower
        for i=0,(if tower then #baySlots else 31) do
            if calls>=192+(if towerLoaded then #baySlots else 0) then limited=true return end
            calls+=1
            local out=buffer.create(256)
            if not n.call("INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD","i32,buf,u32,buf->b",id,parent,i,out) then return end
            if buffer.readu32(out,0)~=0x80000000 or buffer.readstring(out,20,16)~=buffer.readstring(parent,0,16) then
                error("Record incoerente")
            end
            local guid=buffer.readstring(out,0,16)
            if seen[guid] then error("GUID duplicato") end
            seen[guid]=true
            local item,slot=buffer.readu32(out,16),buffer.readu32(out,36)
            if source then
                if source=="deposito" then active+=1 else parked+=1 end
                if models[item] then matched+=1 end
                local bay=if tower then table.find(baySlots,slot) else nil
                if tower and (not bay or locations[garageCount].taken[slot]) then error("Invalid tower bay") end
                if source~="deposito" then locations[garageCount].taken[slot]=true end
                table.insert(entries,{parent=buffer.readstring(parent,0,16),guid=guid,bay=bay,model=models[item],item=item,slot=slot,ref=buffer.readu32(out,12),
                    location=if source=="deposito" then nil else locations[garageCount],garage=if source=="deposito" then 0 else garageCount})
                table.insert(rows,string.format("%s model=%s item=%08X slot=%08X ref=%08X",source,
                    models[item] or "?",item,slot,buffer.readu32(out,12)))
            elseif item~=0x7c407083 then
                local child=buffer.create(64)
                buffer.copy(child,0,out,0,16)
                if garages[item] then
                    garageCount+=1
                    local kind=if parentSlot==0x8d67a626 then "garage" elseif parentSlot==0xbbaa729f then "outdoor" else "unknown"
                    local expanded=towerLoaded and property==towerId and kind=="garage" and item==0x87d55cde
                    locations[garageCount]={guid=guid,tower=expanded,capacity=if expanded then #baySlots else garages[item],taken={},kind=kind,property=property,container=parentSlot}
                    visit(child,"garage"..garageCount,0)
                elseif depth>0 then visit(child,nil,depth-1,item,slot,parentItem) end
            end
        end
        limited=true
    end
    local ok,err=pcall(function()
        visit(personal,"deposito",0)
        if homes then visit(homes,nil,3) end
    end)
    if not ok then return "Lettura scartata: "..tostring(err) end
    if diagnostic then
        for index,g in locations do
            table.insert(rows,string.format("garage%d kind=%s property=%08X container=%08X capacity=%d empty=%s",
                index,g.kind,g.property or 0,g.container or 0,g.capacity,tostring(next(g.taken)==nil and not limited)))
        end
    end
    for _,r in entries do
        if r.garage>0 then
            local success,info=pcall(readSetup,n,id,r)
            if success and info then
                r.config=info
                r.mismatch=r.location.property~=nil and r.location.property~=info.property
                table.insert(rows,string.format("setup ref=%08X serial=%08X key=%08X bits=%08X property=%08X preset=%08X",
                    r.ref,info.serial,info.key,info.bits,info.property,info.preset))
            end
            if diagnostic and (r.item==0xfb64cd11 or r.item==0x00a63ca2) then
                local valid,count=pcall(countParts,n,id,r)
                table.insert(rows,string.format("bike ref=%08X children=%s",r.ref,if valid then count else "?"))
            end
        end
    end
    local last,who=character()
    if last~=id or who~=ped then return "Cambio personaggio, lettura scartata" end
    if diagnostic then
        local state,guid=bikeState(entries,limited or not homes)
        local prev=if previousBike and previousBike.id==id then previousBike else nil
        local same=if guid and prev and prev.guid then tostring(prev.guid==guid) else "?"
        table.insert(rows,"Double-T previous="..(if prev then prev.state else "?").." current="..state.." sameGuid="..same)
        if state~="partial" then previousBike={id=id,state=state,guid=guid} end
        table.insert(rows,"end")
        storageQueue=rows
    end
    return (if diagnostic then "#"..sampleId.." " else "").."Deposito personale: record letti "..active.." | garage="..garageCount.." record="..parked
        .." | modelli riconosciuti="..matched..(if homes then "" else " (proprieta non trovate)")
        ..(if limited then " (limite)" else ""),
        {personal=buffer.readstring(personal,0,16),locations=locations,entries=entries,active=active,parked=parked,partial=limited or not homes,inventory=id}
end
