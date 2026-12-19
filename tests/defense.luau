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
local mob={id=1,boss=false,chest=false,elite=false,threat=80,distance=12}
local boss={id=2,boss=true,chest=false,elite=false,threat=100,distance=400}
local chest={id=3,chest=true,threat=1,distance=1}
assert(D.pick(boss,mob,2)==boss)
chest.threat=500
assert(D.pick(chest,mob,1)==chest)
assert(D.pick(mob,chest,1)==chest)
assert(D.pick(chest,boss,3)==chest)
assert(D.pick(boss,chest,2)==chest)
assert(D.pick(mob,boss,1)==boss)
assert(D.pick(boss,mob,1)==boss)
local elite={id=4,boss=false,elite=true,chest=false,threat=90,distance=100}
assert(D.pick(mob,elite,1)==elite and D.pick(elite,mob,1)==elite)
assert(D.pick(boss,elite,4)==boss and D.pick(elite,boss,4)==boss)
assert(D.pick(elite,chest,4)==chest)
assert(D.isElite({enemyRank=4},4) and not D.isElite({enemyRank=1.9},4))
assert(not D.isElite({object=true,enemyRank=4},4))
boss.boss=false
assert(D.pick(boss,mob,2)==mob)
assert(D.pick(mob,boss,2)==mob)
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
assert(D.isBoss({class="Boss",enemyRank=4},9))
assert(D.isBoss({class="Vanguard",enemyRank=9},9))
assert(not D.isBoss({object=true,enemyRank=9},9))
assert(not D.isBoss({class="Marksman",enemyRank=1},9))
assert(c.BossPriority and c.AutoGuards)
assert(not Config.read({BossPriority=false}).BossPriority)
assert(Config.read({WaitForBossGuard=true,BossGuardMinHP="1m"}).BossPriority)
