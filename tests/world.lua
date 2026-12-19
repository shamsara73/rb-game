-- Exercise World startup with and without the prebuilt floor.
local mt={}
local function vec(x,y,z) return setmetatable({X=x,Y=y,Z=z},mt) end
mt.__add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__mul=function(a,k) return vec(a.X*k,a.Y*k,a.Z*k) end
Vector3={new=vec,zero=vec(0,0,0)}
Color3={fromRGB=vec,new=vec}
Enum={Material={Slate=1,Neon=2},Font={GothamBold=1}}
UDim2={fromOffset=vec,fromScale=vec}
CFrame={lookAt=vec}
game={ReplicatedStorage={Shared={Zones=dofile("Shared/Zones.module.lua")}}}
require=function(m) return m end
for _,baked in ipairs({false,true}) do
	local parts={}
	workspace={FindFirstChild=function(self,k) return self[k] end}
	if baked then workspace.LobbyFloor={} end
	Instance={new=function(kind)
		local obj={Destroy=function() end}
		if kind=="Part" then table.insert(parts,obj) end
		return obj
	end}
	local w=dofile("Server/World.lua")
	assert(#w.Stations==7 and #w.Pads==2 and w.Board)
	local floors=0
	for _,p in ipairs(parts) do
		if p.Size.X==132 and p.Size.Y==2 and p.Position.Z==0 and p.Anchored then floors=floors+1 end
	end
	assert(floors==(baked and 0 or 1))
	w.arena("City Ruins").Close()
	w.arena().Close()
end
print("Lobby, shop, missions, pedestals and arenas initialized in both layouts")
