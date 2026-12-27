-- The original garage is the default purchase destination. No automatic retries.
local registration
local sequence=0
local function hex(v) return string.format("%08X",bit32.band(v,0xffffffff)) end
local function guidText(g)
    local b=buffer.fromstring(g)
    local s=""
    for j=0,3 do s..=hex(buffer.readu32(b,j*4)) end
    return s
end
local function eventReply(s)
    if s=="tower118" or s=="towerOff" then towerLoaded=s=="tower118" return end
    if type(s)~="string" or not registration then return end
    local tag,result,guid=s:match("^(%x+):(%l+):(%x+)$")
    if not tag or tag~=registration.tag or #guid~=32 or registration.reply then return end
    registration.reply=result
    registration.guid=guid
end
local listening=false
if vise.events and vise.events.on then
    listening=pcall(vise.events.on,"Palmshift.Inventory9.result",eventReply)
end
local function endRegistration(key)
    local r=registration
    if r and r.spawnRequest then
        local ok,state,h=pcall(N.call,"VISE::_CREATE_RESULT","u32->i32,h",r.spawnRequest)
        if ok and state==2 and valid(h) and sameModel(h,r.hash) then
            pcall(N.call,"VEHICLE::DELETE_VEHICLE","buf->",buffer.fromstring(h))
        end
        pcall(N.call,"VISE::_CREATE_RELEASE","u32->",r.spawnRequest)
        r.spawnRequest=nil
    end
    if r and r.hash then pcall(N.call,"STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",r.hash) end
    if r and r.sent and not r.submitted then
        if r.savedKey then pcall(N.call,"VEHICLE::_RELEASE_KEPT_VEHICLE_STATE","u32->",r.savedKey) end
        if store.get(r.key)==r.journal then write(r.key,"clear") end
    end
    registration=nil
    log("registration "..key)
    if mode=="nativeBuy" then go("details") elseif mode=="nativeSell" then grid() end
    msg=T(key)
end
local function nextSpot(snapshot)
    for number,location in snapshot.locations do
        if location.kind~="garage" or not location.property or location.property==0x6b73f22b or location.property==0xa5e222d4 then continue end
        if location.property==towerId and not location.tower then continue end
        for k=1,location.capacity do
            if not location.taken[baySlots[k]] then return number,location.guid,baySlots[k],if location.tower then k else nil end
        end
    end
end
-- Registration uses the exact entity handle returned by the tracked spawn request.
-- Only operate on that entity, after verifying the model and staging position.
local function stageRegistration(r)
    if not r.point then
        if not N.call("STREAMING::HAS_MODEL_LOADED","u64->b",r.hash) then return end
        local x,y,z=N.call("ENTITY::GET_ENTITY_COORDS","h,b->v3",r.ped,true)
        r.point={x=x+0.375,y=y-0.625,z=z-18}
        if next(scanVehicles(r.point,6)) then endRegistration("busy") return end
        local p=r.point
        local ok,request=pcall(N.call,"VISE::_CREATE_VEHICLE_TRACKED","u64,v3,f32->u32",r.hash,p.x,p.y,p.z,0)
        if not ok or type(request)~="number" or request==0 then endRegistration("refused") return end
        r.spawnRequest=request
        log("registration tracked request="..tostring(request))
        r.time=0
        return
    end
    if r.cleanup then
        if N.call("ENTITY::DOES_ENTITY_EXIST","h->b",r.cleanup) then return end
        local key=r.savedKey
        if not key then endRegistration("noSetup") return end
        if identity()~=r.owner or bank(0)~=r.before or not active or not vise.gameui.phone.is_open()
            or store.get(r.key)~=r.journal then endRegistration("changed") return end
        r.journal=r.journal.."|"..hex(key)
        if not write(r.key,r.journal) then endRegistration("error") return end
        r.submitted=true r.time=0
        log("registration setup "..hex(key).." property="..hex(r.property))
        if not pcall(vise.events.emit,"Palmshift.Inventory9.command","B"..r.plan..hex(key)) then endRegistration("review") end
        return
    end
    if not r.spawnRequest then endRegistration("refused") return end
    local ok,state,h=pcall(N.call,"VISE::_CREATE_RESULT","u32->i32,h",r.spawnRequest)
    if not ok then endRegistration("refused") return end
    if state==1 then return end
    if state~=2 or not valid(h) or not sameModel(h,r.hash) then
        log("registration tracked failed state="..tostring(state))
        endRegistration("unmatched") return
    end
    local p=r.point
    local x,y,z=N.call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    if math.abs(x-p.x)>0.1 or math.abs(y-p.y)>0.1 or math.abs(z-p.z)>2 then
        log("registration tracked rejected position offset="..tostring(x-p.x)..","..tostring(y-p.y)..","..tostring(z-p.z))
        endRegistration("unmatched") return
    end
    -- The tracker is a vehicle mod item. Wait for removal to be confirmed
    -- before capturing the configuration that Scooter Bros will deliver.
    local readOk,item=pcall(N.call,"VEHICLE::_GET_CURRENT_MOD_ITEM_IN_SLOT_ON_VEHICLE","h,u32->i32",h,0x8C570222)
    if not readOk or type(item)~="number" then
        log("registration tracker read failed")
        endRegistration("refused") return
    end
    item=bit32.band(item,0xffffffff)
    if item~=0 and item~=0xffffffff then
        if not r.trackerRequested then
            local removed=pcall(N.call,"VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE","h,u32->",h,item)
            if not removed then endRegistration("refused") return end
            r.trackerRequested=item
            log("registration tracker removal requested item="..hex(item))
        elseif r.trackerRequested~=item then
            log("registration tracker changed unexpectedly")
            endRegistration("refused") return
        end
        return
    end
    log("registration tracker verified absent")
    log("registration tracked entity verified mission="..tostring(N.call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)))
    local stored,key=pcall(N.call,"VEHICLE::_ADD_VEHICLE_TO_STORED_STATES","h,b->u32",h,true)
    if stored and type(key)=="number" and key~=0 and key~=0xffffffff then r.savedKey=key end
    r.cleanup=h
    log("registration staging cleanup key="..hex(r.savedKey or 0))
    N.call("VEHICLE::DELETE_VEHICLE","buf->",buffer.fromstring(h))
    N.call("VISE::_CREATE_RELEASE","u32->",r.spawnRequest)
    r.spawnRequest=nil
end
-- Sell only a parked, catalogued vehicle with a consistent ordinary garage.
-- 0x10 is also present on ordinary parked cars. Classify the garage itself.
local saleFocus=false
local function saleReason(v)
    if not v or not byId[v.model] then return "unmatched" end
    if v.garage==0 then return "saleActive" end
    local g=v.location
    if not g or g.kind~="garage" or not g.property or g.property==0 then return "saleGarage" end
    if g.property==0x6b73f22b or g.property==0xa5e222d4 then return "saleSpecial" end
    if g.property==towerId and (not g.tower or not v.bay or not towerLoaded) then return "saleGarage" end
    if v.mismatch or (v.config and v.config.property~=g.property) then return "saleMismatch" end
    if not v.config then return "unknownSetup" end
    if v.config.key==0 or v.config.serial==0 then return "noSetup" end
    return nil
end
local function saleEligible(v) return saleReason(v)==nil end
local function saleBlock(v)
    if not owner then return "bank" end
    if issue then return issue end
    if job or registration then return "busy" end
    if not fleet or fleet.partial then return "partial" end
    return saleReason(v)
end
local function startSale(v)
    local reason=saleBlock(v)
    log("sale preview model="..tostring(v.model).." ref="..hex(v.ref).." status="..(reason or "eligible"))
    if reason then msg=T(reason) return end
    car=byId[v.model]
    registration={bay=v.bay,sale=true,selected=v,owner=owner,inventory=fleet.inventory,model=car,price=cars[car][4],
        before=cash,key="rt_native9_"..owner,property=v.location.property,returnRow=row,time=0}
    go("nativeSell",2)
end
local function saleSnapshot(r)
    local _,snapshot=inspectStorage(N)
    if not snapshot or snapshot.partial or snapshot.inventory~=r.inventory then return nil end
    local located,selected=false,nil
    for _,g in snapshot.locations do
        if g.guid==r.selected.parent and g.property==r.property and g.kind=="garage" then located=g end
    end
    if not located then return nil end
    for _,v in snapshot.entries do
        if v.guid==r.selected.guid then selected=v
        elseif v.config and v.config.key==r.selected.config.key then return nil end
    end
    if selected then return snapshot,selected end
    if not located.taken[r.selected.slot] then return snapshot,nil end
    return nil
end
local function confirmSale(r)
    local v=r.selected
    local prior=store.get(r.key)
    if prior and prior~="clear" then endRegistration("review") return end
    if r.before+r.price>2147483647 then endRegistration("limit") return end
    local before,now=saleSnapshot(r)
    if not saleEligible(now) or now.parent~=v.parent or now.slot~=v.slot or now.item~=v.item
        or now.config.key~=v.config.key or now.config.serial~=v.config.serial or identity()~=r.owner
        or bank(0)~=r.before or issue or job or not vise.gameui.phone.is_open() then endRegistration("changed") return end
    r.activeCount,r.parkedCount=before.active,before.parked
    r.retained={}
    for _,entry in before.entries do
        if entry.guid~=v.guid then r.retained[entry.guid]=true end
    end
    r.journal=table.concat({"sale",guidText(v.guid),hex(v.config.key),r.before,r.price},"|")
    if not write(r.key,r.journal) then endRegistration("error") return end
    r.sent=true r.submitted=true r.time=0
    if identity()~=r.owner or bank(0)~=r.before or store.get(r.key)~=r.journal then endRegistration("review") return end
    r.buffer=buffer.create(64)
    buffer.writestring(r.buffer,0,v.guid)
    local ticket=N.call("INVENTORY::_REMOVE_INVENTORY_ITEM_BY_GUID","i32,buf->i32",r.inventory,r.buffer)
    log("sale ref="..hex(v.ref).." ticket="..tostring(ticket))
    if type(ticket)~="number" or ticket==0 or ticket==-1 then endRegistration("review") return end
    msg=T("nativeWait")
end
local function pollSale(r,dt)
    if r.time>15 or identity()~=r.owner or store.get(r.key)~=r.journal then endRegistration("review") return end
    r.poll=(r.poll or 0)-dt
    if r.poll>0 then return end
    r.poll=0.25
    local snapshot,found=saleSnapshot(r)
    if not snapshot or found then r.absent=false return end
    if snapshot.active~=r.activeCount or snapshot.parked~=r.parkedCount-1 then r.absent=false return end
    for _,v in snapshot.entries do
        if not r.retained[v.guid] then r.absent=false return end
    end
    if not r.absent then r.absent=true return end
    if bank(0)~=r.before or identity()~=r.owner or store.get(r.key)~=r.journal or not write(r.key,r.journal.."|credit") then endRegistration("review") return end
    local after=r.before+r.price
    if bank(r.price)~=after or identity()~=r.owner or bank(0)~=after or not write(r.key,"clear") then endRegistration("review") return end
    log("sale verified ref="..hex(r.selected.ref).." credit="..r.price)
    registration=nil
    if active and owner==r.owner then
        cash=after fleet=snapshot go("fleet") msg=T("sell").." +"..money(r.price)
    end
end
local function previewRegistration()
    if registration and registration.sent then msg=T("busy") return end
    registration=nil
    if not listening or not vise.memory or not vise.memory.read then msg=T("noPlugin") return end
    if issue or job or identity()~=owner or not owner then msg=T(issue or "busy") return end
    local key="rt_native9_"..owner
    local journal=store.get(key)
    if journal and journal~="clear" then msg=T("review") return end
    local ok,summary,snapshot=pcall(inspectStorage,N)
    if not ok or not snapshot or snapshot.partial or identity()~=owner then msg=T("noFleet") return end
    local number,target,spot,bay=nextSpot(snapshot)
    if not number then msg=T("full") return end
    local model=cars[car][5]
    local item=bit32.band(vise.joaat("vehiclespec_"..model.."_base_spec_item"),0xffffffff)
    local existing={}
    for _,v in snapshot.entries do existing[guidText(v.guid)]=true end
    sequence+=1
    local tag=hex(sequence)
    local plan=tag..hex(snapshot.inventory)..hex(item)..guidText(snapshot.personal)..guidText(target)..hex(spot)
    registration={bay=bay,property=snapshot.locations[number].property,tag=tag,plan=plan,number=number,target=target,spot=spot,item=item,model=car,price=cars[car][4],
        owner=owner,inventory=snapshot.inventory,before=cash,key=key,existing=existing,time=0}
    go("nativeBuy",2)
    log("registration preflight "..model.." garage="..number.." slot="..hex(spot))
    if not pcall(vise.events.emit,"Palmshift.Inventory9.command","P"..plan.."00000000") then endRegistration("noPlugin") end
end
local function confirmRegistration()
    local r=registration
    if not r or not r.ready or r.sent then return end
    local ped=N.call("PLAYER::PLAYER_PED_ID","->h")
    if not valid(ped) or not haveVeh or vehicle.current_vehicle(ped) then endRegistration("onfoot") return end
    if job or issue or owner~=r.owner or car~=r.model or identity()~=r.owner or not vise.gameui.phone.is_open()
        or r.before<r.price or bank(0)~=r.before or not N.call("STREAMING::IS_MODEL_VALID","u64->b",vise.mm3_64(cars[car][5])) then
        endRegistration("changed") return
    end
    if r.bay then
        local _,now=inspectStorage(N)
        local free=false
        if now and not now.partial and now.inventory==r.inventory then
            for _,g in now.locations do
                if g.tower and g.guid==r.target and not g.taken[r.spot] then free=true end
            end
        end
        if not free then endRegistration("changed") return end
    end
    local prior=store.get(r.key)
    if prior and prior~="clear" then endRegistration("review") return end
    r.journal="pending|"..r.plan.."|"..r.before.."|"..r.price
    if not write(r.key,r.journal) then endRegistration("error") return end
    r.sent=true r.time=0 r.reply=nil
    msg=T("nativeWait")
    r.hash=vise.mm3_64(cars[car][5])
    r.ped=ped
    N.call("STREAMING::REQUEST_MODEL","u64->",r.hash)
end
local function updateRegistration(dt)
    local r=registration
    if not r then return end
    if r.sale then
        if r.sent then r.time+=dt pollSale(r,dt)
        elseif not active or mode~="nativeSell" or not vise.gameui.phone.is_open() then registration=nil end
        return
    end
    if r.sent and not r.submitted then
        r.time+=dt
        if r.time>8 or identity()~=r.owner or N.call("PLAYER::PLAYER_PED_ID","->h")~=r.ped or not N.available() then endRegistration("changed") return end
        if not r.point and (not active or not vise.gameui.phone.is_open()) then endRegistration("changed") return end
        stageRegistration(r)
        return
    end
    if not r.sent and (not active or mode~="nativeBuy" or not vise.gameui.phone.is_open()) then registration=nil return end
    r.time+=dt
    local result=r.reply
    r.reply=nil
    if not result then
        if r.time>(if r.sent then 45 elseif r.ready then 12 else 4) then
            endRegistration(if r.sent then "review" elseif r.ready then "changed" else "noPlugin")
        end
        return
    end
    log("registration reply "..result.." tag="..r.tag)
    if not r.sent then
        if result=="ready" then r.ready=true r.time=0 msg=T("selectPad")
        else endRegistration(if result=="cost" then "noCost" else "nativeReject") end
        return
    end
    if identity()~=r.owner or store.get(r.key)~=r.journal then endRegistration("review") return end
    if result=="reject" then
        pcall(N.call,"VEHICLE::_RELEASE_KEPT_VEHICLE_STATE","u32->",r.savedKey)
        if write(r.key,"clear") then endRegistration("nativeReject") else endRegistration("review") end
        return
    end
    if result~="done" or r.existing[r.guid] then endRegistration("review") return end
    local _,snapshot=inspectStorage(N)
    local verified=false
    if snapshot and not snapshot.partial and snapshot.inventory==r.inventory then
        for _,v in snapshot.entries do
            if guidText(v.guid)==r.guid and v.item==r.item and v.parent==r.target and v.slot==r.spot and v.garage>0
                and v.config and v.config.key==r.savedKey and v.config.property==r.property and not v.mismatch
                and bit32.band(v.config.bits,32)~=0 and v.location.kind=="garage" and (not r.bay or v.bay==r.bay) then
                verified=true
            end
        end
    end
    if not verified or identity()~=r.owner or bank(0)~=r.before or identity()~=r.owner or store.get(r.key)~=r.journal then
        endRegistration("review") return
    end
    -- Record the exact GUID before the only debit. A crash leaves a review marker.
    local debit=r.journal.."|"..r.guid
    r.journal=debit
    if not write(r.key,debit) or identity()~=r.owner or bank(0)~=r.before then endRegistration("review") return end
    local after=r.before-r.price
    if bank(-r.price)~=after or identity()~=r.owner or bank(0)~=after or store.get(r.key)~=debit
        or not write(r.key,"clear") then endRegistration("review") return end
    pcall(N.call,"STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",r.hash)
    log("registration verified "..cars[r.model][5].." ref="..r.guid:sub(-8).." paid="..r.price)
    registration=nil
    if active and owner==r.owner then
        cash=after fleet=snapshot
        go("fleet")
        for i,v in snapshot.entries do if guidText(v.guid)==r.guid then row=i break end end
        msg=T("registeredOk").." / Scooter Bros"
    end
end
