-- One persistent HUD. Server snapshots alone update purchases and equips.
local player=game.Players.LocalPlayer
local rs=game.ReplicatedStorage
local net=rs:WaitForChild("Chrono")
local D=require(rs.Shared.RiderData)
local armor=require(rs.Shared.Armor)
local gui=Instance.new("ScreenGui")
gui.Name="ChronoHUD"
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")
local ink=Color3.fromRGB(14,21,38)
local function widget(parent,kind,text,x,y,w,h)
	local b=Instance.new(kind)
	b.BackgroundColor3=ink
	b.BackgroundTransparency=.1
	b.Size=UDim2.fromScale(w,h)
	b.Position=UDim2.fromScale(x,y)
	if text then
		b.Font=Enum.Font.GothamBold
		b.TextColor3=Color3.new(1,1,1)
		b.Text=text
		b.TextScaled=true
		local bound=Instance.new("UITextSizeConstraint")
		bound.MaxTextSize=17
		bound.Parent=b
	end
	Instance.new("UICorner",b)
	b.Parent=parent
	return b
end
local hud=widget(gui,"TextLabel","Connecting",.02,.02,.43,.08)
local objective=widget(gui,"TextLabel","",.47,.02,.51,.08)
local notice=widget(gui,"TextLabel","",.25,.12,.5,.06)
notice.TextColor3=D.Colors.Gold
notice.Visible=false
notice.ZIndex=8
local panel=widget(gui,"Frame",nil,.08,.19,.84,.61)
panel.Visible=false
local preview=widget(panel,"ViewportFrame",nil,.02,.12,.34,.78)
local camera=Instance.new("Camera")
camera.CFrame=CFrame.lookAt(Vector3.new(2,1,7),Vector3.zero)
camera.FieldOfView=46
camera.Parent=preview
preview.CurrentCamera=camera
local world=Instance.new("WorldModel",preview)
local rig=Instance.new("Model",world)
local controller=Instance.new("AnimationController",rig)
local animator=Instance.new("Animator",controller)
for name,y in pairs({Head=1.45,UpperTorso=0}) do
	local p=Instance.new("Part")
	p.Name=name
	p.Size=name=="Head" and Vector3.one or Vector3.new(2,1.3,1)
	p.Anchored=name=="UpperTorso"
	p.CFrame=CFrame.new(0,y-.45,0)*CFrame.Angles(0,math.pi,0)
	p.Parent=rig
end
local neck=Instance.new("Motor6D")
neck.Name="Neck"
neck.Part0=rig.UpperTorso
neck.Part1=rig.Head
neck.C0=CFrame.new(0,1.45,0)
neck.Parent=rig.UpperTorso
if D.Animations.Idle then
	local idle=Instance.new("Animation")
	idle.AnimationId=D.Animations.Idle
	local track=animator:LoadAnimation(idle)
	track.Looped=true
	track:Play(.15)
else
	game:GetService("TweenService"):Create(neck,TweenInfo.new(2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{C0=neck.C0*CFrame.Angles(.06,.24,0)}):Play()
end
local title=widget(panel,"TextLabel","",.02,0,.8,.11)
widget(panel,"TextButton","×",.86,0,.13,.11).Activated:Connect(function() panel.Visible=false end)
local data,area,mode
local rows={}
local function draw()
	for _,b in ipairs(rows) do b:Destroy() end
	table.clear(rows)
	title.Text=mode.."   /   "..data.Form.."   •   "..data.Color
	armor(rig,data)
	local function row(key,label)
		local i=#rows
		local b=widget(panel,"TextButton",label,.38,.12+i*.071,.6,.066)
		b.BackgroundColor3=D.Colors[key] or Color3.fromRGB(34,55,77)
		local function show()
			local d=table.clone(data)
			local item=D.Items[key]
			d[item and item[1] or "Color"]=key
			armor(rig,d)
		end
		b.MouseEnter:Connect(show)
		b.Activated:Connect(function() show() net:FireServer("Equip",key) end)
		table.insert(rows,b)
	end
	for _,key in ipairs({"Flare","Surge","Bastion","Eclipse","Core","Orbit","Plain","Crown"}) do
		local item=D.Items[key]
		if data.Owned[key] or mode=="Shop" then
			local price=data.Owned[key] and (data[item[1]]==key and "Equipped" or "Equip") or "Buy "..item[2].." CC"
			row(key,item[3].."  "..key.."  /  "..item[4].."  •  "..price)
		end
	end
	if mode=="Customize" then for color in pairs(D.Colors) do row(color,color) end end
end
local buttons={}
local labels={T="T  Henshin",Strike="Strike",Kick="Q  Kick",Dodge="Shift  Dodge",Wave="Wave",Watch="Watch",Home="Lobby"}
local function send(key)
	local c=player.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if h and not panel.Visible then net:FireServer(key,key=="Dodge" and h.MoveDirection or nil) end
end
for i,key in ipairs({"T","Strike","Kick","Dodge","Wave","Watch","Home"}) do
	local index=({0,1,2,3,1,2,1})[i]
	local b=widget(gui,"TextButton",labels[key],.015+index*.19,.86,.18,.085)
	b.Visible=false
	b.Activated:Connect(function() send(key) end)
	buttons[key]=b
end
local timers={}
local serial=0
net.OnClientEvent:Connect(function(op,a,b)
	if op=="State" then
		if area~=b then panel.Visible=false table.clear(timers) end
		data,area=a,b
		local combat=b=="Zone" or b=="Duel"
		for key,button in pairs(buttons) do
			button.Visible=key=="T" or (combat and D.Cooldowns[key]~=nil)
				or (area=="Lobby" and (key=="Wave" or key=="Watch"))
				or (key=="Home" and (area=="Map" or area=="Court"))
		end
		if panel.Visible then draw() end
	elseif op=="Menu" and data then mode=a draw() panel.Visible=true
	elseif op=="Notice" then
		serial=serial+1
		local id=serial
		notice.Text=a
		notice.Visible=true
		task.delay(3,function() if id==serial then notice.Visible=false end end)
	elseif op=="FX" and a==player and D.Cooldowns[b] then timers[b]=os.clock()+D.Cooldowns[b] end
end)
local input=game:GetService("UserInputService")
local keys={[Enum.KeyCode.T]="T",[Enum.KeyCode.Q]="Kick",[Enum.KeyCode.LeftShift]="Dodge",[Enum.KeyCode.RightShift]="Dodge"}
local held=false
input.InputBegan:Connect(function(i,processed)
	if processed or input:GetFocusedTextBox() then return end
	if i.UserInputType==Enum.UserInputType.MouseButton1 then held=true send("Strike")
	elseif i.UserInputType==Enum.UserInputType.MouseButton2 then send("Kick")
	elseif keys[i.KeyCode] then send(keys[i.KeyCode]) end
end)
input.InputEnded:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 then held=false end
end)
input.WindowFocusReleased:Connect(function() held=false end)
net:FireServer("Sync")
while task.wait(.15) do
	if not data then net:FireServer("Sync")
	else
		if held and (area=="Zone" or area=="Duel") then send("Strike") end
		local id=player:GetAttribute("Watching")
		local target=id and game.Players:GetPlayerByUserId(id) or player
		local h=target.Character and target.Character:FindFirstChildOfClass("Humanoid")
		if h then
			if workspace.CurrentCamera.CameraSubject~=h then workspace.CurrentCamera.CameraSubject=h end
			hud.Text=string.format("%s  %d/%d HP   •   Lv %d   •   %d CC   •   %d XP",id and target.Name or data.Form,
				math.ceil(h.Health),h.MaxHealth,1+math.floor(data.XP/100),data.Coins,data.XP)
		end
		local endTime=target:GetAttribute("Deadline")
		local text=target:GetAttribute("Objective") or ""
		objective.Text=(text~="" and text or area)..(endTime and "   "..math.max(0,math.ceil(endTime-workspace:GetServerTimeNow())).."s" or "")
		buttons.Watch.Text=id and "Stop watching" or "Watch"
		for key,t in pairs(timers) do
			buttons[key].Text=labels[key]..(t>os.clock() and string.format("  %.1f",t-os.clock()) or "")
		end
	end
end
