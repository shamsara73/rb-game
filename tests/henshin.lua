local mt={}
function vec(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,R=x,G=y,B=z},mt) end
mt.__add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__mul=function(a,b) if type(a)=='number' then a,b=b,a end if type(b)=='number' then return vec(a.X*b,a.Y*b,a.Z*b) end return vec(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
mt.__unm=function(v) return v*-1 end
mt.__div=function(v,k) return v*(1/k) end
mt.__index=function(v,k)
 if k=="Dot" then return function(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
 if k=="Cross" then return function(a,b) return vec(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end end
 if k=="Magnitude" then return math.sqrt(v:Dot(v)) end
 if k=="Unit" then return v/v.Magnitude end
 if k=="Lerp" then return function(a,b,k) return a+(b-a)*k end end
end
Vector3={new=vec,zero=vec(),one=vec(1,1,1),xAxis=vec(1,0,0),yAxis=vec(0,1,0),zAxis=vec(0,0,1)}
local cm={}
local function mat(p,x,y,z)return setmetatable({Position=p,RightVector=x,UpVector=y,LookVector=-z,x,y,z},cm)end
cm.__index=function(a,k) if k=="Rotation" then return mat(vec(),a[1],a[2],a[3]) end end
local function cf(x,y,z) return mat(type(x)=='table' and x or vec(x,y,z),Vector3.xAxis,Vector3.yAxis,Vector3.zAxis)end
function cm.__mul(a,b)
 local function rot(v) return a[1]*v.X+a[2]*v.Y+a[3]*v.Z end
 if b.X then return a.Position+rot(b) end
 return mat(a.Position+rot(b.Position),rot(b[1]),rot(b[2]),rot(b[3]))
end
cm.__add=function(a,b) return mat(a.Position+b,a[1],a[2],a[3]) end
CFrame={new=cf,identity=cf(),fromMatrix=mat,Angles=function(a,b,c)
 local s,k=math.sin,math.cos
 return mat(vec(),vec(1,0,0),vec(0,k(a),s(a)),vec(0,-s(a),k(a)))*mat(vec(),vec(k(b),0,-s(b)),vec(0,1,0),vec(s(b),0,k(b)))*mat(vec(),vec(k(c),s(c),0),vec(-s(c),k(c),0),vec(0,0,1))
end,lookAt=function(a,b,u) local z=(a-b).Unit local x=(u or Vector3.yAxis):Cross(z).Unit return mat(a,x,z:Cross(x),z) end}
Color3={fromRGB=vec,new=function(...) return vec(...)*255 end}
Enum=setmetatable({},{__index=function(_,k) return setmetatable({},{__index=function(_,j)return j end}) end})
local stub=setmetatable({},{__index=function()return function() return {} end end})
NumberRange,NumberSequence,NumberSequenceKeypoint,ColorSequence,ColorSequenceKeypoint,UDim,UDim2,Vector2,TweenInfo,PhysicalProperties,BrickColor=stub,stub,stub,stub,stub,stub,stub,stub,stub,stub,stub
-- Execute the real cinematic against a tiny simulated Roblox scene.
local function signal()
 return {Connect=function(self,f)
  self.fire=f
  return {Disconnect=function() self.fire=nil end}
 end}
end
local all,now,area,quick,width={},0,"Lobby",false,1440
local function lookup(t,k)
 for _,v in ipairs(all) do if v.Parent==t and v.Name==k then return v end end
end
local function children(t)
 local out={}
 for _,v in ipairs(all) do if v.Parent==t then table.insert(out,v) end end
 return out
end
local function noop() end
local function obj(k,parent)
 local o={Transparency=0,ClassName=k,Name=k,Parent=parent,DescendantAdded=signal(),DescendantRemoving=signal(),Destroying=signal(),
  Activated=signal(),AbsoluteSize=vec(width,810),GetChildren=children,GetDescendants=function() return {} end,
  GetAttribute=function(self,key) if key=="Area" then return area elseif key=="QuickHenshin" then return quick end end,
  Destroy=function(self) self.dead=true end,IsA=function(self,k) return self.ClassName==k end,
  FindFirstChild=lookup,WaitForChild=function(self,k)return self[k] end,Play=noop,
  FindFirstChildOfClass=function(t,k)
   for _,v in ipairs(all) do if v.Parent==t and v.ClassName==k then return v end end
  end}
 table.insert(all,o)
 return setmetatable(o,{__index=function(t,k) if k~="Parent" then return lookup(t,k) end end})
end
Instance={new=obj}
os.clock=function()return now end
math.clamp=function(t,a,b)return math.min(math.max(t,a),b) end
warn=function(...)error(table.concat({...}," "))end
game={GetService=function(self,k)return self[k]end,RunService={RenderStepped=signal()},UserInputService={InputBegan=signal()},
 SoundService=obj("SoundService"),Debris={AddItem=noop},TweenService={Create=function()return {Play=noop}end}}
workspace={CurrentCamera={CFrame=cf()}}
local p=obj("Player")
game.Players={LocalPlayer=p}
p.PlayerGui=obj("PlayerGui")
p.CharacterRemoving=signal()
p.Character=obj("Model")
local h=obj("Humanoid",p.Character)
h.MoveDirection=vec()
h.Health=90
local root=obj("HumanoidRootPart",p.Character)
root.CFrame=cf()
root.Position=vec()
local shared=obj("Shared")
shared.RiderData=dofile("Shared/RiderData.module.lua")
script={Parent=shared}
require=function(m)return m end
shared.Armor=dofile("Shared/Armor.lua")
shared.Henshin=dofile("Shared/Henshin.lua")
shared.StormIcons=dofile("Shared/StormIcons.lua")
local rs=obj("ReplicatedStorage")
rs.Shared=shared
rs.Chrono={OnClientEvent=signal()}
game.ReplicatedStorage=rs
dofile("Client/Transformation.client.lua")
local function trigger(k)
 rs.Chrono.OnClientEvent.fire("FX",p,"T",k,k)
end
local step=game.RunService.RenderStepped
for _,key in ipairs(shared.RiderData.Order) do
 for _,w in ipairs({390,1440}) do
  width=w
  local start=now
  trigger(key)
  local cam=all[#all]
  for _,o in ipairs(all)do if o.ClassName=="Camera" then cam=o end end
  for i=0,46 do
   now=start+i*.1
   step.fire()
   assert(cam.FieldOfView>=29 and cam.CFrame.Position.Magnitude<35)
  end
  now=start+4.7
  step.fire()
  assert(not step.fire)
 end
end
trigger("Voltus")
game.UserInputService.InputBegan.fire({KeyCode="Space"})
assert(not step.fire)
trigger("Cyclone")
area="Duel"
step.fire()
assert(not step.fire)
trigger("Deluge")
assert(not step.fire)
area="Lobby"
quick=true
trigger("Voltus")
assert(not step.fire)
quick=false
trigger("Voltus")
h.MoveDirection=vec(1,0,0)
step.fire()
assert(not step.fire)
h.MoveDirection=vec()
trigger("Deluge")
rs.Chrono.OnClientEvent.fire("Menu","Shop")
assert(not step.fire)
trigger("Deluge")
p.CharacterRemoving.fire()
assert(not step.fire)
print("Cinematic shots, portrait and landscape, skip, combat, quick mode and removal passed")
