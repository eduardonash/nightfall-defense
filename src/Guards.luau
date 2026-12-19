local Guards={}
function Guards.choose(ids,posts,cap,pressure,legal)
    local counts={center=0,left=0,right=0}
    local total=0
    for _,post in pairs(posts) do
        total+=1
        if counts[post.lane] then counts[post.lane]+=1 end
    end
    if total>=cap then return end
    for _,uid in ipairs(ids) do
        if posts[uid] then continue end
        local best
        for _,lane in ipairs({"center","left","right"}) do
            if not legal(posts,cap,uid,lane) then continue end
            if not best or counts[lane]<counts[best] or counts[lane]==counts[best] and pressure[lane]>pressure[best] then best=lane end
        end
        if best then return uid,best end
    end
end

function Guards.new(r,peek,network,connect,state)
    local services=r.Client.services
    local controls=require(services.ClientUIService.DefenseControls)
    local lobby=require(services.ClientLobbyService)
    local data=require(services.ClientDataService).Fusion
    local globals=require(services.ClientUIService.UIGlobals)
    local rules=require(r.Config.DefenseMode.Outposts)
    local boons=require(r.Config.DefenseMode.Boons)
    local ranking=require(r.Shared.ChampionRanking)
    local self={}
    local runId,reserves,posts,pending,nextAt,visit
    local function reset(id)
        if id and id==runId then return end
        runId,reserves,posts,pending,nextAt=id,nil,{},nil,0
        visit=nil
        state.guardStatus="Waiting for reserves"
    end
    reset()
    connect(network.Gamemode_RunReset.OnClientEvent,reset)
    connect(network.Defense_Reserves.OnClientEvent,function(ids,id)
        reset(id)
        reserves=ids
    end)
    connect(network.Defense_Posts.OnClientEvent,function(value)
        posts=value
        if pending and posts[pending] then pending=nil end
    end)
    function self:step(now,snapshot,enemy,character)
        if visit then
            local v=visit
            local nearby=v.character==character and (character:GetPivot().Position-v.point).Magnitude<rules.PROMPT_REACH
            if nearby and not v.sent and not posts[v.uid] and rules.canAssign(posts,v.cap,v.uid,v.lane) then
                v.sent=true
                network.Defense_Assign:FireServer(runId,v.uid,v.lane,nil)
                return true
            end
            visit=nil
            if nearby and not enemy then character:PivotTo(v.origin) end
            return false
        end
        if now<nextAt then return end
        nextAt=now+1
        local offer=peek(globals.DefenseOffer)
        runId=runId or (snapshot and snapshot.runId) or (offer and offer.runId)
        if not runId then state.guardStatus="Waiting for run ID";return end
        local ids=reserves or peek(lobby.DefenseReserves) or {}
        local champions=peek(data.Champions) or {}
        local active=peek(controls.Guards) or {}
        local cap=boons.capacity(peek(globals.DefenseCardsTaken) or {})
        state.guardStatus=string.format("Guards %d/%d",#active,cap)
        if #active>=cap then return end
        local pool={}
        for _,uid in ipairs(ids) do
            if not posts[uid] and not table.find(active,uid) then pool[uid]=champions[uid] end
        end
        if not next(pool) then return end
        local pressure={center=0,left=0,right=0}
        local map=r:FindFirstChild("GamemodeState")
        if enemy and not enemy.chest and map then
            for lane in pairs(pressure) do
                local point=map:GetAttribute("DefensePost_"..lane)
                if typeof(point)=="Vector3" then pressure[lane]=1/(1+(enemy.pos-point).Magnitude) end
            end
        end
        local ranked=ranking.pickBest(pool,rules.MAX_RESERVES,{})
        local uid,lane=Guards.choose(ranked,posts,cap,pressure,rules.canAssign)
        if not uid then return end
        local point=map and map:GetAttribute("DefensePost_"..lane)
        if typeof(point)~="Vector3" then return end
        nextAt=now+(pending==uid and 10 or 3)
        pending=uid
        state.guardStatus="Assigning guard to "..lane
        visit={uid=uid,lane=lane,cap=cap,character=character,point=point,origin=character:GetPivot()}
        character:PivotTo(CFrame.new(point+Vector3.new(0,3,0)))
        return true
    end
    return self
end
return Guards
