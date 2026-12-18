-- Use the same dependency injection as the standalone test harness.
local D=require("../src/Defense")
local votes,waves,picks=0,0,0
local results={SetVote=function(v) assert(v=="retry"); votes+=1 end}
local g={DefenseWaveNumber=25,DefenseLives=0,DefenseMaxLives=20}
local network={
    Defense_RequestNextWave={FireServer=function(_,n)assert(n==1);waves+=1 end},
    Defense_PickCard={FireServer=function(_,id,wave,card)assert(id=="run2" and wave==5 and card=="frenzy");picks+=1 end},
}
local v={defense=true,defenseRetry=true,defenseCards=true,defenseWaves=true}
local d=D.new({results=results,globals=g,network=network,peek=function(x)return x end,serverTime=function()return 500 end})
local run={snapshot={status="defeat"}}
d:update(v,10,run,false)
d:update(v,13,run,false)
assert(votes==0)
results.HasMatchResults=true
d:update(v,14,run,false)
d:update(v,24,run,false)
assert(votes==1)
d:reset()
run.snapshot=nil
g.DefenseLives=20
g.DefenseWaveNumber=1
g.DefenseNextWaveAvailableAt=499
local _,ended=d:update(v,25,run,true)
assert(not ended and waves==0)
d:update(v,26,run,false)
d:update(v,27,run,false)
assert(waves==1)
g.DefenseWaveNumber=5
g.DefenseOffer={wave=5,runId="run2",choices={"frenzy","fortitude"}}
d:update(v,30,run,false)
assert(picks==1)
results.Outcome="defeat"
d:update(v,33,run,false)
d:update(v,36,run,false)
assert(votes==2)
