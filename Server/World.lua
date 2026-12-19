-- All coordinates are local to a single place. Arenas have solid boundaries.
local zones=require(game.ReplicatedStorage.Shared.Zones)
local V=Vector3.new
local dark=Color3.fromRGB(19,25,42)
local cyan=Color3.fromRGB(52,223,255)
local gold=Color3.fromRGB(255,182,65)
local red=Color3.fromRGB(255,68,100)
local W={Start=V(23,5,13),Lobby=V(0,6,20),Map=V(0,6,-210),Court=V(0,6,230),Pads={},Stations={}}
local function part(parent,pos,size,color,glow)
	local p=Instance.new("Part")
	p.Anchored=true
	p.Size=size
	p.Position=pos
	p.Material=glow and Enum.Material.Neon or Enum.Material.Slate
	p.Color=color
	p.Parent=parent
	return p
end
local function sign(p,title)
	local gui=Instance.new("BillboardGui")
	gui.Size=UDim2.fromOffset(240,96)
	gui.StudsOffset=V(0,5,0)
	gui.MaxDistance=110
	gui.Parent=p
	local t=Instance.new("TextLabel")
	t.Size=UDim2.fromScale(1,1)
	t.BackgroundTransparency=.25
	t.BackgroundColor3=dark
	t.TextColor3=Color3.new(1,1,1)
	t.Font=Enum.Font.GothamBold
	t.TextSize=15
	t.TextWrapped=true
	t.Text=title
	t.Parent=gui
	return t
end
local shells,columns={},{}
local function room(parent,o,tint,floor)
	-- The standalone place already has collision before server scripts run.
	if not floor then
		floor=part(parent,o-V(0,1,0),V(132,2,132),dark)
	else
		floor.Color=dark
		floor.Material=Enum.Material.Slate
	end
	local shell={origin=o,floor=floor,walls={}}
	if parent==workspace then table.insert(shells,shell) end
	for _,s in ipairs({-1,1}) do
		for _,axis in ipairs({V(1,0,0),V(0,0,1)}) do
			local edge=o+axis*65*s
			local span=V(132,0,132)-axis*130
			local wall=part(parent,edge+V(0,15,0),span+V(0,30,0),dark)
			part(parent,edge-axis*2*s+V(0,1,0),span+V(0,.2,0),tint,true)
			table.insert(shell.walls,wall)
		end
	end
end
local function terminal(area,action,pos,label,tint)
	local p=part(workspace,pos,V(10,6,3),tint,true)
	local caption=sign(p,label)
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText="Access"
	prompt.ObjectText=action
	prompt.MaxActivationDistance=12
	prompt.Parent=p
	table.insert(W.Stations,{area,action,p,prompt,caption,tint})
end
room(workspace,V(0,0,0),cyan,workspace:FindFirstChild("LobbyFloor"))
room(workspace,V(0,0,-220),cyan)
room(workspace,V(0,0,220),gold)
terminal("Lobby","Customize",V(-23,3,5),"01   /   FITTING",cyan)
terminal("Lobby","Shop",V(23,3,5),"BELT SHOP   /   500 POINTS",gold)
terminal("Lobby","Map",V(-14,3,-24),"03   /   MISSIONS",cyan)
terminal("Lobby","Court",V(14,3,-24),"04   /   CHALLENGER",red)
W.Board=sign(part(workspace,V(0,5,-42),V(22,10,2),dark),"ZONE CLEARS")
for name,z in pairs(zones) do
	terminal("Map",name,V((z.Rank-2)*30,3,-242),
		string.format("%s\nRank %d   •   Lv %d\n%d CC   /   %d XP",name,z.Rank,z.Level,z.Coins,z.XP),z.Tint)
end
for i,s in ipairs({-1,1}) do
	local pad=part(workspace,V(s*14,.6,210),V(10,1.2,10),i==1 and red or cyan,true)
	pad.CFrame=CFrame.lookAt(pad.Position,V(0,.6,210))
	W.Pads[i]=pad
	local caption=sign(pad,"CHALLENGER  "..i)
	caption.Parent.MaxDistance=48
	for j=-2,2 do
		table.insert(columns,part(workspace,V(36*s,10,220+18*j),V(4,20,4),gold,true))
	end
end
-- Mount nonessential dressing only after every interactive station is ready.
-- Art errors cannot strand players or disable the basic prompts.
local ok,err=pcall(function()
	require(script.Parent.Observatory)(W,shells,columns,zones)
end)
if not ok then warn("Observatory dressing unavailable",err) end
-- Recycle slots so a long-running server stays near the origin.
local slots={}
function W.arena(zone)
	local i=1
	while slots[i] do i=i+1 end
	slots[i]=true
	local o=V(420+((i-1)%6)*310,0,math.floor((i-1)/6)*310)
	local model=Instance.new("Model")
	model.Name=zone or "Duel"
	model.Parent=workspace
	local z=zones[zone]
	room(model,o,z and z.Tint or gold)
	require(script.Parent.BattleArt).arena(model,o,zone)
	return {Origin=o,Model=model,Close=function()
		model:Destroy()
		slots[i]=nil
	end}
end
return W
