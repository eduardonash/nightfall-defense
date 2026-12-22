local F=require("../src/Farm")
local S=require("../src/Session")
local C=require("../src/Config")
local areas={
    CITY_ID="hub",
    getTravelAreaIds=function()return {"hub","ant","desert","closed"} end,
    isWorldReleased=function(id)return id~="closed" end,
    getAreaName=function(id)return id=="ant" and "Ant Invasion" or "Desert Race" end,
}
assert(F.destination("OFF",areas)==nil)
assert(F.destination("Ant_Invasion",areas)=="ant")
assert(F.destination("Desert Runner",areas)=="desert")
assert(F.destination("closed",areas)==false and F.destination("hub",areas)==false)
local config=C.read({})
assert(config.FarmAfterDailyRuns=="Off")
assert(S.route(config,0,nil)=="defense")
for _,stop in {true,false} do
    config.StopAfterDailyRuns=stop
    assert(S.route(config,nil,"ant")=="wait")
    assert(S.route(config,0,"ant")=="farm")
    assert(S.route(config,0,false)=="farm")
    assert(S.route(config,20,"ant")=="defense")
    assert(S.route(config,1,"ant")=="defense")
    assert(S.route(config,0,nil)==(stop and "pause" or "defense"))
end
local function group(distance)
    return {centroid=setmetatable({},{__sub=function()return {Magnitude=distance} end})}
end
local groups={group(10),group(1600),group(1800)}
local sizes={2,5,5}
local function pick(current,skip)
    return F.pick(groups,current,skip,0,function(id)return sizes[id] end)
end
assert(pick().id==2 and pick(nil,2).id==3)
sizes[2]=1
assert(pick(2).id==2)
sizes[2]=0
assert(pick(2).id==3)
sizes={0,0,0}
assert(pick()==nil)
