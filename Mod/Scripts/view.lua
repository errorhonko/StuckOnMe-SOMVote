local dir=...
local function valid(x) return x and x:IsValid() end
local items,worldId,viewport,shown={},nil,nil,0
local function remove()
    if valid(viewport) then
        for _,item in pairs(items) do
            if valid(item) then viewport:RemoveWidget(item) end
        end
    end
    items={};shown=0
end
local function widget(world,state)
    if valid(items[state]) then return items[state] end
    local library=StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    assert(valid(library),"KismetRenderingLibrary missing")
    local file=(dir.."art/"..state..".png"):gsub("\\","/")
    local texture=library:ImportFileAsTexture2D(world,file)
    assert(valid(texture),"texture missing: "..file)
    local cls=StaticFindObject("/Script/UMG.Image")
    assert(valid(cls),"UMG.Image missing")
    local item=StaticConstructObject(cls,world)
    assert(valid(item),"cannot create image")
    item:SetVisibility(2)
    item:SetBrushFromTexture(texture,false)
    local layout=StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local size=layout:GetViewportSize(world)
    local aspect=size.X/math.max(size.Y,1)
    if aspect<0.5 then aspect=16/9 end
    local options=state>=4
    local h=options and 0.066 or 0.078
    local w=h*(options and 864 or 384)/164/aspect
    local y=options and 0.102 or 0.168
    local slot={
        Anchors={Minimum={X=0.5-w/2,Y=y},Maximum={X=0.5+w/2,Y=y+h}},
        Alignment={X=0,Y=0},Offsets={Left=0,Top=0,Right=0,Bottom=0},
        ZOrder=120,bAutoRemoveOnWorldRemoved=true
    }
    assert(viewport:AddWidget(item,slot),"AddWidget failed")
    items[state]=item
    print("[SOMVote] UMG attached "..state.." "..size.X.."x"..size.Y.."\n")
    return item
end
return function(world,state)
    local id=valid(world) and world:GetAddress() or nil
    if id~=worldId then remove();worldId=id end
    if state==shown and (state==0 or valid(items[state])) then return end
    if valid(items[shown]) then items[shown]:SetVisibility(2) end
    shown=0
    if state==0 or not id then return end
    if not valid(viewport) then viewport=FindFirstOf("GameViewportSubsystem") end
    assert(valid(viewport),"GameViewportSubsystem unavailable")
    widget(world,state):SetVisibility(3)
    shown=state
end
