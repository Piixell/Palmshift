-- Write the intent before the only nonzero native call. Never replay a pending transfer.
local function commitLocal(op)
    if issue then return issue end
    local id,before,old=owner,cash,rawState
    if not id or not old or identity()~=id or bank(0)~=before then return "changed" end
    local key="rt_garage_"..id
    if store.get(key)~=old then return "changed" end
    local g,p=decode(old)
    if not g or (slot~=1 and slot~=2) then return "invalid" end
    local delta
    if op=="buy" and g[slot]==0 and not table.find(g,car) then
        if not N.call("STREAMING::IS_MODEL_VALID","u64->b",vise.mm3_64(cars[car][5])) then return "invalid" end
        delta=-cars[car][4]
        g[slot],p[slot]=car,-delta
    elseif op=="sell" and g[slot]==car then
        delta=p[slot]
        g[slot],p[slot]=0,0
    else return "invalid" end
    local after=before+delta
    if after<0 then return "funds" end
    if after>2147483647 then return "limit" end
    local new=encode(g,p)
    if delta~=0 then
        local journal=table.concat({"pending",before,after,old,new},"|")
        if not write(key,journal) then return "error" end
        if identity()~=id or bank(0)~=before or identity()~=id or not vise.gameui.phone.is_open() then
            if store.get(key)==journal then write(key,old) end
            return "changed"
        end
        local returned=bank(delta)
        if identity()~=id or returned~=after or bank(0)~=after or identity()~=id or store.get(key)~=journal then return "review" end
    end
    if not write(key,new) then return "review" end
    receipt={kind=if delta==0 then "removed" else op,amount=delta,balance=after,slot=slot,car=car}
    garage,paid,cash,rawState=g,p,after,new
    return nil
end
