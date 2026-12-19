-- Private transformation stage. All pieces are local and the real camera,
-- collision rig, stats and cooldowns remain under normal gameplay control.
local players=game:GetService("Players")
local player=players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local rs=game:GetService("ReplicatedStorage")
local net=rs:WaitForChild("Chrono")
local shared=rs:WaitForChild("Shared")
local H=require(shared:WaitForChild("Henshin"))
local D=require(shared:WaitForChild("RiderData"))
local armor=require(shared:WaitForChild("Armor"))
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb,scale=Color3.fromRGB,UDim2.fromScale
local sin,cos,pi=math.sin,math.cos,math.pi
local white,ink=rgb(236,249,255),rgb(5,9,20)
local active
local function stop()
	local scene=active
	if not scene then return end
	active=nil
	if scene.tick then scene.tick:Disconnect() end
	scene.gui:Destroy()
	if scene.audio then scene.audio:Destroy() end
end
local function ui(parent,kind,x,y,w,h,tint)
	local o=Instance.new(kind)
	o.Position=scale(x,y)
	o.Size=scale(w,h)
	o.BorderSizePixel=0
	o.BackgroundColor3=tint or ink
	o.BackgroundTransparency=tint and 0 or 1
	o.Parent=parent
	return o
end
local function label(parent,text,x,y,w,h,tint,font)
	local l=ui(parent,"TextLabel",x,y,w,h)
	l.Font=font or Enum.Font.Code
	l.TextColor3=tint
	l.TextScaled=true
	l.Text=text
	return l
end
local function prop(world,size,tint)
	local part=Instance.new("Part")
	part.Anchored=true
	part.CanCollide=false
	part.Material=Enum.Material.Neon
	part.Size=size
	part.Color=tint
	part.Parent=world
	return part
end
local function segment(part,a,b,width)
	part.Size=V(width,width,(a-b).Magnitude)
	part.CFrame=CFrame.lookAt((a+b)*.5,b)
end

-- Reuse the exact equipped suit design on a normalized stunt rig. Detach
-- its decorative welds so the plates can fly independently into their sockets.
local function assemble(world,key,color)
	local rig=Instance.new("Model",world)
	local rest={}
	local function bone(name,x,y,z,w,h,d)
		local p=prop(rig,V(w,h,d),ink)
		p.Name=name
		p.Transparency=1
		p.CFrame=C(x,y,z)
		rest[name]=p.CFrame
	end
	bone("Head",0,2,0,1.18,1.1,1)
	bone("UpperTorso",0,.72,0,2,1.4,1)
	bone("LowerTorso",0,-.24,0,1.92,.55,1)
	for _,side in ipairs({-1,1}) do
		local prefix=side==1 and "Right" or "Left"
		bone(prefix.."UpperArm",side*1.52,.82,0,1,1,1)
		bone(prefix.."LowerArm",side*1.52,-.14,0,1,1,1)
		bone(prefix.."Hand",side*1.52,-.8,0,.8,.46,.85)
		bone(prefix.."UpperLeg",side*.54,-.96,0,.96,1.11,1)
		bone(prefix.."LowerLeg",side*.54,-2,0,.94,1.12,1)
		bone(prefix.."Foot",side*.54,-2.69,-.12,1,.4,1.2)
	end
	armor(rig,{Form=key,Color=color,Belt=key})
	-- A dark undersuit stays on the skeleton while the outer plates are in flight.
	local lining={}
	for name in pairs(rest) do
		local bonePart=rig:FindFirstChild(name)
		local under=prop(world,bonePart.Size*.93,rgb(11,20,34))
		under.Material=Enum.Material.SmoothPlastic
		Instance.new("SpecialMesh",under).MeshType=Enum.MeshType.Sphere
		lining[name]=under
	end
	local parts={}
	for _,p in ipairs(rig.Suit:GetChildren()) do
		local joint=p:FindFirstChildOfClass("Weld")
		if joint then
			local name=joint.Part0.Name
			local i=#parts+1
			local theta=i*2.39996
			local neon=p.Material==Enum.Material.Neon
			local arrival=H.arrival(name,neon)
			local flight=V(cos(theta)*4.5,sin(i*1.7)*2.8,math.abs(sin(theta))*3)
			table.insert(parts,{p=p,name=name,offset=joint.C0,arrival=arrival,flight=flight,
				alpha=p.Transparency,tint=p.Color,neon=neon,spin=theta%5-2.5})
			joint:Destroy()
			p.Anchored=true
		end
	end
	local function around(p,rotation) return C(p)*rotation*C(-p) end
	return function(t,f)
		local wind=key=="Cyclone"
		local heavy=key=="Deluge"
		local stance=f.release
		local finish=f.finish
		local tilt=heavy and -.26*(1-finish) or -.1*f.brace
		local yaw=wind and f.turn*pi*2 or (key=="Voltus" and .38 or -.21)*stance
		local lift=wind and sin(pi*f.turn)*.63 or (heavy and -.29*f.brace or 0)
		local base=C(0,lift,0)*A(0,yaw,0)
		local chest=base*A(tilt,0,0)
		local joints={LowerTorso=base,UpperTorso=chest,Head=chest*around(V(0,1.48,0),A(-.27*f.brace+.08*finish,-yaw*.5*finish*(wind and 0 or 1),0))}
		for _,s in ipairs({-1,1}) do
			local side=s==1 and "Right" or "Left"
			local spread=wind and 1.4 or (heavy and .72 or 1.04)
			local aim=wind and .37 or (heavy and .69 or (s==1 and 1.58 or -.6))
			local arm=chest*around(V(s*1.42,1.22,0),A(.33*f.brace+aim*finish,0,s*(.12+spread*stance*(1-finish)+(wind and 1.12 or .24)*finish-.52*f.brace)))
			local fore=arm*around(V(s*1.52,.32,0),A(.65*f.brace+(heavy and .78 or .13)*finish,0,-s*.38*f.brace))
			joints[side.."UpperArm"]=arm
			joints[side.."LowerArm"]=fore
			joints[side.."Hand"]=fore
			local leg=base*around(V(s*.54,-.5,0),A(wind and s==1 and 1.25*sin(pi*f.turn) or .07*s*stance,0,s*(.06+.12*stance)))
			joints[side.."UpperLeg"]=leg
			joints[side.."LowerLeg"]=leg
			joints[side.."Foot"]=leg
		end
		for name,under in pairs(lining) do
			under.CFrame=joints[name]*rest[name]
			under.Transparency=H.ease(t,2.14,2.25)
		end
		for _,item in ipairs(parts) do
			local p=item.p
			local u=item.arrival==0 and 1 or H.ease(t,item.arrival-.43,item.arrival)
			local offset=1-u
			local at=joints[item.name]*rest[item.name]*item.offset
			-- Unlit pressure shell keeps a continuous silhouette before ignition.
			if u==0 and not item.neon then
				p.CFrame=at
				p.Color=ink
				p.Transparency=.08
			else
				p.CFrame=(at+item.flight*offset)*A(0,item.spin*offset,offset*.62)
				p.Transparency=math.max(item.alpha,1-math.min(1,u*4))
				p.Color=item.tint:Lerp(white,.74*math.max(0,1-math.abs(t-item.arrival)*8))
			end
		end
	end
end

-- A fixed pool of strokes forms branching arcs, helical contrails or rain.
-- No new instances are created by the frame loop.
local function weather(world,key,accent)
	local strokes,halo={},{}
	for i=1,36 do
		strokes[i]=prop(world,V(.05,.05,1),i%4==0 and white or accent)
		halo[i]=prop(world,V(.05,.05,1),i%3==0 and white or accent)
	end
	local function bolt(j,n,beat)
		local x=(j%2==0 and -1 or 1)*(2.7+.84*sin(j*8.64+beat+n*4.79))
		return V(x,5-n*1.02,.5+sin(j*6.3+n+beat))
	end
	return function(t,f)
		local shock=H.ease(t,H.Impact,H.Impact+.64)
		local radius=3.26+.45*f.charge+shock*1.5
		local vanish=1-H.ease(t,.5,1.12)
		for i=1,36 do
			local a=i*pi/18+t*.24
			local p=halo[i]
			p.CFrame=C(0,0,2.65)*A(0,0,a)*C(0,radius,0)
			p.Size=V(radius*.143,i%3==0 and .18 or .04,.045)
			p.Transparency=math.max(vanish,.36+.28*sin(t*2+i*.35)-f.impact*.45)
			local line=strokes[i]
			local n=(i-1)%9
			local j=math.floor((i-1)/9)
			if key=="Voltus" then
				local beat=math.floor(t*8)
				segment(line,bolt(j,n,beat),bolt(j,n+1,beat),j<2 and .055 or .025)
				line.Transparency=math.max(vanish,.56+.26*sin(j+beat)-.27*f.impact)
			elseif key=="Cyclone" then
				local phase=t*4.7+j*pi*.5
				local function curl(k)
					local b=phase+k*.27
					local r=2.8+.28*sin(b*2)+shock
					return V(r*cos(b),-3.15+k*.32+j*1.1,r*sin(b))
				end
				segment(line,curl(n),curl(n+1),.018+.012*n)
				line.Transparency=math.max(vanish,.88-.059*n)
			else
				local y=6-((t*10+i*3.71)%11)
				local top=V(5.4*sin(i*2.4),y,1.9*cos(i*1.45)+.38)
				segment(line,top,top+V(.06,-.57-.14*(i%5),0),i%3==0 and .052 or .023)
				line.Transparency=math.max(vanish,.42+.22*cos(i))
			end
		end
	end
end

local function build(scene,key,color)
	local gui=scene.gui
	local form=H.Forms[key]
	local accent=D.Colors[color] or D.Colors[key]
	local bg=ui(gui,"CanvasGroup",0,0,1,1,ink)
	bg.GroupTransparency=1
	bg.Active=true
	local backdrop=ui(bg,"Frame",0,0,1,1,white)
	local g=Instance.new("UIGradient",backdrop)
	g.Rotation=68
	g.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,ink),
		ColorSequenceKeypoint.new(.58,ink:Lerp(accent,.26)),
		ColorSequenceKeypoint.new(1,ink)})
	local frame=ui(bg,"ViewportFrame",0,0,1,1)
	frame.LightDirection=V(-.6,-.65,1).Unit
	frame.LightColor=white
	local camera=Instance.new("Camera",frame)
	frame.CurrentCamera=camera
	local world=Instance.new("WorldModel",frame)
	local rider=assemble(world,key,color)
	local storm=weather(world,key,accent)
	ui(bg,"Frame",0,0,1,.079,ink)
	ui(bg,"Frame",0,.921,1,.079,ink)
	local phase=label(bg,"",.038,.023,.46,.031,accent)
	phase.TextXAlignment=Enum.TextXAlignment.Left
	local skip=ui(bg,"TextButton",.75,.015,.225,.05)
	skip.Text="SKIP   [ SPACE ]"
	skip.Font=Enum.Font.Code
	skip.TextColor3=white
	skip.TextScaled=true
	Instance.new("UITextSizeConstraint",skip).MaxTextSize=17
	skip.Activated:Connect(stop)
	local progress=ui(bg,"Frame",0,.92,0,.004,accent)
	local bar=ui(bg,"Frame",0,.078,1,.002,accent)
	local cap=label(bg,"M E R I D I A N    /    D R I V E R    "..form.number,.12,.948,.76,.028,white)
	local title=label(bg,string.upper(key),0,0,.41,.14,white,Enum.Font.GothamBlack)
	local subtitle=label(bg,form.name,0,0,.4,.042,accent,Enum.Font.GothamBold)
	local glint=ui(bg,"Frame",0,.5,1,.004,accent)
	local emblem=ui(bg,"Frame",.464,.45,.072,.1)
	Instance.new("UIAspectRatioConstraint",emblem).AspectRatio=1
	local icons=require(shared.StormIcons)
	icons.draw(emblem,key,accent)
	local cues={}
	local function cue(time,file,rate,volume)
		local snd=Instance.new("Sound",scene.audio)
		snd.SoundId="rbxasset://sounds/"..file
		snd.PlaybackSpeed=rate
		snd.Volume=volume
		table.insert(cues,{at=time,sound=snd})
	end
	cue(0,"electronicpingshort.wav",.61*form.pitch,.54)
	cue(.48,"electronicpingshort.wav",form.pitch,.45)
	cue(.81,"swordslash.wav",.65*form.pitch,.39)
	for _,at in ipairs({1.29,1.71,1.99,2.19}) do cue(at,"collide.wav",.66+at*.35,.24) end
	cue(2.69,"electronicpingshort.wav",1.54*form.pitch,.46)
	cue(H.Impact,"collide.wav",.44,.64)
	cue(H.Impact,"swordslash.wav",form.pitch*.76,.47)
	cue(H.Impact+.18,"electronicpingshort.wav",.86*form.pitch,.32)
	local phases={driver="01   /   DRIVER LINK",assemble="02   /   ARMOR SYNC",visor="03   /   IGNITION",hero="04   /   RIDER ONLINE"}
	return function(t)
		local f=H.frame(t)
		local size=frame.AbsoluteSize
		local aspect=math.max(.33,size.X/math.max(1,size.Y))
		local portrait=aspect<1.44
		for _,v in ipairs(cues) do
			if not v.done and t>=v.at then
				v.done=true
				if t-v.at<.2 then v.sound:Play() end
			end
		end
		rider(t,f)
		storm(t,f)
		bg.GroupTransparency=f.fade
		phase.Text=phases[f.shot]
		frame.Ambient=rgb(123,140,169):Lerp(white,.38*f.impact)
		progress.Size=scale(t/H.Duration,.004)
		bar.BackgroundTransparency=.25+.25*sin(t*5)
		local eye,focus,fov
		local zoom=math.max(1,.84/aspect)
		if f.shot=="driver" then
			eye=V(1.08-1.2*f.charge,-.54+.35*f.charge,-.82-(2.45-.69*f.charge)*zoom)
			focus=V(0,-.18,-.73)
			fov=29
		elseif f.shot=="assemble" then
			local a=(1-H.ease(t,.86,2.27))*1.12+form.angle
			eye=V(sin(a)*10.5*zoom,-1.28+2.3*f.turn,-cos(a)*10.5*zoom)
			focus=V(0,.1,0)
			fov=48
		elseif f.shot=="visor" then
			local u=H.ease(t,2.27,H.Impact)
			local head=V(0,2,0)
			local a=key=="Voltus" and .38 or (key=="Deluge" and -.21 or 0)
			eye=head+A(0,a,0)*V((1-u)*1.55,.06,-.85-(3.85-u*1.63)*zoom)
			focus=head
			fov=35
		else
			local a=form.angle*(1-.44*f.title)
			local distance=(10.8+f.impact*1.9)*zoom
			eye=V(sin(a)*distance,-1.4,-cos(a)*distance)
			focus=portrait and V(0,-.69,0) or V(1.5,0,0)
			fov=portrait and 49 or 44
		end
		camera.CFrame=CFrame.lookAt(eye,focus)
		camera.FieldOfView=fov
		local x=portrait and .16 or .038
		local w=portrait and .68 or .35
		local y=portrait and .73 or .56
		title.Position=scale(x-.12*(1-f.title),y)
		title.Size=scale(w,portrait and .097 or .126)
		subtitle.Position=scale(x,y+(portrait and .099 or .137))
		subtitle.Size=scale(w,.036)
		title.TextTransparency=1-f.title
		subtitle.TextTransparency=1-f.title
		glint.BackgroundTransparency=1-.68*f.impact
		glint.Size=scale(1,.003+.018*f.impact)
		emblem.Visible=t>.69 and t<.86
		cap.TextTransparency=.18
	end
end

-- A short spatial pulse is visible to nearby players even if the owner skips.
local function pulse(root,key,color)
	local base=root.CFrame
	local tween=game:GetService("TweenService")
	local folder=Instance.new("Folder",workspace)
	folder.Name="DriverPulse"
	game:GetService("Debris"):AddItem(folder,.86)
	local accent=D.Colors[color] or D.Colors[key]
	local light=Instance.new("PointLight",root)
	light.Color=accent
	light.Brightness=2.8
	light.Range=13
	game:GetService("Debris"):AddItem(light,.65)
	tween:Create(light,TweenInfo.new(.58),{Brightness=0}):Play()
	for i=1,18 do
		local a=i*pi/9
		local piece=prop(folder,V(.085,.74,.085),i%3==0 and white or accent)
		local origin=base*A(0,a,0)
		local destination
		if key=="Cyclone" then
			piece.CFrame=origin*C(0,-2.45,1.3)*A(0,0,1.18)
			destination=origin*A(0,1.8,0)*C(0,1.25+(i%4)*.72,3.2)*A(0,0,1.22)
		elseif key=="Deluge" then
			piece.CFrame=origin*C(0,-2.5,1)
			destination=origin*C(0,-1.83+(i%3)*.65,5.5)*A(-1.12,0,0)
		else
			piece.CFrame=origin*C(0,4+(i%4),2.35)*A(.27,0,.34)
			destination=origin*C(0,-2.62,1.4+(i%3)) * A(-.46,0,-.31)
		end
		tween:Create(piece,TweenInfo.new(.44+(i%3)*.08,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
			{CFrame=destination,Transparency=1,Size=V(.025,1.96,.025)}):Play()
	end
end

local function begin(c,key,color)
	stop()
	local scene={form=key,gui=Instance.new("ScreenGui"),audio=Instance.new("Folder")}
	active=scene
	scene.gui.Name="StormCinema"
	scene.gui.IgnoreGuiInset=true
	scene.gui.ResetOnSpawn=false
	scene.gui.DisplayOrder=80
	scene.gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	scene.gui.Parent=pg
	scene.audio.Parent=game:GetService("SoundService")
	local ok,update=pcall(build,scene,key,color)
	if not ok then stop() warn("Driver stage",update) return end
	local start=os.clock()
	local h=c:FindFirstChildOfClass("Humanoid")
	scene.tick=run.RenderStepped:Connect(function()
		if active~=scene then return end
		local t=os.clock()-start
		if t>=H.Duration or not h or h.Health<=0 or h.MoveDirection.Magnitude>.1
			or player.Character~=c or player:GetAttribute("Area")~="Lobby"
			or player:GetAttribute("Watching") or player:GetAttribute("QuickHenshin") then
			stop()
			return
		end
		local success,err=pcall(update,t)
		if not success then stop() warn("Driver shot",err) end
	end)
end
input.InputBegan:Connect(function(i)
	if active and (i.KeyCode==Enum.KeyCode.Space or i.KeyCode==Enum.KeyCode.ButtonB
		or i.KeyCode==Enum.KeyCode.Escape) then stop() end
end)
player.CharacterRemoving:Connect(stop)
net.OnClientEvent:Connect(function(op,p,key,color,form)
	if op=="Menu" or (op=="State" and active and (key~="Lobby" or p.Form~=active.form)) then stop() end
	if op~="FX" or key~="T" or not p then return end
	if p==player then stop() end
	local c=p.Character
	local root=c and c:FindFirstChild("HumanoidRootPart")
	if not root or not H.Forms[form] then return end
	if p==player and player:GetAttribute("Area")=="Lobby" and not player:GetAttribute("Watching")
		and not player:GetAttribute("QuickHenshin") then
		begin(c,form,color)
	end
	local cam=workspace.CurrentCamera
	if cam and (cam.CFrame.Position-root.Position).Magnitude<90 then pulse(root,form,color) end
end)
