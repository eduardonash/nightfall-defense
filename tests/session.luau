local S=require("../src/Session")
local C=require("../src/Config")
local W=require("../src/Webhook")
local gate=S.newGate()
gate.before=500
S.observe(gate,11)
S.observe(gate,11)
assert(not S.confirm(gate,10500,false,1))
S.observe(gate,12)
assert(not S.confirm(gate,5500,false,2))
assert(not S.confirm(gate,10500,true,3))
assert(not S.confirm(gate,10500,false,4))
assert(S.confirm(gate,10500,false,4.7))
assert(not S.confirm(S.newGate(),10500,false,5))
local a={best=20,runs=1}
local save=S.save(a,{100,500,1000},420,1000)
local lobby={}
local baseline=S.restore(lobby,save,8,1012)
assert(8-lobby.started==432 and lobby.runs==1)
local b={gains={0,0,0},wave=20,cards=3}
local origin=S.restore(b,S.save(lobby,baseline,440,1020),5,1030)
assert(5-b.started==450 and b.best==20 and b.runs==1)
b.gains[2]=22000-origin[2]
local field
local http={JSONEncode=function(_,body) field=body.embeds[1].fields[2].value;return "{}" end}
local wh=W.new(b,"https://discord.com/api/webhooks/123/mock",function()return {StatusCode=204}end,http,function(cb)cb()end)
wh:reset(5)
b.gains[2]+=21500
wh:report("Forfeit requested",425)
assert(field:find("+21500",1,true) and field:find("43000 session",1,true))
local source=C.queue(C.read({}),{JSONEncode=function(_,t)return t.baseline and "checkpoint" or "config" end},123,save)
assert(source:find("checkpoint") and source:find("config"))
