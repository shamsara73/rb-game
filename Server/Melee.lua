-- Commit attacks before impact. Only a live attacker in the original match can connect.
local impulse=require(script.Parent.Impulse)
local S=require(script.Parent.Session)
local D=S.Data
local M={}
function M.damage(r,amount,face,power,now)
	if now<r.immune then
		if now<r.perfect then
			r.counter=now+1.35
			S.Net:FireClient(r.player,"Notice","Perfect dodge  /  counter now!")
		end
		return false
	end
	r.h:TakeDamage(amount)
	if r.h.Health>0 then
		r.stun=now+(power>20 and .28 or .1)
		impulse(r.root,face*power,.14)
		S.Net:FireAllClients("Hit",r.root,power)
	end
	return true
end
function M.attack(p,r,key,now)
	local a=r.match
	local stage=4
	if key=="Strike" then
		r.chain=now<r.chainEnd and r.chain%3+1 or 1
		r.chainEnd=now+.96
		stage=r.chain
	end
	local wind=({.1,.13,.2,.31})[stage]
	local power=({5,8,34,48})[stage]
	local range=({6.5,6.8,7.5,9})[stage]
	local recovery=({.38,.4,.64,.82})[stage]
	r.next.lock=now+recovery
	-- Dodge-cancel light recovery after contact. Heavy strikes are committed.
	if stage<=2 then r.next.cancel=now+wind+.06 end
	local face=r.root.CFrame.LookVector
	local start=r.root.Position
	-- Shorten the lunge when already toe-to-toe. Otherwise the kick can
	-- carry the player past the target before its delayed damage check.
	local duration=stage==4 and .22 or .085
	local speed=stage==4 and 30 or 18
	local closest=range+speed*duration
	local focus
	if a.zone then
		for h,root in pairs(a.enemies) do
			if h.Health>0 then
				local delta=root.Position-start
				local distance=delta.Magnitude
				if distance<closest and delta:Dot(face)>=.15*distance then
					closest=distance
					focus=root
				end
			end
		end
		if focus then
			local d=focus.Position-start
			local flat=Vector3.new(d.X,0,d.Z)
			if flat.Magnitude>.05 then face=flat.Unit end
			speed=math.min(speed,math.max(0,(flat.Magnitude-3.5)/duration))
		end
	end
	local counter=now<r.counter
	r.counter=0
	local st=r.suited and (a.zone and D.Forms[r.data.Form] or D.Duel) or D.Civilian
	local damage=st[3]*(D.Combo[stage] or D.KickPower)*(counter and 1.5 or 1)
	if a.zone then damage=damage*(1+math.min(20,math.floor(r.data.XP/100))*.05) end
	local fx=stage==4 and "Kick" or "Strike"..stage
	S.Net:FireAllClients("FX",p,fx,r.data.Color,nil,focus)
	-- Schedule the damage independently of the optional movement constraint.
	task.delay(wind,function()
		local t=os.clock()
		if not a.zone and workspace:GetServerTimeNow()>=(p:GetAttribute("Deadline") or 0) then return end
		if not S.live(p) or r.match~=a or t<r.stun or (start-r.root.Position).Magnitude>14 then return end
		local origin=r.root.Position
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances={r.h.Parent}
		local landed=false
		local function hit(h,root,other)
			local delta=root.Position-origin
			if delta.Magnitude>range or delta:Dot(face)<.24*delta.Magnitude then return end
			local result=workspace:Raycast(origin,delta,params)
			if result and not result.Instance:IsDescendantOf(h.Parent) then return end
			if other then M.damage(other,damage,face,power,t)
			else
				local before=h.Health
				h:TakeDamage(damage)
				local dealt=before-h.Health
				if dealt<=0 then return end
				landed=true
				local status=h.Health>0 and (math.ceil(h.Health).." HP left") or "KO"
				S.Net:FireClient(p,"Impact",string.format("%s   /   %d damage   •   %s",fx,math.ceil(dealt),status))
				if h.Health>0 then
					impulse(root,face*power,.16)
					h:SetAttribute("Stun",t+(power>20 and .45 or .16))
				end
				S.Net:FireAllClients("Hit",root,power)
			end
		end
		if a.zone then
			for h,root in pairs(a.enemies) do if h.Health>0 then hit(h,root) end end
			if not landed and next(a.enemies) and t>=(r.missAt or 0) then
				r.missAt=t+1.4
				S.Net:FireClient(p,"Notice","Miss   /   Move closer and face the target (F locks on)")
			end
		else
			local other=S.live(a[1]==p and a[2] or a[1])
			if other and other.match==a then hit(other.h,other.root,other) end
		end
	end)
	if speed>0 then impulse(r.root,face*speed,duration) end
end
return M
