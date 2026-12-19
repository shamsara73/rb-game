-- Additive poses over the default Animator. Restore the previous pose before
-- each animation evaluation to avoid accumulating transforms on idle joints.
local Run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local rs=game.ReplicatedStorage
local net=rs:WaitForChild("Chrono")
local D=require(rs.Shared.RiderData)
local zones=require(rs.Shared.Zones)
local me=game.Players.LocalPlayer
local debris=game:GetService("Debris")
local poses,restore={},{}
local A=CFrame.Angles
local V=Vector3.new
local function burst(root,color,n)
	local e=Instance.new("ParticleEmitter")
	e.Texture="rbxasset://textures/particles/sparkles_main.dds"
	e.Color=ColorSequence.new(color)
	e.LightEmission=1
	e.Rate=0
	e.Lifetime=NumberRange.new(.12,.38)
	e.Speed=NumberRange.new(9,26)
	e.SpreadAngle=Vector2.new(180,180)
	e.Drag=4
	e.Parent=root
	e:Emit(n)
	debris:AddItem(e,1)
end
local function sound(root,file,speed)
	local s=Instance.new("Sound")
	s.SoundId="rbxasset://sounds/"..file
	s.PlaybackSpeed=speed
	s.Volume=.48
	s.RollOffMaxDistance=65
	s.Parent=root
	s:Play()
	debris:AddItem(s,4)
end
local function pose(c,key,duration,form)
	local h=c:FindFirstChildOfClass("Humanoid")
	local controller=h or c:FindFirstChildOfClass("AnimationController")
	local animator=controller and controller:FindFirstChildOfClass("Animator")
	if animator and D.Animations[key] then
		local animation=Instance.new("Animation")
		animation.AnimationId=D.Animations[key]
		local track=animator:LoadAnimation(animation)
		track.Priority=Enum.AnimationPriority.Action
		track:Play(.06)
		task.delay(duration,function() track:Stop(.1) end)
		return
	end
	local joints={}
	for _,joint in ipairs(c:GetDescendants()) do
		if joint:IsA("Motor6D") and joint.Part1 then joints[joint.Part1.Name]=joint end
	end
	poses[c]={form=form,joints=joints,key=key,start=os.clock(),duration=duration}
end
local shake=0
net.OnClientEvent:Connect(function(op,p,key,color,form,focus)
	local cam=workspace.CurrentCamera
	if op=="Hit" and p and p.Parent and (cam.CFrame.Position-p.Position).Magnitude<100 then
		burst(p,D.Colors.Gold,key>20 and 32 or 12)
		sound(p,"collide.wav",key>20 and .65 or 1.4)
		if (cam.CFrame.Position-p.Position).Magnitude<24 then shake=key>20 and .32 or .12 end
	elseif op=="FX" and p then
		local c=p.Character
		local root=c and c:FindFirstChild("HumanoidRootPart")
		if not root or (cam.CFrame.Position-root.Position).Magnitude>150 then return end
		if p==me and focus and focus.Parent then
			local d=(focus.Position-root.Position)*V(1,0,1)
			if d.Magnitude>.05 then root.CFrame=CFrame.lookAt(root.Position,root.Position+d) end
		end
		local durations={T=.8,Strike1=.33,Strike2=.37,Strike3=.56,Kick=.74,Wave=1.5,Dodge=.46}
		pose(c,key,durations[key],form)
		if key=="T" or key=="Kick" then
			burst(root,D.Colors[color],key=="T" and 100 or 44)
			sound(root,"electronicpingshort.wav",key=="T" and .72 or 1.4)
		elseif key~="Wave" then sound(root,"swordslash.wav",1.2) end
	end
end)
Run.PreAnimation:Connect(function()
	for joint,cf in pairs(restore) do if joint.Parent then joint.Transform=cf end end
	table.clear(restore)
end)
Run.PreSimulation:Connect(function()
	for c,state in pairs(poses) do
		local t=(os.clock()-state.start)/state.duration
		if t>=1 or not c.Parent then poses[c]=nil
		else
			local key=state.key
			local j=state.joints
			local function add(joint,cf)
				if not joint then return end
				restore[joint]=joint.Transform
				joint.Transform=joint.Transform*cf
			end
			local right=j.RightUpperArm or j["Right Arm"]
			local left=j.LeftUpperArm or j["Left Arm"]
			local body=j.LowerTorso or j.Torso
			local k=math.sin(math.pi*t^.8)
			if key=="Dodge" then
				add(body,A(-2*math.pi*t*t*(3-2*t),0,0))
				add(j.RightUpperLeg or j["Right Leg"],A(1.4*k,0,0))
				add(j.LeftUpperLeg or j["Left Leg"],A(1.4*k,0,0))
			elseif key=="Kick" then
				add(body,A(.42*k,-.48*k,0))
				add(j.RightUpperLeg or j["Right Leg"],A(2.05*k,0,0))
				add(left,A(0,0,-1.1*k))
			elseif key=="Wave" then add(right,A(0,0,(2.6+.32*math.sin(19*t))*math.min(1,k*3)))
			elseif key=="T" then
				local legR=j.RightUpperLeg or j["Right Leg"]
				local legL=j.LeftUpperLeg or j["Left Leg"]
				if state.form=="Cyclone" then
					add(body,A(0,math.pi*2*t*t*(3-2*t),.22*k))
					add(right,A(0,0,1.52*k))
					add(left,A(0,0,-1.52*k))
					add(legR,A(1.35*k,0,.64*k))
				elseif state.form=="Deluge" then
					add(body,CFrame.new(0,-.38*k,0)*A(-.28*k,0,0))
					add(right,A(1.25*k,0,-.77*k))
					add(left,A(1.25*k,0,.77*k))
					add(legL,A(.62*k,0,-.28*k))
					add(legR,A(.62*k,0,.28*k))
					add(j.LeftLowerLeg,A(-1.1*k,0,0))
					add(j.RightLowerLeg,A(-1.1*k,0,0))
				else
					add(body,A(-.13*k,.48*k,0))
					add(right,A(1.6*k,0,-.34*k))
					add(left,A(-.85*k,0,-.42*k))
					add(legL,A(.23*k,0,-.46*k))
					add(legR,A(-.23*k,0,.46*k))
				end
			else
				local side=key=="Strike2" and -1 or 1
				add(body,A(-.18*k,.65*k*side,0))
				add(side==1 and right or left,A(1.65*k,0,-.42*side*k))
				add(side==1 and left or right,A(.5*k,0,0))
			end
		end
	end
end)

-- F locks onto the closest enemy rig. Movement stays camera-relative.
local locked=false
local target
-- Touch and keyboard share one toggle. Keep the event in PlayerScripts
-- across character respawns and mark the target on this client only.
local switch=Instance.new("BindableEvent")
switch.Name="ChronoLock"
switch.Parent=script.Parent
local mark=Instance.new("Highlight")
mark.DepthMode=Enum.HighlightDepthMode.Occluded
mark.OutlineColor=Color3.fromRGB(255,192,67)
mark.FillTransparency=1
mark.OutlineTransparency=.24
mark.Enabled=false
mark.Parent=workspace
local function toggle()
	locked=not locked
	target=nil
end
switch.Event:Connect(toggle)
input.InputBegan:Connect(function(i,used)
	if not used and i.KeyCode==Enum.KeyCode.F then toggle() end
end)
local function closest(root)
	local distance=55
	local best
	local function consider(model)
		local other=model and model:FindFirstChild("HumanoidRootPart")
		local h=model and model:FindFirstChildOfClass("Humanoid")
		if other and h and h.Health>0 then
			local d=(root.Position-other.Position).Magnitude
			if d<distance then distance=d best=other end
		end
	end
	if me:GetAttribute("Area")=="Duel" then
		for _,p in ipairs(game.Players:GetPlayers()) do
			if p~=me and p:GetAttribute("Area")=="Duel" then consider(p.Character) end
		end
	else
		for _,arena in ipairs(workspace:GetChildren()) do
			if zones[arena.Name] then
				for _,enemy in ipairs(arena:GetChildren()) do
					if enemy:IsA("Model") then consider(enemy) end
				end
			end
		end
	end
	return best
end
local nextScan=0
Run:BindToRenderStep("ChronoFocus",Enum.RenderPriority.Camera.Value+1,function(dt)
	local c=me.Character
	local root=c and c:FindFirstChild("HumanoidRootPart")
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not h or not root then return end
	local area=me:GetAttribute("Area")
	if area~="Zone" and area~="Duel" then locked=false end
	if not locked or (target and (not target.Parent or (target.Position-root.Position).Magnitude>60)) then target=nil end
	if locked and not target and os.clock()>nextScan then
		nextScan=os.clock()+.2
		target=closest(root)
	end
	local selected=target and target.Parent
	if mark.Adornee~=selected then
		mark.Adornee=selected
		mark.Enabled=selected~=nil
	end
	h.AutoRotate=target==nil
	local cam=workspace.CurrentCamera
	if target then
		local diff=(target.Position-root.Position)*V(1,0,1)
		if diff.Magnitude>.2 then
			local alpha=1-math.exp(-22*dt)
			root.CFrame=root.CFrame:Lerp(CFrame.lookAt(root.Position,root.Position+diff),alpha)
			local focus=root.Position+diff*.38+V(0,1,0)
			local pos=root.Position-diff.Unit*11+V(0,6,0)
			local params=RaycastParams.new()
			params.FilterType=Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances={c,target.Parent}
			local wall=workspace:Raycast(focus,pos-focus,params)
			if wall then pos=wall.Position+wall.Normal*.6 end
			cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(pos,focus),alpha)
		end
	end
	if shake>.005 then
		cam.CFrame=cam.CFrame*CFrame.new(0,math.sin(os.clock()*90)*shake,0)
		shake=shake*math.exp(-19*dt)
	end
end)
