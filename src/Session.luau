local Session={}

function Session.save(state,baseline,elapsed,wall)
    return {baseline=table.clone(baseline),elapsed=elapsed,wall=wall,runs=state.runs,best=state.best}
end

function Session.restore(state,saved,now,wall)
    if not saved then return {} end
    state.started=now-saved.elapsed-math.max(0,wall-saved.wall)
    state.runs,state.best=saved.runs,saved.best
    return saved.baseline
end

function Session.canStart(stopAfterDailyRuns,left)
    return not stopAfterDailyRuns or (left~=nil and left>0)
end

function Session.route(config,left,destination)
    if Session.canStart(config.StopAfterDailyRuns or destination~=nil,left) then return "defense" end
    if left==nil then return "wait" end
    return destination~=nil and "farm" or "pause"
end

function Session.requiredChests(config)
    if not config.CollectChestsBeforeForfeit then return nil end
    if config.ForfeitWave==25 then return 3 end
    if config.ForfeitWave==20 then return 2 end
end

function Session.newGate()
    return {seen={},count=0}
end

function Session.observe(gate,id)
    if not gate.seen[id] then
        gate.seen[id]=true
        gate.count+=1
    end
end

function Session.confirm(gate,gems,alive,now,required,repeatValue)
    -- Check complete batches even when several payouts replicate in one update.
    -- A single full chest exceeds the entire repeat batch, so never use >= repeat.
    local gain=gems and gate.before and gems-gate.before
    local paid=gain==required*2500 or gain==required*repeatValue
    if gate.count<required or alive or not paid then
        gate.clearAt=nil
        return false
    end
    gate.clearAt=gate.clearAt or now
    return now-gate.clearAt>=0.65
end
return Session
