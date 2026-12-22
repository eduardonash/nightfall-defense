local Overlay={}
local function amount(n)
    return (string.format("%.0f",n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
function Overlay.new(parent, state, toggle, pause, stop)
    local gui=Instance.new("ScreenGui")
    gui.Name="NightfallDefense"
    gui.IgnoreGuiInset=true
    gui.ResetOnSpawn=false
    gui.DisplayOrder=1000000
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local function node(kind,parent,x,y,w,h,color)
        local o=Instance.new(kind)
        o.Size=UDim2.fromOffset(w,h)
        o.Position=UDim2.fromOffset(x,y)
        o.BorderSizePixel=0
        o.BackgroundTransparency=color and 0 or 1
        if color then o.BackgroundColor3=Color3.fromHex(color) end
        o.Parent=parent
        return o
    end
    local bg=node("Frame",gui,0,0,0,0,"070910")
    bg.Size=UDim2.fromScale(1,1)
    local panel=node("Frame",bg,0,0,410,362)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",panel)
    local function text(parent,x,y,w,h,size,color,value,button)
        local t=node(button and "TextButton" or "TextLabel",parent,x,y,w,h,button and "202636" or nil)
        t.Text=value
        t.TextColor3=Color3.fromHex(color)
        t.TextSize=size
        t.Font=Enum.Font.GothamMedium
        t.TextTruncate=Enum.TextTruncate.AtEnd
        if button then Instance.new("UICorner",t).CornerRadius=UDim.new(0,6) end
        return t
    end
    text(panel,0,0,410,30,21,"FFB466","Nightfall  ·  Defense")
    local wave=text(panel,0,43,410,40,29,"F2F5FF","Waiting for Defense")
    local lives=text(panel,0,87,410,24,15,"79E4BE","")
    local track=node("Frame",panel,45,119,320,6,"282E3D")
    local bar=node("Frame",track,0,0,320,6,"79E4BE")
    local status=text(panel,0,143,410,27,16,"80DFF2","Starting")
    local detail=text(panel,0,171,410,23,14,"C4AFFA","")
    local rows={}
    for i,name in ipairs({"Defense Crystals","Gems","Gold"}) do
        local y=210+(i-1)*30
        text(panel,45,y,170,26,15,"E0E7F8",name).TextXAlignment=Enum.TextXAlignment.Left
        rows[i]=text(panel,215,y,150,26,14,"AAC1DA","")
        rows[i].TextXAlignment=Enum.TextXAlignment.Right
    end
    local guards=text(panel,0,193,410,16,12,"79E4BE","")
    local footer=text(panel,0,319,410,27,14,"A9B3CB","")
    local controls=node("Frame",gui,-12,10,278,32)
    controls.AnchorPoint=Vector2.new(1,0)
    controls.Position=UDim2.new(1,-12,0,10)
    local view=text(controls,0,0,118,32,13,"F2F5FF","Show game",true)
    local start=text(controls,124,0,85,32,13,"79E4BE","Pause",true)
    local quit=text(controls,215,0,63,32,13,"FF9FA7","Stop",true)
    view.Activated:Connect(toggle)
    start.Activated:Connect(pause)
    quit.Activated:Connect(stop)
    local delivery=text(panel,0,344,410,18,12,"A9B3CB","")
    local function update()
        bg.Visible=state.hidden
        view.Text=state.hidden and "Show game" or "Hide game"
        start.Text=state.paused and "Start" or "Pause"
        if not state.hidden then return end
        local size=bg.AbsoluteSize
        scale.Scale=math.clamp(math.min(size.X/420,(size.Y-92)/362),.45,1.25)
        wave.Text=state.farmName or state.wave>0 and "Wave "..state.wave or "Defense lobby"
        local hp=state.lives or 0
        local cap=math.max(1,state.cap or 20)
        lives.Text=state.farmName and "Daily Defense complete" or state.lives and "Crystal  "..hp.." / "..cap or "Waiting for crystal"
        bar.Size=UDim2.fromScale(math.clamp(hp/cap,0,1),1)
        bar.BackgroundColor3=Color3.fromHex(hp/cap<=.25 and "FF8194" or "79E4BE")
        status.Text=state.paused and (state.dailyLeft==0 and "Paused - full rewards used" or "Paused") or state.status
        detail.Text=state.warning or state.farmName and "Overworld  |  Bigger groups first" or string.format("%d enemies   ·   %d upgrades   ·   Best wave %d",state.enemies,state.cards,state.best)
        local elapsed=math.floor(os.clock()-state.started)
        for i,row in ipairs(rows) do
            local n=state.gains[i]
            row.Text=amount(n).."   ·   "..amount(n*3600/math.max(1,elapsed)).."/h"
        end
        delivery.Text=state.webhookStatus~="Off" and ("Discord · "..state.webhookStatus) or ""
        guards.Text=state.guardStatus or ""
        footer.Text=string.format("%d runs   |   %s/20 full left   |   %02d:%02d:%02d",state.runs,
            tostring(state.dailyLeft or "?"),elapsed//3600,elapsed//60%60,elapsed%60)
    end
    gui.Parent=parent
    return {update=update,destroy=function()gui:Destroy()end}
end
return Overlay
