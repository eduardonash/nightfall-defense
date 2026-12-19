local Config=require("../src/Config")
local D=require("../src/Defense")
local c=Config.read({})
assert(c.AutoEnter and c.AutoRetry and c.PreferredCard=="might")
assert(not pcall(Config.read,{PreferredCard="nope"}))
assert(not pcall(Config.read,{AutoEnter=10}))
local source=Config.queue(c,{JSONEncode=function() return '{"AutoRetry":true}' end},123)
assert(source:find("game.GameId~=123",1,true))
assert(source:find("NightfallDefense.luau",1,true))
assert(not source:find("AnimeChampionsX.luau",1,true))
assert(D.lobby(nil,false,nil,false)=="locked")
assert(D.lobby(nil,false,nil,true)=="enter")
local l={gamemodeId="defense",state="selecting"}
assert(D.lobby(l,false,{},true)=="ready")
assert(D.lobby(l,true,{},true)=="wait")
assert(D.lobby(l,false,{why_not="unready"},true)=="wait")
assert(D.lobby({gamemodeId="raid"},false,{},true)=="other")
local mob={id=1,chest=false,threat=80,distance=12}
local boss={id=2,chest=false,threat=100,distance=400}
local chest={id=3,chest=true,threat=1,distance=1}
assert(D.pick(boss,mob,2)==boss)
chest.threat=500
assert(D.pick(chest,mob,1)==chest)
assert(D.pick(mob,chest,1)==chest)
assert(D.pick(chest,boss,3)==chest)
assert(D.pick(D.pick(nil,boss,3),mob,3)==mob)
mob.threat=35
assert(D.pick(boss,mob,2)==mob)
assert(D.settle(45,10,10,7)==10.15)
assert(not D.settle(45,10,10.2,7))
assert(not D.settle(40,10,10,7))
local v={defense=true,defenseRetry=true,defenseCards=true,defenseWaves=true,defensePreferred="quickcast"}
local offer={runId="r",wave=5,choices={"fortitude","might","quickcast"}}
local act,choice=D.action(v,5,offer,10,11,nil,false)
assert(act=="card" and choice=="quickcast")
v.defenseCards=false
assert(not D.action(v,5,offer,10,11,nil,false))
assert(not D.action(v,5,nil,10,9,nil,false))
assert(not D.action(v,5,nil,10,11,nil,true))
assert(D.action(v,5,nil,10,11,nil,false)=="wave")
assert(D.action(v,5,nil,nil,11,"defeat",true)=="retry")
v.defenseRetry=false
assert(not D.action(v,5,nil,10,11,"defeat",false))
local function point(x)
    return setmetatable({x=x},{__sub=function(a,b)return {Magnitude=math.abs(a.x-b.x)}end})
end
assert(D.isBoss({class="Boss",enemyRank=4},9))
assert(D.isBoss({class="Vanguard",enemyRank=9},9))
assert(not D.isBoss({object=true,enemyRank=9},9))
assert(not D.isBoss({class="Marksman",enemyRank=1},9))
assert(D.waitGuard({point(0)},{point(37)},36,point(500)))
assert(not D.waitGuard({point(0)},{point(36)},36,point(500)))
assert(not D.waitGuard({point(0)},{},36,point(500)))
assert(not D.waitGuard({point(250)},{point(0)},36,point(500)))
local config=require("../src/Config")
assert(config.read({}).BossGuardMinHP==1e6)
for raw,value in pairs({["1m"]=1e6,["750k"]=750000,[" 1.5M "]=1500000,["2B"]=2e9,["0"]=0}) do
    local parsed=config.read({BossGuardMinHP=raw})
    assert(parsed.BossGuardMinHP==value and config.read(parsed).BossGuardMinHP==value)
end
assert(not pcall(config.read,{BossGuardMinHP="1mm"}))
assert(not pcall(config.read,{BossGuardMinHP=-1}))
assert(not D.meetsGuardHP(999999,1e6))
assert(D.meetsGuardHP(1e6,1e6) and D.meetsGuardHP(2e6,1e6))
assert(D.meetsGuardHP(1,0) and not D.meetsGuardHP(nil,1e6))
