-- Additive poses over the default Animator. Restore the previous pose before
-- each animation evaluation to avoid accumulating transforms on idle joints.
local Run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local rs=game.ReplicatedStorage
local net=rs:WaitForChild("Chrono")
local D=require(rs.Shared.RiderData)
local fight=require(rs.Shared.FightMotion)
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
-- Keep one joint map per visible combatant. Motor6D axes differ between
-- R6 and R15, so convert from body space using the rest joint orientation.
local fighters={}
local assist,assistEnd
local function rigFor(c)
	local r=fighters[c]
	if r then return r end
	local parts={}
	for _,j in ipairs(c:GetDescendants()) do
		if j:IsA("Motor6D") and j.Part1 then parts[j.Part1.Name]=j end
	end
	local classic=parts.Torso~=nil
	local joints={
		Root=parts.LowerTorso or parts.Torso,Waist=parts.UpperTorso,Head=parts.Head,
		RA=parts.RightUpperArm or parts["Right Arm"],LA=parts.LeftUpperArm or parts["Left Arm"],
		RE=parts.RightLowerArm,LE=parts.LeftLowerArm,
		RH=parts.RightUpperLeg or parts["Right Leg"],LH=parts.LeftUpperLeg or parts["Left Leg"],
		RK=parts.RightLowerLeg,LK=parts.LeftLowerLeg,RF=parts.RightFoot,LF=parts.LeftFoot,
	}
	r={joints=joints,classic=classic,weight=0,previous={},blend={},side=0,forward=0}
	fighters[c]=r
	return r
end
local function ribbon(c,key,color,contact)
	local name=key=="Kick" and "RightFoot" or key=="Strike2" and "LeftHand" or "RightHand"
	local limb=c:FindFirstChild(name) or c:FindFirstChild(key=="Kick" and "Right Leg" or key=="Strike2" and "Left Arm" or "Right Arm")
	if not limb then return end
	local a=Instance.new("Attachment",limb)
	local b=Instance.new("Attachment",limb)
	a.Position=V(0,-limb.Size.Y*.47,0)
	b.Position=V(0,limb.Size.Y*.17,0)
	local trail=Instance.new("Trail")
	trail.Attachment0=a
	trail.Attachment1=b
	trail.FaceCamera=true
	trail.LightEmission=.9
	trail.Color=ColorSequence.new(Color3.new(1,1,1),color)
	trail.Transparency=NumberSequence.new(.17,1)
	trail.WidthScale=NumberSequence.new(1,0)
	trail.Lifetime=key=="Kick" and .145 or .092
	trail.MinLength=.055
	trail.Enabled=false
	trail.Parent=limb
	task.delay(contact*.46,function() if trail.Parent then trail.Enabled=true end end)
	task.delay(contact+.058,function() if trail.Parent then trail.Enabled=false end end)
	for _,item in ipairs({a,b,trail}) do debris:AddItem(item,contact+.32) end
end
local function playCombat(c,key,color)
	local state=rigFor(c)
	state.blend=table.clone(state.previous)
	state.key=key
	state.start=os.clock()
	state.duration=key=="Dodge" and .46 or D.Beats[key][2]
	poses[c]=nil
	if D.Beats[key] then ribbon(c,key,D.Colors[color] or D.Colors.Ice,D.Beats[key][1]) end
end
local rad=math.rad
local function sampleRig(c,r,root,dt,now)
	local localVelocity=root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local smooth=1-math.exp(-16*dt)
	r.forward=r.forward+(math.clamp(-localVelocity.Z/20,-1,1)-r.forward)*smooth
	r.side=r.side+(math.clamp(localVelocity.X/20,-1,1)-r.side)*smooth
	local elapsed=now-(r.start or 0)
	if elapsed>=(r.duration or 0) then r.key=nil end
	local cross=math.min(1,elapsed/.042)
	local sinceHit=now-(r.hit or -1)
	local recoil=math.max(0,1-sinceHit/.26)^2*math.min(1,sinceHit/.038)*(r.power or 0)
	local stride=math.min(1,math.abs(r.side)+math.abs(r.forward))
	local function apply(slot,x,y,z,dx,dy,dz)
		local j=r.joints[slot]
		if not j or not j.Parent then return end
		local leg=slot=="RH" or slot=="LH" or slot=="RK" or slot=="LK" or slot=="RF" or slot=="LF"
		if slot=="Root" then
			if r.classic then
				x=x+.41*(-5-10*r.forward+1.6*math.sin(now*3.6))
				y=y*2.25
			end
			x=x+recoil*18
		elseif slot=="Waist" then x=x+recoil*17
		elseif slot=="Head" then x=x+recoil*14
		elseif r.classic and (slot=="RA" or slot=="LA") then x=x+11 end
		local basis=j.C0.Rotation
		local wanted=basis:Inverse()*CFrame.new(dx or 0,dy or 0,dz or 0)*A(rad(x),rad(y),rad(z))*basis
		if cross<1 and r.blend[slot] then wanted=r.blend[slot]:Lerp(wanted,cross) end
		r.previous[slot]=wanted
		local base=j.Transform
		restore[j]=base
		local w=r.weight
		if leg then
			local plant=r.key and math.min(1,math.sin(math.pi*math.clamp(elapsed/r.duration,0,1))*1.42) or 0
			w=w*(1-stride*.96*(1-plant))
		end
		j.Transform=base:Lerp(wanted,w)
	end
	fight.sample(apply,r.key,elapsed,D.Beats,now,r.forward,r.side)
end
local function mixCombat(dt)
	local now=os.clock()
	local camera=workspace.CurrentCamera
	if not camera then return end
	for _,p in ipairs(game.Players:GetPlayers()) do
		local c=p.Character
		local area=p:GetAttribute("Area")
		local root=c and c:FindFirstChild("HumanoidRootPart")
		local near=root and (root.Position-camera.CFrame.Position).Magnitude<115
		local active=near and (area=="Zone" or area=="Duel") and not poses[c]
		if active and not fighters[c] then rigFor(c) end
		local r=c and fighters[c]
		if r then
			r.weight=math.clamp(r.weight+(active and 1 or -1)*dt*8,0,1)
			if not near or not r.joints.Root or r.weight==0 then fighters[c]=nil
			elseif not poses[c] then sampleRig(c,r,root,dt,now) end
		end
	end
	for c in pairs(fighters) do if not c.Parent then fighters[c]=nil end end
end
local shake=0
net.OnClientEvent:Connect(function(op,p,key,color,form,focus)
	local cam=workspace.CurrentCamera
	if op=="Hit" and p and p.Parent and (cam.CFrame.Position-p.Position).Magnitude<100 then
		-- A short contact flash stays attached to the moving victim.
		local flash=Instance.new("Highlight")
		flash.Adornee=p.Parent
		flash.DepthMode=Enum.HighlightDepthMode.Occluded
		flash.OutlineTransparency=1
		flash.FillColor=key>20 and D.Colors.Gold or Color3.new(1,1,1)
		flash.FillTransparency=.52
		flash.Parent=p.Parent
		game:GetService("TweenService"):Create(flash,TweenInfo.new(.115),{FillTransparency=1}):Play()
		debris:AddItem(flash,.13)
		local victim=fighters[p.Parent]
		if victim then
			victim.hit=os.clock()
			victim.power=key>20 and 1 or .46
		end
		burst(p,D.Colors.Gold,key>20 and 32 or 12)
		sound(p,"collide.wav",key>20 and .65 or 1.4)
		if (cam.CFrame.Position-p.Position).Magnitude<24 then shake=key>20 and .32 or .12 end
	elseif op=="FX" and p then
		local c=p.Character
		local root=c and c:FindFirstChild("HumanoidRootPart")
		if not root or (cam.CFrame.Position-root.Position).Magnitude>150 then return end
		if p==me and focus and focus.Parent then
			assist=focus
			assistEnd=os.clock()+.13
		end
		local duration=D.Beats[key] and D.Beats[key][2] or ({T=.8,Wave=1.5,Dodge=.46})[key]
		if (D.Beats[key] or key=="Dodge") and not D.Animations[key] then
			playCombat(c,key,color)
		else
			pose(c,key,duration,form)
		end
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
Run.PreSimulation:Connect(function(dt)
	mixCombat(dt)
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
			if key=="Wave" then add(right,A(0,0,(2.6+.32*math.sin(19*t))*math.min(1,k*3)))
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
	if assist and (not assist.Parent or os.clock()>assistEnd or area~="Zone") then assist=nil end
	if assist and not target then
		local diff=(assist.Position-root.Position)*V(1,0,1)
		if diff.Magnitude>.05 then
			root.CFrame=root.CFrame:Lerp(CFrame.lookAt(root.Position,root.Position+diff),1-math.exp(-33*dt))
		end
	end
	h.AutoRotate=target==nil and assist==nil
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
