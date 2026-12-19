-- Chrono / Storm Observatory. Menus preview locally. Only server snapshots
-- acknowledge a purchase, change ownership, or modify the point balance.
local players=game:GetService("Players")
local player=players.LocalPlayer
local rs=game:GetService("ReplicatedStorage")
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local net=rs:WaitForChild("Chrono")
local shared=rs:WaitForChild("Shared")
local D=require(shared:WaitForChild("RiderData"))
local armor=require(shared:WaitForChild("Armor"))
local icons=require(shared:WaitForChild("StormIcons"))
local rgb,V=Color3.fromRGB,Vector3.new
local ink,navy,titanium=rgb(8,15,27),rgb(17,30,46),rgb(49,72,92)
local ivory,muted,amber,cyan=rgb(250,248,237),rgb(175,200,217),rgb(255,195,87),rgb(97,236,232)
local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
local gui=Instance.new("ScreenGui")
gui.Name="ChronoHUD"
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")

-- Use proportional composition with pixel caps on copy, corners and panels.
local function place(o,x,y,w,h)
	o.Position=UDim2.fromScale(x,y)
	o.Size=UDim2.fromScale(w,h)
end
local function box(parent,x,y,w,h,tint,radius,class)
	local f=Instance.new(class or "Frame")
	place(f,x,y,w,h)
	f.BorderSizePixel=0
	f.BackgroundTransparency=tint and 0 or 1
	f.BackgroundColor3=tint or ink
	if radius then Instance.new("UICorner",f).CornerRadius=UDim.new(0,radius) end
	f.Parent=parent
	return f
end
local function stroke(parent,color,alpha)
	local s=Instance.new("UIStroke")
	s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	s.Color=color
	s.Transparency=alpha or 0
	s.Parent=parent
	return s
end
local function text(parent,copy,x,y,w,h,tint,max,align,font)
	local t=box(parent,x,y,w,h,nil,nil,"TextLabel")
	t.Text=copy
	t.TextColor3=tint
	t.Font=font or Enum.Font.GothamBold
	t.TextScaled=true
	t.TextXAlignment=align or Enum.TextXAlignment.Center
	Instance.new("UITextSizeConstraint",t).MaxTextSize=max
	return t
end
local function button(parent,x,y,w,h,color)
	local b=box(parent,x,y,w,h,color,7,"TextButton")
	b.Text=""
	return b
end
local function square(parent,x,y,w,h)
	local f=box(parent,x,y,w,h)
	f.AnchorPoint=Vector2.new(.5,.5)
	Instance.new("UIAspectRatioConstraint",f).AspectRatio=1
	return f
end
local function capped(parent,x,y,w,h,width,height,ax,ay,color)
	local f=box(parent,x,y,w,h,color,9)
	f.AnchorPoint=Vector2.new(ax,ay)
	Instance.new("UISizeConstraint",f).MaxSize=Vector2.new(width,height)
	return f
end
local function gradient(frame,start,finish,angle)
	local g=Instance.new("UIGradient")
	g.Rotation=angle
	g.Color=ColorSequence.new(start,finish)
	g.Parent=frame
	return g
end

-- In-play layout keeps the reticle and mobile joystick clear.
local hud=box(gui,0,0,1,1)
local status=capped(hud,.018,.024,.42,.138,366,93,0,0,ink)
stroke(status,titanium)
local name=text(status,"SYNCING",.05,.105,.52,.29,ivory,20,left)
local hp=text(status,"",.57,.13,.38,.23,cyan,15,right)
local hpBar=box(status,.05,.47,.9,.075,titanium,3)
local health=box(hpBar,0,0,1,1,cyan,3)
local progress=text(status,"",.05,.63,.60,.23,muted,13,left)
local points=text(status,"",.66,.63,.29,.23,amber,14,right)
local mission=capped(hud,.982,.024,.42,.09,390,54,1,0,ink)
stroke(mission,titanium)
local objective=text(mission,"",.05,.15,.9,.7,ivory,17)
local dock=capped(hud,.5,.973,.64,.11,568,65,.5,1,nil)
-- Session-local replay preference. No save, remote or combat state changes.
local cinema=button(hud,.0,.0,.21,.057,ink)
cinema.AnchorPoint=Vector2.new(1,0)
cinema.Position=UDim2.fromScale(.982,.126)
Instance.new("UISizeConstraint",cinema).MaxSize=Vector2.new(174,38)
stroke(cinema,titanium)
local cinemaText=text(cinema,"HENSHIN   /   FULL",.06,.1,.88,.8,amber,13,nil,Enum.Font.Code)
cinema.Visible=false
cinema.Activated:Connect(function()
	local quick=not player:GetAttribute("QuickHenshin")
	player:SetAttribute("QuickHenshin",quick)
	cinemaText.Text=quick and "HENSHIN   /   QUICK" or "HENSHIN   /   FULL"
end)
local notice=capped(gui,.5,.175,.78,.074,500,52,.5,0,amber)
notice.Visible=false
notice.ZIndex=12
local feedback=text(notice,"",.03,.18,.94,.64,ink,17)
local serial=0
local function toast(msg)
	serial=serial+1
	local id=serial
	feedback.Text=msg
	notice.Visible=true
	task.delay(2.6,function() if id==serial then notice.Visible=false end end)
end

-- Showroom overlay. The hero and controls stack on a portrait display.
local shade=box(gui,0,0,1,1,ink)
shade.BackgroundTransparency=.22
shade.Active=true
shade.Visible=false
shade.ZIndex=5
local panel=capped(shade,.5,.5,.94,.94,1150,780,.5,.5,ink)
stroke(panel,titanium)
local header=box(panel,0,0,1,.112)
local mark=square(header,.053,.5,.059,.59)
local heading=text(header,"BELT SHOP",.102,.18,.52,.64,ivory,25,left)
local balance=text(header,"",.63,.24,.238,.52,amber,20,right)
local close=button(header,.899,.14,.08,.72,navy)
text(close,"×",.1,.04,.8,.82,ivory,28)
box(panel,.023,.112,.954,.002,titanium)
local stage=box(panel,.023,.14,.457,.824,ivory,10)
local lighting=gradient(stage,titanium,navy,115)
local controls=box(panel,.51,.14,.46,.824)
local halo=square(stage,.5,.49,.86,.83)
for i=1,3 do
	local r=.5-(i-1)*.065
	local circle=box(halo,.5-r,.5-r,2*r,2*r)
	Instance.new("UICorner",circle).CornerRadius=UDim.new(1,0)
	stroke(circle,ivory,i==2 and .8 or .91)
end
local series=text(stage,"",.055,.046,.65,.052,ivory,14,left,Enum.Font.Code)
local preview=box(stage,0,.06,1,.87,nil,nil,"ViewportFrame")
preview.Active=true
preview.Ambient=rgb(164,178,198)
preview.LightColor=rgb(255,249,227)
preview.LightDirection=V(.65,-1,1).Unit
local camera=Instance.new("Camera",preview)
camera.FieldOfView=33
preview.CurrentCamera=camera
local world=Instance.new("WorldModel",preview)
local rig=Instance.new("Model",world)
rig.Name="FittingRig"
local function body(partName,size,x,y,z,tilt)
	local p=Instance.new("Part")
	p.Name=partName
	p.Size=size
	p.Anchored=true
	p.CanCollide=false
	p.Color=rgb(24,32,45)
	p.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,0,math.rad(tilt or 0))
	p.Parent=rig
	return p
end
body("Head",V(1.18,1.1,1.02),0,2,0)
body("UpperTorso",V(2,1.4,1),0,.72,0)
body("LowerTorso",V(1.92,.55,1),0,-.24,0)
for _,s in ipairs({-1,1}) do
	local side=s==1 and "Right" or "Left"
	body(side.."UpperArm",V(.94,1.09,.97),s*1.55,.82,0,s*10)
	body(side.."LowerArm",V(.91,.94,.94),s*1.72,-.15,-.08,s*5)
	body(side.."Hand",V(.82,.46,.85),s*1.77,-.8,-.14,s*5)
	body(side.."UpperLeg",V(.96,1.11,.97),s*.54,-.96,0,s*6)
	body(side.."LowerLeg",V(.94,1.12,.94),s*.65,-2,0,s*5)
	body(side.."Foot",V(.96,.41,1.24),s*.7,-2.69,-.12)
end
local plinth=body("Platform",V(.14,5.1,5.1),0,-3.03,0,90)
plinth.Parent=world
plinth.Shape=Enum.PartType.Cylinder
plinth.Color=titanium
local rim=body("Rim",V(.047,5.16,5.16),0,-3.05,0,90)
rim.Parent=world
rim.Shape=Enum.PartType.Cylinder
rim.Material=Enum.Material.Neon
text(stage,"DRAG TO ROTATE",.22,.921,.56,.055,muted,13,nil,Enum.Font.Code)

-- Orbit the camera, never rebuild the suit on a frame tick.
local angle,drag,lastX,since=.34,nil,0,0
preview.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
		drag=i
		lastX=i.Position.X
	end
end)
input.InputChanged:Connect(function(i)
	if drag and (i==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
		angle=angle+(i.Position.X-lastX)*5/math.max(preview.AbsoluteSize.X,1)
		lastX=i.Position.X
		since=os.clock()
	end
end)
input.InputEnded:Connect(function(i) if i==drag then drag=nil end end)
run.RenderStepped:Connect(function(dt)
	if not shade.Visible then return end
	if not drag and os.clock()-since>4 then angle=angle+dt*.17 end
	local size=preview.AbsoluteSize
	local r=math.max(13.4,10.8*size.Y/math.max(1,size.X))
	camera.CFrame=CFrame.lookAt(V(math.sin(angle)*r,1.08,-math.cos(angle)*r),V(0,.1,0))
end)
local function reflow()
	local portrait=shade.AbsoluteSize.Y>shade.AbsoluteSize.X
	if portrait then
		place(stage,.035,.128,.93,.398)
		place(controls,.045,.545,.91,.43)
		place(dock,.5,.83,.94,.074)
	else
		place(stage,.023,.14,.457,.824)
		place(controls,.51,.14,.46,.824)
		place(dock,.5,.973,.64,.11)
	end
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflow)
reflow()

-- Inventory rows share a single buy/equip action to prevent accidental spending.
local data,area,mode,selected
local opened,held=false,false
local rows,stats={},{}
local title=text(controls,"",0,0,1,.096,ivory,40,left,Enum.Font.GothamBlack)
for i,label in ipairs({"HEALTH","SPEED","STRIKE"}) do
	local cell=box(controls,(i-1)*.34,.118,.32,.124,navy,6)
	text(cell,label,.08,.13,.84,.26,muted,12,left)
	local value=text(cell,"",.08,.4,.84,.44,ivory,21,left)
	local rail=box(cell,.08,.91,.84,.034,titanium)
	stats[i]={value,box(rail,0,0,1,1,cyan)}
end
local buy=button(controls,0,.866,1,.134,amber)
local action=text(buy,"",.04,.17,.92,.66,ink,19)
local options=box(controls,0,.745,1,.095)
local hint=text(controls,"All belts use equal stats in duels.",.01,.75,.98,.075,muted,14,left,Enum.Font.GothamMedium)
local function dismiss()
	shade.Visible=false
	hud.Visible=true
	drag=nil
	held=false
end
close.Activated:Connect(dismiss)
local function show(key)
	selected=key
	if not key then
		armor(rig,nil)
		title.Text="No belts owned"
		hint.Text="Visit the gold shop to choose a belt."
		series.Text="CIVILIAN"
		buy.Visible=false
		options.Visible=false
		hint.Visible=true
		return
	end
	local tint=D.Colors[key]
	for _,row in ipairs(rows) do
		local active=row.key==key
		row.line.Transparency=active and .06 or .8
		row.button.BackgroundColor3=active and navy:Lerp(tint,.14) or navy
		if active then series.Text=string.format("STORM    /    0%d",row.index) end
	end
	title.Text=string.upper(key)
	title.TextColor3=tint
	lighting.Color=ColorSequence.new(navy:Lerp(tint,.3),ink)
	rim.Color=tint
	local d=table.clone(data)
	d.Form,d.Belt,d.Color=key,key,key==data.Form and data.Color or key
	armor(rig,d)
	angle=.34
	since=os.clock()-2
	for i,n in ipairs(D.Forms[key]) do
		stats[i][1].Text=tostring(n)
		stats[i][2].BackgroundColor3=tint
		stats[i][2].Size=UDim2.fromScale(math.min(1,n/({220,30,22})[i]),1)
	end
	local owned=data.Owned[key]
	buy.Visible=true
	buy.BackgroundColor3=owned and cyan or amber
	action.Text=owned and (key==data.Form and "Equipped   /   Close" or "Equip "..key)
		or "Buy "..key.." belt    •    "..D.Items[key][2].." points"
	options.Visible=mode=="Customize" and key==data.Form
	hint.Visible=not options.Visible
	hint.Text=mode=="Customize" and "Equip this belt to change its accent." or "All belts use equal stats in duels."
end
buy.Activated:Connect(function()
	if not selected or selected==data.Form then dismiss() return end
	if not data.Owned[selected] and data.Coins<D.Items[selected][2] then toast("Clear missions to earn more points.") return end
	net:FireServer("Equip",selected)
end)
for i,key in ipairs({"Ruby","Ice","Gold","Violet"}) do
	local b=button(options,(i-1)*.255,0,.235,1,navy)
	text(b,key,.04,.13,.92,.74,D.Colors[key],15)
	b.Activated:Connect(function() net:FireServer("Equip",key) end)
end
local function draw()
	for _,row in ipairs(rows) do row.button:Destroy() end
	table.clear(rows)
	mark:ClearAllChildren()
	Instance.new("UIAspectRatioConstraint",mark).AspectRatio=1
	icons.draw(mark,mode,amber)
	heading.Text=mode=="Shop" and "BELT SHOP" or "FITTING ROOM"
	balance.Text=tostring(data.Coins).." pts"
	for i,key in ipairs(D.Order) do
		if mode=="Shop" or data.Owned[key] then
			local tint=D.Colors[key]
			local b=button(controls,0,.269+#rows*.157,1,.139,navy)
			local line=stroke(b,tint)
			icons.draw(square(b,.087,.5,.112,.68),key,tint)
			text(b,key,.18,.12,.46,.42,ivory,21,left)
			text(b,D.Items[key][4],.18,.565,.57,.28,muted,14,left,Enum.Font.GothamMedium)
			local cost=data.Owned[key] and (data.Form==key and "Equipped" or "Owned") or D.Items[key][2].." pts"
			text(b,cost,.686,.18,.27,.44,data.Owned[key] and cyan or amber,15,right)
			b.Activated:Connect(function() show(key) end)
			table.insert(rows,{index=i,key=key,button=b,line=line})
		end
	end
	show(D.Forms[data.Form] and data.Form or (mode=="Shop" and D.Order[1] or nil))
end
local function open(menu)
	mode=menu
	held=false
	draw()
	hud.Visible=false
	shade.Visible=true
end

-- Hide unavailable verbs. The duration bar counts down from server-confirmed FX.
local buttons,timers={},{}
local labels={Lock="Lock on",T="Henshin",Strike="Strike",Kick="Kick",Dodge="Dodge",Wave="Wave",Watch="Watch",Home="Lobby"}
local shortcuts={Lock="F",T="T",Strike="LMB",Kick="Q",Dodge="SHIFT",Wave="SOCIAL",Watch="DUEL",Home="RETURN"}
local function send(key)
	if key=="Lock" then
		local toggle=script.Parent:FindFirstChild("ChronoLock")
		if toggle and toggle:IsA("BindableEvent") and not shade.Visible then toggle:Fire() end
		return
	end
	local c=player.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if h and not shade.Visible then net:FireServer(key,key=="Dodge" and h.MoveDirection or nil) end
end
for _,key in ipairs({"T","Strike","Kick","Dodge","Lock","Wave","Watch","Home"}) do
	local b=button(dock,0,0,1,1,ink)
	b.Visible=false
	stroke(b,key=="T" and amber or titanium,.1)
	local hot=text(b,shortcuts[key],.05,.08,.9,.3,key=="T" and amber or cyan,12,nil,Enum.Font.Code)
	local label=text(b,labels[key],.05,.4,.9,.44,ivory,16)
	local fill=box(b,.07,.92,0,.035,amber,2)
	buttons[key]={root=b,hot=hot,label=label,fill=fill}
	b.Activated:Connect(function() send(key) end)
end
local function actions()
	cinema.Visible=area=="Lobby" and data.Belt~="None"
	local combat=area=="Zone" or area=="Duel"
	local list=combat and {"T","Lock","Strike","Kick","Dodge"} or (area=="Lobby" and {"T","Wave","Watch"} or {"T","Home"})
	for _,b in pairs(buttons) do b.root.Visible=false end
	local width=1/#list
	for i,key in ipairs(list) do
		local b=buttons[key].root
		place(b,(i-1)*width+.008,0,width-.016,1)
		b.Visible=true
	end
end
net.OnClientEvent:Connect(function(op,a,b)
	if op=="State" then
		if area~=b then dismiss() table.clear(timers) end
		local previous=data and data.Form
		data,area=a,b
		if previous and previous~=data.Form then dismiss() end
		if area=="Lobby" and not opened and data.Belt=="None" then
			opened=true
			open("Shop")
		elseif shade.Visible then draw() end
		actions()
	elseif op=="Menu" and data then open(a)
	elseif op=="Notice" then toast(a)
	elseif op=="FX" and a==player and D.Cooldowns[b] then timers[b]=os.clock()+D.Cooldowns[b] end
end)
local keys={[Enum.KeyCode.T]="T",[Enum.KeyCode.Q]="Kick",[Enum.KeyCode.LeftShift]="Dodge",[Enum.KeyCode.RightShift]="Dodge"}
input.InputBegan:Connect(function(i,processed)
	if processed or input:GetFocusedTextBox() or shade.Visible then return end
	if i.UserInputType==Enum.UserInputType.MouseButton1 then
		if area=="Zone" or area=="Duel" then held=true send("Strike") end
	elseif i.UserInputType==Enum.UserInputType.MouseButton2 then
		if area=="Zone" or area=="Duel" then send("Kick") end
	elseif keys[i.KeyCode] then send(keys[i.KeyCode]) end
end)
input.InputEnded:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 then held=false end
end)
input.WindowFocusReleased:Connect(function() held=false drag=nil end)

-- The HUD follows spectator health while retaining the local player's balance.
local locations={Lobby="Observatory",Map="Mission select",Court="Challenger court",Zone="Mission",Duel="Duel"}
net:FireServer("Sync")
while task.wait(.15) do
	if not data then net:FireServer("Sync")
	else
		if held and (area=="Zone" or area=="Duel") then send("Strike") end
		local id=player:GetAttribute("Watching")
		local target=id and players:GetPlayerByUserId(id) or player
		local h=target.Character and target.Character:FindFirstChildOfClass("Humanoid")
		if h then
			local cam=workspace.CurrentCamera
			if cam and cam.CameraSubject~=h then cam.CameraSubject=h end
			name.Text=string.upper(id and target.Name or (player:GetAttribute("Suited") and data.Form or "Civilian"))
			hp.Text=string.format("%d / %d HP",math.ceil(h.Health),math.ceil(h.MaxHealth))
			local fraction=math.clamp(h.Health/math.max(h.MaxHealth,1),0,1)
			health.Size=UDim2.fromScale(fraction,1)
			health.BackgroundColor3=fraction<.3 and D.Colors.Ruby or cyan
			progress.Text=string.format("LV %d    /    %d XP",1+math.floor(data.XP/100),data.XP)
			points.Text=data.Coins.." pts"
		end
		local endTime=target:GetAttribute("Deadline")
		local remaining=endTime and math.max(0,math.ceil(endTime-workspace:GetServerTimeNow()))
		local taskName=target:GetAttribute("Objective") or ""
		local location=locations[area] or area
		if area=="Lobby" and data.Belt=="None" then location="Choose a belt at the gold shop" end
		objective.Text=(taskName~="" and taskName or location)..(remaining and string.format("    %d:%02d",math.floor(remaining/60),remaining%60) or "")
		buttons.Watch.label.Text=id and "Stop watching" or "Watch"
		for key,b in pairs(buttons) do
			local remainingTime=(timers[key] or 0)-os.clock()
			if remainingTime>0 then
				b.hot.Text=string.format("%.1fs",remainingTime)
				b.fill.Size=UDim2.fromScale(.86*remainingTime/D.Cooldowns[key],.035)
			else
				b.hot.Text=shortcuts[key]
				b.fill.Size=UDim2.fromScale(0,.035)
			end
		end
	end
end
