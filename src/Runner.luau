local env=getgenv()
local Config=embedded.Config()
local old=env.NightfallDefense
if type(env.DefenseConfig)=="table" and env.DefenseConfig.Enabled==false then
    if old and old.stop then old.stop() end
    return old
end
local notice=env.DefenseConfig and env.DefenseConfig.ReconnectNotice
if notice then env.DefenseConfig.ReconnectNotice=nil end
local config=Config.read(env.DefenseConfig)
embedded.Reconnect().validate(config)
if not game:IsLoaded() then game.Loaded:Wait() end
assert(game.GameId==10778033190,"Nightfall Defense requires Anime Champions X")
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local runService=game:GetService("RunService")
local R=game:GetService("ReplicatedStorage")
local services=R.Client.services
local peek=require(R.Packages.Fusion).peek
local data=require(services.ClientDataService)
local globals=require(services.ClientUIService.UIGlobals)
local lobby=require(services.ClientLobbyService)
local party=require(R.Shared.PartyRules)
local transition=require(services.ClientTeleportTransitionService)
local network=require(R.Network)
local world=require(R.Shared.ecs.world)
local C=require(R.Shared.Components)
local packs=require(R.Shared.combat.Packs)
local teams=require(R.Shared.utils.TeamUtils)
local focus=require(R.Client.HostileFocus)
local replicator=require(R.Client.replicator)
local range=require(R.Config.CombatConfig).ATTACK_ORDER.MAX_DISTANCE
local abilities=require(services.ClientChampionAbilityService)
local roster=require(services.ClientRosterService)
local guard=embedded.AbilityGuard()
local Defense=embedded.Defense()
local report
local results=require(services.ClientMatchResultsService)
local defense=Defense.new({peek=peek,globals=globals,network=network,
    leave=function()
        return transition.Depart({
            kind="leave",
            uncovered=#Players:GetPlayers()==1 and peek(globals.StageForfeitEndsRun)==true,
            send=function(ticket)
                network.MatchResults_LeaveRun:FireServer(ticket)
                report("Forfeit requested")
            end,
        })
    end,
    results=results,serverTime=function() return workspace:GetServerTimeNow() end})
local deadline=os.clock()+45
while (peek(data.Status)~="ready" or not peek(globals.GamemodeId)) and os.clock()<deadline do task.wait(.05) end
assert(peek(data.Status)=="ready","Waiting for player data. Reload Defense once ready.")
local mode=peek(globals.GamemodeId)
assert(mode=="overworld" or mode=="defense","Leave your current activity before starting Defense")
local parent=player:WaitForChild("PlayerGui")
if env.NightfallRunner and env.NightfallRunner.stop then env.NightfallRunner.stop("Starting Defense") end
if env.AnimeChampionsDashboard and env.AnimeChampionsDashboard.unload then env.AnimeChampionsDashboard.unload() end
local state={version="1.0.14",status="Starting",stopped=false,paused=config.StartPaused,hidden=false,
    started=os.clock(),wave=0,best=0,runs=0,cards=0,enemies=0,gains={0,0,0}}
env.NightfallDefense=state
env.NightfallRunner=state -- shared handoff lets the Hub and Raid Runner stop this script
local links={}
local function connect(signal,fn) table.insert(links,signal:Connect(fn)) end
local view,performance,guards
local renderingOff=false
local function showOverlay(hidden)
    if hidden and not renderingOff then renderingOff=pcall(runService.Set3dRenderingEnabled,runService,false)
    elseif not hidden and renderingOff then
        if pcall(runService.Set3dRenderingEnabled,runService,true) then renderingOff=false end
    end
    state.hidden=hidden
    view.update()
end
function state.stop(reason)
    if state.stopped then return end
    state.stopped=true
    if state.reconnect then state.reconnect:close() end
    state.status=reason or "Stopped"
    for _,link in ipairs(links) do link:Disconnect() end
    if renderingOff then pcall(runService.Set3dRenderingEnabled,runService,true) end
    if view then view.destroy() end
    if performance then performance:destroy() end
end
local options={defense=true,forfeitWave=config.ForfeitWave,defenseCards=config.AutoPickCards,cardConfig=config,
    defenseWaves=config.AutoNextWave,defenseRetry=config.AutoRetry}
local run={}
local target,since,lastOrder,nextTick=nil,0,-10,0
local lobbyDeadlines,finished,queued={},false,false
local queue=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
local ids={"defense_crystals","gems","gold"}
local Session=embedded.Session()
local function wall() return DateTime.now().UnixTimestampMillis/1000 end
local saved=env.NightfallDefenseSession
env.NightfallDefenseSession=nil
local baseline=Session.restore(state,config.PreserveSessionStats and saved,os.clock(),wall())
local gate=Session.newGate()
local required=Session.requiredChests(config)
local rewards=require(R.Shared.DefenseGemRuns)
local quests=require(R.Config.Quests)
local repeatValue=rewards.chestGems("repeat",2500)
local Farm=embedded.Farm()
local areas=require(R.Config.OverworldMode)
local destination=Farm.destination(config.FarmAfterDailyRuns,areas)
local nextReturn,nextTravel,skipUntil,skipPack=0,0,0,nil
local function refreshDaily()
    local counter=data.Fusion.DefenseGemRuns
    local daily=counter and peek(counter)
    local day=quests.dailyCurrentDay(workspace:GetServerTimeNow())
    state.dailyLeft=daily and rewards.left(daily,day) or nil
    return Session.route(config,state.dailyLeft,destination)
end
local function dailyHold()
    if state.dailyLeft==0 then
        state.paused=true
        state.status="Daily full rewards complete"
    else
        state.status="Checking daily rewards"
    end
end
local function stats()
    local items=peek(data.Fusion.Items)
    if not items then return end
    for i,id in ipairs(ids) do
        local n=items[id] or 0
        baseline[i]=baseline[i] or n
        state.gains[i]=n-baseline[i]
    end
end
stats()
local webhook=embedded.Webhook().new(state,config.WebhookURL,request or http_request or (syn and syn.request),
    game:GetService("HttpService"),task.spawn,task.wait)
webhook:reset(os.clock())
report=function(outcome)
    if not finished then state.runs+=1;finished=true end
    stats()
    webhook:report(outcome,os.clock())
end
local function reset()
    gate=Session.newGate()
    stats()
    webhook:reset(os.clock())
    run.snapshot=nil
    target=nil
    since,lastOrder=0,-10
    state.wave,state.cards,state.enemies=0,0,0
    state.lives=nil
    finished=false
    defense:reset()
end
local function pause()
    state.paused=not state.paused
    target=nil
    nextTick=0
    view.update()
end
local function enter(now)
    if not config.AutoEnter then state.status="Join Defense to begin"; return end
    nextTick=now+0.1
    local current=peek(lobby.CurrentLobby)
    if not current and now<(lobbyDeadlines.enter or 0) then return end
    local unlocked=not current and party.chooseDefense(peek(data.Fusion.ClearedBosses))
    local action=Defense.lobbyAction(lobbyDeadlines,now,current,peek(lobby.IsReady),peek(lobby.ReadyStatus),unlocked)
    if not action then return end
    if action=="enter" then
        state.status="Starting solo Defense"
        network.Lobby_SetChosenDefense:FireServer(nil)
    elseif action=="ready" then
        state.status="Ready for Defense"
        lobby.ToggleReady()
    elseif action=="locked" then state.status="Unlock Defense by reaching Curse City"
    elseif action=="other" then state.status="Waiting for a Defense lobby"
    else state.status="Waiting for party" end
end
local defs=require(R.Shared.CharacterDefs)
local function findPack(root)
    local entity
    for id,owner in world:query(C.Player) do if owner==player then entity=id;break end end
    if not entity then return nil,false end
    local maps=workspace:FindFirstChild("Maps")
    local goal=Defense.crystal(maps and maps:FindFirstChild("primary"))
    local best
    state.enemies=0
    local groups=packs.activeSummaries()
    for id,summary in pairs(groups) do
        if not summary.centroid or world:get(id,C.PackWorld)~=nil then continue end
        local first,count=nil,0
        local boss,elite=false,false
        for _,unit in ipairs(summary.members) do
            local hp=world:get(unit,C.CurrentHealth)
            if (hp==nil or hp>0) and world:has(unit,C.Targetable) and not world:has(unit,C.Sealed)
                and not world:has(unit,C.OtherWorld) and teams.areEntitiesHostile(entity,unit) then
                first=first or unit
                if config.BossPriority and not boss then
                    local kind=world:get(unit,C.Character)
                    local def=kind and defs.get(kind)
                    local ranks=defs.ENEMY_RANK_LADDER
                    if Defense.isBoss(def,ranks.champion.powerRank) then
                        boss,elite=true,false
                        first=unit
                    elseif not elite and Defense.isElite(def,ranks.elite.powerRank) then
                        elite=true
                        first=unit
                    end
                end
                count+=1
            end
        end
        if not first then continue end
        local kind=world:get(first,C.Character)
        local chest=kind=="defense_gem_chest"
        if chest and not config.CollectGemChests and not (required and state.wave==config.ForfeitWave) then continue end
        if not chest then state.enemies+=count end
        local pos=summary.centroid
        local distance=(pos-root.Position).Magnitude
        best=Defense.pick(best,{id=id,pos=pos,distance=distance,chest=chest,boss=boss,elite=elite,
            label=world:get(first,C.DisplayName) or tostring(kind),
            threat=goal and (pos-goal).Magnitude or distance},target)
    end
    return best,true
end
local function fight(enemy,root,character,now,farming)
    if target~=enemy.id then target,since=enemy.id,now end
    state.status=farming and ("Farming a group of "..enemy.count) or (enemy.chest and "Collecting " or "Defending against ")..enemy.label
    local engaged=focus.resolve()
    if engaged and next(engaged.packSet) and guard.allows(config,target,engaged,world,C,packs) then
        for slot,uid in ipairs(peek(roster.ActiveRoster) or {}) do
            if abilities.IsReady(uid) then abilities.ActivateBySlotIndex(slot) end
        end
    end
    if enemy.distance>12 then
        local checkAt=not farming and Defense.settle(enemy.distance,since,now,lastOrder)
        character:PivotTo(CFrame.lookAt(enemy.pos+Vector3.new(0,3,8),enemy.pos))
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        if checkAt then nextTick=checkAt;return end
    end
    if (enemy.pos-root.Position).Magnitude<=range and now-lastOrder>=1 and not (engaged and engaged.packSet[target]) then
        local server=replicator:get_server_entity(target)
        if server then network.EngagePack:FireServer(server);lastOrder=now end
    end
end
local farmApi={player=player,world=world,C=C,packs=packs,teams=teams,defs=defs}
local function farm(now)
    state.farmName=destination and areas.getAreaName(destination) or "World farming"
    if not destination then state.status="Unknown farm world";return end
    local cleared=peek(data.Fusion.ClearedBosses)
    if not cleared then state.status="Checking world unlocks";return end
    if not areas.isWorldUnlocked(cleared,destination) then state.status="Farm world is locked";return end
    if player:GetAttribute("OverworldWorldId")~=destination then
        target=nil
        state.status="Traveling to "..state.farmName
        if now>=nextTravel then
            nextTravel=now+12
            require(services.ClientOverworldTravelService).Travel(destination)
        end
        return
    end
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health<=0 then target=nil;state.status="Waiting for character";return end
    if target and now-since>=90 then
        skipPack,skipUntil,target=target,now+5,nil
        network.RetreatUnits:FireServer()
    end
    local enemy=Farm.selectPack(farmApi,destination,target,now<skipUntil and skipPack or nil,root.Position)
    if not enemy then target=nil;state.status="Waiting for enemy groups";return end
    fight(enemy,root,character,now,true)
end
local function tick(now)
    local route=refreshDaily()
    local canStart=route=="defense"
    if state.paused then return end
    if peek(transition.Active) then state.status="Traveling";return end
    local active=peek(globals.GamemodeId)
    if active=="overworld" then
        if route=="farm" then farm(now);return end
        if state.farmName then
            state.farmName,target,skipPack=nil,nil,nil
            network.RetreatUnits:FireServer()
        end
        if canStart then enter(now) else dailyHold() end
        return
    end
    options.defenseRetry=config.AutoRetry and canStart
    if active~="defense" then state.status="Waiting for Defense";return end
    local wave=peek(globals.DefenseWaveNumber) or 0
    if finished and wave>0 and wave<state.wave and (peek(globals.DefenseLives) or 0)>0 then reset() end
    state.wave=wave
    state.best=math.max(wave,state.best)
    state.lives=peek(globals.DefenseLives)
    state.cap=peek(globals.DefenseMaxLives)
    options.taken=peek(globals.DefenseCardsTaken) or {}
    state.cards=#options.taken
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local best,ready
    if root and humanoid and humanoid.Health>0 then best,ready=findPack(root) end
    local pending=required and wave>=config.ForfeitWave and not gate.paid
    if pending then
        local items=peek(data.Fusion.Items)
        local gems=items and items.gems
        local alive=false
        if wave==config.ForfeitWave then
            gate.started=gate.started or now
            gate.before=gate.before or gems
            for _,group in pairs(packs.activeSummaries()) do
                for _,unit in ipairs(group.members) do
                    if world:get(unit,C.Character)=="defense_gem_chest" and (world:get(unit,C.CurrentHealth) or 1)>0 then
                        Session.observe(gate,unit)
                        alive=true
                    end
                end
            end
        end
        gate.paid=wave==config.ForfeitWave and Session.confirm(gate,gems,alive,now,required,repeatValue)
        pending=not gate.paid
    end
    options.forfeitWave=pending and 0 or config.ForfeitWave
    local label,ended,leaving=defense:update(options,now,run,(pending and wave==config.ForfeitWave and now-gate.started<60) or not ready or best~=nil)
    state.lastAction=defense.last
    if guards and ready and not ended and not leaving and (state.lives or 0)>0 then
        local ok,err=pcall(guards.step,guards,now,run.snapshot,best,character)
        if ok and err then state.status=state.guardStatus;nextTick=now+.25;return end
        if not ok then state.guardError=tostring(err);state.guardStatus="Guards unavailable";guards=nil end
    end
    if leaving then
        target=nil
        state.status="Forfeiting at wave "..wave
    elseif ended then
        if not finished then
            finished=true
            state.runs+=1
            local outcome=peek(results.Outcome) or (run.snapshot and run.snapshot.status)
            report(outcome=="victory" and "Victory" or "Defeat")
        end
        state.status=options.defenseRetry and "Retrying Defense" or "Run finished"
        if route=="farm" then
            state.status="Returning to farm"
            if now>=nextReturn and peek(results.HasMatchResults) then
                nextReturn=now+12
                results.SetVote("lobby")
            end
        elseif not canStart then dailyHold() end
        target=nil
    elseif not ready then state.status="Waiting for character"
    elseif pending and wave==config.ForfeitWave and now-gate.started<60 and not (best and best.chest) then
        target=nil
        state.status=gate.count<required and ("Gem Chests seen "..gate.count.."/"..required) or "Confirming chest payouts"
    elseif best then fight(best,root,character,now)
    else target=nil;state.status=label:match(".* | (.+)$") or "Waiting for enemies" end
end
local function init()
    view=embedded.Overlay().new(parent,state,function()showOverlay(not state.hidden)end,pause,function()state.stop()end)
    stats()
    showOverlay(config.BlackScreenOverlay)
    performance=embedded.Performance().new(config,{world=workspace,lighting=game:GetService("Lighting"),players=Players,terrain=workspace:FindFirstChildOfClass("Terrain")},{
        setFPS=setfpscap or env.set_fps_cap,getFPS=getfpscap or env.get_fps_cap,
        meshPerformance=Enum.RenderFidelity.Performance,smooth=Enum.Material.SmoothPlastic,pause=task.wait,
        quality=function()return settings().Rendering,Enum.QualityLevel.Level01 end,
    })
    if config.AutoGuards then
        local ok,result=pcall(embedded.Guards().new,R,peek,network,connect,state)
        if ok then guards=result else state.guardError=tostring(result);state.guardStatus="Guards unavailable" end
    end
    connect(network.MatchResults_Snapshot.OnClientEvent,function(value)run.snapshot=value end)
    connect(network.Gamemode_RunReset.OnClientEvent,reset)
    if type(queue)=="function" then
        local function prepare(rejoining)
            if state.stopped or state.paused then return false end
            if queued then return true end
            local resume=table.clone(config)
            resume.StartPaused=false
            resume.BlackScreenOverlay=state.hidden
            if rejoining then resume.ReconnectNotice=true end
            stats()
            local checkpoint=config.PreserveSessionStats and Session.save(state,baseline,os.clock()-state.started,wall())
            local ok,result=pcall(queue,Config.queue(resume,game:GetService("HttpService"),game.GameId,checkpoint))
            queued=ok and result~=false
            if not queued then warn("Reload Nightfall Defense after teleport") end
            return queued
        end
        connect(player.OnTeleport,function(phase)
            if phase==Enum.TeleportState.Failed then queued=false;return end
            if phase==Enum.TeleportState.Started or phase==Enum.TeleportState.InProgress then prepare(false) end
        end)
        state.reconnect=embedded.Reconnect().watch(config,player,function() return prepare(true) end,function() return not state.paused end)
    elseif mode=="overworld" then state.warning="Reload Defense after teleport" end
    local idle=embedded.IdleMonitor().new(function()
        local user=game:GetService("VirtualUser")
        user:CaptureController()
        user:ClickButton2(workspace.CurrentCamera.ViewportSize/2,workspace.CurrentCamera.CFrame)
    end,function()
        game:GetService("UserInputService"):CreateVirtualInput():SendMouseDelta(Vector2.new(1,0))
    end)
    connect(player.Idled,function(seconds)state.warning=idle:handle(seconds,os.clock())end)
    local failures,nextDisplay,busy=0,0,false
    connect(runService.Heartbeat,function()
        if state.stopped or busy then return end
        busy=true
        local now=os.clock()
        local ok,err=pcall(function()
            if env.DefenseConfig and env.DefenseConfig.Enabled==false then state.stop();return end
            if state.reconnect and state.reconnect.due then
                state.status=state.reconnect.status
                return
            end
            performance:step()
            if now<nextTick then return end
            nextTick=now+.4
            tick(now)
            if now>=nextDisplay then stats();view.update();nextDisplay=now+1 end
            failures=0
        end)
        if not ok then
            failures+=1
            state.lastError=tostring(err)
            nextTick=now+2
            if failures>=4 then warn(state.lastError);state.stop("Repeated errors") end
        end
        busy=false
    end)
end
local ok,err=pcall(init)
if not ok then state.stop("Startup failed");error(err) end
if notice then embedded.Reconnect().notify(config.WebhookURL,"Nightfall Defense") end
return state
