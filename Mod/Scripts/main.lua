-- SOMVote. UE4SS 4. No writes to game state or original mod.
local source = debug.getinfo(1, "S").source
local dir = source:match("^@(.+[\\/])") or "ue4ss/Mods/SOMVote/Scripts/"
local function bind(symbol)
    return assert(package.loadlib(dir .. "SOMVoteLAN.dll", symbol))
end
local tick, idle, ask, vote = bind("tick"), bind("idle"), bind("ask"), bind("vote")
local zero, one, begin = bind("zero"), bind("one"), bind("beginKey")
local seat, host = bind("seat"), bind("host")
local readView, sampleKeys = bind("readView"),bind("sampleKeys")
local render = assert(loadfile(dir.."view.lua"))(dir)
local chooseY,chooseN=bind("chooseY"),bind("chooseN")
local preview,renderError = 0,nil
local cycle = {4,5,6,1,3,2}
RegisterKeyBind(Key.F8,function()
    ExecuteInGameThread(function() preview=1 end)
end)
RegisterKeyBind(Key.Y,function()
    ExecuteInGameThread(function() chooseY() end)
end)
RegisterKeyBind(Key.N,function()
    ExecuteInGameThread(function() chooseN() end)
end)
local last, lastError, pc
local function valid(o) return o and o:IsValid() end
local function current()
    if not valid(pc) then
        pc = nil
        for _, c in ipairs(FindAllOf("SOMPlayerController") or {}) do
            if valid(c) and c:IsLocalPlayerController() then pc = c; break end
        end
    end
    if not valid(pc) then return end
    local world, me = pc:GetWorld(), pc.PlayerState
    if not valid(world) or not valid(me) then return end
    local g = world.GameState
    if not valid(g) or not g:GetClass():GetFullName():find("SOMGameState") then return end
    local phase = tonumber(g.Phase)
    if phase ~= 1 and phase ~= 2 then return end
    local a = g.Asker
    if not valid(a) or me.SeatIndex < 0 or me:IsWatching() or a.SeatIndex < 0 then return end
    -- Same key across Asking -> Answering. End time can change within a question.
    local key = string.format("%d/%d/%d/%d",g.DeckSerial,g.RoundIndex,
        math.floor(g.RoundStartTime*10+0.5),a.SeatIndex)
    return key, me:GetAddress()==a:GetAddress(),me.SeatIndex,me.bIsHost,a.SeatIndex
end
local function update()
    local ok,key,mine,index,owner,asker = pcall(current)
    if not ok then
        if lastError ~= key then print("[SOMVote] " .. tostring(key) .. "\n"); lastError=key end
        pc=nil; key=nil
    end
    local token = key and key .. tostring(mine)..tostring(index)..tostring(owner) or "idle"
    if token ~= last then
        if key then
            local hash = 5381
            for i=1,#key do hash=(hash*33+key:byte(i))%4294967296 end
            hash=hash-hash%64+asker
            -- Zero-result Lua C functions keep the bridge independent of Lua's ABI.
            begin()
            for i=1,index do seat() end
            if owner then host() end
            for i=31,0,-1 do
                if math.floor(hash/2^i)%2==1 then one() else zero() end
            end
            if mine then ask() else vote() end
        else idle() end
        print("[SOMVote] " .. (key and (mine and "asking" or "voting") or "idle") .. "\n")
        last=token
    end
    tick()
    local state=select("#",readView(1,2,3,4,5,6))
    if key then preview=0 end
    if preview>0 then
        state=cycle[math.ceil(preview/15)]
        preview=preview%90+1
        if preview==1 then preview=0 end
    end
    local okUI,err=pcall(function()
        local world=valid(pc) and pc:GetWorld() or nil
        if not valid(world) and preview>0 then
            local player=FindFirstOf("PlayerController")
            if valid(player) then world=player:GetWorld() end
        end
        render(world,state)
    end)
    if not okUI and err~=renderError then
        renderError=err;print("[SOMVote] UI error "..tostring(err).."\n")
    end
    return false
end
print("[SOMVote] bridge ready\n")
tick()
LoopInGameThreadWithDelay(15,function() sampleKeys();return false end)
LoopInGameThreadWithDelay(100,update)
