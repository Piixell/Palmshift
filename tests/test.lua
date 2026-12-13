math.atan2=math.atan
local db={}
local balance,player,writes=75000,1,0
local mode=""
local spawned=0
local loaded=true
local function read()
 local f=io.open("VISE/custom_menu_cmd.json")
 if not f then return end
 local r=f:read("*a")
 f:close()
 return r
end
local function save(k,v)
 if mode=="storage" and k=="garage_1" then return false end
 if mode=="retry" and k=="garage_1" and not v:find("pending") then mode="" return false end
 db[k]=v
 local f=assert(io.open("scripts/.data/palmshift.json","w"))
 f:write('{"palmshift_launch":"'..(db.palmshift_launch or "")..'","palmshift_reply":"'..(db.palmshift_reply or "")..'","garage_v1":"'..(db.garage_v1 or "75000:empty:empty")..'"}')
 f:close()
 return true
end
vise={storage={get=function(k)return db[k]end,set=save},menu={poll_cmd=read},mm3_64=function(t)return t end,
 on_tick=function(t)tick=t end,log=print,native={available=function()return true end,handle_valid=function()return true end,call=function(n,signature,path,delta)
 if n:find("INVENTORY_ID") then return player end
 if n=="VISE::_ADD_CASH" then
  assert(signature=="u32,i64->i64" and path==0x545AA73A)
  if mode=="offline" then error("bank offline") end
  if delta~=0 then
   writes=writes+1
   if mode=="reject" then return -1 end
   balance=balance+delta
   if mode=="ambiguous" then return -1 end
  end
  return balance
 end
 if n:find("COORDS") then return 1,2,3 end
 if n:find("FORWARD") then return 0,1,0 end
 if n:find("HAS_MODEL") then return loaded end
 if n:find("IS_MODEL") then return true end
 if n:find("_CREATE_VEHICLE") then spawned=spawned+1 return 1 end
 return 1
end}}
local flat=true
local driving=false
package.preload.vehicle_helpers=function()return {current_vehicle=function()return driving and "auto" or nil end}end
package.preload.world_nav=function()return {resolve_ground_z=function(x,y,z)return z,flat end}end
local tile
package.preload.game_ui=function()
 return {update=function()end,phone={app=function(options)
  assert(options.id=="palmshift" and options.label=="Palmshift" and options.icon_path=="palmshift/icon.png")
  assert(tile==nil)
  tile=options
  return 42
 end}}
end
function selectHome()
 assert(tile and tile.on_open)
 tile.on_open()
end
dofile("palmshift.luau")
tick(.2)
function probe()
 assert(balance==51000 and db.garage_1=="banshee:empty:24000:0" and writes==1)
 local function send(s)
 local payload='{"palmshift_v2":"'..db.palmshift_reply:match("^[^:]+")..':'..s..'"}'
 vise.menu.poll_cmd=function()return payload end
 tick(.2)
 local t=db.palmshift_reply
 tick(.2)
 return t
 end
 assert(send("buy:italirsx:2"):find("funds"))
 assert(send("buy:cavalcade3:1"):find("invalid"))
 assert(send("call:banshee:1"):find("loading"))
 assert(spawned==1 and db.palmshift_reply:find("queued"))
 tick(14)
 loaded=false
 send("call:banshee:1")
 tick(11)
 assert(db.palmshift_reply:find("timeout") and spawned==1)
 assert(send("sell:banshee:1"):find("sell"))
 assert(balance==75000 and db.garage_1=="empty:empty:0:0")
 loaded=true
 for _,model in ipairs({"banshee","cavalcade3","italirsx","baller2","dominator","gauntlet4","comet7","coquette4","emerus","furia","astron","dominator9","buffalo","buffalo6","meritlx","marshall","golfcarthotrod","hustler","hermes","declasse500","stanier55","slamvan","devanity","sungrazer","buccaneer","chino","dominatorclassic","dominatorbuggy","transgressor","yosemite","stallion","gauntlet5","ganado","reclaimerclassic","riataclassic","parkland","deviant","picador","tulip","bfinjection4","vamos","youga2","bandito","manana","phoenix","journey","tulip2","yougaxl","impaler6","walton","crawler","ruiner","moocher","bobcatxl","rebel","emperor","futo","sentinelclassic2","woodland","rancher","cometretro","elegy","lasso","grouse","patriot3","arcturus","bison4","bison900","cheetah2","hellion","impaler5","infernus2","penumbraff","burrito","feroci","stanier","drafter","akane","aleutian","allander","animus","zion2","asterope2","baller8","bison","bison3800","blista2","bogan","boxville","caracara4x4","carbonizzare","chavosxs","contender","coquette","cypher","dominator7","dorado","dubsta","fr36","granger","granger3600lx","gresleyxt","greta","growler","guardiantx2","intruder","jubilee","jugular","kamacho","landstalker2","lowline","mesa","montagne","montagnepu","montagnexl","neon","outlaw","paragon","penumbra","pmp700","primo","raiden","reblagts","reclaimer","riata","rumpo","sandking_4dr","sandkingxt","schafters","schafter3","schutzen","shifter","shuttle","minivan","speedo","spritz","stanierg2","blazer4","sugoi","sultan","swamp","tailgater2","tempesta","thrax","toros","willard","vstr","vectre","vigero3","vitello","vivanite","windsor2","xls","yosemite1500","zorrusso"}) do
  assert(send("buy:"..model..":1"):find("buy"))
  assert(send("buy:"..model..":2"):find("invalid"))
  driving=true
  send("call:"..model..":1")
  assert(db.palmshift_reply:find("onfoot"))
  driving=false
  flat=false
  assert(send("call:"..model..":1"):find("loading"))
  assert(db.palmshift_reply:find("ground"))
  flat=true
  assert(send("call:"..model..":1"):find("loading"))
  assert(db.palmshift_reply:find("queued"))
  tick(14)
  assert(send("sell:"..model..":1"):find("sell"))
  assert(balance==75000 and db.garage_1=="empty:empty:0:0")
 end
 assert(spawned==156)
 balance=150000
 tick(1)
 assert(db.palmshift_reply:find("150000"))
 local start=writes
 mode="storage"
 assert(send("buy:banshee:1"):find("error") and writes==start)
 mode="retry"
 assert(send("buy:banshee:1"):find(":buy:") and writes==start+1)
 assert(send("sell:banshee:1"):find(":sell:") and balance==150000)
 mode="reject"
 assert(send("buy:banshee:1"):find("declined"))
 assert(balance==150000 and db.garage_1=="empty:empty:0:0")
 mode="offline"
 tick(1)
 assert(db.palmshift_reply:find("offline"))
 mode=""
 balance=24000
 tick(1)
 assert(send("buy:banshee:1"):find(":buy:") and balance==0)
 assert(send("sell:banshee:1"):find(":sell:") and balance==24000)
 player=2
 db.garage_v1="12000:banshee:cavalcade3"
 tick(1)
 assert(db.garage_2=="banshee:cavalcade3:0:0")
 assert(send("sell:cavalcade3:2"):find("removed") and balance==24000)
 player=1
 tick(1)
 assert(db.garage_1=="empty:empty:0:0")
 local before=writes
 balance=23500
 assert(send("buy:banshee:1"):find("changed") and writes==before)
 balance=24000
 tick(1)
 mode="ambiguous"
 assert(send("buy:banshee:1"):find("review"))
 local count=writes
 send("buy:banshee:1")
 assert(writes==count and db.garage_1:find("pending"))
 db.garage_1="bad"
 tick(1)
 send("buy:banshee:1")
 assert(writes==count and db.garage_1=="bad")
 print("PASS BuckMe / zero / high balance / identity / rejected / uncertain / imported")
end
