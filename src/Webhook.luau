local Webhook={}
local rewards={"Defense Crystals","Gems","Gold"}
local colors={Victory=0x79E4BE,Defeat=0xFF8194,["Forfeit requested"]=0xFFB466}

local function amount(n,signed)
    local digits=string.format("%.0f",math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return (n<0 and "-" or signed and "+" or "")..digits
end

function Webhook.new(state,url,send,http,spawn,wait)
    local self={}
    local enabled=false
    if url=="" then state.webhookStatus="Off"
    elseif not (url:match("^https://discord%.com/api/webhooks/%d+/[%w_-]+$") or
        url:match("^https://discordapp%.com/api/webhooks/%d+/[%w_-]+$")) then
        state.webhookStatus="Invalid URL"
    elseif type(send)~="function" then state.webhookStatus="HTTP unavailable"
    else enabled=true; state.webhookStatus="Ready" end

    function self:reset(now)
        self.reported=false
        self.start=now
        self.before=table.clone(state.gains)
    end
    self:reset(state.started)

    function self:report(outcome,now)
        if not enabled or self.reported or state.stopped then return end
        self.reported=true
        local elapsed=math.max(1,math.floor(now-state.started))
        local duration=math.max(0,math.floor(now-self.start))
        local fields={}
        for i,name in ipairs(rewards) do
            local total=state.gains[i]
            table.insert(fields,{name=name,value=string.format("**%s** this run · %s session · ~%s/h",
                amount(total-self.before[i],true),amount(total),amount(total*3600/elapsed))})
        end
        local embed={
            title=string.format("Nightfall Defense · %s · Wave %d",outcome,state.wave),
            color=colors[outcome],
            description=string.format("Crystal %s/%s · %d upgrades · %dm %02ds",
                tostring(state.lives or "?"),tostring(state.cap or "?"),state.cards,duration//60,duration%60),
            fields=fields,
            footer={text=string.format("Best wave %d · Session %dm %02ds",state.best,elapsed//60,elapsed%60)},
        }
        state.webhookStatus="Sending"
        spawn(function()
            local ok,body=pcall(http.JSONEncode,http,{embeds={embed}})
            if not ok then state.webhookStatus="Encoding failed";return end
            for attempt=1,2 do
                if state.stopped then return end
                local sent,response=pcall(send,{Url=url,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
                local code=sent and type(response)=="table" and tonumber(response.StatusCode)
                if code and code>=200 and code<300 then state.webhookStatus="Sent";return end
                if code~=429 or attempt==2 then
                    state.webhookStatus=code and ("HTTP "..code) or "Send failed"
                    return
                end
                local decoded,payload=pcall(http.JSONDecode,http,response.Body)
                local delay=decoded and type(payload)=="table" and tonumber(payload.retry_after) or 3
                if delay>60 then state.webhookStatus="Rate limited";return end
                wait(math.max(1,delay))
            end
        end)
    end
    return self
end
return Webhook
