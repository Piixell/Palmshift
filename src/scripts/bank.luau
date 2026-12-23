local store=vise.storage
local bankKey=0x545AA73A
local owner,rawState,paid,issue,refresh,receipt=nil,nil,{0,0},nil,0,nil
local empty="empty:empty:0:0"
local function identity()
    local ok,ped=pcall(N.call,"PLAYER::PLAYER_PED_ID","->h")
    if not ok or not valid(ped) then return nil end
    local got,id=pcall(N.call,"INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED","h->i32",ped)
    if not got or type(id)~="number" or id==0 or id==-1 or id%1~=0 then return nil end
    return (string.format("%.0f",id):gsub("^-","n"))
end
local function bank(delta)
    local ok,v=pcall(N.call,"VISE::_ADD_CASH","u32,i64->i64",bankKey,delta)
    if ok and type(v)=="number" and v%1==0 and v>=0 and v<=2147483647 then return v end
    return nil
end
local function write(k,v)
    local ok,done=pcall(store.set,k,v)
    return ok and done==true and store.get(k)==v
end
local function decode(raw)
    if type(raw)~="string" then return end
    local a,b,x,y=raw:match("^([%w_]+):([%w_]+):(%d+):(%d+)$")
    if not a or (a==b and a~="empty") then return end
    local slots,prices={0,0},{tonumber(x),tonumber(y)}
    for j,id in {a,b} do
        if id~="empty" then
            if not byId[id] then return end
            slots[j]=byId[id]
        end
        if prices[j]~=0 then
            if slots[j]==0 then return end
            local known=false
            for pct=10,500,10 do
                if priceAt(slots[j],pct)==prices[j] then known=true break end
            end
            if not known then return end
        end
    end
    return slots,prices
end
local function encode(g,p)
    return table.concat({if g[1]==0 then "empty" else cars[g[1]][5],if g[2]==0 then "empty" else cars[g[2]][5],p[1],p[2]},":")
end
local function toggleStar()
    stars[car]=not stars[car]
    local ids={}
    for i,c in cars do if stars[i] then table.insert(ids,c[5]) end end
    if not write("rt_stars",table.concat(ids,",")) then stars[car]=not stars[car] msg=T("error")
    else msg=T(if stars[car] then "favorites" else "removeFav") end
end
local function loadPreferences()
    applyPrices(store.get("rt_price_percent"))
    local demo=store.get("market_demo_v1") or {}
    local ids=store.get("rt_stars") or ((demo.fav or "")..","..legacyFavorites)
    stars={}
    for id in ids:gmatch("[%w_]+") do if byId[id] then stars[byId[id]]=true end end
    language(store.get("rt_language") or 1)
end
local function migrate(id,key)
    local raw=store.get(key)
    if raw~=nil then return raw end
    raw=legacy[id] or empty
    local g,p=decode(raw)
    if not g then return raw end
    local demo=store.get("market_demo_v1")
    if demo or priorCars then
        local first=store.get("rt_import_owner")
        if not first then
            if not write("rt_import_owner",id) then return nil end
            first=id
        end
        if first==id then
            local function add(model,j)
                local i=byId[model]
                if not i or table.find(g,i) then return end
                local free=if g[j]==0 then j else table.find(g,0)
                if free then g[free]=i else log("import: garage full, original retained "..model) end
            end
            if priorCars then add(priorCars[1],1) add(priorCars[2],2) end
            if demo then add(demo.first,1) add(demo.second,2) end
        end
    end
    raw=encode(g,p)
    if write(key,raw) then return raw end
    return nil
end
local function sync()
    local id=identity()
    local balance=if id then bank(0) else nil
    if id~=identity() then id,balance=nil,nil end
    owner,cash,rawState,issue=id,balance or 0,nil,nil
    garage,paid={0,0},{0,0}
    refresh=0.8
    if not id or not balance then issue="bank" return end
    local key="rt_garage_"..id
    local raw=migrate(id,key)
    local g,p=decode(raw)
    if not g then issue=if raw==nil then "error" else "review" return end
    garage,paid,rawState=g,p,raw
end
-- LOCAL_GARAGE
