local cash,garage,stars=0,{0,0},{}
local categories={"all","sports","super","suv","muscle","sedans","coupes","compact","pickup","vans","offroad","classic","moto"}
local brands,byId={},{}
for i,c in cars do
    byId[c[5]]=i
    if not table.find(brands,c[2]) then table.insert(brands,c[2]) end
end
table.sort(brands)
table.insert(brands,1,"All")
local list,group,brand,order,fav,budget,query={},1,1,1,false,false,""
local mode,pos,focus,row,car,slot,msg,origin="grid",1,0,1,1,1,"","grid"
-- LOCALE
local function money(v)
    local n=tostring(math.abs(v))
    local sep=if T("name")=="English" then "," else "."
    for i=#n-3,1,-3 do n=n:sub(1,i)..sep..n:sub(i+1) end
    return (if v<0 then "-$" else "$")..n
end
-- BANK
local function rebuild()
    table.clear(list)
    for i,c in cars do
        if (group==1 or c[3]==categories[group]) and (brand==1 or brands[brand]==c[2])
        and (not fav or stars[i]) and (not budget or c[4]<=cash)
        and string.find(string.upper(c[2].." "..c[1].." "..c[5]),query,1,true) then table.insert(list,i) end
    end
    if order>1 then table.sort(list,function(a,b)
        local k=if order>=5 then order+2 elseif order==4 then 1 else 4
        local x,y=cars[a][k],cars[b][k]
        if x==y then return cars[a][1]<cars[b][1] end
        if order==3 or order>=5 then return x>y end
        return x<y
    end) end
    pos=math.clamp(pos,1,math.max(1,#list))
end
local function grid()
    mode,focus,msg="grid",0,""
    rebuild()
    if #list==0 then focus=-1 end
end
local function press(k,pad)
    if vise.input.just_pressed(k) then return true end
    local ok,v=pcall(vise.input.pad_just_pressed,pad)
    return ok and v
end
local function go(m,r) mode,row,msg=m,r or 1,"" end
local function openCar(i,from)
    car,origin=i,from
    slot=table.find(garage,i) or 1
    go("details")
end
local function owned() return table.find(garage,car) end
-- DELIVERY
local fleet
-- REGISTRATION
local function openFleet()
    fleet=nil
    go("fleet")
    if job then msg=T("busy") return end
    local ok,summary,snapshot=pcall(inspectStorage,N)
    log("garage | "..tostring(summary))
    if ok and snapshot and identity()==owner and owner==string.format("%.0f",snapshot.inventory):gsub("^-","n") then
        fleet=snapshot
    else msg=T("noFleet") end
end

local function wrap(n,step,total) return (n-1+step)%total+1 end
local function filter(d)
    if row==1 then group=wrap(group,d,#labels)
    elseif row==2 then brand=wrap(brand,d,#brands)
    elseif row==3 then order=wrap(order,d,8)
    elseif row==4 then fav=not fav
    elseif row==5 then budget=not budget
    elseif row==6 then go("search")
    elseif row==7 then group,brand,order,fav,budget,query=1,1,1,false,false,""
    elseif row==9 then
        language(wrap(lang,d,6))
        if not write("rt_language",lang) then msg=T("error") end
    else grid() return end
    pos=1 rebuild()
end
local function transact()
    if job and not job.handle then msg=T("busy") return end

    local ok,reason=pcall(commitLocal,mode)
    if not ok or reason then
        sync() grid()
        msg=T(if ok then reason else "review")
        return
    end
    rebuild()
    go(if mode=="buy" then "purchased" else "receipt")
end
local function refreshAccount(dt)
    refresh-=dt
    local changed=identity()~=owner
    if not changed and refresh>0 then return false end
    local before,raw,problem=cash,rawState,issue
    sync()
    if changed then fleet=nil end
    if changed or raw~=rawState or problem~=issue or (cash~=before and (mode=="buy" or mode=="sell")) then
        grid() msg=T(issue or "changed") return true
    end
    if before~=cash and budget then
        rebuild()
        if mode=="grid" and #list==0 then focus=-1 end
    end
    return false
end
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -"
local function input()
    local back=press(8,"B") or vise.input.just_pressed(27)
    local yes=press(13,"A")
    local dx=if press(37,"DPAD_LEFT") then -1 elseif press(39,"DPAD_RIGHT") then 1 else 0
    local dy=if press(38,"DPAD_UP") then -1 elseif press(40,"DPAD_DOWN") then 1 else 0
    if registration and registration.sent then return end
    if mode=="nativeBuy" or mode=="nativeSell" then
        local r=registration
        if not r then grid() return end
        if back or (yes and row==2) or (dx~=0 and not r.sale) then
            registration=nil
            if r.sale then go("registered",r.returnRow)
            elseif dx~=0 then go("slots",table.find(garage,0) or 3) else go("details") end
        elseif dy~=0 then row=wrap(row,dy,2)
        elseif yes then
            local ok,err=pcall(if r.sale then confirmSale else confirmRegistration,r)
            if not ok then log(tostring(err)) endRegistration("review") end
        end
        return
    elseif mode=="slots" and dx~=0 and not back then
        previewRegistration()
        return
    elseif mode=="registered" then
        local v=fleet.entries[row]
        if back then go("fleet",row)
        elseif dy~=0 and not saleBlock(v) then saleFocus=not saleFocus msg=""
        elseif press(88,"X") or (yes and saleFocus) then startSale(v)
        elseif yes then go("fleet",row) end
        return
    elseif mode=="fleet" then
        if back then grid()
        elseif dx~=0 then go("garage")
        elseif press(88,"X") then openFleet()
        elseif fleet and #fleet.entries>0 then
            if dy~=0 then row=wrap(row,dy,#fleet.entries) end
            if yes then saleFocus=not saleBlock(fleet.entries[row]) go("registered",row) end
        end
        return
    elseif mode=="garage" and dx~=0 and not back then openFleet() return end
    if mode=="search" then
        if yes or vise.input.just_pressed(27) then go("filters",6)
        elseif back then
            if #query==0 then go("filters",6) else query=string.sub(query,1,-2) end
        elseif dx~=0 or dy~=0 then row=wrap(row,dx+dy*8,#alphabet)
        elseif #query<20 then
            if press(0xDB,"X") then query..=string.sub(alphabet,row,row)
            else
                for j=1,#alphabet do
                    local ch=string.sub(alphabet,j,j)
                    if vise.input.just_pressed(if ch=="-" then 189 else string.byte(ch)) then query..=ch break end
                end
            end
        end
        pos=1 rebuild() return
    end
    if back then
        if mode=="grid" then stop("closed")
        elseif mode=="details" and origin=="garage" then go("garage",slot)
        elseif mode=="buy" then go("slots",slot)
        elseif mode=="sell" or mode=="slots" or mode=="delivery" then go("details")
        else grid() end
        return
    end
    if mode=="grid" then
        if press(88,"X") then openFleet() return end
        if focus==-1 then
            if yes then go("filters")
            elseif dx~=0 then group=wrap(group,dx,#labels) pos=1 rebuild()
            elseif dy==1 then focus=if #list>0 then 0 else 1 end
        elseif focus==1 then
            if yes then openFleet()
            elseif dy==-1 then focus=if #list>0 then 0 else -1 end
        elseif yes then openCar(list[pos],"grid")
        elseif dx~=0 then pos=wrap(pos,dx,#list)
        elseif dy==-1 then
            if (pos-1)%6<2 then focus=-1 else pos-=2 end
        elseif dy==1 then
            if (pos-1)%6>=4 or math.floor((pos-1)/2)==math.floor((#list-1)/2) then focus=1
            else pos=math.min(pos+2,#list) end
        end
        return
    end
    if mode=="details" and dx~=0 and not owned() then go("slots",table.find(garage,0) or 3) return end
    if mode=="details" and press(88,"X") then toggleStar() return end
    if mode=="purchased" or mode=="receipt" then
        if mode=="purchased" and dy~=0 then row=wrap(row,dy,2) end
        if yes then
            if row==1 and mode=="purchased" then origin="garage" go("delivery",2) else grid() end
        end
        return
    end
    local count=if mode=="filters" then 9 elseif mode=="buy" or mode=="sell" or mode=="delivery" then 2 else 3
    if dy~=0 then row=wrap(row,dy,count) msg="" end
    if mode=="filters" then
        if yes or (dx~=0 and (row<=5 or row==9)) then filter(if dx==0 then 1 else dx) end
    elseif yes then
        if mode=="garage" then
            if row==3 or garage[row]==0 then grid() else openCar(garage[row],"garage") end
        elseif mode=="details" then
            if row==3 then if origin=="garage" then go("garage",slot) else grid() end
            elseif owned() then go(if row==1 then "delivery" else "sell",2)
            elseif row==2 then
                toggleStar()
            elseif issue then msg=T(issue)
            elseif cash<cars[car][4] then msg=T("funds")
            else previewRegistration() end
        elseif mode=="slots" then
            if row==3 then go("details")
            elseif garage[row]~=0 then msg=T("owned")
            else slot=row go("buy",2) end
        elseif mode=="delivery" then
            local accept=row==1
            go("details")
            if accept then
                local ok,err=pcall(requestDelivery)
                if not ok then msg=T("refused") log(tostring(err)) end
            end
        elseif row==1 then transact() else go("details") end
    end
end
