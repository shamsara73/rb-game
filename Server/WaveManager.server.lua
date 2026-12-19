-- Server-owned drone rigs. Direct pursuit on clear ground, paths around cover.
local S=require(script.Parent.Session)
local Melee=require(script.Parent.Melee)
local Art=require(script.Parent.BattleArt)
local stats=require(game.ReplicatedStorage.Shared.EnemyStats)
local paths=game:GetService("PathfindingService")
local V=Vector3.new
local function spawnEnemy(p,a,z,boss,position)
	local kind=boss and "Warden" or "Drone"
	local spec=stats[kind]
	local model=Instance.new("Model")
	model.Name=kind
	local root=Instance.new("Part")
	root.Name="HumanoidRootPart"
	root.Size=boss and V(5,5,5) or V(3,3,3)
	root.Color=boss and Color3.fromRGB(255,45,72) or z.Tint
	root.Material=Enum.Material.Metal
	root.CFrame=CFrame.lookAt(position,position+V(0,0,1))
	root.Transparency=1
	root.Parent=model
	local torso=root:Clone()
	torso.Name="Torso"
	torso.Transparency=1
	torso.CanCollide=false
	torso.Massless=true
	torso.Parent=model
	local motor=Instance.new("Motor6D")
	motor.Name="RootJoint"
	motor.Part0=root
	motor.Part1=torso
	motor.Parent=root
	local head=root:Clone()
	head.Transparency=0
	head.Name="Head"
	head.Material=Enum.Material.Neon
	local scale=boss and 1.56 or 1
	head.Shape=Enum.PartType.Ball
	head.Size=V(1.32,.91,.52)*scale
	head.CFrame=root.CFrame*CFrame.new(0,.28*scale,-1.22*scale)
	head.CanCollide=false
	head.Massless=true
	head.Parent=model
	local weld=Instance.new("WeldConstraint")
	weld.Part0=root
	weld.Part1=head
	weld.Parent=root
	local signal=Art.machine(model,root,head,z.Tint,boss)
	local h=Instance.new("Humanoid")
	h.RequiresNeck=false
	h.HipHeight=.4
	h.MaxHealth=spec.HP*(1+.35*(z.Rank-1))
	h.Health=h.MaxHealth
	h.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOn
	h.WalkSpeed=spec.Speed
	h.Parent=model
	model.PrimaryPart=root
	model.Parent=a.Model
	root:SetNetworkOwner(nil)
	a.enemies[h]=root
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={model}
	task.spawn(function()
		local attack,pathAt=0,0
		local waypoint
		while h.Health>0 and model.Parent and S.live(p) and S.Players[p].match==a do
			local r=S.Players[p]
			local target=r.root.Position
			local delta=target-root.Position
			local now=os.clock()
			local ray=workspace:Raycast(root.Position,delta,params)
			local visible=not ray or ray.Instance:IsDescendantOf(r.h.Parent)
			if now<(h:GetAttribute("Stun") or 0) then
				h:MoveTo(root.Position)
			elseif visible and delta.Magnitude< (boss and 7 or 5) then
				h:MoveTo(root.Position)
				if now>=attack then
					attack=now+spec.Interval
					-- Flash before impact. Moving away or interrupting cancels the hit.
					signal(true)
					local aim=delta.Magnitude>.01 and delta.Unit or root.CFrame.LookVector
					task.wait(boss and .56 or .36)
					if not model.Parent or h.Health<=0 or not S.live(p) or r.match~=a then break end
					signal(false)
					local offset=r.root.Position-root.Position
					local block=workspace:Raycast(root.Position,offset,params)
					if offset.Magnitude<(boss and 9 or 6) and offset:Dot(aim)>0
						and (h:GetAttribute("Stun") or 0)<now and (not block or block.Instance:IsDescendantOf(r.h.Parent)) then
						Melee.damage(r,spec.Damage*z.Rank^.5,aim,boss and 28 or 8,os.clock())
					end
				end
			elseif visible then h:MoveTo(target)
			elseif now>=pathAt then
				pathAt=now+1.2
				local path=paths:CreatePath({AgentRadius=boss and 3 or 2})
				local ok=pcall(function() path:ComputeAsync(root.Position,target) end)
				if not model.Parent then path:Destroy() return end
				waypoint=ok and path:GetWaypoints()[2]
				path:Destroy()
				if waypoint and waypoint.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
				h:MoveTo(waypoint and waypoint.Position or target)
			end
			if root.Position.Y< -8 then model:PivotTo(CFrame.new(a.Origin+V(25,5,0))) end
			task.wait(.22)
		end
		a.enemies[h]=nil
		model:Destroy()
	end)
end
S.Start.Event:Connect(function(p,key)
	local r=S.live(p)
	if not r or r.area~="Map" then return end
	local z=S.Zones[key]
	local a=S.World.arena(key)
	a.zone=key
	a.enemies={}
	r.match=a
	S.move(p,"Zone",a.Origin+V(0,5,20))
	for index=1,#z.Waves+1 do
		local boss=index>#z.Waves
		p:SetAttribute("Objective",key.."   /   "..(boss and "BOSS" or "Wave "..index))
		task.wait(2)
		if not S.live(p) or r.match~=a then return end
		local count=z.Waves[index] or 1
		for i=1,count do
			spawnEnemy(p,a,z,boss,a.Origin+V((i-(count+1)/2)*10,5,-25))
		end
		repeat task.wait(.25) until not next(a.enemies) or r.match~=a or not S.live(p)
		if not S.live(p) or r.match~=a then return end
	end
	local d=r.data
	d.History[key]=(d.History[key] or 0)+1
	d.Clears=d.Clears+1
	d.Coins=d.Coins+z.Coins
	d.XP=d.XP+z.XP
	S.leave(p,"Cleared!  +"..z.Coins.." CC   +"..z.XP.." XP")
end)
