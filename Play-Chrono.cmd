@echo off
setlocal
set "CHRONO_SOURCE=%~f0"
echo Opening Chrono in Roblox Studio. Keep the game window in front.
powershell.exe -NoProfile -Command ^
 "$ErrorActionPreference='Stop';" ^
 "$source=[IO.File]::ReadAllText($env:CHRONO_SOURCE); $xml=$source.Substring($source.LastIndexOf('::PLACE_XML::')+13).TrimStart();" ^
 "if(!$xml.StartsWith('<roblox ')){throw 'Incomplete download. Download Play-Chrono.cmd again.'};" ^
 "$folder=Join-Path $env:LOCALAPPDATA 'ChronoPlay'; [void][IO.Directory]::CreateDirectory($folder);" ^
 "$name='Chrono-'+[guid]::NewGuid().ToString('N').Substring(0,8); $file=Join-Path $folder ($name+'.rbxlx');" ^
 "[IO.File]::WriteAllText($file,$xml,[Text.UTF8Encoding]::new($false));" ^
 "Start-Process -FilePath $file; Add-Type -AssemblyName UIAutomationClient; Add-Type -AssemblyName System.Windows.Forms;" ^
 "$until=(Get-Date).AddSeconds(90); $ready=0;" ^
 "while((Get-Date) -lt $until){" ^
 " Start-Sleep -Milliseconds 500; $readyNow=$false;" ^
 " try { $focus=[Windows.Automation.AutomationElement]::FocusedElement; $app=Get-Process -Id $focus.Current.ProcessId;" ^
 " $readyNow=($app.ProcessName -eq 'RobloxStudioBeta' -and $app.MainWindowTitle.Contains($name) -and $app.Responding -and $focus.Current.ControlType -ne [Windows.Automation.ControlType]::Edit) } catch {};" ^
 " if($readyNow){$ready++}else{$ready=0};" ^
 " if($ready -ge 8){[Windows.Forms.SendKeys]::SendWait('{F5}'); exit 0}" ^
 "}; Write-Host 'Chrono opened. Press F5 in Studio if the game has not started.'; exit 1"
if errorlevel 1 (
 echo If needed, install Roblox Studio, sign in, and open the Chrono place with F5.
 pause
)
exit /b
::PLACE_XML::
<roblox version="4"><External>null</External><External>nil</External><Item class="Workspace" referent="RBX0"><Properties><string name="Name">Workspace</string><bool name="StreamingEnabled">false</bool></Properties><Item class="Part" referent="RBX1"><Properties><string name="Name">LobbyFloor</string><bool name="Anchored">true</bool><bool name="CanCollide">true</bool><Vector3 name="size"><X>132</X><Y>2</Y><Z>132</Z></Vector3><CoordinateFrame name="CFrame"><X>0</X><Y>-1</Y><Z>0</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame></Properties></Item><Item class="SpawnLocation" referent="RBX2"><Properties><string name="Name">ShopSpawn</string><bool name="Anchored">true</bool><bool name="CanCollide">true</bool><Vector3 name="size"><X>10</X><Y>0.2</Y><Z>10</Z></Vector3><CoordinateFrame name="CFrame"><X>23</X><Y>0.1</Y><Z>13</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame><bool name="Neutral">true</bool><bool name="Enabled">true</bool><int name="Duration">0</int><float name="Transparency">1</float></Properties></Item></Item><Item class="ReplicatedStorage" referent="RBX3"><Properties><string name="Name">ReplicatedStorage</string></Properties><Item class="Folder" referent="RBX4"><Properties><string name="Name">Shared</string></Properties><Item class="ModuleScript" referent="RBX5"><Properties><string name="Name">Armor</string><ProtectedString name="Source">-- Local-space plating on both preview and live rigs. No collidable cosmetics.
local D=require(script.Parent.RiderData)
local V,C=Vector3.new,CFrame.new
local rgb=Color3.fromRGB
local metal,light=Enum.Material.Metal,Enum.Material.Neon
local dark,silver,blue=rgb(27,32,42),rgb(201,222,232),rgb(40,182,255)
local sea,white=rgb(15,53,125),rgb(235,255,255)
local function ring(p,tint,radius)
	local e=Instance.new("ParticleEmitter")
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Size=NumberSequence.new(radius)
	e.Color=ColorSequence.new(tint)
	e.Transparency=NumberSequence.new(.79,1)
	e.Lifetime=NumberRange.new(.35,.65)
	e.Rate=7
	e.RotSpeed=NumberRange.new(110,210)
	e.Speed=NumberRange.new(1,2)
	e.SpreadAngle=Vector2.new(65,65)
	e.Parent=p
end
local function arc(p,length,tint,wind)
	local a,b=Instance.new("Attachment",p),Instance.new("Attachment",p)
	a.Position=V(-length/2,.35,0)
	b.Position=V(length/2,-.35,0)
	local line=Instance.new(wind and "Trail" or "Beam")
	line.Attachment0=a
	line.Attachment1=b
	line.Color=ColorSequence.new(tint)
	line.LightEmission=1
	line.FaceCamera=true
	if wind then
		line.Lifetime=.22
		line.Transparency=NumberSequence.new(.35,1)
	else
		line.Width0=.055
		line.Width1=.015
		line.CurveSize0=.8
		line.CurveSize1=.65
		line.Segments=5
		game:GetService("TweenService"):Create(line,TweenInfo.new(.09,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1,true),
			{CurveSize0=-.42,CurveSize1=-.85}):Play()
	end
	line.Parent=p
end
return function(rig,d)
	local old=rig:FindFirstChild("Suit")
	if old then old:Destroy() end
	if not d or not D.Forms[d.Form] then return end
	local suit=Instance.new("Model",rig)
	suit.Name="Suit"
	local function plate(base,size,x,y,z,tint,angle,kind,shape)
		local p=Instance.new("Part")
		p.Size=size
		p.Color=tint
		p.Material=kind or metal
		p.Reflectance=kind==light and 0 or (d.Form=="Deluge" and .28 or .09)
		p.CanCollide=false
		p.CanQuery=false
		p.CanTouch=false
		p.Massless=true
		if shape then p.Shape=shape end
		p.CFrame=base.CFrame*C(x,y,z)*CFrame.Angles(0,0,math.rad(angle or 0))
		p.Parent=suit
		local weld=Instance.new("WeldConstraint",p)
		weld.Part0=base
		weld.Part1=p
		return p
	end
	local head=rig.Head
	local body=rig:FindFirstChild("UpperTorso") or rig.Torso
	local waist=rig:FindFirstChild("LowerTorso") or body
	local volt,wind=d.Form=="Voltus",d.Form=="Cyclone"
	local base=volt and dark or (wind and white or sea)
	local main=D.Colors[d.Color]
	local glow=volt and blue or (wind and main or D.Colors.Ice)
	local ball=Enum.PartType.Ball
	local beltY=waist==body and -.73 or 0
	plate(waist,V(2.16,.36,1.34),0,beltY,0,dark)
	plate(waist,V(.72,.46,.23),0,beltY,-.73,silver)
	plate(waist,V(.4,.4,.16),0,beltY,-.87,main,volt and 45 or 0,light,not volt and ball or nil)
	plate(body,V(2.13,1.36,1.27),0,0,0,base)
	plate(head,V(1.56,1.49,1.54),0,0,0,base,0,metal,wind and ball or nil)
	plate(head,V(1.45,.57,.18),0,.02,-.75,dark)
	for _,sign in ipairs({-1,1}) do
		local side=sign==1 and "Right" or "Left"
		local arm=rig:FindFirstChild(side.."UpperArm") or rig:FindFirstChild(side.." Arm")
		local fore=rig:FindFirstChild(side.."LowerArm") or arm
		local leg=rig:FindFirstChild(side.."LowerLeg") or rig:FindFirstChild(side.." Leg")
		if arm then
			plate(arm,V(1.1,volt and .54 or .79,1.15),0,.26,0,volt and main or silver,sign*-15)
			local cuff=plate(fore,V(1.03,.6,1.06),0,fore==arm and -.45 or 0,0,base)
			plate(fore,V(1.08,.14,1.1),0,fore==arm and -.56 or -.15,0,main,wind and 12 or 0,light)
			if volt or wind then arc(cuff,1.1,glow,wind) end
		end
		if leg then
			local boot=plate(leg,V(1.04,.86,1.08),0,-.12,0,base)
			plate(leg,V(1.06,.14,1.12),0,.23,0,main,sign*8,light)
			if not volt then ring(boot,glow,wind and 1.7 or 1.15) end
			if wind then arc(boot,.75,blue,true) end
		end
		if volt then
			plate(head,V(.1,.89,.12),sign*.55,.9,0,main,-sign*16,light)
			plate(head,V(.72,.15,.12),sign*.33,.06,-.88,main,sign*24,light)
			plate(head,V(.38,.09,.1),sign*.39,-.04,-.89,blue,-sign*37,light)
			plate(body,V(.83,.32,.12),sign*.66,.29,-.69,main,sign*28)
			if arm then
				plate(arm,V(.22,.92,.45),sign*.27,.65,0,main,-sign*36)
				plate(arm,V(.14,.56,.32),sign*.42,.55,-.3,blue,-sign*53,light)
			end
		elseif wind then
			for i=1,3 do plate(head,V(.36,.06,.2),sign*.66,.1-i*.1,-.51,main,sign*22) end
			local scarf=plate(body,V(.48,2.05,.15),sign*.64,-.35,1.03,main,sign*32,Enum.Material.Glass)
			scarf.Transparency=.46
		else
			for i=1,3 do
				plate(head,V(.15,.07,.48),sign*.79,.23-i*.15,0,silver,12)
				plate(body,V(.83,.27,.22),sign*.68,.7-i*.34,-.68,silver,sign*13)
				if arm then plate(arm,V(1.18,.24,1.21),0,.79-i*.22,0,i==1 and silver or sea,sign*-14) end
			end
			plate(head,V(.15,1.19,1.5),sign*.76,0,0,silver)
		end
	end
	if volt then
		local brow=plate(head,V(.15,.17,.12),0,.07,-.9,blue,45,light)
		arc(brow,1.28,blue,false)
		plate(body,V(.22,.72,.13),0,.27,-.81,blue,-34,light)
		plate(body,V(.52,.15,.14),0,0,-.82,blue,8,light)
		plate(body,V(.2,.75,.13),0,-.28,-.81,blue,-34,light)
	elseif wind then
		-- Segmented spiral visor and curved chest bands.
		for i=1,14 do
			local t=i*.52
			local r=.045+i*.018
			plate(head,V(.065,r*.62,.08),math.cos(t)*r,math.sin(t)*r,-.89,main,math.deg(t),light)
		end
		for i=-3,3 do
			plate(body,V(.36,.24,.1),i*.29,math.sin(i*.65)*.3,-.7,main,math.cos(i*.65)*34,light)
		end
		plate(body,V(2.19,.22,1.36),0,-.29,0,dark,11)
	else
		for i=-4,4 do
			plate(head,V(.072,.53-.08*(i%3),.1),i*.15,.03,-.9,glow,-7,light)
		end
		plate(body,V(.5,.5,.14),0,.1,-.85,main,45,light)
		plate(body,V(.68,.62,.22),0,-.11,-.86,glow,0,light,ball)
		for i=1,6 do
			plate(body,V(.085,.13,.06),i*.29-1,.46-(i%3)*.38,-.82,glow,0,Enum.Material.Glass,ball)
		end
	end
end
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX6"><Properties><string name="Name">EnemyStats</string><ProtectedString name="Source">-- Base attributes before zone scaling.
return {
	Drone={HP=50,Speed=11,Damage=9,Interval=1.45},
	Warden={HP=320,Speed=14,Damage=22,Interval=1.15},
}
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX7"><Properties><string name="Name">RiderData</string><ProtectedString name="Source">-- HP, movement speed, base strike. All belts use the Duel profile in PvP.
local rgb=Color3.fromRGB
return {
	Forms={Voltus={155,24,20},Cyclone={135,29,17},Deluge={205,19,16}},
	Civilian={90,16,8}, Duel={160,23,18},
	Colors={Ruby=rgb(242,61,78),Ice=rgb(57,221,255),Gold=rgb(255,185,52),Violet=rgb(162,105,255),
		Voltus=rgb(255,222,22),Cyclone=rgb(52,235,210),Deluge=rgb(70,162,255)},
	Order={"Voltus","Cyclone","Deluge"},
	Items={
		Voltus={"Belt",500,"ϟ","Lightning  •  Striker"},
		Cyclone={"Belt",500,"◎","Hurricane  •  Speed"},
		Deluge={"Belt",500,"≈","Flood  •  Defense"},
	},
	Cooldowns={Strike=.38,Kick=10,Dodge=2,T=15},
	KickPower=3,Combo={1,1.15,1.6},Animations={},
}
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX8"><Properties><string name="Name">Zones</string><ProtectedString name="Source">-- Each count is a wave. A single Warden follows the last count.
return {
	["City Ruins"]={Rank=1,Level=1,Coins=75,XP=60,Waves={2,3},Tint=Color3.fromRGB(90,168,255)},
	["Desert Wasteland"]={Rank=2,Level=3,Coins=125,XP=100,Waves={3,4},Tint=Color3.fromRGB(255,164,70)},
	["Cyber Forest"]={Rank=3,Level=6,Coins=200,XP=150,Waves={3,4,5},Tint=Color3.fromRGB(42,255,162)},
}
</ProtectedString></Properties></Item></Item></Item><Item class="ServerScriptService" referent="RBX9"><Properties><string name="Name">ServerScriptService</string></Properties><Item class="ModuleScript" referent="RBX10"><Properties><string name="Name">Belts</string><ProtectedString name="Source">-- No yielding between the balance check and the completed purchase.
local B={}
function B.migrate(d)
	if not d.BeltGrant then
		d.Coins=math.max(500,d.Coins)
		d.BeltGrant=true
		d.Belt="None"
		d.Form="Civilian"
		d.Color="Ice"
	end
	return d
end
function B.equip(d,catalog,key,shop)
	local item=catalog.Items[key]
	if not item then return false end
	if not d.Owned[key] then
		if not shop or d.Coins&lt;item[2] then return false end
		d.Coins=d.Coins-item[2]
		d.Owned[key]=true
	end
	d.Belt=key
	d.Form=key
	d.Color=key
	return true
end
function B.ready(d,catalog)
	return d.Owned[d.Belt]==true and d.Belt==d.Form and catalog.Items[d.Belt]~=nil
end
return B
</ProtectedString></Properties></Item><Item class="Script" referent="RBX11"><Properties><string name="Name">GameManager</string><ProtectedString name="Source">-- Central authority for character lifecycle, travel, inventory and combat.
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
	while pending&gt;0 do task.wait(.1) end
end)

-- Recheck prompt range and area on every inventory operation.
local function near(r,t)
	return r.area==t[1] and (r.root.Position-t[3].Position).Magnitude&lt;=14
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
	if key=="Kick" and not r.suited then return end
	if r.area=="Duel" and workspace:GetServerTimeNow()&gt;=(p:GetAttribute("Deadline") or math.huge) then return end
	if now&lt;r.stun or now&lt;(r.next[key] or 0) or (now&lt;(r.next.lock or 0) and not (key=="Dodge" and now&gt;=(r.next.cancel or math.huge))) then return end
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
		if typeof(direction)=="Vector3" and direction.Magnitude&lt;=1.01 and direction.Magnitude&gt;.1 then
			local flat=Vector3.new(direction.X,0,direction.Z)
			if flat.Magnitude&gt;.1 then face=flat.Unit end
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
	if not r or type(key)~="string" or #key&gt;20 then return end
	local now=os.clock()
	r.tokens=math.min(15,r.tokens+(now-r.last)*8)
	r.last=now
	if r.tokens&lt;1 then return end
	r.tokens=r.tokens-1
	if key=="Sync" then S.sync(p)
	elseif key=="Home" and (r.area=="Court" or r.area=="Map") then S.leave(p,"Welcome back")
	elseif key=="Equip" and type(arg)=="string" and #arg&lt;=24 and r.area=="Lobby" then equip(p,r,arg)
	elseif key=="Watch" and r.area=="Lobby" then
		local target
		if not r.watch then
			for a in pairs(S.Duels) do target=a[1] break end
			if not target then S.Net:FireClient(p,"Notice","No active duels") end
		end
		r.watch=target
		p:SetAttribute("Watching",target and target.UserId)
	elseif key=="Wave" and r.area=="Lobby" and now&gt;=(r.next.Wave or 0) then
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
			if center and (r.root.Position-center).Magnitude&gt;105 then
				r.h.Parent:PivotTo(CFrame.new(center+Vector3.new(0,5,0)))
			end
		end
	end
	table.sort(list,function(a,b) return S.Players[a].data.Clears&gt;S.Players[b].data.Clears end)
	local lines={"ZONE CLEARS   /   SERVER"}
	for i=1,math.min(4,#list) do
		local p=list[i]
		table.insert(lines,p.Name.."    "..S.Players[p].data.Clears)
	end
	W.Board.Text=table.concat(lines,"\n")
end
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX12"><Properties><string name="Name">Impulse</string><ProtectedString name="Source">-- Horizontal constraint preserves gravity and collision response. Supersede an
-- existing lunge on stagger, then release control to normal Humanoid movement.
return function(root,velocity,duration)
	local old=root:FindFirstChild("ChronoDrive")
	if old then old:Destroy() end
	local attachment=Instance.new("Attachment")
	attachment.Name="ChronoDrive"
	attachment.Parent=root
	local drive=Instance.new("LinearVelocity")
	drive.Attachment0=attachment
	drive.RelativeTo=Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode=Enum.VelocityConstraintMode.Plane
	drive.PrimaryTangentAxis=Vector3.xAxis
	drive.SecondaryTangentAxis=Vector3.zAxis
	drive.PlaneVelocity=Vector2.new(velocity.X,velocity.Z)
	drive.MaxForce=root.AssemblyMass*1250
	drive.Parent=attachment
	game:GetService("Debris"):AddItem(attachment,duration)
end
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX13"><Properties><string name="Name">Melee</string><ProtectedString name="Source">-- Commit attacks before impact. Only a live attacker in the original match can connect.
local impulse=require(script.Parent.Impulse)
local S=require(script.Parent.Session)
local D=S.Data
local M={}
function M.damage(r,amount,face,power,now)
	if now&lt;r.immune then
		if now&lt;r.perfect then
			r.counter=now+1.35
			S.Net:FireClient(r.player,"Notice","Perfect dodge  /  counter now!")
		end
		return false
	end
	r.h:TakeDamage(amount)
	if r.h.Health&gt;0 then
		r.stun=now+(power&gt;20 and .28 or .1)
		impulse(r.root,face*power,.14)
		S.Net:FireAllClients("Hit",r.root,power)
	end
	return true
end
function M.attack(p,r,key,now)
	local a=r.match
	local stage=4
	if key=="Strike" then
		r.chain=now&lt;r.chainEnd and r.chain%3+1 or 1
		r.chainEnd=now+.96
		stage=r.chain
	end
	local wind=({.1,.13,.2,.31})[stage]
	local power=({5,8,34,48})[stage]
	local range=({6.5,6.8,7.5,9})[stage]
	local recovery=({.38,.4,.64,.82})[stage]
	r.next.lock=now+recovery
	-- Dodge-cancel light recovery after contact. Heavy strikes are committed.
	if stage&lt;=2 then r.next.cancel=now+wind+.06 end
	local face=r.root.CFrame.LookVector
	local start=r.root.Position
	local counter=now&lt;r.counter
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
		if not a.zone and workspace:GetServerTimeNow()&gt;=(p:GetAttribute("Deadline") or 0) then return end
		if not S.live(p) or r.match~=a or t&lt;r.stun or (start-r.root.Position).Magnitude&gt;14 then return end
		local origin=r.root.Position
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances={r.h.Parent}
		local function hit(h,root,other)
			local delta=root.Position-origin
			if delta.Magnitude&gt;range or delta:Dot(face)&lt;.24*delta.Magnitude then return end
			local result=workspace:Raycast(origin,delta,params)
			if result and not result.Instance:IsDescendantOf(h.Parent) then return end
			if other then M.damage(other,damage,face,power,t)
			else
				h:TakeDamage(damage)
				if h.Health&gt;0 then
					impulse(root,face*power,.16)
					h:SetAttribute("Stun",t+(power&gt;20 and .45 or .16))
				end
				S.Net:FireAllClients("Hit",root,power)
			end
		end
		if a.zone then
			for h,root in pairs(a.enemies) do if h.Health&gt;0 then hit(h,root) end end
		else
			local other=S.live(a[1]==p and a[2] or a[1])
			if other and other.match==a then hit(other.h,other.root,other) end
		end
	end)
end
return M
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX14"><Properties><string name="Name">Profiles</string><ProtectedString name="Source">-- One renewable lease per user. Studio never writes production keys.
local Belts=require(script.Parent.Belts)
local studio=game:GetService("RunService"):IsStudio()
local db
if not studio then db=game:GetService("DataStoreService"):GetDataStore("Chrono_v1") end
local profiles={}
local function fresh()
	return Belts.migrate({Owned={},Coins=0,XP=0,Clears=0,History={}})
end
local function transact(record,opening,closing)
	if studio then return true end
	while record.busy do task.wait(.1) end
	if record.closed then return false end
	record.busy=true
	local ok=false
	for attempt=1,3 do
		local success,result=pcall(function()
			return db:UpdateAsync(record.key,function(old)
				if opening then
					if old and old.owner~=record.id and old.expires&gt;os.time() then return nil end
				elseif not old or old.owner~=record.id then return nil end
				return {owner=record.id,expires=closing and 0 or os.time()+180,
					data=opening and old and Belts.migrate(old.data) or record.data}
			end)
		end)
		if success and result then
			if opening then record.data=result.data end
			ok=true
			break
		end
		if not success then warn("Profile service",result) end
		task.wait(attempt)
	end
	record.closed=closing
	record.busy=false
	return ok
end
function profiles.open(p)
	local r={key="p"..p.UserId,id=game:GetService("HttpService"):GenerateGUID(false),data=fresh()}
	if transact(r,true,false) then return r end
end
function profiles.save(r,closing)
	return transact(r,false,closing)
end
return profiles
</ProtectedString></Properties></Item><Item class="Script" referent="RBX15"><Properties><string name="Name">PvPHandler</string><ProtectedString name="Source">-- Revalidate both occupants every tick. A changed pair restarts the countdown.
local S=require(script.Parent.Session)
local function occupant(i)
	local pad=S.World.Pads[i]
	for p,r in pairs(S.Players) do
		if r.area=="Court" and S.live(p) then
			local v=pad.CFrame:PointToObjectSpace(r.root.Position)
			if math.abs(v.X)&lt;=5 and math.abs(v.Z)&lt;=5 and v.Y&gt;0 and v.Y&lt;6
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
	repeat task.wait(.1) until score(x)==0 or score(y)==0 or workspace:GetServerTimeNow()&gt;=deadline
	S.Duels[a]=nil
	local diff=score(x)-score(y)
	for i,p in ipairs(a) do
		if S.Players[p] and S.Players[p].match==a then
			S.leave(p,diff==0 and "Draw" or ((diff&gt;0)==(i==1) and "Victory" or "Defeat"))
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
		if remaining&lt;=0 then task.spawn(duel,x,y)
		else
			x:SetAttribute("Objective","Duel in "..remaining)
			y:SetAttribute("Objective","Duel in "..remaining)
		end
	end
end
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX16"><Properties><string name="Name">Session</string><ProtectedString name="Source">-- Only server scripts share mutable session state.
local W=require(script.Parent.World)
local S={Players={},World=W,Duels={},Start=Instance.new("BindableEvent")}
local shared=game.ReplicatedStorage.Shared
S.Data=require(shared.RiderData)
S.Zones=require(shared.Zones)
S.Armor=require(shared.Armor)
S.Net=Instance.new("RemoteEvent")
S.Net.Name="Chrono"
S.Net.Parent=game.ReplicatedStorage
function S.live(p)
	local r=S.Players[p]
	return r and r.h and r.h.Health&gt;0 and r.root and r.root.Parent and r
end
function S.sync(p)
	local r=S.Players[p]
	p:SetAttribute("Area",r.area)
	p:SetAttribute("Clears",r.data.Clears)
	S.Net:FireClient(p,"State",r.data,r.area)
end
function S.move(p,area,pos,look)
	local r=S.Players[p]
	r.area=area
	r.suited=false
	r.chain=0
	r.chainEnd=0
	r.immune=0
	r.stun=0
	r.counter=0
	r.perfect=0
	r.next={}
	r.watch=nil
	p:SetAttribute("Watching",nil)
	p:SetAttribute("Objective","")
	p:SetAttribute("Deadline",nil)
	p:SetAttribute("Suited",false)
	if S.live(p) then
		S.Armor(r.h.Parent,nil)
		r.h.MaxHealth=S.Data.Civilian[1]
		r.h.Health=r.h.MaxHealth
		r.h.WalkSpeed=S.Data.Civilian[2]
		local drive=r.root:FindFirstChild("ChronoDrive")
		if drive then drive:Destroy() end
		r.root.AssemblyLinearVelocity=Vector3.zero
		r.h.Parent:PivotTo(look and CFrame.lookAt(pos,look) or CFrame.new(pos))
	end
	S.sync(p)
end
function S.leave(p,msg)
	local r=S.Players[p]
	if not r then return end
	local a=r.match
	if a then
		r.match=nil
		if a.zone then a.Close() end
	end
	S.move(p,"Lobby",W.Lobby)
	S.Net:FireClient(p,"Notice",msg)
end
return S
</ProtectedString></Properties></Item><Item class="Script" referent="RBX17"><Properties><string name="Name">WaveManager</string><ProtectedString name="Source">-- Server-owned drone rigs. Direct pursuit on clear ground, paths around cover.
local S=require(script.Parent.Session)
local Melee=require(script.Parent.Melee)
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
	root.Position=position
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
	head.Size=V(root.Size.X,.55,root.Size.Z+.2)
	head.Position=position+V(0,.6,0)
	head.CanCollide=false
	head.Massless=true
	head.Parent=model
	local weld=Instance.new("WeldConstraint")
	weld.Part0=root
	weld.Part1=head
	weld.Parent=root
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
		while h.Health&gt;0 and model.Parent and S.live(p) and S.Players[p].match==a do
			local r=S.Players[p]
			local target=r.root.Position
			local delta=target-root.Position
			local now=os.clock()
			local ray=workspace:Raycast(root.Position,delta,params)
			local visible=not ray or ray.Instance:IsDescendantOf(r.h.Parent)
			if now&lt;(h:GetAttribute("Stun") or 0) then
				h:MoveTo(root.Position)
			elseif visible and delta.Magnitude&lt; (boss and 7 or 5) then
				h:MoveTo(root.Position)
				if now&gt;=attack then
					attack=now+spec.Interval
					-- Flash before impact. Moving away or interrupting cancels the hit.
					head.Color=Color3.new(1,1,1)
					local aim=delta.Magnitude&gt;.01 and delta.Unit or root.CFrame.LookVector
					task.wait(boss and .56 or .36)
					if not model.Parent or h.Health&lt;=0 or not S.live(p) or r.match~=a then break end
					head.Color=root.Color
					local offset=r.root.Position-root.Position
					local block=workspace:Raycast(root.Position,offset,params)
					if offset.Magnitude&lt;(boss and 9 or 6) and offset:Dot(aim)&gt;0
						and (h:GetAttribute("Stun") or 0)&lt;now and (not block or block.Instance:IsDescendantOf(r.h.Parent)) then
						Melee.damage(r,spec.Damage*z.Rank^.5,aim,boss and 28 or 8,os.clock())
					end
				end
			elseif visible then h:MoveTo(target)
			elseif now&gt;=pathAt then
				pathAt=now+1.2
				local path=paths:CreatePath({AgentRadius=boss and 3 or 2})
				local ok=pcall(function() path:ComputeAsync(root.Position,target) end)
				if not model.Parent then path:Destroy() return end
				waypoint=ok and path:GetWaypoints()[2]
				path:Destroy()
				if waypoint and waypoint.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
				h:MoveTo(waypoint and waypoint.Position or target)
			end
			if root.Position.Y&lt; -8 then model:PivotTo(CFrame.new(a.Origin+V(25,5,0))) end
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
		local boss=index&gt;#z.Waves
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
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX18"><Properties><string name="Name">World</string><ProtectedString name="Source">-- All coordinates are local to a single place. Arenas have solid boundaries.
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
local function room(parent,o,tint,floor)
	-- The standalone place already has collision before server scripts run.
	if not floor then
		floor=part(parent,o-V(0,1,0),V(132,2,132),dark)
	else
		floor.Color=dark
		floor.Material=Enum.Material.Slate
	end
	for _,s in ipairs({-1,1}) do
		for _,axis in ipairs({V(1,0,0),V(0,0,1)}) do
			local edge=o+axis*65*s
			local span=V(132,0,132)-axis*130
			part(parent,edge+V(0,15,0),span+V(0,30,0),dark)
			part(parent,edge-axis*2*s+V(0,1,0),span+V(0,.2,0),tint,true)
			part(parent,o+axis*16*s,span+V(0,.08,0),tint,true)
		end
	end
end
local function terminal(area,action,pos,label,tint)
	local p=part(workspace,pos,V(10,6,3),tint,true)
	sign(p,label)
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText="Access"
	prompt.ObjectText=action
	prompt.MaxActivationDistance=12
	prompt.Parent=p
	table.insert(W.Stations,{area,action,p,prompt})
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
	sign(pad,"CHALLENGER  "..i)
	for j=-2,2 do
		part(workspace,V(36*s,10,220+18*j),V(4,20,4),gold,true)
	end
end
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
	for j=1,16 do
		local angle=j*math.pi/8
		local h=z and (6+j%5*4) or 12
		local p=part(model,o+V(math.sin(angle)*54,h/2,math.cos(angle)*54),V(5,h,5),z and z.Tint or gold)
		if z and z.Rank==3 then part(model,p.Position+V(0,h/2,0),V(9,4,9),cyan,true) end
	end
	return {Origin=o,Model=model,Close=function()
		model:Destroy()
		slots[i]=nil
	end}
end
return W
</ProtectedString></Properties></Item></Item><Item class="StarterPlayer" referent="RBX19"><Properties><string name="Name">StarterPlayer</string></Properties><Item class="StarterPlayerScripts" referent="RBX20"><Properties><string name="Name">StarterPlayerScripts</string></Properties><Item class="LocalScript" referent="RBX21"><Properties><string name="Name">CustomizationGUI</string><ProtectedString name="Source">-- One persistent HUD. Server snapshots alone update purchases and equips.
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
camera.CFrame=CFrame.lookAt(Vector3.new(1.6,.6,9.6),Vector3.zero)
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
	p.CFrame=CFrame.new(0,y+.35,0)*CFrame.Angles(0,math.pi,0)
	p.Parent=rig
end
-- Full silhouette, including boots, gauntlets and buckle.
for _,side in ipairs({-1,1}) do
	local prefix=side==1 and "Right" or "Left"
	for name,y in pairs({UpperArm=.55,LowerArm=-.44,LowerLeg=-1.65}) do
		local limb=Instance.new("Part")
		limb.Name=prefix..name
		limb.Anchored=true
		limb.Color=ink
		local leg=name=="LowerLeg"
		limb.Size=Vector3.new(.92,leg and 2.1 or 1,.95)
		limb.CFrame=CFrame.new(-side*(leg and .65 or 1.58),y,0)*CFrame.Angles(0,math.pi,0)
		limb.Parent=rig
	end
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
local data,area,mode,selected
local opened=false
local rows={}
local buy=widget(panel,"TextButton","",.38,.79,.59,.16)
local function show(key)
	selected=key
	local d=table.clone(data)
	if key then
		d.Form=key
		d.Belt=key
		d.Color=key
		if mode=="Customize" and key==data.Form then d.Color=data.Color end
	end
	armor(rig,d)
	if not key then title.Text="Visit the gold shop first" buy.Visible=false return end
	local stats=D.Forms[key]
	title.Text=string.format("RIDER %s    •    %d HP    /    %d SPD    /    %d ATK",string.upper(key),stats[1],stats[2],stats[3])
	buy.Visible=true
	buy.BackgroundColor3=Color3.fromRGB(12,100,90)
	buy.Text=data.Owned[key] and (data.Form==key and "Equipped   /   Close" or "Equip "..key)
		or "Buy "..key.." belt   •   "..D.Items[key][2].." points"
end
buy.Activated:Connect(function()
	if selected and selected~=data.Form then net:FireServer("Equip",selected)
	else panel.Visible=false end
end)
local function draw()
	for _,b in ipairs(rows) do b:Destroy() end
	table.clear(rows)
	for _,key in ipairs(D.Order) do
		if mode=="Shop" or data.Owned[key] then
			local item=D.Items[key]
			local label=item[3].."   "..key.."    /    "..item[4].."    •    "..(data.Owned[key] and "Owned" or "500 pts")
			local button=widget(panel,"TextButton",label,.38,.14+#rows*.16,.59,.14)
			button.TextColor3=D.Colors[key]
			button.BackgroundColor3=Color3.fromRGB(36,51,73)
			button.Activated:Connect(function() show(key) end)
			table.insert(rows,button)
		end
	end
	if mode=="Customize" and D.Forms[data.Form] then
		for i,key in ipairs({"Ruby","Ice","Gold","Violet"}) do
			local b=widget(panel,"TextButton",key,.38+(i-1)*.15,.63,.14,.11)
			b.TextColor3=D.Colors[key]
			b.Activated:Connect(function() net:FireServer("Equip",key) end)
			table.insert(rows,b)
		end
	end
	show(D.Forms[data.Form] and data.Form or (mode=="Shop" and D.Order[1] or nil))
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
		local previous=data and data.Form
		data,area=a,b
		if previous and previous~=data.Form then panel.Visible=false end
		if area=="Lobby" and not opened and data.Belt=="None" then
			opened=true
			mode="Shop"
			panel.Visible=true
		end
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
			hud.Text=string.format("%s  %d/%d HP   •   Lv %d   •   %d pts   •   %d XP",id and target.Name or data.Form,
				math.ceil(h.Health),h.MaxHealth,1+math.floor(data.XP/100),data.Coins,data.XP)
		end
		local endTime=target:GetAttribute("Deadline")
		local text=target:GetAttribute("Objective") or ""
		objective.Text=(text~="" and text or area)..(endTime and "   "..math.max(0,math.ceil(endTime-workspace:GetServerTimeNow())).."s" or "")
		buttons.Watch.Text=id and "Stop watching" or "Watch"
		for key,t in pairs(timers) do
			buttons[key].Text=labels[key]..(t&gt;os.clock() and string.format("  %.1f",t-os.clock()) or "")
		end
	end
end
</ProtectedString></Properties></Item><Item class="LocalScript" referent="RBX22"><Properties><string name="Name">Motion</string><ProtectedString name="Source">-- Additive poses over the default Animator. Restore the previous pose before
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
net.OnClientEvent:Connect(function(op,p,key,color,form)
	local cam=workspace.CurrentCamera
	if op=="Hit" and p and p.Parent and (cam.CFrame.Position-p.Position).Magnitude&lt;100 then
		burst(p,D.Colors.Gold,key&gt;20 and 32 or 12)
		sound(p,"collide.wav",key&gt;20 and .65 or 1.4)
		if (cam.CFrame.Position-p.Position).Magnitude&lt;24 then shake=key&gt;20 and .32 or .12 end
	elseif op=="FX" and p then
		local c=p.Character
		local root=c and c:FindFirstChild("HumanoidRootPart")
		if not root or (cam.CFrame.Position-root.Position).Magnitude&gt;150 then return end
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
		if t&gt;=1 or not c.Parent then poses[c]=nil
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
input.InputBegan:Connect(function(i,used)
	if not used and i.KeyCode==Enum.KeyCode.F then locked=not locked target=nil end
end)
local function closest(root)
	local distance=55
	local best
	local function consider(model)
		local other=model and model:FindFirstChild("HumanoidRootPart")
		local h=model and model:FindFirstChildOfClass("Humanoid")
		if other and h and h.Health&gt;0 then
			local d=(root.Position-other.Position).Magnitude
			if d&lt;distance then distance=d best=other end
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
	if not locked or (target and (not target.Parent or (target.Position-root.Position).Magnitude&gt;60)) then target=nil end
	if locked and not target and os.clock()&gt;nextScan then
		nextScan=os.clock()+.2
		target=closest(root)
	end
	h.AutoRotate=target==nil
	local cam=workspace.CurrentCamera
	if target then
		local diff=(target.Position-root.Position)*V(1,0,1)
		if diff.Magnitude&gt;.2 then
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
	if shake&gt;.005 then
		cam.CFrame=cam.CFrame*CFrame.new(0,math.sin(os.clock()*90)*shake,0)
		shake=shake*math.exp(-19*dt)
	end
end)
</ProtectedString></Properties></Item></Item><Item class="StarterCharacterScripts" referent="RBX23"><Properties><string name="Name">StarterCharacterScripts</string></Properties><Item class="Script" referent="RBX24"><Properties><string name="Name">Health</string><ProtectedString name="Source">-- Disable automatic regeneration during timed duels and waves.
</ProtectedString></Properties></Item></Item></Item></roblox>