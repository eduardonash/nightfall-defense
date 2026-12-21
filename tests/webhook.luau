local W=require("../src/Webhook")
local state={started=0,gains={0,0,0},wave=24,cap=20,lives=8,cards=4,best=25}
local url="https://discord.com/api/webhooks/123/mock-token"
local calls,waited=0,0
local embed
local http={JSONEncode=function(_,body) embed=body.embeds[1];return "encoded" end,
    JSONDecode=function() return {retry_after=2} end}
local function send(req)
    assert(req.Url==url and req.Method=="POST" and req.Body=="encoded")
    calls+=1
    return {StatusCode=calls==1 and 429 or 204}
end
local function make(dest,fn)
    return W.new(state,dest,fn,http,function(cb)cb()end,function(t)waited+=t end)
end
for _,dest in ipairs({"","https://discord.com.evil/api/webhooks/123/mock-token","http://discord.com/api/webhooks/123/mock-token"}) do
    make(dest,send):report("Victory",5)
end
assert(calls==0)
local w=make(url,send)
state.gains[1]=42
w:report("Forfeit requested",120)
assert(calls==2 and waited==2 and state.webhookStatus=="Sent")
assert(embed.title:find("Wave 24") and embed.fields[1].value:find("+42",1,true))
w:report("Defeat",122)
assert(calls==2)
w:reset(123)
state.gains[1]=50
w:report("Victory",180)
assert(calls==3 and embed.fields[1].value:find("+8",1,true))
make(url,function()error(url)end):report("Defeat",181)
assert(state.webhookStatus=="Send failed")
w:reset(181)
state.gains={-1000,21500,1234567}
w:report("Victory",1800)
assert(embed.fields[1].value:find("**-1,050**",1,true))
assert(embed.fields[2].value:find("**+21,500**",1,true))
assert(embed.fields[3].value:find("**+1,234,567**",1,true))
assert(embed.fields[3].value:find("1,234,567 session",1,true))
assert(embed.fields[3].value:find("~2,469,134/h",1,true))
