-- Sample authored poses without an engine. Validate the shared contact clock,
-- staggered motion, recovery to guard and frame-rate independent positions.
math.clamp=function(v,a,b) return math.max(a,math.min(v,b)) end
Color3={fromRGB=function()return {} end}
local data=dofile("Shared/RiderData.module.lua")
local motion=dofile("Shared/FightMotion.lua")
local function sample(key,t,move)
	local out={}
	motion.sample(function(slot,x,y,z,a,b,c)
		assert(not out[slot])
		out[slot]={x,y,z,a or 0,b or 0,c or 0}
	end,key,t,data.Beats,1.4,move or 0,0)
	return out
end
for _,key in ipairs({"Strike1","Strike2","Strike3","Kick","Dodge"}) do
	local beat=data.Beats[key] or {.23,.46}
	local peak=sample(key,beat[1])
	local rest=sample(nil,0)
	if key=="Kick" then
		assert(peak.RH[1]>90 and peak.RK[1]>-15)
		assert(sample(key,.18).RK[1]<-90)
	elseif key=="Dodge" then
		assert(peak.Root[5]<-.7)
	else
		local hand=key=="Strike2" and "LA" or "RA"
		assert(peak[hand][1]>95)
		assert(sample(key,beat[1]*.5)[hand][1]<20)
	end
	for _,fps in ipairs({30,60,144}) do
		for frame=0,math.ceil(beat[2]*fps) do
			local t=math.min(frame/fps,beat[2])
			local pose=sample(key,t)
			for slot,values in pairs(pose) do
				for i,n in ipairs(values) do
					assert(math.abs(n)<400)
					if t>=beat[2] then
						local difference=math.abs(n-rest[slot][i])
						assert(difference<.001 or math.abs(difference-360)<.001,key.." "..slot)
					end
				end
			end
		end
	end
end
print("Contact, chamber, recovery and guard curves passed at 30/60/144 FPS")
