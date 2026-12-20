local state={Phase=0,DeckSerial=7,RoundIndex=1,RoundStartTime=19.2}
local me={SeatIndex=1}
local other={SeatIndex=2}
local pc={PlayerState=me}
function state:GetClass() return self end
function state:GetFullName() return "Class /Script/StuckOnMe.SOMGameState" end
function pc:IsLocalPlayerController() return true end
function pc:GetWorld() return {GameState=state,IsValid=function() return true end,GetAddress=function() return 42 end} end
for _,o in ipairs({pc,me,other,state}) do
    function o:IsValid() return true end
    function o:GetAddress() return self.SeatIndex end
    function o:IsWatching() return self.spectator end
end
function FindAllOf() return {pc} end
function LoopInGameThreadWithDelay(ms,cb) poll=cb end
local calls={}
Key={F8=119,Y=89,N=78}
function RegisterKeyBind() end
function pc:GetAddress() return 300 end
local load=package.loadlib
package.loadlib=function(file,name)
    local real=assert(load(file,name))
    return function(...)
        if name=="readView" then return real(...) end
        if name~="tick" then calls[#calls+1]=name;real() end
    end
end
dofile("Mod/Scripts/main.lua")
poll();assert(calls[#calls]=="idle")
state.Phase=1;state.Asker=me;poll();assert(calls[#calls]=="ask")
local n=#calls;state.Phase=2;poll();assert(#calls==n)
state.Asker=other;poll();assert(calls[#calls]=="vote")
me.spectator=true;poll();assert(calls[#calls]=="idle")
me.spectator=false;poll();assert(calls[#calls]=="vote")
state.Phase=3;poll();assert(calls[#calls]=="idle")
print("PASS: Lua DLL bridge and simulated player changes")

