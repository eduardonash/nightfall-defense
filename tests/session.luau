local S=require("../src/Session")
local C=require("../src/Config")
local W=require("../src/Webhook")
assert(C.read({}).StopAfterDailyRuns==false)
assert(not S.canStart(true,nil) and not S.canStart(true,0))
assert(S.canStart(true,1) and S.canStart(false,0))
assert(S.requiredChests(C.read({ForfeitWave=24}))==nil)
assert(S.requiredChests(C.read({ForfeitWave=25,CollectChestsBeforeForfeit=false}))==nil)
for _,wave in {20,25} do
    local n=S.requiredChests(C.read({ForfeitWave=wave}))
    assert(n==(wave==25 and 3 or 2))
    for _,amount in {2500,278} do
        local gate=S.newGate()
        gate.before=500
        local function check(count,alive,now)
            return S.confirm(gate,500+count*amount,alive,now,n,278)
        end
        for i=1,n-1 do S.observe(gate,i) end
        S.observe(gate,1)
        assert(not check(n,false,1) and not check(n,false,2))
        S.observe(gate,n)
        assert(not check(n-1,false,3) and not check(n-1,false,4))
        assert(not check(n,true,5))
        assert(not check(n,false,6))
        assert(not check(n,true,6.5))
        assert(not check(n,false,7))
        assert(check(n,false,7.7))
    end
end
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
assert(field:find("+21,500",1,true) and field:find("43,000 session",1,true))
local source=C.queue(C.read({}),{JSONEncode=function(_,t)return t.baseline and "checkpoint" or "config" end},123,save)
assert(source:find("checkpoint") and source:find("config"))
