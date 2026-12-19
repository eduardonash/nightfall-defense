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

function Session.newGate()
    return {seen={},count=0}
end

function Session.observe(gate,id)
    if not gate.seen[id] then
        gate.seen[id]=true
        gate.count+=1
    end
end

function Session.confirm(gate,gems,alive,now)
    if not gems or not gate.before or gate.count<2 or alive or gems-gate.before<10000 then
        gate.clearAt=nil
        return false
    end
    gate.clearAt=gate.clearAt or now
    return now-gate.clearAt>=0.65
end
return Session
