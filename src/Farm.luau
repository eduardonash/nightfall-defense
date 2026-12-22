local Farm={}

local function key(name)
    return (name:lower():gsub("[%W_]",""))
end

function Farm.destination(name,areas)
    local wanted=key(name)
    if wanted=="" or wanted=="off" then return nil end
    if wanted=="desertrunner" then wanted="desertrace" end
    for _,id in ipairs(areas.getTravelAreaIds()) do
        if id~=areas.CITY_ID and areas.isWorldReleased(id)
            and (key(id)==wanted or key(areas.getAreaName(id))==wanted) then return id end
    end
    return false -- invalid selection, never silently farm another world
end

function Farm.pick(groups,current,skip,position,count)
    local best
    for id,group in pairs(groups) do
        if id==skip or not group.centroid then continue end
        local n=count(id,group)
        if n<=0 then continue end
        local distance=(group.centroid-position).Magnitude
        local candidate={id=id,pos=group.centroid,distance=distance,count=n}
        if id==current then return candidate end
        if not best or n>best.count or (n==best.count and distance<best.distance) then
            best=candidate
        end
    end
    return best
end

function Farm.selectPack(api,area,current,skip,position)
    local world,C=api.world,api.C
    local entity
    for id,owner in world:query(C.Player) do
        if owner==api.player then entity=id;break end
    end
    if not entity then return end
    return Farm.pick(api.packs.activeSummaries(),current,skip,position,function(id,group)
        if world:get(id,C.PackWorld)~=area then return 0 end
        local count=0
        for _,unit in ipairs(group.members) do
            if (world:get(unit,C.CurrentHealth) or 1)<=0 or not world:has(unit,C.Targetable)
                or world:has(unit,C.Sealed) or world:has(unit,C.OtherWorld)
                or not api.teams.areEntitiesHostile(entity,unit) then continue end
            local kind=world:get(unit,C.Character)
            local def=kind and api.defs.get(kind)
            if world:has(unit,C.OverworldBoss) or (kind and api.defs.isBoss(kind))
                or (def and (def.object or def.class=="Boss")) then return 0 end
            count+=1
        end
        return count
    end)
end

return Farm
