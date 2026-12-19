-- Run with Lua 5.3+ from the repository root. Exercise actual modules using
-- deterministic fake services. No Studio physics or live network is simulated.
Color3={fromRGB=function(...) return {...} end}
local D=dofile("Shared/RiderData.module.lua")
local zones=dofile("Shared/Zones.module.lua")
local count=0
for _,z in pairs(zones) do
	assert(z.Coins>0 and z.XP>0 and #z.Waves>=2)
	count=count+1
end
assert(count==3)
local db={}
function db:UpdateAsync(key,fn)
	local result=fn(self[key])
	if result then self[key]=result end
	return result
end
local id=0
game={GetService=function() return {
	IsStudio=function() return false end,
	GetDataStore=function() return db end,
	GenerateGUID=function() id=id+1 return tostring(id) end
} end}
task={wait=function() end}
local B=dofile("Server/Belts.lua")
script={Parent={Belts=B}}
require=function(x) return x end
local profiles=dofile("Server/Profiles.lua")
local p={UserId=5}
local r=profiles.open(p)
assert(r and not profiles.open(p))
assert(r.data.Coins==500 and not B.ready(r.data,D))
assert(not B.equip(r.data,D,"Voltus",false))
assert(not B.equip(r.data,D,"Fake",true))
assert(B.equip(r.data,D,"Voltus",true) and r.data.Coins==0)
assert(B.equip(r.data,D,"Voltus",true) and r.data.Coins==0)
assert(not B.equip(r.data,D,"Cyclone",true))
local old=B.migrate({Coins=970,Owned={Core=true}})
assert(old.Coins==970 and old.Form=="Civilian")
for _,key in ipairs(D.Order) do
	local fresh=B.migrate({Coins=100,Owned={}})
	assert(B.equip(fresh,D,key,true) and B.ready(fresh,D) and fresh.Coins==0)
end
assert(profiles.save(r,true))
local second=profiles.open(p)
assert(second.data.Coins==0 and second.data.Form=="Voltus")
db.p5.expires=0
local third=profiles.open(p)
assert(not profiles.save(second,false))
assert(profiles.save(third,true))
print("Profile contention, save, reload and stale writer rejection passed")
local hits=0
local S={Data=D,Net={FireClient=function() end,FireAllClients=function() end},live=function() return true end}
script={Parent={Session=S,Impulse=function() end}}
require=function(x) return x end
local M=dofile("Server/Melee.lua")
local h={Health=100,TakeDamage=function(self,n) self.Health=self.Health-n hits=hits+1 end}
local fighter={immune=2,perfect=1.5,h=h}
assert(not M.damage(fighter,30,1,5,1))
assert(fighter.counter==2.35 and hits==0)
assert(not M.damage(fighter,30,1,5,1.8))
assert(fighter.counter==2.35)
assert(M.damage(fighter,30,1,34,2.1))
assert(h.Health==70 and fighter.stun>2.3)
local callbacks={}
task.delay=function(t,fn) table.insert(callbacks,fn) end
local a={zone="City Ruins",enemies={}}
local attacker={root={Position=0,CFrame={LookVector=1}},match=a,chainEnd=0,next={},counter=0,data={Form="Voltus",XP=0}}
for i=1,3 do
	M.attack(p,attacker,"Strike",i*.42)
	assert(attacker.chain==i)
end
assert(attacker.next.lock>1.85)
M.attack(p,attacker,"Strike",3)
assert(attacker.chain==1)
attacker.match=nil
for _,fn in ipairs(callbacks) do fn() end
assert(hits==1)
print("Perfect dodge, immunity, stagger, combo, expiry and cancelled impact passed")
-- One-dimensional positions let us test the real range, facing and ray gates.
local meta={}
local function vec(x)
	return setmetatable({x=x,X=x,Z=0,Unit=x>=0 and 1 or -1,Magnitude=math.abs(x),Dot=function(self,f) return self.x*f end},meta)
end
Vector3={new=vec}
meta.__sub=function(x,y) return vec(x.x-y.x) end
RaycastParams={new=function() return {} end}
Enum={RaycastFilterType={Exclude=1}}
local blocked=false
workspace={Raycast=function()
	if blocked then return {Instance={IsDescendantOf=function() return false end}} end
end}
attacker.root.Position=vec(0)
attacker.h={}
attacker.stun=0
attacker.match=a
attacker.suited=true
local victim={Position=vec(5)}
h.SetAttribute=function() end
a.enemies={[h]=victim}
local function swing(x,wall,expected)
	victim.Position=vec(x)
	blocked=wall
	attacker.chainEnd=0
	M.attack(p,attacker,"Strike",4)
	callbacks[#callbacks]()
	assert(hits==expected)
end
swing(-3,false,1)
swing(10,false,1)
swing(4,true,1)
swing(4,false,2)
assert(h.Health==50)
print("Facing, reach, cover and valid damage passed")
