math.clamp=function(a,b,c)return math.max(b,math.min(a,c))end
local function obj() return setmetatable({},{__index=function(t,k)return k end}) end
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},{__mul=function(a,b)return a end})end
local frame={}
local function c(x,y,z)return setmetatable({Position=v(x or 0,y or 0,z or 0),Rotation={}},frame)end
frame.__mul=function(a,b)return c()end
Vector3={new=v};Vector2=Vector3
CFrame={new=c,Angles=c}
Color3={fromRGB=v}
ColorSequence={new=v}
NumberSequence=ColorSequence
NumberRange=ColorSequence
Enum=setmetatable({},{__index=obj})
local function signal()
 return {Connect=function(self,cb)self.cb=cb return {Disconnect=function()end} end}
end
local count=0
local suit
Instance={new=function(k,p)
 if k=='Part' or k=='WedgePart' then count=count+1 end
 local item={Name=k,Parent=p,Destroying=signal(),Destroy=function(self)self.Destroying.cb()end}
 if k=='Model' then suit=item end
 return item
end}
script={Parent={RiderData=dofile("Shared/RiderData.module.lua")}}
require=function(x)return x end
local armor=dofile("Shared/Armor.lua")
for _,f in ipairs({"Voltus","Cyclone","Deluge"}) do
 for _,r in ipairs({"R15","R6","Preview"}) do
  local model={DescendantAdded=signal(),DescendantRemoving=signal()}
  function model:FindFirstChild(k)return self[k]end
  function model:FindFirstChildOfClass(k)return self[k]end
  function model:GetDescendants()return {self.Head} end
  local function limb(k)
   model[k]={Size=v(2,1,1),Name=k,CFrame=c(),Transparency=.3,Parent=model,IsDescendantOf=function()return false end,IsA=function()return true end}
  end
  limb("Head")
  limb(r=="R6" and "Torso" or "UpperTorso")
  if r~="Preview" then model.Humanoid=true end
  for _,s in ipairs({"Left","Right"}) do
   for _,k in ipairs(r=="R6" and {" Arm"," Leg"} or {"UpperArm","LowerArm","Hand","UpperLeg","LowerLeg","Foot"}) do limb(s..k) end
  end
  count=0
  armor(model,{Form=f,Color=f})
  assert(model.Head.Transparency==1 and count>80)
  model.Suit=suit
  armor(model,nil)
  assert(model.Head.Transparency==.3 and count<125)
  print(f,r,count)
 end
end
