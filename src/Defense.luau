local Defense = {}
local priority = {"might","frenzy","finisher","quickcast","fortitude","reinforcements"}

function Defense.card(offer, preferred, config, taken)
    if not offer or offer.chosen or not offer.runId or not offer.wave or not offer.choices then return end
    if config then
        local first=config.CardStrategy=="adaptive" and config.CollectFirst
        for _,id in ipairs(config.CardPriority) do
            if first and table.find(first,id) and not table.find(taken or {},id) and table.find(offer.choices,id) then
                return id
            end
        end
        for _,id in ipairs(config.CardPriority) do
            if table.find(offer.choices,id) then return id end
        end
        return offer.choices[1]
    end
    if preferred and table.find(offer.choices,preferred) then return preferred end
    for _,id in ipairs(priority) do
        if table.find(offer.choices,id) then return id end
    end
    return offer.choices[1]
end

function Defense.action(v, wave, offer, available, now, outcome, occupied)
    if not v.defense then return end
    if outcome=="victory" or outcome=="defeat" then
        if v.defenseRetry then return "retry" end
        return
    end
    if (v.forfeitWave or 0)>0 and wave and wave>=v.forfeitWave then return "forfeit" end
    if offer and not offer.chosen then
        if v.defenseCards then
            local card=Defense.card(offer,v.defensePreferred,v.cardConfig,v.taken)
            if card then return "card",card end
        end
        return
    end
    if not occupied and v.defenseWaves and wave and wave>0 and available and available>0 and now>=available then return "wave" end
end

-- Let the server receive a long move before ordering a newly selected pack.
-- Re-evaluate on the normal combat path so stale targets never get delayed orders.
function Defense.settle(distance, selectedAt, now, lastOrder)
    if distance > 40 and selectedAt == now then
        return math.min(now + 0.4, math.max(now + 0.15, lastOrder + 1))
    end
end

function Defense.crystal(map)
    local lanes=map and map:FindFirstChild("Lanes")
    local bridge=lanes and lanes:FindFirstChild("Bridge")
    local goal=bridge and bridge:FindFirstChild("2")
    return goal and goal.Position
end

function Defense.isBoss(def,championRank)
    return def and not def.object and (def.class=="Boss" or (def.enemyRank or 0)>=championRank)
end

function Defense.isElite(def,eliteRank)
    return def and not def.object and (def.enemyRank or 0)==eliteRank
end

function Defense.pick(best, candidate, current)
    if not best then return candidate end
    if candidate.chest ~= best.chest then return candidate.chest and candidate or best end
    if candidate.boss ~= best.boss then return candidate.boss and candidate or best end
    if candidate.elite ~= best.elite then return candidate.elite and candidate or best end
    if candidate.threat ~= best.threat then return candidate.threat < best.threat and candidate or best end
    if best.id==current then return best end
    if candidate.id==current then return candidate end
    if candidate.distance < best.distance then return candidate end
    return best
end

function Defense.lobby(lobby, ready, readyState, unlocked)
    if not lobby then
        if unlocked then return "enter" end
        return "locked"
    end
    if lobby.gamemodeId ~= "defense" then return "other" end
    if lobby.state=="selecting" and not ready and readyState and (not readyState.why_not or readyState.why_not=="") then return "ready" end
    return "wait"
end

-- Lobby creation and Ready are distinct actions. Only throttle repeats.
function Defense.lobbyAction(deadlines,now,current,ready,status,unlocked)
    local action=Defense.lobby(current,ready,status,unlocked)
    if action=="enter" or action=="ready" then
        if now<(deadlines[action] or 0) then return nil end
        deadlines[action]=now+(action=="enter" and 10 or 5)
    end
    return action
end

function Defense.new(api)
    local peek,globals,results,network,serverTime=api.peek,api.globals,api.results,api.network,api.serverTime
    local self={}
    function self:reset()
        self.key=nil
        self.attempts=0
        self.nextAt=0
        self.finished=nil
        self.leaveAt=0
    end
    self:reset()
    function self:update(v,now,run,occupied)
        local wave=peek(globals.DefenseWaveNumber) or 0
        local lives=peek(globals.DefenseLives)
        local cap=peek(globals.DefenseMaxLives)
        local offer=peek(globals.DefenseOffer)
        local available=peek(globals.DefenseNextWaveAvailableAt)
        local time=serverTime()
        local outcome=peek(results.Outcome) or (run.snapshot and run.snapshot.status)
        local ended=outcome=="victory" or outcome=="defeat"
        local action,card=Defense.action(v,wave,offer,available,time,outcome,occupied)
        local label="Wave "..wave.." | Crystal "..(lives or "?").."/"..(cap or "?")
        if ended then
            self.finished=self.finished or now
            label..=action and " | Retry" or " | Finished"
        elseif offer and not offer.chosen then
            label..=" | "..(card or "Choose a card")
        elseif available and available>0 then
            label..=occupied and " | Clearing" or " | Next wave "..math.max(0,math.ceil(available-time)).."s"
        end
        if action=="forfeit" then
            if now>=self.leaveAt and peek(results.CanLeaveMatch) then
                self.leaveAt=now+10
                local accepted=api.leave()
                if accepted then self.last="forfeit/"..wave end
            end
            return label,false,true
        end
        if not action then self:reset(); return label,ended end
        local key=action.."/"..wave.."/"..tostring(offer and offer.runId)
        if key~=self.key then self.key=key; self.attempts=0; self.nextAt=0 end
        if now>=self.nextAt and self.attempts<3 then
            if action=="retry" and (now-self.finished<2 or not peek(results.HasMatchResults)) then return label,ended end
            self.attempts+=1
            self.nextAt=now+3
            if action=="card" then
                network.Defense_PickCard:FireServer(offer.runId,offer.wave,card)
            elseif action=="wave" then
                network.Defense_RequestNextWave:FireServer(wave)
            else
                results.SetVote("retry")
                self.nextAt=math.huge
            end
            self.last=action.."/"..(card or wave)
        end
        return label,ended
    end
    return self
end
return Defense
