-- VISE 0.5.0. All garage mutations are committed here.
local price={
["banshee"]=24000,
["cavalcade3"]=39000,
["italirsx"]=58000,
["baller2"]=32000,
["dominator"]=27000,
["gauntlet4"]=48000,
["comet7"]=44000,
["coquette4"]=41000,
["emerus"]=72000,
["furia"]=65000,
["astron"]=34500,
["dominator9"]=37000,
["buffalo"]=53000,
["buffalo6"]=38500,
["meritlx"]=33000,
["marshall"]=56000,
["golfcarthotrod"]=27500,
["hustler"]=30000,
["hermes"]=48500,
["declasse500"]=27500,
["stanier55"]=37000,
["slamvan"]=32500,
["devanity"]=39000,
["sungrazer"]=33000,
["buccaneer"]=35000,
["chino"]=36000,
["dominatorclassic"]=37000,
["dominatorbuggy"]=45000,
["transgressor"]=32500,
["yosemite"]=36000,
["stallion"]=35000,
["gauntlet5"]=43000,
["ganado"]=41500,
["reclaimerclassic"]=31500,
["riataclassic"]=47000,
["parkland"]=23500,
["deviant"]=42500,
["picador"]=39000,
["tulip"]=39500,
["bfinjection4"]=48000,
["vamos"]=37500,
["youga2"]=20000,
["bandito"]=48000,
["manana"]=35500,
["phoenix"]=39500,
["journey"]=14500,
["tulip2"]=38500,
["yougaxl"]=21500,
["impaler6"]=34500,
["walton"]=35000,
["crawler"]=47000,
["ruiner"]=37500,
["moocher"]=16000,
["bobcatxl"]=44500,
["rebel"]=49500,
["emperor"]=24500,
["futo"]=48000,
["sentinelclassic2"]=28000,
["woodland"]=24500,
["rancher"]=47000,
["cometretro"]=30000,
["elegy"]=48000,
["lasso"]=39500,
["grouse"]=26000,
["patriot3"]=41000,
["arcturus"]=34000,
["bison4"]=50000,
["bison900"]=40500,
["cheetah2"]=48500,
["hellion"]=53500,
["impaler5"]=30500,
["infernus2"]=38500,
["penumbraff"]=41500,
["burrito"]=22000,
["feroci"]=31000,
["stanier"]=30500,
["drafter"]=47500,
["akane"]=26500,
["aleutian"]=51000,
["allander"]=47000,
["animus"]=36500,
["zion2"]=39500,
["asterope2"]=31500,
["baller8"]=52500,
["bison"]=44000,
["bison3800"]=39000,
["blista2"]=26000,
["bogan"]=28000,
["boxville"]=21000,
["caracara4x4"]=49500,
["carbonizzare"]=44000,
["chavosxs"]=33500,
["contender"]=50500,
["coquette"]=46000,
["cypher"]=47000,
["dominator7"]=44500,
["dorado"]=55500,
["dubsta"]=45500,
["fr36"]=43000,
["granger"]=43000,
["granger3600lx"]=46500,
["gresleyxt"]=52000,
["greta"]=30000,
["growler"]=46500,
["guardiantx2"]=26500,
["intruder"]=38000,
["jubilee"]=52500,
["jugular"]=32500,
["kamacho"]=49500,
["landstalker2"]=52000,
["lowline"]=34000,
["mesa"]=56500,
["montagne"]=45000,
["montagnepu"]=40000,
["montagnexl"]=42000,
["neon"]=55500,
["outlaw"]=48500,
["paragon"]=51000,
["penumbra"]=44000,
["pmp700"]=38000,
["primo"]=28500,
["raiden"]=35500,
["reblagts"]=52500,
["reclaimer"]=46000,
["riata"]=50500,
["rumpo"]=21500,
["sandking_4dr"]=39000,
["sandkingxt"]=38000,
["schafters"]=36000,
["schafter3"]=57000,
["schutzen"]=27500,
["shifter"]=22000,
["shuttle"]=20500,
["minivan"]=26000,
["speedo"]=23000,
["spritz"]=18500,
["stanierg2"]=32000,
["blazer4"]=47500,
["sugoi"]=42000,
["sultan"]=54500,
["swamp"]=44000,
["tailgater2"]=37000,
["tempesta"]=66500,
["thrax"]=67000,
["toros"]=52000,
["willard"]=33000,
["vstr"]=39500,
["vectre"]=45000,
["vigero3"]=37000,
["vitello"]=68500,
["vivanite"]=22500,
["windsor2"]=47000,
["xls"]=51500,
["yosemite1500"]=41000,
["zorrusso"]=68500}
local native=vise.native.call
local haveVehicle,vehicle=pcall(require,"vehicle_helpers")
local haveNav,nav=pcall(require,"world_nav")
-- VISE 0.5.0 PATHSET_PLAYER_CURRENCY_BANK. Never substitute wallet or stash.
local BANK=0x545AA73A
local store=vise.storage
local function account()
    if not vise.native.available() then return end
    local ped=native("PLAYER::PLAYER_PED_ID","->h")
    if not vise.native.handle_valid(ped) then return end
    local id=native("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED","h->i32",ped)
    if type(id)~="number" or id==0 or id==-1 then return end
    return string.format("%.0f",id):gsub("^-","n"),ped
end

local function bank(delta)
    local ok,value=pcall(native,"VISE::_ADD_CASH","u32,i64->i64",BANK,delta)
    if ok and type(value)=="number" and value>=0 and value<=2147483647 and value%1==0 then
        return value
    end
end

-- A slot records its original cost. Imported cars cannot mint bank credit.
local function garage(key)
    local raw=store.get(key)
    if raw==nil then
        local legacy=store.get("garage_v1")
        if legacy==nil then return "empty:empty:0:0" end
        if type(legacy)~="string" then return end
        local a,b=legacy:match("^%d+:([%w_]+):([%w_]+)$")
        if not a then return end
        local owner=store.get("legacy_owner")
        if owner==nil and not store.set("legacy_owner",key) then return end
        if owner and owner~=key then return "empty:empty:0:0" end
        raw=a..":"..b..":0:0"
        if not store.set(key,raw) then return end
    end
    if type(raw)=="string" then return raw end
end

local function decode(raw)
    if not raw then return end
    local a,b,x,y=raw:match("^([%w_]+):([%w_]+):(%d+):(%d+)$")
    if not a or (a==b and a~="empty") then return end
    local g={a,b,tonumber(x),tonumber(y)}
    for i=1,2 do
        if g[i]~="empty" and not price[g[i]] then return end
        if g[i+2]~=0 and g[i+2]~=price[g[i]] then return end
    end
    return g
end

local epoch=(tonumber(store.get("palmshift_epoch")) or 0)+1
local initialized=false
local serial,job,clock,elapsed=0,nil,0,1
local current,shown,dirty=nil,nil,nil
local function publish(status,view)
    serial=serial+1
    shown=view
    dirty=epoch.."-"..serial..":"..status..":"..view
    vise.log("[Palmshift] "..status)
    if store.set("palmshift_reply",dirty) then dirty=nil end
end

local function snapshot()
    local id=account()
    if not id then return end
    local cash=bank(0)
    if not cash then return end
    local raw=garage("garage_"..id)
    if not decode(raw) then return nil,"review" end
    return cash..":"..raw..":"..id
end

local function respond(status)
    local ok,view,err=pcall(snapshot)
    if not ok or not view then
        view="offline"
        status=ok and err or "bank"
    end
    if status or view~=shown then
        if view~="offline" or shown~=view or status~=current then
            current=status or "ready"
            publish(current,view)
        end
    end
end

local function release()
    if job then pcall(native,"STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",job.hash) end
    job=nil
end
local function deliver(dt)
    local j=job
    if account()~=j.player then release() return respond("changed") end
    j.t=j.t+dt
    if j.sent then
        if j.t>12 then release() end
        return
    end
    if j.t>10 then release() return respond("timeout") end
    if not native("STREAMING::HAS_MODEL_LOADED","u64->b",j.hash) then return end
    local ped=native("PLAYER::PLAYER_PED_ID","->h")
    if not vise.native.handle_valid(ped) then return end
    if haveVehicle and vehicle.current_vehicle(ped) then release() return respond("onfoot") end
    local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",ped,true)
    local fx,fy=native("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",ped)
    local px,py=x+6*fx,y+6*fy
    if not haveNav or type(nav)~="table" or type(nav.resolve_ground_z)~="function" then
        release()
        return respond("ground")
    else
        local ground,hit=nav.resolve_ground_z(px,py,z,z,{probe_offsets={2,6},fallback_heights={}})
        if not hit or math.abs(ground-z)>2.5 then
            release()
            return respond("ground")
        end
        z=ground
    end
    local r=native("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",j.hash,px,py,z+0.5,math.atan2(-fx,fy))
    if r==0 then return end
    if r~=1 then release() return respond("refused") end
    j.sent=true
    j.t=0
    respond("queued")
end
-- A single storage key changes from old slots to pending to confirmed slots.
-- If the bank outcome is ambiguous, block further mutations instead of replaying.
local function pay(key,id,before,after,old,new)
    local journal="pending|"..before.."|"..after.."|"..old.."|"..new
    if not store.set(key,journal) or store.get(key)~=journal then return "error" end
    if account()~=id or bank(0)~=before then
        store.set(key,old)
        return "changed"
    end
    local returned=bank(after-before)
    local observed=bank(0)
    if account()~=id then return "review" end
    if observed==before and (returned==nil or returned==before) then
        store.set(key,old)
        return "declined"
    end
    if observed~=after or returned~=after then return "review" end
    if not store.set(key,new) then
        -- Only retry the storage write, never the bank operation.
        if store.get(key)~=journal or not store.set(key,new) then return "review" end
    end
end

local function command()
    local raw=vise.menu.poll_cmd()
    if type(raw)~="string" or #raw>128 then return end
    local token,op,id,slot=raw:match('^{"palmshift_v2":"(%d+%-%d+):(%a+):([%w_]+):([12])"}$')
    if token~=epoch.."-"..serial or dirty then return end
    if job then return respond("busy") end
    local player,ped=account()
    if not player or native("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED","h->i32",ped)<0 then return respond("closed") end
    local key="garage_"..player
    local old=garage(key)
    local g=decode(old)
    local cash=bank(0)
    if not cash or not g or cash..":"..old..":"..player~=shown then return respond("changed") end
    slot=tonumber(slot)
    if not price[id] then return respond("invalid") end
    local delta
    if op=="sell" and g[slot]==id then
        delta=g[slot+2]
        if cash+delta>2147483647 then return respond("limit") end
        g[slot],g[slot+2]="empty",0
    elseif op=="buy" and g[slot]=="empty" and g[1]~=id and g[2]~=id then
        if cash<price[id] then return respond("funds") end
        if not native("STREAMING::IS_MODEL_VALID","u64->b",vise.mm3_64(id)) then return respond("invalid") end
        delta=-price[id]
        g[slot],g[slot+2]=id,price[id]
    elseif op=="call" and g[slot]==id then
        local h=vise.mm3_64(id)
        if not native("STREAMING::IS_MODEL_VALID","u64->b",h) then return respond("invalid") end
        native("STREAMING::REQUEST_MODEL","u64->",h)
        job={hash=h,t=0,player=player}
        return respond("loading")
    else return respond("invalid") end
    local new=table.concat(g,":")
    if delta==0 then return respond(store.set(key,new) and "removed" or "error") end
    local err=pay(key,player,cash,cash+delta,old,new)
    respond(err or op)
end

-- Only VISE draws the home icon and its label. The renderer listens for launches.
local hasUI,ui=pcall(require,"game_ui")
local appId,launch,retry,lastIssue=nil,0,0,nil
local function launchApp()
    launch=launch+1
    if not store.set("palmshift_launch",epoch.."-"..launch) then
        vise.log("[Palmshift] launch event not saved")
    end
end
local function phoneTick(step)
    if not hasUI or not vise.native.available() then return end
    ui.update()
    if appId then return end
    retry=retry-step
    if retry>0 then return end
    retry=2
    local id,err=ui.phone.app({
        id="palmshift", label="Palmshift", icon_path="palmshift/icon.png", on_open=launchApp
    })
    if type(id)=="number" then
        appId=id
        vise.log("[Palmshift] native tile registered")
    elseif tostring(err)~=lastIssue then
        lastIssue=tostring(err)
        vise.log("[Palmshift] native tile: "..lastIssue)
    end
end
if not hasUI then vise.log("[Palmshift] game_ui unavailable") end

vise.on_tick(function(dt)
    clock=clock+(dt or 0.016)
    if clock<0.10 then return end
    local step=clock
    clock=0
    elapsed=elapsed+step
    if not initialized then
        if not store.set("palmshift_epoch",epoch) then return end
        if not store.set("palmshift_launch",epoch.."-0") then return end
        initialized=true
    end
    local uiOK,why=pcall(phoneTick,step)
    if not uiOK and lastIssue~=tostring(why) then lastIssue=tostring(why) vise.log("[Palmshift] "..lastIssue) end
    if dirty then
        if store.set("palmshift_reply",dirty) then dirty=nil end
        return
    end
    local ok,err=pcall(function()
        if elapsed>=1 then
            elapsed=0
            respond(nil)
        end
        if not vise.native.available() then return end
        if job then deliver(step) end
        command()
    end)
    if not ok then
        release()
        respond("error")
        vise.log("[Palmshift] "..tostring(err))
    end
end)
