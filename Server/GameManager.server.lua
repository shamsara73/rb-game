-- Central authority for character lifecycle, travel, inventory and combat.
local impulse=require(script.Parent.Impulse)
local S=require(script.Parent.Session)
local Melee=require(script.Parent.Melee)
local Belts=require(script.Parent.Belts)
local Profiles=require(script.Parent.Profiles)
local Players=game:GetService("Players")
local W,D=S.World,S.Data
local pending=0
local closing=false
local function remove(p)
	local r=S.Players[p]
	if not r then return end
	S.Players[p]=nil
	if r.match and r.match.zone then r.match.Close() end
	pending=pending+1
	if not Profiles.save(r,true) then warn("Final save failed",p.UserId) end
	pending=pending-1
end
local function join(p)
	if closing then return end
	pending=pending+1
	local r=Profiles.open(p)
	if not r then
		pending=pending-1
		p:Kick("Profile busy or unavailable. Please rejoin shortly.")
		return
	end
	if closing or p.Parent~=Players then
		Profiles.save(r,true)
		pending=pending-1
		return
	end
	pending=pending-1
	S.Players[p]=r
	r.area="Loading"
	r.player=p
	r.tokens=15
	r.last=os.clock()
	local function spawnRig(c)
		local h=c:WaitForChild("Humanoid",10)
		local root=c:WaitForChild("HumanoidRootPart",10)
		if not h or not root or p.Character~=c or S.Players[p]~=r then return end
		if r.match then S.leave(p,"Match ended") end
		local shield=c:FindFirstChildOfClass("ForceField")
		if shield then shield:Destroy() end
		r.h=h
		r.root=root
		S.move(p,"Lobby",Belts.ready(r.data,D) and W.Lobby or W.Start)
		h.Died:Connect(function()
			if r.h~=h or S.Players[p]~=r then return end
			if r.area=="Zone" then
				local loss=math.min(20,math.floor(r.data.Coins*.05))
				r.data.Coins=r.data.Coins-loss
				S.leave(p,"Defeat   −"..loss.." Chrono Coins")
			elseif r.area~="Duel" then S.leave(p,"Respawning") end
		end)
	end
	p.CharacterAdded:Connect(spawnRig)
	if p.Character then task.spawn(spawnRig,p.Character) end
	while S.Players[p]==r do
		task.wait(60)
		if S.Players[p]==r and not Profiles.save(r,false) and S.Players[p]==r then
			p:Kick("Saving unavailable. Rejoin to protect progress.")
		end
	end
end
Players.PlayerRemoving:Connect(remove)
Players.PlayerAdded:Connect(join)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(join,p) end
game:BindToClose(function()
	closing=true
	for p in pairs(S.Players) do task.spawn(remove,p) end
	while pending>0 do task.wait(.1) end
end)

-- Recheck prompt range and area on every inventory operation.
local function near(r,t)
	return r.area==t[1] and (r.root.Position-t[3].Position).Magnitude<=14
end
for _,t in ipairs(W.Stations) do
	t[4].Triggered:Connect(function(p)
		local r=S.live(p)
		if not r or not near(r,t) then return end
		local key=t[2]
		if (key=="Court" or key=="Map") and not Belts.ready(r.data,D) then
			S.Net:FireClient(p,"Notice","Choose your first belt at the gold shop")
			return
		end
		if W[key] then S.move(p,key,W[key])
		elseif S.Zones[key] then S.Start:Fire(p,key)
		else S.Net:FireClient(p,"Menu",key) end
	end)
end
local function equip(p,r,key)
	local d=r.data
	local shop=near(r,W.Stations[2])
	if not shop and not near(r,W.Stations[1]) then return end
	if D.Items[key] then
		if not Belts.equip(d,D,key,shop) then
			S.Net:FireClient(p,"Notice","Buy this belt for 500 points at the shop")
			return
		end
		if r.suited then
			local fraction=r.h.Health/r.h.MaxHealth
			r.h.MaxHealth=D.Forms[key][1]
			r.h.Health=fraction*r.h.MaxHealth
			r.h.WalkSpeed=D.Forms[key][2]
		end
		S.Net:FireClient(p,"Notice",key.." equipped")
	elseif not shop and D.Colors[key] and Belts.ready(d,D) then d.Color=key
	else return end
	if r.suited then S.Armor(r.h.Parent,d) end
	S.sync(p)
end
local function action(p,r,key,now,direction)
	local a=r.match
	if not Belts.ready(r.data,D) then
		if key=="T" then S.Net:FireClient(p,"Notice","Buy a belt at the gold shop first") end
		return
	end
	if key~="T" and not a then return end
	if key=="Kick" and not r.suited then
		S.Net:FireClient(p,"Notice","Press T to transform before kicking")
		return
	end
	if r.area=="Duel" and workspace:GetServerTimeNow()>=(p:GetAttribute("Deadline") or math.huge) then return end
	if now<r.stun or now<(r.next[key] or 0) or (now<(r.next.lock or 0) and not (key=="Dodge" and now>=(r.next.cancel or math.huge))) then return end
	r.next[key]=now+D.Cooldowns[key]
	r.next.lock=now+.28
	r.next.cancel=nil
	local stats=r.area=="Duel" and D.Duel or D.Forms[r.data.Form]
	local face=r.root.CFrame.LookVector
	local fx=key
	if key=="T" then
		r.suited=not r.suited
		p:SetAttribute("Suited",r.suited)
		local st=r.suited and stats or D.Civilian
		local fraction=r.h.Health/r.h.MaxHealth
		r.h.MaxHealth=st[1]
		r.h.Health=st[1]*fraction
		r.h.WalkSpeed=st[2]
		S.Armor(r.h.Parent,r.suited and r.data or nil)
	elseif key=="Dodge" then
		r.immune=now+.32
		r.perfect=now+.14
		if typeof(direction)=="Vector3" and direction.Magnitude<=1.01 and direction.Magnitude>.1 then
			local flat=Vector3.new(direction.X,0,direction.Z)
			if flat.Magnitude>.1 then face=flat.Unit end
		end
		impulse(r.root,face*53,.19)
	else
		Melee.attack(p,r,key,now)
		return
	end
	S.Net:FireAllClients("FX",p,fx,r.data.Color,r.suited and r.data.Form or nil)
end
S.Net.OnServerEvent:Connect(function(p,key,arg)
	local r=S.live(p)
	if not r or type(key)~="string" or #key>20 then return end
	local now=os.clock()
	r.tokens=math.min(15,r.tokens+(now-r.last)*8)
	r.last=now
	if r.tokens<1 then return end
	r.tokens=r.tokens-1
	if key=="Sync" then S.sync(p)
	elseif key=="Home" and (r.area=="Court" or r.area=="Map") then S.leave(p,"Welcome back")
	elseif key=="Equip" and type(arg)=="string" and #arg<=24 and r.area=="Lobby" then equip(p,r,arg)
	elseif key=="Watch" and r.area=="Lobby" then
		local target
		if not r.watch then
			for a in pairs(S.Duels) do target=a[1] break end
			if not target then S.Net:FireClient(p,"Notice","No active duels") end
		end
		r.watch=target
		p:SetAttribute("Watching",target and target.UserId)
	elseif key=="Wave" and r.area=="Lobby" and now>=(r.next.Wave or 0) then
		r.next.Wave=now+2
		S.Net:FireAllClients("FX",p,key,r.data.Color)
	elseif D.Cooldowns[key] then action(p,r,key,now,arg) end
end)

-- Server-local leaderboard and arena containment.
while task.wait(.25) do
	local list={}
	for p,r in pairs(S.Players) do
		table.insert(list,p)
		if r.watch and r.watch:GetAttribute("Area")~="Duel" then
			r.watch=nil
			p:SetAttribute("Watching",nil)
		end
		if S.live(p) then
			local center=r.match and r.match.Origin or W[r.area]
			if center and (r.root.Position-center).Magnitude>105 then
				r.h.Parent:PivotTo(CFrame.new(center+Vector3.new(0,5,0)))
			end
		end
	end
	table.sort(list,function(a,b) return S.Players[a].data.Clears>S.Players[b].data.Clears end)
	local lines={"ZONE CLEARS   /   SERVER"}
	for i=1,math.min(4,#list) do
		local p=list[i]
		table.insert(lines,p.Name.."    "..S.Players[p].data.Clears)
	end
	W.Board.Text=table.concat(lines,"\n")
end
