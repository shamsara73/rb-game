-- Simulate actual input -> RemoteEvent -> GameManager -> Melee -> mission Humanoid.
-- One-dimensional positions model straight-line overlap and lunge travel.
local function signal()
	return {Connect=function(self,fn) self.fire=fn end}
end
local noop=function() end
local mt={}
local function vec(x)
	return setmetatable({X=x,Z=0,Magnitude=math.abs(x),Unit=x<0 and -1 or 1,
		Dot=function(self,d) return self.X*d end},mt)
end
mt.__sub=function(a,b) return vec(a.X-b.X) end
Vector3={new=vec,zero=vec(0)}
CFrame={new=vec}
Color3={fromRGB=noop}
RaycastParams={new=function() return {} end}
Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k)return k end}) end})
local player={attributes={},CharacterRemoving=signal()}
local changed=signal()
function player:GetAttributeChangedSignal() return changed end
function player:GetAttribute(k) return self.attributes[k] end
function player:SetAttribute(k,v)
	self.attributes[k]=v
	if k=="Area" then changed.fire() end
end
local players={LocalPlayer=player,PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function()return {} end}
local input={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=noop}
local shared={RiderData=dofile("Shared/RiderData.module.lua"),Zones=dofile("Shared/Zones.module.lua"),Armor=noop}
local rs={Shared=shared,WaitForChild=function(self,k)return self[k] end}
game={Players=players,ReplicatedStorage=rs,UserInputService=input,RunService={Heartbeat=signal()},
	GetService=function(self,k)return self[k] end,BindToClose=noop}
local clock=100
os.clock=function()return clock end
local blocked=false
workspace={Raycast=function()
	if blocked then return {Instance={IsDescendantOf=function() return false end}} end
end}
local pending={}
task={wait=function()return false end,delay=function(delay,fn) table.insert(pending,{clock+delay,fn}) end}
local function advance(dt)
	clock=clock+dt
	for i=#pending,1,-1 do
		if pending[i][1]<=clock then table.remove(pending,i)[2]() end
	end
end
local messages={}
Instance={new=function()
	return {OnServerEvent=signal(),FireServer=function(self,...) self.OnServerEvent.fire(player,...) end,
	FireClient=function(_,_,k,v) messages[k]=v end,FireAllClients=noop}
end}
local modules={World={Stations={}},Profiles={},Belts=dofile("Server/Belts.lua")}
script={Parent=modules}
require=function(m) return assert(m) end
local S=dofile("Server/Session.lua")
rs.Chrono=S.Net
modules.Session=S
local root={CFrame={LookVector=1},Position=vec(0),Parent=true,FindFirstChild=noop}
local c={PivotTo=noop}
local hum={Health=90,Parent=c,MoveDirection=vec(1)}
function c:FindFirstChildOfClass()return hum end
player.Character=c
local r={data={Form="Voltus",Belt="Voltus",Owned={Voltus=true},XP=0,Color="Voltus"},
	tokens=15,last=clock,h=hum,root=root,player=player}
S.Players[player]=r
modules.Impulse=function(part,speed,duration)
	if part==root then root.Position=vec(root.Position.X+speed*duration) end
end
modules.Melee=dofile("Server/Melee.lua")
dofile("Server/GameManager.server.lua")
dofile("Client/CombatInput.client.lua")
local function press(key,mouse)
	local i={KeyCode=key,UserInputType=mouse or "Keyboard"}
	input.InputBegan.fire(i,false)
	return i
end
local function tap(...)
	input.InputEnded.fire(press(...))
end
S.move(player,"Lobby",0)
tap("J")
assert(#pending==0)
S.move(player,"Map",0)
local enemy={Health=200,SetAttribute=noop,TakeDamage=function(self,d) self.Health=math.max(0,self.Health-d) end}
local target={Position=vec(3)}
r.match={zone="City Ruins",enemies={[enemy]=target}}
S.move(player,"Zone",0)
assert(r.suited and hum.Health==155 and player:GetAttribute("Suited"))
local mouse=press("Unknown","MouseButton1")
advance(.15)
assert(enemy.Health==180 and messages.Impact:find("20 damage"))
advance(.28)
game.RunService.Heartbeat.fire()
input.InputEnded.fire(mouse)
advance(.18)
assert(enemy.Health==157)
advance(.3)
tap("J")
advance(.22)
assert(enemy.Health==125)
advance(.6)
tap("Q")
advance(.34)
assert(enemy.Health==65 and root.Position.X==0,"Point-blank kick should not pass through target")
advance(.9)
tap("Q")
assert(#pending==0,"Kick cooldown bypass")
blocked=true
tap("J")
advance(.5)
assert(enemy.Health==65 and messages.Notice:find("Miss"))
blocked=false
target.Position=vec(24)
tap("J")
advance(.5)
assert(enemy.Health==65)
target.Position=vec(3)
tap("J")
r.match=nil
S.move(player,"Lobby",0)
advance(.5)
assert(enemy.Health==65 and not r.suited)
print("Mission: real input, server dispatch, combo, close kick, cooldown, cover, range and cleanup passed")
