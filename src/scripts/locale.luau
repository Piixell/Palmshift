local languages={"auto","it","en","es","fr","de"}
local lang=1
local labels,orders={},{}
local function T(key,a,b)
    local code=if lang==1 then systemLanguage else languages[lang]
    local dict=translations[code] or translations.en
    local s=dict[key] or translations.en[key] or key
    if a~=nil then s=s:gsub("{0}",tostring(a)) end
    if b~=nil then s=s:gsub("{1}",tostring(b)) end
    return s
end
local function language(i)
    lang=if type(i)=="number" and languages[i] then i else 1
    for j,k in categories do labels[j]=T(k) end
    brands[1]=T("all")
    for j,k in {"featured","asc","desc","az","speed","accel","grip","brake"} do orders[j]=T(k) end
end
local function place(n) return T(if n==1 then "center" else "marina") end
