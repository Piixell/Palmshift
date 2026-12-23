local bg,card,ink,muted,mint={12,25,32,1},{28,48,57,1},{245,249,255,1},{161,184,193,1},{128,255,210,1}
local function text(s,x,y,size,color,w,right)
    D.text(tostring(s),x,y,{size=size,color=color,max_width=w,align=if right then "right" else "left",bold=color~=muted})
end
local function photo(i,x,y,w,h)
    if cars[i][3]=="moto" then
        local k=i-156
        local pic=D.picture("palmshift_photos/bikes_gtabase.png","palmshift_bikes_gtabase")
        D.rect(x,y,w,h,bg)
        if pic then
            local u,v=k%3/3,math.floor(k/3)/3
            local height=math.min(w*9/16,h)
            local width=height*16/9
            D.image(pic,x+(w-width)/2,y+(h-height)/2,width,height,{255,255,255,1},{u+.001,v+.001,u+.332,v+.332})
        else text(cars[i][5],x+8,y+h/2-12,22,mint,w-16) end
        return
    end
    local idx=i-1
    local sheet=math.floor(idx/25)
    local u,v=idx%5/5,math.floor(idx%25/5)/5
    local pic=D.picture("palmshift_photos/cars"..sheet..".png","palmshift_cars_"..sheet)
    local crop=math.max(0,1-h*16/(9*w))*.098
    if pic then D.image(pic,x,y,w,h,{255,255,255,1},{u+.0006,v+.001+crop,u+.1994,v+.199-crop})
    else
        D.rect(x,y,w,h,bg)
        D.rect(x+w*.12,y+h*.49,w*.76,h*.22,mint)
        D.rect(x+w*.32,y+h*.29,w*.38,h*.21,muted)
        for _,k in {.22,.69} do D.shape("circle",x+w*k,y+h*.59,w*.12,w*.12,card) end
    end
end
local function button(i,y,label,value,h,selected)
    local on=if selected==nil then row==i else selected
    D.round_rect(28,y,562,h or 78,16,if on then mint else card)
    text(label,48,y+21,28,if on then bg else ink,if value then 245 else 517)
    if value then text(value,569,y+21,26,if on then bg else mint,274,true) end
end
local function tabs(native)
    for j,key in {"nativeTab","localTab"} do
        local selected=(j==1)==native
        local x=28+(j-1)*285
        D.rect(x,137,277,55,if selected then mint else card)
        text((if j==1 then "<  " else "")..T(key)..(if j==2 then "  >" else ""),x+20,150,25,if selected then bg else ink,240)
    end
end
local function locationLabel(r)
    if r.garage==0 then return T("running") end
    if r.bay then return "Pegassi Tower #"..r.bay end
    local g=r.location
    if not g or not g.property or g.kind=="unknown" then return T("garage").." ?" end
    return T(g.kind).." "..string.format("%08X",g.property)..(if r.mismatch then " !" else "")
end

local function fleetPage()
    tabs(true)
    if not fleet then return T("reload") end
    local entries=fleet.entries
    local pg=math.floor((row-1)/4)
    text(T("running").." "..fleet.active.."   /   "..T("parked").." "..fleet.parked,32,214,25,mint,400)
    text((pg+1).." / "..math.max(1,math.ceil(#entries/4)),581,214,24,muted,120,true)
    for k=1,4 do
        local index=pg*4+k
        local r=entries[index]
        if not r then break end
        local i=byId[r.model]
        local y=264+(k-1)*177
        local on=index==row
        D.rect(28,y,562,163,if on then mint else card)
        if i then photo(i,37,y+25,210,111) else text("?",120,y+54,40,if on then bg else mint,50) end
        local col=if on then bg else ink
        text(locationLabel(r),262,y+16,22,if on then bg else mint,308)
        text(if i then cars[i][1] else string.format("%08X",r.item),262,y+57,29,col,310)
        text(string.format("#%08X",r.ref),262,y+110,21,if on then bg else muted,307)
    end
    text(if fleet.partial then T("partial") else T("nativeTab"),31,978,23,muted,310)
    text(T("reload"),585,978,23,mint,240,true)
    return T("selectPad")
end
local titles={nativeBuy="registerBuy",nativeSell="sale",fleet="garage",registered="details",grid="catalog",filters="filters",garage="cars",details="details",search="search",slots="destination",buy="purchase",sell="sale",delivery="delivery",purchased="purchased",receipt="receipt"}
local function page()
    D.rect(0,0,D.width(),1080,bg)
    D.round_rect(28,19,66,42,12,mint)
    text("PS",43,25,26,bg,50)
    text("PALMSHIFT",108,25,25,mint,270)
    text("BuckMe",588,26,22,muted,160,true)
    text(T(titles[mode]),28,70,43,ink,368)
    text(if issue then T("offline") else money(cash),589,82,if cash>999999 then 22 else 30,ink,214,true)
    local footer=T("selectPad")
    if mode=="grid" then
        D.rect(28,135,562,55,if focus==-1 then mint else card)
        text("<  "..labels[group].."  >",45,148,25,if focus==-1 then bg else mint,242)
        text(T("count",#list),293,149,23,if focus==-1 then bg else muted,133)
        text(T("filters"),566,148,25,if focus==-1 then bg else ink,115,true)
        local pg=math.floor((pos-1)/6)
        for k=0,5 do
            local j=pg*6+k+1
            if not list[j] then break end
            local i=list[j]
            local c=cars[i]
            local x,y=28+k%2*287,204+math.floor(k/2)*231
            local on=focus==0 and j==pos
            if on then D.round_rect(x,y,275,220,15,mint) else D.rect(x,y,275,220,card) end
            photo(i,x+5,y+5,265,131)
            text(string.upper(c[2]),x+12,y+138,19,if on then bg else muted,221)
            if stars[i] then text("+",x+245,y+135,24,if on then bg else mint,23) end
            text(c[1],x+12,y+159,25,if on then bg else ink,253)
            text(money(c[4]),x+12,y+187,24,if on then bg else mint,247)
        end
        if #list==0 then text(T("noResults"),37,432,30,ink,544) end
        D.rect(28,901,562,61,if focus==1 then mint else card)
        text(T("cars"),47,915,27,if focus==1 then bg else ink,360)
        text("X   >",570,915,27,if focus==1 then bg else mint,120,true)
        text(T("browseHint"),30,978,23,muted,347)
        text(T("page",pg+1,math.max(1,math.ceil(#list/6))),588,978,23,mint,216,true)
    elseif mode=="filters" then
        local values={labels[group],brands[brand],orders[order],if fav then T("yes") else T("no"),if budget then T("yes") else T("no"),if query=="" then T("query") else query,nil,tostring(#list),if lang==1 then T("auto") else T("name"),tostring(pricePercent).."%"}
        for j,label in {T("category"),T("make"),T("sort"),T("favorites"),T("budget"),T("search"),T("reset"),T("results"),T("language"),T("priceScale")} do
            button(j,134+(j-1)*83,label,values[j],72)
        end
        text(T("change"),34,976,24,mint,550)
    elseif mode=="search" then
        text(if query=="" then T("hint") else query,33,177,34,mint,547)
        for j=1,#alphabet do
            local x,y=36+(j-1)%8*69,280+math.floor((j-1)/8)*90
            D.rect(x,y,61,72,if j==row then mint else card)
            text(if j==37 then "_" else string.sub(alphabet,j,j),x+17,y+18,28,if j==row then bg else ink,43)
        end
        text("X  +     B  "..T("delete").."     A  OK",38,788,26,ink,551)
        text(T("count",#list),38,848,28,mint,545)
        footer=T("selectKeys")
    elseif mode=="fleet" then
        footer=fleetPage()
    elseif mode=="registered" then
        local r=fleet.entries[row]
        local i=byId[r.model]
        if i then photo(i,28,139,562,281) end
        text(if i then cars[i][2].." "..cars[i][1] else T("unmatched"),32,452,34,ink,553)
        text(locationLabel(r),32,525,28,mint,545)
        text(string.format("ID   %08X     /     #%08X",r.item,r.ref),32,605,25,muted,550)
        text("Scooter Bros",32,684,25,ink,548)
        local reason=saleBlock(r)
        if reason then
            text(T(reason),34,841,24,muted,545)
        else
            button(1,808,"X  "..T("resell"),"+"..money(cars[i][4]),78,saleFocus)
        end
        button(2,900,T("back"),nil,78,reason~=nil or not saleFocus)
        footer=T("selectPad")
        local label=if not r.config then T("unknownSetup") elseif r.config.key==0 then T("noSetup") else "SaveKey   "..string.format("%08X",r.config.key)
        text(label,32,751,24,if r.config and r.config.key~=0 then mint else muted,548)
    elseif mode=="garage" or mode=="slots" then
        if mode=="garage" then tabs(false) footer=T("capacity")
        else text("Palmshift",32,147,27,mint,540) footer=T("switchNative") end
        for j=1,2 do
            local y=209+(j-1)*330
            local i=garage[j]
            local col=if row==j then bg else ink
            D.round_rect(28,y,562,311,19,if row==j then mint else card)
            if i>0 then
                photo(i,35,y+7,548,237)
                text(place(j).."   "..cars[i][1],47,y+255,29,col,355)
                text(money(paid[j]),567,y+255,26,col,168,true)
            else
                text(place(j),56,y+90,36,col,465)
                text(if mode=="slots" then T("slot") else T("free"),56,y+154,28,col,475)
            end
        end
        button(3,886,T("back"))
    else
        local c=cars[car]
        D.round_rect(28,134,562,365,16,card)
        photo(car,34,140,550,266)
        text(string.upper(labels[table.find(categories,c[3])].." / "..c[2]),45,414,21,muted,523)
        text(c[1],45,443,33,ink,351)
        text(money(c[4]),572,448,29,mint,170,true)
        local refund=if owned() then paid[owned()] else nil
        local description=if mode=="delivery" then T("clearance") elseif issue then T(issue) elseif refund then T("resell").."   "..money(refund) elseif cash<c[4] then T("short",money(c[4]-cash)) else T("remaining",money(cash-c[4]))
        if mode=="purchased" or mode=="receipt" then description=T(receipt.kind).."   "..money(receipt.amount) end
        if mode=="nativeSell" then description=T("resell").."  +"..money(c[4]).."  (100%)" end
        text(description,34,512,27,ink,550)
        if mode=="purchased" or mode=="receipt" then
            text(place(receipt.slot).."   /   BuckMe   "..money(receipt.balance),35,590,28,mint,543)
            if mode=="purchased" then
                button(1,698,T("request"))
                button(2,788,T("return"))
            else button(1,698,T("return")) end
        elseif mode=="details" then
            if owned() then footer=T(if stars[car] then "favOff" else "favOn",place(slot)) end
            if not owned() then footer="< >  Palmshift" end
            button(1,564,if owned() then T("request") else T("registerBuy"))
            button(2,652,if owned() then T(if refund==0 then "release" else "resell") elseif stars[car] then T("removeFav") else T("addFav"))
            button(3,740,T("back"))
            for k,label in {T("speed"),T("accel"),T("grip"),T("brake")} do
                local y=834+(k-1)*34
                local n=c[6+k]
                text(label,36,y,22,muted,195)
                D.rect(239,y+10,257,9,card)
                if n>0 then D.rect(239,y+10,n*2.57,9,mint) end
                text(if n<0 then "-" else n,578,y,22,ink,66,true)
            end
            text((c[6]:gsub("(%d+) gears",function(n) return T("gears",n) end)),35,979,21,muted,545)
        else
            if mode=="nativeBuy" or mode=="nativeSell" then
                local r=registration
                text((if r.bay then "Pegassi Tower #"..r.bay else "Garage "..hex(r.property)).." / "..(if r.sale then "#"..hex(r.selected.ref) else "Scooter Bros"),34,608,26,muted,542)
                button(1,696,if r.sale then T("confirmSell") else T("registerBuy"))
                button(2,789,T("cancel"))
                footer=if r.sale then T("selectPad") else T("testSave")
                if r.sent or (not r.sale and not r.ready) then footer=T("nativeWait") end
            else
            text(if mode=="delivery" then T("delivery").."   /   $0" else place(slot).."   /   BuckMe   "..money(refund or c[4]),34,608,26,muted,542)
            button(1,696,if mode=="delivery" then T("now") elseif mode=="buy" then T("confirmBuy") elseif refund==0 then T("noCredit") else T("confirmSell"))
            button(2,789,T("cancel"))
            end
        end
    end
    text(if msg~="" then msg elseif issue then T(issue) else footer,32,1029,23,if msg~="" then mint else ink,557)
end
