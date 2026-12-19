-- Revalidate both occupants every tick. A changed pair restarts the countdown.
local S=require(script.Parent.Session)
local function occupant(i)
	local pad=S.World.Pads[i]
	for p,r in pairs(S.Players) do
		if r.area=="Court" and S.live(p) then
			local v=pad.CFrame:PointToObjectSpace(r.root.Position)
			if math.abs(v.X)<=5 and math.abs(v.Z)<=5 and v.Y>0 and v.Y<6
				and r.h.FloorMaterial~=Enum.Material.Air then return p end
		end
	end
end
local function duel(x,y)
	local a=S.World.arena()
	a[1],a[2]=x,y
	S.Duels[a]=true
	local deadline=workspace:GetServerTimeNow()+180
	for i,p in ipairs(a) do
		S.Players[p].match=a
		local center=a.Origin+Vector3.new(0,5,0)
		S.move(p,"Duel",center+Vector3.new(i==1 and -18 or 18,0,0),center)
		p:SetAttribute("Deadline",deadline)
		p:SetAttribute("Objective","Duel vs "..a[3-i].Name)
	end
	local function score(p)
		local r=S.live(p)
		return r and r.match==a and r.h.Health or 0
	end
	repeat task.wait(.1) until score(x)==0 or score(y)==0 or workspace:GetServerTimeNow()>=deadline
	S.Duels[a]=nil
	local diff=score(x)-score(y)
	for i,p in ipairs(a) do
		if S.Players[p] and S.Players[p].match==a then
			S.leave(p,diff==0 and "Draw" or ((diff>0)==(i==1) and "Victory" or "Defeat"))
		end
	end
	a.Close()
end
local x,y,start
while task.wait(.1) do
	local left,right=occupant(1),occupant(2)
	if x~=left or y~=right then
		for _,p in pairs({x,y}) do
			if p:GetAttribute("Area")=="Court" then p:SetAttribute("Objective","") end
		end
		x,y,start=left,right,os.clock()
	end
	if x and y then
		local remaining=math.ceil(5-(os.clock()-start))
		if remaining<=0 then task.spawn(duel,x,y)
		else
			x:SetAttribute("Objective","Duel in "..remaining)
			y:SetAttribute("Objective","Duel in "..remaining)
		end
	end
end
