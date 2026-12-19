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
	local counter=now<r.counter
	r.counter=0
	local st=r.suited and (a.zone and D.Forms[r.data.Form] or D.Duel) or D.Civilian
	local damage=st[3]*(D.Combo[stage] or D.KickPower)*(counter and 1.5 or 1)
	if a.zone then damage=damage*(1+math.min(20,math.floor(r.data.XP/100))*.05) end
	local fx=stage==4 and "Kick" or "Strike"..stage
	S.Net:FireAllClients("FX",p,fx,r.data.Color)
	-- A short step carries momentum without teleporting through walls.
	impulse(r.root,face*(stage==4 and 30 or 18),stage==4 and .22 or .085)
	task.delay(wind,function()
		local t=os.clock()
		if not a.zone and workspace:GetServerTimeNow()>=(p:GetAttribute("Deadline") or 0) then return end
		if not S.live(p) or r.match~=a or t<r.stun or (start-r.root.Position).Magnitude>14 then return end
		local origin=r.root.Position
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances={r.h.Parent}
		local function hit(h,root,other)
			local delta=root.Position-origin
			if delta.Magnitude>range or delta:Dot(face)<.24*delta.Magnitude then return end
			local result=workspace:Raycast(origin,delta,params)
			if result and not result.Instance:IsDescendantOf(h.Parent) then return end
			if other then M.damage(other,damage,face,power,t)
			else
				h:TakeDamage(damage)
				if h.Health>0 then
					impulse(root,face*power,.16)
					h:SetAttribute("Stun",t+(power>20 and .45 or .16))
				end
				S.Net:FireAllClients("Hit",root,power)
			end
		end
		if a.zone then
			for h,root in pairs(a.enemies) do if h.Health>0 then hit(h,root) end end
		else
			local other=S.live(a[1]==p and a[2] or a[1])
			if other and other.match==a then hit(other.h,other.root,other) end
		end
	end)
end
return M
