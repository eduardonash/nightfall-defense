local C=require("../src/Config")
local D=require("../src/Defense")
local c=C.read({})
local function pick(config,taken,choices)
    local offer={runId="run",wave=5,choices=choices or {"finisher","quickcast","might","frenzy"}}
    local action,id=D.action({defense=true,defenseCards=true,cardConfig=config,taken=taken},5,offer)
    assert(action=="card")
    return id
end
local taken={}
for _,id in ipairs({"might","frenzy","quickcast","finisher","might","might"}) do
    assert(pick(c,taken)==id)
    table.insert(taken,id)
end
assert(pick(c,{"might"},{"fortitude","might"})=="might")
assert(pick(c,{"might","might"},{"quickcast","might"})=="quickcast")
assert(pick(c,{"might"},{"frenzy","might"})=="frenzy")
assert(pick(c,{})=="might")
assert(pick(C.read({CardStrategy="Priority"}),{"might"})=="might")
assert(pick(C.read({PreferredCard="Quickcast"}),{})=="quickcast")
local custom=C.read({CollectFirst={"Finisher"},CardPriority={"FRENZY","Might"}})
assert(pick(custom,{})=="finisher")
assert(pick(C.read(custom),{"finisher"})=="frenzy")
assert(not pcall(C.read,{CollectFirst={"unknown"}}))
