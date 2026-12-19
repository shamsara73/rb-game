local meta={}
local function obj(a,b,c) return setmetatable({X=a,Y=b,Z=c},meta) end
local calls={}
function meta.__index(o,k)
	if k=="Connect" then return function(self,fn) calls[self]=fn end
	elseif k=="WaitForChild" or k=="GetService" or k=="GetPropertyChangedSignal" then return function(self,name) return self[name] end
	elseif k=="AbsoluteSize" then return obj(1000,800)
	elseif k=="Lerp" then return function(self) return self end
	elseif k=="Destroy" or k=="ClearAllChildren" or k=="FireServer" or k=="IsA" then return function() end
	else local sub=obj() rawset(o,k,sub) return sub end
end
meta.__mul=function(a,b) return obj() end
Instance={new=function() return obj() end}
Color3={fromRGB=obj,new=obj}
Vector3={new=obj,zero=obj(0,0,0)}
Vector2={new=obj}
ColorSequence={new=obj}
UDim2={fromScale=obj}
UDim={new=obj}
CFrame={new=obj,lookAt=obj,Angles=obj}
Enum=obj()
game=obj()
local rs=game.ReplicatedStorage
local data=dofile("Shared/RiderData.module.lua")
rs.Shared.RiderData=data
rs.Shared.StormIcons=dofile("Shared/StormIcons.lua")
rs.Shared.Armor=function() end
task={wait=function() return false end,delay=function() end}
table.clone=function(t) local o={} for k,v in pairs(t) do o[k]=v end return o end
table.clear=function(t) for k,v in pairs(t) do t[k]=nil end end
require=function(a) return a end
dofile("Client/CustomizationGUI.client.lua")
local onNet=calls[rs.Chrono.OnClientEvent]
local d={Coins=500,XP=0,Owned={},Form="Civilian",Belt="None",Color="Ice"}
onNet("State",d,"Lobby")
calls[game.RunService.RenderStepped](.1)
for _,k in ipairs(data.Order) do
	d={Coins=0,XP=0,Owned={[k]=true},Form=k,Belt=k,Color=k}
	onNet("State",d,"Lobby")
	onNet("Menu","Customize")
	onNet("Menu","Shop")
	onNet("State",d,"Duel")
	onNet("State",d,"Zone")
	onNet("State",d,"Map")
	onNet("State",d,"Court")
end
print("UI initialization, menu/area lifecycle, icon & stage calls passed")
