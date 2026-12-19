-- Run with texlua tests/world.lua. Exercise real module startup with geometric
-- mocks. No lighting, physics, replication or rendering is simulated.
local mt={}
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},mt) end
mt.__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__unm=function(a) return v(-a.X,-a.Y,-a.Z) end
mt.__mul=function(a,k)
	if type(a)=="number" then a,k=k,a end
	return v(a.X*k,a.Y*k,a.Z*k)
end
mt.__div=function(a,k) return a*(1/k) end
mt.__index=function(a,k)
	if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
	if k=="Unit" then return a/a.Magnitude end
	if k=="Lerp" then return function(x,y,t) return x+(y-x)*t end end
end
Vector3={new=v,zero=v(),xAxis=v(1),yAxis=v(0,1),zAxis=v(0,0,1)}
local frame={}
local function cf(x,y,z)
	return setmetatable({Position=type(x)=="table" and x or v(x,y,z),
		XVector=Vector3.xAxis,YVector=Vector3.yAxis,ZVector=Vector3.zAxis},frame)
end
local function rotate(a,b) return a.XVector*b.X+a.YVector*b.Y+a.ZVector*b.Z end
frame.__mul=function(a,b)
	if getmetatable(b)==mt then return a.Position+rotate(a,b) end
	local r=cf(a*b.Position)
	r.XVector,r.YVector,r.ZVector=rotate(a,b.XVector),rotate(a,b.YVector),rotate(a,b.ZVector)
	return r
end
local function angles(x,y,z)
	local a,b,c=cf(),cf(),cf()
	local cos,sin=math.cos,math.sin
	a.YVector,a.ZVector=v(0,cos(x),sin(x)),v(0,-sin(x),cos(x))
	b.XVector,b.ZVector=v(cos(y),0,-sin(y)),v(sin(y),0,cos(y))
	c.XVector,c.YVector=v(cos(z),sin(z)),v(-sin(z),cos(z))
	return a*b*c
end
CFrame={new=cf,Angles=angles,lookAt=function(from,to)
	local d=to-from
	return cf(from)*angles(0,math.atan(-d.X,-d.Z),0)
end}
Color3={fromRGB=v,new=v}
local function args(...) return {...} end
Vector2,UDim,UDim2={new=args},{new=args},{new=args,fromOffset=args,fromScale=args}
ColorSequence,ColorSequenceKeypoint,NumberSequence,NumberSequenceKeypoint={new=args},{new=args},{new=args},{new=args}
TweenInfo,NumberRange={new=args},{new=args}
Enum=setmetatable({},{__index=function(_,group)
	return setmetatable({},{__index=function(_,name) return group.."."..name end})
end})
-- Do not silently accept failed optional decor generation.
warn=function(...) error(table.concat({...}," ")) end
local created
local methods={}
function methods:Destroy() self.Parent=nil self.Destroyed=true end
function methods:FindFirstChild(name)
	for _,child in ipairs(created) do
		if child.Parent==self and child.Name==name then return child end
	end
end
function methods:IsA(kind) return self.ClassName==kind or (kind=="BasePart" and self.IsPart) end
local instanceMT={
	__index=function(t,k)
		if t.IsPart and k=="Position" then return t.CFrame.Position end
		return methods[k]
	end,
	__newindex=function(t,k,value)
		if t.IsPart and k=="Position" then t.CFrame=cf(value) else rawset(t,k,value) end
	end
}
Instance={new=function(kind,parent)
	local part=kind=="Part" or kind=="WedgePart" or kind=="SpawnLocation"
	local obj=setmetatable({ClassName=kind,Name=kind,Parent=parent,IsPart=part,CanCollide=part,CFrame=cf()},instanceMT)
	table.insert(created,obj)
	return obj
end}
local zones=dofile("Shared/Zones.module.lua")
local function load(path)
	local source,err=loadfile(path)
	assert(source,err)
	return source()
end
require=function(module) return assert(module,"Unknown module") end
local function setup(baked)
	created={}
	workspace=Instance.new("Workspace")
	local shared={Zones=zones,StormIcons=load("Shared/StormIcons.lua")}
	function shared:FindFirstChild(name) return self[name] end
	game={ReplicatedStorage={Shared=shared},Lighting=Instance.new("Lighting"),
		TweenService={Create=function(_,target,_,changes)
			return {Play=function() for k,val in pairs(changes) do target[k]=val end end}
		end}}
	function game:GetService(k) return assert(self[k],"Unknown service "..k) end
	script={Parent={}}
	if baked then
		local floor=Instance.new("Part",workspace)
		floor.Name="LobbyFloor"
		floor.Position=v(0,-1,0)
		floor.Size=v(132,2,132)
		floor.Anchored=true
	end
	script.Parent.Observatory=load("Server/Observatory.lua")
	script.Parent.BattleArt=load("Server/BattleArt.lua")
	return load("Server/World.lua")
end
local function validateParts(start)
	local count=0
	for i=start,#created do
		local p=created[i]
		if p.IsPart then
			count=count+1
			assert(p.Anchored,"Unanchored scenery "..p.Name)
			assert(p.Parent,"Unparented scenery "..p.Name)
			for _,axis in ipairs({"X","Y","Z"}) do
				assert(p.Size[axis]>0 and p.Size[axis]<=2048,"Invalid size "..p.Name)
				assert(math.abs(p.Position[axis])<10000,"Invalid position "..p.Name)
			end
		end
	end
	return count
end
local function dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function checkSpawn(pos)
	-- Conservative standing clearance check in each part's local frame.
	-- The test samples a player's center, with one stud to each side.
	for _,p in ipairs(created) do
		if p.IsPart and p.CanCollide then
			local d=pos-p.Position
			local c=p.CFrame
			local inside=math.abs(dot(d,c.XVector))<p.Size.X*.5+1
				and math.abs(dot(d,c.YVector))<p.Size.Y*.5+1
				and math.abs(dot(d,c.ZVector))<p.Size.Z*.5+1
			assert(not inside,("Blocked spawn (%g,%g,%g) by %s"):format(pos.X,pos.Y,pos.Z,p.Name))
		end
	end
end
local function floorAt(pos)
	local n=0
	for _,p in ipairs(created) do
		if p.IsPart and p.Anchored and p.CanCollide and p.Size.X==132 and p.Size.Z==132
			and p.Position.Y+p.Size.Y/2==0 and math.abs(pos.X-p.Position.X)<65 and math.abs(pos.Z-p.Position.Z)<65 then
			n=n+1
		end
	end
	assert(n==1,"Missing or overlapping spawn floors")
end
-- Resolve the warning animation synchronously to verify both poses.
local function testMachine(boss)
	local model=Instance.new("Model",workspace)
	local root,head=Instance.new("Part",model),Instance.new("Part",model)
	local first=#created+1
	local signal=script.Parent.BattleArt.machine(model,root,head,zones["Cyber Forest"].Tint,boss)
	local moving={}
	local count=0
	for i=first,#created do
		local p=created[i]
		if p.IsPart then
			assert(not p.CanCollide and not p.CanQuery and p.Massless and not p.Anchored,p.Name)
			count=count+1
		elseif p:IsA("Motor6D") then moving[p]=p.C0 end
	end
	assert(next(moving) and count>0)
	signal(true)
	for joint,initial in pairs(moving) do assert(joint.C0~=initial) end
	local flash=head.Color
	signal(false)
	for joint,initial in pairs(moving) do assert(joint.C0==initial) end
	assert(head.Color~=flash)
	model:Destroy()
	return count
end
for _,baked in ipairs({false,true}) do
	local w=setup(baked)
	assert(workspace:FindFirstChild("Meridian Observatory"),"Missing observatory")
	local drawn={}
	for _,obj in ipairs(created) do
		if obj.Name=="Ink" then drawn[obj.Parent.Name]=true end
	end
	for _,key in ipairs({"Shop","Customize","Map","Court"}) do
		assert(drawn[key.."Glyph"],"Missing station icon "..key)
	end
	assert(#w.Stations==7 and #w.Pads==2 and w.Board)
	assert(w.Stations[1][2]=="Customize" and w.Stations[2][2]=="Shop")
	for _,t in ipairs(w.Stations) do
		assert(t[4]:IsA("ProximityPrompt") and t[4].Parent==t[3])
		if t[1]=="Map" then assert(zones[t[2]]) end
	end
	local shop=w.Stations[2]
	assert((shop[3].Position-w.Start).Magnitude<=math.min(14,shop[4].MaxActivationDistance))
	for _,pos in ipairs({w.Start,w.Lobby,w.Map,w.Court,w.Pads[1].Position,w.Pads[2].Position}) do floorAt(pos) end
	for _,pos in ipairs({w.Start,w.Lobby,w.Map,w.Court}) do checkSpawn(pos) end
	local count=validateParts(1)
	print("Baked floor",baked,"hub scenery parts",count)
	local active={}
	for _,key in ipairs({"City Ruins","Desert Wasteland","Cyber Forest",false}) do
		local first=#created+1
		local a=w.arena(key or nil)
		assert(a.Model.Parent==workspace)
		floorAt(a.Origin)
		if key then
			checkSpawn(a.Origin+v(0,5,20))
			local maxWave=math.max(table.unpack(zones[key].Waves))
			for n=1,maxWave do
				for i=1,n do checkSpawn(a.Origin+v((i-(n+1)/2)*10,5,-25)) end
			end
		else
			checkSpawn(a.Origin+v(-18,5,0))
			checkSpawn(a.Origin+v(18,5,0))
		end
		for _,other in ipairs(active) do assert((other.Origin-a.Origin).Magnitude>132) end
		table.insert(active,a)
		print(key or "Duel","parts",validateParts(first))
	end
	for _,a in ipairs(active) do a.Close() assert(a.Model.Destroyed) end
	local again=w.arena()
	assert((active[1].Origin-again.Origin).Magnitude==0,"Arena slot leak")
	again.Close()
	assert(testMachine(true)>testMachine(false))
end
print("Lobby, icons, shop, all missions, pedestals, concurrent arenas, enemy telegraphs and cleanup passed")
