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
<roblox version="4"><External>null</External><External>nil</External><Item class="Workspace" referent="RBX0"><Properties><string name="Name">Workspace</string><bool name="StreamingEnabled">false</bool></Properties><Item class="Part" referent="RBX1"><Properties><string name="Name">LobbyFloor</string><bool name="Anchored">true</bool><bool name="CanCollide">true</bool><Vector3 name="size"><X>132</X><Y>2</Y><Z>132</Z></Vector3><CoordinateFrame name="CFrame"><X>0</X><Y>-1</Y><Z>0</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame></Properties></Item><Item class="SpawnLocation" referent="RBX2"><Properties><string name="Name">ShopSpawn</string><bool name="Anchored">true</bool><bool name="CanCollide">true</bool><Vector3 name="size"><X>10</X><Y>0.2</Y><Z>10</Z></Vector3><CoordinateFrame name="CFrame"><X>23</X><Y>0.1</Y><Z>13</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame><bool name="Neutral">true</bool><bool name="Enabled">true</bool><int name="Duration">0</int><float name="Transparency">1</float></Properties></Item></Item><Item class="ReplicatedStorage" referent="RBX3"><Properties><string name="Name">ReplicatedStorage</string></Properties><Item class="Folder" referent="RBX4"><Properties><string name="Name">Shared</string></Properties><Item class="ModuleScript" referent="RBX5"><Properties><string name="Name">Armor</string><ProtectedString name="Source">-- Storm shells. All geometry is defined in joint-local space and shared by the
-- live avatar and fitting-room mannequin. No mesh IDs or external scripts.
local Data=require(script.Parent.RiderData)
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rad=math.rad
local rgb=Color3.fromRGB
local metal,neon,matte=Enum.Material.Metal,Enum.Material.Neon,Enum.Material.SmoothPlastic
local ink,carbon,gun,alloy,pearl=rgb(8,13,23),rgb(22,29,42),rgb(53,67,85),rgb(159,184,202),rgb(225,242,246)
local navy,lagoon,electric=rgb(14,50,112),rgb(7,123,127),rgb(38,181,255)
local function rot(x,y,z) return A(rad(x),rad(y),rad(z)) end

-- Keep the existing body, physics and accessory welds intact. Late-loading
-- character accessories follow the same reversible visibility rule.
local function cover(rig,suit)
	local saved={}
	local function hide(p)
		if p:IsDescendantOf(suit) then return end
		if p:IsA("BasePart") or p:IsA("Decal") or p:IsA("Texture") then
			if saved[p]==nil then saved[p]=p.Transparency end
			p.Transparency=1
		end
	end
	for _,p in ipairs(rig:GetDescendants()) do hide(p) end
	local added=rig.DescendantAdded:Connect(hide)
	local removed=rig.DescendantRemoving:Connect(function(p)
		if saved[p]~=nil then p.Transparency=saved[p] saved[p]=nil end
	end)
	-- Restore synchronously even when the place uses deferred signals.
	local function restore()
		added:Disconnect()
		removed:Disconnect()
		for p,value in pairs(saved) do
			if p.Parent then p.Transparency=value end
		end
		saved={}
	end
	return restore
end
local undo=setmetatable({},{__mode="k"})

local function wake(base,wind,color)
	local a,b=Instance.new("Attachment",base),Instance.new("Attachment",base)
	a.Position=V(-.31,.24,.16)
	b.Position=V(.31,-.24,.16)
	local line=Instance.new(wind and "Trail" or "Beam")
	line.Attachment0=a
	line.Attachment1=b
	line.Color=ColorSequence.new(pearl,color)
	line.LightEmission=.9
	line.FaceCamera=true
	if wind then
		line.Lifetime=.25
		line.MinLength=.13
		line.Transparency=NumberSequence.new(.28,1)
		line.WidthScale=NumberSequence.new(1,0)
	else
		line.Width0=.05
		line.Width1=.012
		line.CurveSize0=.86
		line.CurveSize1=.7
		line.Segments=4
	end
	line.Parent=base
end

local function spray(boot,wind,color)
	local mist=Instance.new("ParticleEmitter")
	mist.Texture=wind and "rbxasset://textures/particles/smoke_main.dds" or "rbxasset://textures/particles/sparkles_main.dds"
	mist.Size=NumberSequence.new(wind and .95 or .28,wind and 1.6 or .06)
	mist.Color=ColorSequence.new(color,pearl)
	mist.Transparency=NumberSequence.new(wind and .84 or .25,1)
	mist.Lifetime=NumberRange.new(.3,.52)
	mist.Rate=8
	mist.RotSpeed=NumberRange.new(80,190)
	mist.Speed=NumberRange.new(1,3)
	mist.SpreadAngle=Vector2.new(75,75)
	mist.Parent=boot
end

return function(rig,d)
	local old=rig:FindFirstChild("Suit")
	if old then
		if undo[old] then undo[old]() undo[old]=nil end
		old:Destroy()
	end
	if not d or not Data.Forms[d.Form] then return end
	local head=rig:FindFirstChild("Head")
	local body=rig:FindFirstChild("UpperTorso") or rig:FindFirstChild("Torso")
	if not head or not body then return end
	local waist=rig:FindFirstChild("LowerTorso") or body
	local r6=body.Name=="Torso"
	local preview=not rig:FindFirstChildOfClass("Humanoid")
	local suit=Instance.new("Model")
	suit.Name="Suit"
	local bolt=d.Form=="Voltus"
	local wind=d.Form=="Cyclone"
	local tide=d.Form=="Deluge"
	local accent=Data.Colors[d.Color] or Data.Colors[d.Form]
	local shell=bolt and accent or (wind and pearl or navy)
	local trim=bolt and gun or (wind and lagoon or alloy)
	local glow=bolt and electric or (wind and accent or Data.Colors.Ice)
	local scale=math.clamp(body.Size.X/2,.68,1.2)
	local height=math.clamp(body.Size.Y/(r6 and 2 or 1.5),.8,1.2)
	local torsoY=r6 and .31 or 0
	local function piece(joint,name,size,at,tint,shape,finish)
		local p=Instance.new(shape=="fin" and "WedgePart" or "Part")
		p.Name=name
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.Massless=true
		p.CastShadow=finish~=neon
		p.Material=finish or metal
		p.Color=tint
		p.Reflectance=p.Material==metal and (tide and .16 or .07) or 0
		local f=joint==head and math.clamp(head.Size.Y,.88,1.2) or scale
		local fy=joint==head and f or height
		local pos=at.Position
		local offset=C(pos.X*f,pos.Y*fy,pos.Z*f)*at.Rotation
		p.Size=size*f
		if shape=="oval" then
			-- A sphere SpecialMesh follows all three base dimensions independently.
			local mesh=Instance.new("SpecialMesh",p)
			mesh.MeshType=Enum.MeshType.Sphere
		elseif shape=="disc" then
			p.Shape=Enum.PartType.Cylinder
		end
		p.CFrame=joint.CFrame*offset
		local weld=Instance.new("Weld",p)
		weld.Part0=joint
		weld.Part1=p
		weld.C0=offset
		p.Parent=suit
		return p
	end
	local function oval(j,name,x,y,z,w,h,depth,color,angle,finish)
		return piece(j,name,V(w,h,depth),C(x,y,z)*rot(0,0,angle or 0),color,"oval",finish)
	end
	-- X is the narrow edge of a native wedge. Turn it toward the viewer,
	-- then sweep around the face plane to produce mirrored tapered blades.
	local function blade(j,name,s,x,y,z,w,h,depth,tint,angle,finish)
		return piece(j,name,V(depth,h,w),C(s*x,y,z)*rot(0,0,s*angle)*rot(0,90*s,0),tint,"fin",finish)
	end
	local function lens(j,name,x,y,z,r,color,finish)
		return piece(j,name,V(.09,r,r),C(x,y,z)*rot(0,90,0),color,"disc",finish)
	end
	local function chest(name,y,w,h,depth,color)
		return oval(body,name,0,y+torsoY,0,w,h,depth,color)
	end

	-- Flexible pressure suit under a tapered breastplate, collar and spine.
	chest("Core lining",-.08,1.84,1.88,1.03,carbon)
	chest("Clavicle",.31,2.11,1.07,1.17,trim)
	chest("Cuirass",.2,2.04,1.12,1.31,bolt and gun or shell)
	chest("Seal",.69,1.12,.42,1.05,ink)
	for i=1,2 do
		oval(body,"Abdominal lamella",0,torsoY-.16-.18*i,-.31,1.42-i*.09,.38,.47,i==1 and gun or carbon)
	end
	oval(body,"Spinal pack",0,torsoY+.07,.52,1.25,1.31,.43,carbon)
	lens(body,"Rear turbine",0,torsoY+.24,.74,.57,trim)
	lens(body,"Rear aperture",0,torsoY+.24,.8,.39,ink)
	lens(body,"Rear lamp",0,torsoY+.24,.85,.27,glow,neon)

	-- The belt has a mechanical bezel, black recess and distinct ignition key.
	local by=waist==body and (r6 and -.53 or -.78) or .06
	oval(waist,"Hip guard",0,by-.2,0,1.71,.81,1.03,carbon)
	piece(waist,"Driver band",V(1.87,.31,1.14),C(0,by,0),ink)
	lens(waist,"Clutch",0,by,-.59,.65,alloy)
	lens(waist,"Driver",0,by,-.66,.53,ink)
	lens(waist,"Charge",0,by,-.72,.39,accent,neon)
	if bolt then
		piece(waist,"Key",V(.095,.31,.06),C(0,by,-.79)*rot(0,0,-30),ink)
	else
		lens(waist,"Iris",0,by,-.77,.23,trim)
		lens(waist,"Pilot",0,by,-.82,.12,pearl,neon)
	end

	-- Continuous dome, inset dark face, separate respirator and ear couplings.
	oval(head,"Crown",0,.08,.025,1.42,1.49,1.43,shell)
	oval(head,"Visor gasket",0,.015,-.24,1.47,1.12,1.16,ink,0,matte)
	oval(head,"Mandible",0,-.37,-.38,.89,.64,.72,gun)
	oval(head,"Mouth vent",0,-.38,-.67,.52,.33,.24,ink)
	for i=0,2 do
		piece(head,"Respirator",V(.38-i*.055,.038,.055),C(0,-.29-.085*i,-.782),i==0 and glow or alloy)
	end
	for _,s in ipairs({-1,1}) do
		piece(head,"Comm unit",V(.17,.52,.52),C(.69*s,-.08,.04),trim,"disc")
		piece(head,"Comm lamp",V(.06,.29,.29),C(.79*s,-.08,.04),glow,"disc",neon)
		blade(head,"Cheek",s,.41,-.32,-.596,.54,.25,.15,shell,54)
		blade(head,"Temple",s,.48,.34,-.55,.63,.22,.17,shell,21)
		blade(waist,"Belt catch",s,.55,by,-.59,.5,.22,.12,trim,0)
		blade(body,"Back vane",s,.66,torsoY+.21,.55,.76,.27,.21,shell,27)
		oval(body,"Pectoral",s*.49,torsoY+.24,-.43,1.12,.71,.56,shell,s*19)
		blade(body,"Chest sweep",s,.54,torsoY+.12,-.68,.89,.2,.085,trim,21)
		blade(body,"Chest light",s,.55,torsoY+.08,-.733,.72,.065,.045,glow,21,neon)
		if bolt then
			blade(head,"Storm horn",s,.48,.75,-.36,1.12,.21,.16,shell,-120)
			blade(head,"Rod conductor",s,.41,.63,-.46,.74,.07,.06,glow,-120,neon)
			blade(head,"Lightning eye",s,.34,.07,-.785,.61,.28,.1,accent,22,neon)
			blade(head,"Fork",s,.37,-.018,-.823,.42,.11,.065,glow,-12,neon)
		elseif wind then
			blade(head,"Vent",s,.62,.09,-.48,.52,.16,.11,lagoon,27)
			oval(head,"Cyclone lens",s*.32,.078,-.681,.78,.29,.24,accent,s*21,neon)
			blade(head,"Slipstream",s,.24,.57,.04,.76,.31,.19,pearl,62)
		else
			for i=0,2 do
				blade(head,"Gill",s,.61,-.14-i*.1,-.35,.35,.09,.09,alloy,37)
				piece(head,"Rain slit",V(.064,.47-i*.073,.067),C(s*(.12+.145*i),.049,-.82+i*.038)*rot(0,-s*12,-s*12),glow,nil,neon)
			end
			blade(head,"Brow",s,.29,.33,-.72,.72,.15,.14,alloy,10)
		end
	end
	if bolt then
		-- Two opposed triangular strokes share a blue conductive core.
		blade(body,"Thunder crest",1,.03,torsoY+.34,-.8,.59,.28,.1,glow,-127,neon)
		blade(body,"Thunder crest",-1,.03,torsoY-.07,-.8,.59,.28,.1,glow,53,neon)
		blade(head,"Forehead",1,0,.42,-.684,.44,.17,.09,gun,90)
	elseif wind then
		lens(head,"Hurricane iris",0,.073,-.83,.38,lagoon)
		lens(head,"Eye wall",0,.073,-.886,.28,accent,neon)
		lens(head,"Eye",0,.073,-.936,.15,ink)
		lens(body,"Cyclone",0,torsoY+.19,-.74,.46,lagoon)
		for i=0,2 do
			local t=rot(0,0,i*120)
			piece(body,"Vortex blade",V(.06,.12,.27),C(0,torsoY+.19,-.81)*t*C(0,.112,0)*rot(0,90,0),accent,"fin",neon)
		end
		-- Pair of tapering tails sweep to one side behind the left shoulder.
		chest("Scarf",.641,1.31,.37,1.24,lagoon)
		for i=1,2 do
			local tail=piece(body,"Chiffon",V(.12,.49,2.6-i*.35),C(-.93,torsoY+.65-.3*i,1.23)*rot(16*i,-46,0),accent,"fin",matte)
			tail.Transparency=.33
		end
	else
		oval(body,"Pearl setting",0,torsoY+.14,-.69,.65,.83,.31,alloy)
		piece(body,"Drop apex",V(.32,.32,.07),C(0,torsoY+.28,-.875)*rot(0,0,45),glow,nil,neon)
		oval(body,"Drop",0,torsoY+.08,-.85,.45,.46,.22,glow,0,neon)
		oval(body,"Caustic",-.1,torsoY+.12,-.96,.077,.13,.036,pearl,-27,neon)
	end

	-- Split the limb plates at the actual elbows, knees and ankles. Legacy
	-- one-piece limbs and short mannequins use the same local offsets.
	for _,s in ipairs({-1,1}) do
		local side=s&gt;0 and "Right" or "Left"
		local function get(suffix) return rig:FindFirstChild(side..suffix) end
		local arm=get("UpperArm") or get(" Arm")
		local fore=get("LowerArm") or arm
		local hand=get("Hand") or fore
		local shin=get("LowerLeg") or get(" Leg")
		local thigh=get("UpperLeg") or shin
		local foot=get("Foot") or shin
		if arm then
			local ay=arm==fore and .48 or 0
			local fy=arm==fore and -.436 or 0
			local hy=hand==fore and fy-.49 or 0
			oval(arm,"Bicep",0,ay,0,.87,1.4,.88,carbon)
			local bulk=tide and 1.38 or (bolt and 1.19 or 1.08)
			oval(arm,"Pauldron",s*.045,ay+.29,0,bulk,.91,1.15,shell,-s*18)
			blade(arm,"Pauldron rim",s,.1,ay+.28,-.5,.89,.19,.13,trim,-20)
			if bolt then
				blade(arm,"Storm lance",s,.42,ay+.76,0,1.21,.38,.41,shell,-132)
				blade(arm,"Conductor",s,.59,ay+.58,-.12,.8,.15,.18,glow,-146,neon)
			elseif tide then
				oval(arm,"Breaker",s*.066,ay+.51,.02,1.31,.58,1.2,alloy,-s*16)
				oval(arm,"Tide edge",s*.06,ay+.08,0,1.23,.4,1.09,accent,-s*20)
			else
				blade(arm,"Wing",s,.28,ay+.5,0,1.06,.32,.58,accent,-151)
			end
			local cuff=oval(fore,"Vambrace",0,fy,0,tide and 1.04 or .88,1.32,.96,shell)
			oval(fore,"Wrist seal",0,fy-.29,0,.87,.28,.92,trim)
			blade(fore,"Grille",s,.065,fy,-.442,.61,.16,.09,glow,56,neon)
			oval(hand,"Gauntlet",0,hy,-.037,.79,.686,.88,carbon)
			oval(hand,"Knuckles",0,hy,-.348,.673,.39,.37,trim)
			if not preview and not tide then wake(cuff,wind,glow) end
		end
		if shin then
			local ty=thigh==shin and .48 or 0
			local sy=thigh==shin and -.4 or 0
			local fy=foot==shin and sy-.44 or 0
			oval(thigh,"Thigh",0,ty,0,.95,1.52,.98,carbon)
			oval(thigh,"Tasset",s*.32,ty+.15,0,.46,.88,.92,trim,s*6)
			oval(shin,"Greave",0,sy,0,.94,1.46,1,shell)
			oval(shin,"Knee",0,sy+.37,-.34,.79,.68,.51,trim)
			blade(shin,"Knee slash",s,0,sy+.365,-.603,.52,.11,.072,glow,18,neon)
			local boot=oval(foot,"Sabatons",0,fy,-.126,.98,.66,1.42,carbon)
			oval(foot,"Toe cap",0,fy+.071,-.445,.92,.414,.79,shell)
			if not preview and not bolt then spray(boot,wind,glow) end
		end
	end
	undo[suit]=cover(rig,suit)
	suit.Destroying:Connect(function()
		local restore=undo[suit]
		if restore then restore() undo[suit]=nil end
	end)
	suit.Parent=rig
end
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX6"><Properties><string name="Name">EnemyStats</string><ProtectedString name="Source">-- Base attributes before zone scaling.
return {
	Drone={HP=50,Speed=11,Damage=9,Interval=1.45},
	Warden={HP=320,Speed=14,Damage=22,Interval=1.15},
}
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX7"><Properties><string name="Name">FightMotion</string><ProtectedString name="Source">-- Angles are authored in character space, in degrees. Independent curves
-- let hips lead the shoulders and let the wrist finish after contact.
local M={}
local function ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
local function ramp(t,a,b)
	return ease((t-a)/(b-a))
end
function M.beat(t,contact,recovery)
	local release=contact*.52
	local hold=contact+math.min(.09,recovery*.15)
	local load=ramp(t,0,release)*(1-ramp(t,release,contact))
	local extension=ramp(t,release,contact)*(1-ramp(t,hold,recovery*.93))
	local drive=ramp(t,release*.56,contact*.88)*(1-ramp(t,hold+.025,recovery))
	local follow=ramp(t,contact,hold+.034)*(1-ramp(t,hold+.034,recovery))
	return load,extension,drive,follow
end

-- Pose output is consumed directly by the client and can also be sampled
-- in plain Lua. The final three arguments are translation in studs.
function M.sample(emit,key,elapsed,beats,clock,forward,side)
	local breath=math.sin(clock*3.6)
	local moving=math.min(1,math.abs(forward)+math.abs(side))
	local lean=-5-10*forward+1.6*breath
	local twist=-12+side*9
	local bank=-9*side
	local height=-.115+.024*breath+.07*moving
	local travel=0
	local rx,rz,re=37+2*breath,13,76
	local lx,lz,le=48-2*breath,-16,68
	local rh,lh,rk,lk=9,22,-22,-30
	local width=10
	local legWeight=1-moving*.9
	local armWeight=1-moving*.34
	local roll=0
	local planted=1
	local kicking=0
	local b=beats[key]
	if b then
		local load,hit,drive,follow=M.beat(elapsed,b[1],b[2])
		local weight=math.max(load,drive,hit)
		armWeight=armWeight+(1-armWeight)*weight
		legWeight=legWeight+(1-legWeight)*weight
		if key=="Kick" then
			-- Bring the heel under the hip first, then unfold into a side kick.
			local knee=ramp(elapsed,.04,.22)*(1-ramp(elapsed,.46,.74))
			kicking=knee
			legWeight=math.max(legWeight,knee)
			rh=rh+88*knee+8*hit
			rk=rk-89*knee+103*hit
			lh=lh+21*load-26*drive
			lk=lk-35*load+19*drive
			lean=lean-18*load+29*drive
			twist=twist-26*load+47*drive+12*follow
			bank=bank+17*drive
			height=height-.25*load-.17*follow
			travel=-.26*drive
			rx,rz,re=rx-79*drive,rz+43*drive,re-49*drive
			lx,lz,le=lx+21*load,lz-55*drive,le-36*drive
		else
			local left=key=="Strike2"
			local heavy=key=="Strike3"
			local sign=left and -1 or 1
			-- Jab, opposite cross, rising hook. Hip counter-rotation keeps
			-- the feet set through the upper-body follow-through.
			twist=twist+sign*(-18*load+(heavy and 55 or 34)*drive+12*follow)
			lean=lean-(heavy and 25 or 6)*load-(heavy and 9 or 20)*drive+9*follow
			bank=bank+sign*(9*load-8*drive)
			height=height-(heavy and .39 or .12)*load+(heavy and .21 or -.07)*drive
			travel=.08*load-.34*drive
			local punch=left and lx or rx
			punch=punch-40*load+(heavy and 62 or (left and 58 or 70))*hit+17*follow
			local elbow=(left and le or re)+14*load-(heavy and 44 or (left and 63 or 71))*hit
			local flare=(left and -lz or rz)+18*load-10*hit+(heavy and 23 or 0)*follow
			if left then
				lx,lz,le=punch,-flare,elbow
				rx,re=rx-18*drive,re+29*drive
			else
				rx,rz,re=punch,flare,elbow
				lx,le=lx-18*drive,le+29*drive
			end
			rh,lh=rh-14*drive,lh+17*drive
			rk,lk=rk+12*drive-24*load,lk-16*drive-18*load
			width=width+5*drive
		end
	elseif key=="Dodge" then
		local t=elapsed/.46
		local tuck=ramp(t,0,.26)*(1-ramp(t,.66,1))
		planted=1-tuck
		roll=-360*ramp(t,.05,.94)
		height=height-.74*tuck
		rx,lx=rx+35*tuck,lx+26*tuck
		rh,lh=rh+98*tuck,lh+71*tuck
		rk,lk=rk-90*tuck,lk-73*tuck
		legWeight=legWeight+(1-legWeight)*tuck
	end
	-- Approximate the ankle height of a two-link leg in the sagittal
	-- plane. Counter the pelvis pitch so the support foot stays grounded.
	local pitch=lean*.46
	local balance=planted*(1-moving*.95)
	lh=lh-pitch*planted
	rh=rh-pitch*planted
	local function drop(hip,knee)
		return math.cos(math.rad(hip))+math.cos(math.rad(hip+knee))
	end
	local extension=drop(lh,lk)
	extension=extension+math.max(0,drop(rh,rk)-extension)*(1-kicking)
	local support=extension*math.cos(math.rad(width))-2
	height=height+(support-height)*balance
	emit("Root",pitch+roll,twist*.38,bank*.5,0,height,travel)
	emit("Waist",lean*.54,twist*.62,bank*.5)
	emit("Head",-lean*.72,-twist*.78,-bank*.6)
	emit("RA",rx*armWeight,-twist*.39,rz)
	emit("LA",lx*armWeight,-twist*.39,lz)
	emit("RE",re*armWeight,0,0)
	emit("LE",le*armWeight,0,0)
	emit("RH",rh*legWeight,-twist*.31,width*legWeight)
	emit("LH",lh*legWeight,-twist*.31,-width*legWeight)
	emit("RK",rk*legWeight,0,0)
	emit("LK",lk*legWeight,0,0)
	emit("RF",-(rh+rk+pitch)*legWeight*.85,0,-width*legWeight)
	emit("LF",-(lh+lk+pitch)*legWeight*.85,0,width*legWeight)
end
return M
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX8"><Properties><string name="Name">Henshin</string><ProtectedString name="Source">-- Authored in seconds. Every track samples the same clock, even after a frame hitch.
local H={Duration=4.65,Impact=3.06}
H.Forms={
	Voltus={number="01",name="THUNDERSTRIKE",pitch=1.16,angle=-.37},
	Cyclone={number="02",name="EYE OF THE STORM",pitch=1.44,angle=.52},
	Deluge={number="03",name="ABYSSAL TIDE",pitch=.84,angle=-.49},
}
function H.ease(t,a,b)
	local x=math.clamp((t-a)/(b-a),0,1)
	return x*x*(3-2*x)
end
function H.frame(t)
	local ease=H.ease
	local charge=ease(t,.12,.68)
	local release=ease(t,1.1,1.62)
	local finish=ease(t,2.68,H.Impact+.08)
	return {
		charge=charge, brace=charge*(1-release),
		release=release,turn=ease(t,1.25,2.46),finish=finish,
		impact=math.exp(-6*math.abs(t-H.Impact)),
		title=ease(t,H.Impact,H.Impact+.24),
		fade=1-ease(t,0,.14)+ease(t,4.32,H.Duration),
		shot=t&lt;.86 and "driver" or t&lt;2.27 and "assemble" or t&lt;H.Impact and "visor" or "hero"
	}
end
-- Assign the same materialization time to both sides of a joint.
function H.arrival(joint,neon)
	if joint=="LowerTorso" then return 0 end
	if joint=="Head" then return neon and 2.77 or 2.19 end
	if joint=="UpperTorso" then return neon and 1.97 or 1.71 end
	if joint:find("Leg") or joint:find("Foot") then return joint:find("Upper") and 1.46 or 1.29 end
	return joint:find("Upper") and 1.99 or 1.82
end
return H
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX9"><Properties><string name="Name">RiderData</string><ProtectedString name="Source">-- HP, movement speed, base strike. All belts use the Duel profile in PvP.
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
	-- Seconds from commit to contact and next legal action. Both sides use these.
	Beats={Strike1={.10,.38},Strike2={.13,.40},Strike3={.20,.64},Kick={.31,.82}},
	Cooldowns={Strike=.38,Kick=10,Dodge=2,T=15},
	KickPower=3,Combo={1,1.15,1.6},Animations={},
}
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX10"><Properties><string name="Name">StormIcons</string><ProtectedString name="Source">-- Pinhead Map Icons by Quincy Morgan, CC0 1.0. See CREDITS.md.
-- Static 24-unit masks, packed as x, y, width, height. Rectangles in each
-- mask do not overlap. No remote requests, content IDs or per-frame rebuilds.
local masks={
	-- bolt
	Voltus={
		9,0,4,13,  13,0,3,4,  16,0,1,2,  8,4,1,9,  13,4,2,2,  13,6,1,2,
		7,8,1,5,  13,10,3,3,  16,10,1,1,  11,13,3,3,  14,13,1,1,  10,15,1,5,
		11,16,1,3,  12,16,1,1,  9,19,1,3,  8,22,1,1,
	},
	-- tornado
	Cyclone={
		5,0,17,3,  6,6,14,2,  7,8,12,1,  7,11,10,3,  6,16,7,3,  13,17,1,1,
		5,21,4,3,
	},
	-- droplet-with-shine
	Deluge={
		11,1,2,23,  10,4,1,16,  13,4,1,20,  9,6,1,12,  14,6,1,18,  8,7,1,5,
		15,7,1,16,  7,9,1,4,  16,9,1,14,  6,10,1,6,  17,10,1,12,  5,11,1,10,
		18,11,1,10,  4,13,1,6,  19,13,1,6,  6,17,1,5,  7,19,1,4,  8,20,1,3,
		9,21,2,3,
	},
	-- shopping-bag-with-tag
	Shop={
		8,0,8,2,  7,1,1,4,  16,1,1,4,  6,2,1,8,  17,2,1,20,  1,6,5,7,
		7,6,10,3,  18,6,3,15,  21,6,2,7,  0,7,1,2,  23,7,1,2,  11,9,6,1,
		8,10,2,2,  12,10,5,1,  13,11,4,1,  14,12,3,1,  2,13,5,4,  15,13,2,1,
		21,13,1,4,  7,14,1,8,  16,14,1,1,  8,15,1,7,  9,16,1,6,  3,17,4,4,
		10,17,1,5,  16,17,1,5,  11,18,1,4,  15,18,1,4,  12,19,1,3,  14,19,1,3,
		13,20,1,2,  4,21,3,1,  18,21,2,1,
	},
	-- wrench
	Customize={
		14,2,1,11,  15,2,2,2,  17,2,1,1,  12,3,2,11,  15,4,1,1,  11,5,1,11,
		21,6,1,4,  20,7,1,5,  15,8,2,5,  19,8,1,4,  17,9,2,4,  10,10,1,7,
		9,11,1,7,  8,12,1,7,  7,13,1,7,  6,14,1,7,  12,14,1,1,  5,15,1,7,
		4,16,1,6,  3,17,1,5,  2,18,1,4,
	},
	-- compass-rose
	Map={
		11,1,2,22,  10,4,1,16,  13,4,1,16,  5,5,2,2,  17,5,2,2,  7,6,1,2,
		16,6,1,2,  6,7,1,1,  17,7,1,1,  9,8,1,8,  14,8,1,8,  8,9,1,6,
		15,9,1,6,  4,10,4,4,  16,10,4,4,  1,11,3,2,  20,11,3,2,  6,16,2,2,
		16,16,2,2,  5,17,1,2,  18,17,1,2,  6,18,1,1,  17,18,1,1,
	},
	-- badge-shield-with-star
	Court={
		5,0,1,21,  11,0,2,6,  18,0,1,21,  4,1,1,19,  6,1,1,9,  10,1,1,8,
		13,1,1,8,  17,1,1,9,  19,1,1,19,  3,2,1,18,  7,2,3,8,  14,2,3,8,
		20,2,1,18,  2,3,1,4,  21,3,1,4,  1,4,1,1,  22,4,1,2,  6,11,2,10,
		16,11,2,10,  2,12,1,7,  8,12,1,4,  15,12,1,4,  21,12,1,7,  1,14,1,3,
		22,14,1,3,  11,15,2,9,  10,16,1,7,  13,16,1,7,  8,17,2,5,  14,17,2,5,
		7,21,1,1,  16,21,1,1,  9,22,1,1,  14,22,1,1,
	},
}

local Icons={}
function Icons.draw(parent,key,tint)
	local data=masks[key]
	if not data then return nil end
	local icon=Instance.new("Frame")
	icon.Name=key.."Glyph"
	icon.Size=UDim2.fromScale(1,1)
	icon.BackgroundTransparency=1
	icon.BorderSizePixel=0
	icon.ZIndex=parent:IsA("GuiObject") and parent.ZIndex or 1
	for i=1,#data,4 do
		local rect=Instance.new("Frame")
		rect.Name="Ink"
		rect.BackgroundColor3=tint or Color3.new(1,1,1)
		rect.BorderSizePixel=0
		rect.Position=UDim2.fromScale(data[i]/24,data[i+1]/24)
		rect.Size=UDim2.fromScale(data[i+2]/24,data[i+3]/24)
		rect.ZIndex=icon.ZIndex
		rect.Parent=icon
	end
	icon.Parent=parent
	return icon
end
return Icons
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX11"><Properties><string name="Name">Zones</string><ProtectedString name="Source">-- Each count is a wave. A single Warden follows the last count.
return {
	["City Ruins"]={Rank=1,Level=1,Coins=75,XP=60,Waves={2,3},Tint=Color3.fromRGB(90,168,255)},
	["Desert Wasteland"]={Rank=2,Level=3,Coins=125,XP=100,Waves={3,4},Tint=Color3.fromRGB(255,164,70)},
	["Cyber Forest"]={Rank=3,Level=6,Coins=200,XP=150,Waves={3,4,5},Tint=Color3.fromRGB(42,255,162)},
}
</ProtectedString></Properties></Item></Item></Item><Item class="ServerScriptService" referent="RBX12"><Properties><string name="Name">ServerScriptService</string></Properties><Item class="ModuleScript" referent="RBX13"><Properties><string name="Name">BattleArt</string><ProtectedString name="Source">-- Native geometry. Only arena boundaries and actor hitboxes participate in physics.
local Art={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local cylinder,ball=Enum.PartType.Cylinder,Enum.PartType.Ball
local carbon,navy,steel,ivory=rgb(13,20,30),rgb(36,51,70),rgb(82,104,122),rgb(205,216,216)
local amber,cyan,red=rgb(255,170,64),rgb(66,220,249),rgb(255,65,78)
local quarter=math.pi/2
local flat=A(0,0,quarter)
local function piece(parent,name,cf,size,color,material,shape,moving)
	local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
	p.Name=name
	if shape and shape~="wedge" then p.Shape=shape end
	p.Anchored=not moving
	p.Massless=moving or false
	p.CanCollide=false
	p.CanQuery=false
	p.CanTouch=false
	p.CastShadow=material~=neon and size.Y&gt;1
	p.Material=material or metal
	p.Color=color
	p.Size=size
	p.CFrame=cf
	p.Parent=parent
	return p
end

local schemes={
	["City Ruins"]={rgb(88,156,255),rgb(38,47,65)},
	["Desert Wasteland"]={amber,rgb(98,65,50)},
	["Cyber Forest"]={rgb(43,235,178),rgb(22,65,67)},
}
function Art.arena(model,origin,zone)
	local scheme=schemes[zone]
	local accent=scheme and scheme[1] or amber
	local surface=scheme and scheme[2] or navy
	local center=C(origin)
	local function make(name,cf,size,color,mat,shape)
		return piece(model,name,cf,size,color,mat,shape)
	end
	-- A stepped circular deck. Thin nonphysical skins stay below the feet.
	local function disk(diameter,y,color,mat)
		make("Inlay",center*C(0,y,0)*flat,V(.05,diameter,diameter),color,mat,cylinder)
	end
	disk(108,0,steel)
	disk(107,.006,surface)
	disk(63,.012,accent,neon)
	disk(62.55,.018,navy)
	disk(17,.024,steel)
	disk(16.35,.03,carbon)
	-- Central compass, aligned to starting directions in both modes.
	for i=0,3 do
		local axis=center*A(0,i*quarter,0)
		local color=zone and accent or (i==1 and red or (i==3 and cyan or amber))
		make("Bearing",axis*C(0,.062,5)*A(0,math.pi/4,0),V(2.6,.05,2.6),color,neon)
		make("Rail",axis*C(0,.043,42),V(.24,.05,19),steel)
		for j=-1,1 do
			local tick=axis*A(0,j*.097,0)
			make("Mark",tick*C(0,.052,34),V(.55,.05,j==0 and 4 or 1.8),color,neon)
		end
		-- The wall-facing local axis points out of the arena. Scenery occupies
		-- a thin perimeter and leaves the entire combat circle unobstructed.
		for j=-1,1 do
			local bay=axis*C(j*40,0,63)
			local height=13+((i*3+j+2)%5)*4
			if zone=="City Ruins" then
				make("Broken tower",bay*C(0,height/2,0),V(17,height,3),steel,Enum.Material.Concrete)
				make("Fracture",bay*C(0,height+2,0)*A(0,quarter,0),V(3,4,17),steel,Enum.Material.Concrete,"wedge")
				make("Black glass",bay*C(0,height*.5,-1.58),V(12,height*.88,.25),carbon)
				make("Power riser",bay*C(-5,height*.5,-1.8),V(.26,height*.81,.15),accent,neon)
				for n=1,3 do
					make("Office",bay*C(1,height*(.19+n*.16),-1.82),V(7,.45,.13),n==2 and amber or steel,neon)
				end
			elseif zone=="Desert Wasteland" then
				local sand=Enum.Material.Sandstone
				make("Mesa",bay*C(0,height*.33,.4)*A(0,quarter,0),V(4,height*.66,34),rgb(160,92,55),sand,"wedge")
				make("Stratum",bay*C(0,2,-1.5),V(38,4,3),rgb(221,151,85),sand)
				make("Sun vane",bay*C(-8,height*.52,-1.4)*A(0,0,-.22),V(2,height,1.2),carbon)
				make("Solar cell",bay*C(-8,height*.52,-2.1)*A(0,0,-.22),V(.65,height*.89,.3),accent,neon)
				make("Beacon",bay*C(5,height*.82,-1.6)*A(0,0,.7854),V(3,3,1),amber,neon)
			elseif zone=="Cyber Forest" then
				local trunk=bay*C(0,0,-.4)
				make("Spine",trunk*C(0,height*.5,0),V(2,height,2),steel)
				make("Sap",trunk*C(0,height*.5,-1.2),V(.48,height,.4),accent,neon)
				for k=1,3 do
					local width=19-k*3
					local layer=trunk*C(0,height-9+k*3,0)*A(0,0,k*.14-.26)
					make("Frond",layer,V(width,3,4),surface,metal,ball)
					make("Nerve",layer*C(0,-.68,-1.76),V(width*.66,.15,.22),accent,neon)
				end
			else
				local arch=bay*C(0,0,-1)
				make("Bastion",arch*C(0,13,0),V(10,26,3),navy)
				make("Standard",arch*C(0,17,-1.6),V(7,17,.25),carbon)
				make("Ornament",arch*C(0,17,-1.85)*A(0,0,.7854),V(4,4,.2),color,neon)
				make("Crest",arch*C(0,17,-2)*A(0,0,.7854),V(3,3,.2),carbon)
				make("Crown",arch*C(0,26,0),V(13,.48,4),amber,neon)
			end
		end
	end
end

-- Opponents hover on paired engine pods. Their actual collider is still the
-- original invisible server-owned root. All shapes follow it rigidly.
function Art.machine(model,root,head,tint,boss)
	local k=boss and 1.56 or 1
	local accent=boss and red or tint
	local shell=boss and steel or ivory
	local function mount(name,size,x,y,z,color,angle,shape,mat,hinged)
		local offset=C(x*k,y*k,z*k)*(angle or C())
		local p=piece(model,name,root.CFrame*offset,size*k,color,mat,shape,true)
		local joint=Instance.new(hinged and "Motor6D" or "WeldConstraint")
		if hinged then joint.C0=offset end
		joint.Part0=root
		joint.Part1=p
		joint.Parent=p
		return joint,p
	end
	mount("Housing",V(2.55,2.15,2.45),0,.12,0,navy,nil,ball)
	mount("Eye socket",V(.56,1.76,1.76),0,.28,-.94,carbon,A(0,quarter,0),cylinder)
	mount("Brow",V(1.9,.38,1.26),0,1,-.56,shell,A(.14,0,0),"wedge")
	mount("Exhaust",V(.38,1.23,1.23),0,-.95,0,steel,flat,cylinder)
	mount("Downwash",V(.3,.94,.94),0,-1.13,0,accent,flat,cylinder,neon)
	local blades={}
	for _,s in ipairs({-1,1}) do
		mount("Flank",V(.64,1.77,1.94),s*1.03,.16,.03,shell,A(.32,0,-s*.2),"wedge")
		mount("Engine",V(1.85,.87,.9),s*1.39,-.34,.08,carbon,A(0,quarter,0),cylinder)
		mount("Nozzle",V(.18,.63,.63),s*1.39,-.34,1.04,accent,A(0,quarter,0),cylinder,neon)
		mount("Skid",V(.35,.24,1.44),s*.73,-.54,-.77,steel,A(-.33,0,0))
		local joint=mount("Talon",V(.26,1.35,.83),s*1.48,.36,-.7,accent,A(.3,0,-s*.3),"wedge",neon,true)
		table.insert(blades,{joint=joint,rest=joint.C0,side=s})
		if boss then
			mount("Horn",V(.5,1.63,.67),s*.87,1.38,.14,ivory,A(.19,0,-s*.48),"wedge")
			mount("Mantle",V(.65,2.28,1.7),s*1.74,.45,.35,steel,A(.33,0,-s*.46),"wedge")
			mount("Warning stripe",V(.22,.61,.23),s*.48,1.04,-.75,amber,A(0,0,-s*.44),nil,neon)
		end
	end
	local flare=Instance.new("PointLight")
	flare.Color=accent
	flare.Range=boss and 11 or 7
	flare.Brightness=.46
	flare.Parent=head
	local tween=game:GetService("TweenService")
	-- The eye blooms white and both talons draw back before the melee check.
	return function(winding)
		head.Color=winding and Color3.new(1,1,1) or accent
		flare.Brightness=winding and 3 or .46
		local duration=winding and (boss and .48 or .29) or .11
		for _,blade in ipairs(blades) do
			local target=winding and blade.rest*A(-.82,0,-blade.side*.83) or blade.rest
			tween:Create(blade.joint,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{C0=target}):Play()
		end
	end
end
return Art
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX14"><Properties><string name="Name">Belts</string><ProtectedString name="Source">-- No yielding between the balance check and the completed purchase.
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
</ProtectedString></Properties></Item><Item class="Script" referent="RBX15"><Properties><string name="Name">GameManager</string><ProtectedString name="Source">-- Central authority for character lifecycle, travel, inventory and combat.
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
	if key=="Kick" and not r.suited then
		S.Net:FireClient(p,"Notice","Press T to transform before kicking")
		return
	end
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
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX16"><Properties><string name="Name">Impulse</string><ProtectedString name="Source">-- Horizontal constraint preserves gravity and collision response. Supersede an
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
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX17"><Properties><string name="Name">Melee</string><ProtectedString name="Source">-- Commit attacks before impact. Only a live attacker in the original match can connect.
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
	local fx=stage==4 and "Kick" or "Strike"..stage
	local wind,recovery=table.unpack(D.Beats[fx])
	local power=({5,8,34,48})[stage]
	local range=({6.5,6.8,7.5,9})[stage]
	r.next.lock=now+recovery
	-- Dodge-cancel light recovery after contact. Heavy strikes are committed.
	if stage&lt;=2 then r.next.cancel=now+wind+.06 end
	local face=r.root.CFrame.LookVector
	local start=r.root.Position
	-- Shorten the lunge when already toe-to-toe. Otherwise the kick can
	-- carry the player past the target before its delayed damage check.
	local duration=stage==4 and .22 or .085
	local speed=stage==4 and 30 or 18
	local closest=range+speed*duration
	local focus
	if a.zone then
		for h,root in pairs(a.enemies) do
			if h.Health&gt;0 then
				local delta=root.Position-start
				local distance=delta.Magnitude
				if distance&lt;closest and delta:Dot(face)&gt;=.15*distance then
					closest=distance
					focus=root
				end
			end
		end
		if focus then
			local d=focus.Position-start
			local flat=Vector3.new(d.X,0,d.Z)
			if flat.Magnitude&gt;.05 then face=flat.Unit end
			speed=math.min(speed,math.max(0,(flat.Magnitude-3.5)/duration))
		end
	end
	local counter=now&lt;r.counter
	r.counter=0
	local st=r.suited and (a.zone and D.Forms[r.data.Form] or D.Duel) or D.Civilian
	local damage=st[3]*(D.Combo[stage] or D.KickPower)*(counter and 1.5 or 1)
	if a.zone then damage=damage*(1+math.min(20,math.floor(r.data.XP/100))*.05) end
	S.Net:FireAllClients("FX",p,fx,r.data.Color,nil,focus)
	-- Schedule the damage independently of the optional movement constraint.
	task.delay(wind,function()
		local t=os.clock()
		if not a.zone and workspace:GetServerTimeNow()&gt;=(p:GetAttribute("Deadline") or 0) then return end
		if not S.live(p) or r.match~=a or t&lt;r.stun or (start-r.root.Position).Magnitude&gt;14 then return end
		local origin=r.root.Position
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances={r.h.Parent}
		local landed=false
		local function hit(h,root,other)
			local delta=root.Position-origin
			if delta.Magnitude&gt;range or delta:Dot(face)&lt;.24*delta.Magnitude then return end
			local result=workspace:Raycast(origin,delta,params)
			if result and not result.Instance:IsDescendantOf(h.Parent) then return end
			if other then M.damage(other,damage,face,power,t)
			else
				local before=h.Health
				h:TakeDamage(damage)
				local dealt=before-h.Health
				if dealt&lt;=0 then return end
				landed=true
				local status=h.Health&gt;0 and (math.ceil(h.Health).." HP left") or "KO"
				S.Net:FireClient(p,"Impact",string.format("%s   /   %d damage   •   %s",fx,math.ceil(dealt),status))
				if h.Health&gt;0 then
					impulse(root,face*power,.16)
					h:SetAttribute("Stun",t+(power&gt;20 and .45 or .16))
				end
				S.Net:FireAllClients("Hit",root,power)
			end
		end
		if a.zone then
			for h,root in pairs(a.enemies) do if h.Health&gt;0 then hit(h,root) end end
			if not landed and next(a.enemies) and t&gt;=(r.missAt or 0) then
				r.missAt=t+1.4
				S.Net:FireClient(p,"Notice","Miss   /   Move closer and face the target (F locks on)")
			end
		else
			local other=S.live(a[1]==p and a[2] or a[1])
			if other and other.match==a then hit(other.h,other.root,other) end
		end
	end)
	if speed&gt;0 then impulse(r.root,face*speed,duration) end
end
return M
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX18"><Properties><string name="Name">Observatory</string><ProtectedString name="Source">-- Meridian Observatory. Solid collision and game logic live in World.
-- All dressing is anchored, non-queryable and built once per server.
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb,pi=Color3.fromRGB,math.pi
local metal,neon,satin=Enum.Material.Metal,Enum.Material.Neon,Enum.Material.SmoothPlastic
local dark,steel,ceramic=rgb(14,23,39),rgb(59,79,102),rgb(203,214,220)
local cyan,amber,white=rgb(75,220,252),rgb(255,171,60),rgb(228,249,255)
local function lighting()
	local l=game:GetService("Lighting")
	l.ClockTime=17.85
	l.Brightness=2.35
	l.Ambient=rgb(81,92,120)
	l.OutdoorAmbient=rgb(114,130,154)
	l.ColorShift_Top=rgb(255,226,202)
	l.EnvironmentDiffuseScale=.45
	l.EnvironmentSpecularScale=.85
	l.GlobalShadows=true
	local haze=Instance.new("Atmosphere",l)
	haze.Color=rgb(172,200,230)
	haze.Decay=rgb(113,103,151)
	haze.Density=.35
	haze.Haze=1.55
	haze.Glare=.18
	local bloom=Instance.new("BloomEffect",l)
	bloom.Intensity=.29
	bloom.Threshold=1.16
	bloom.Size=23
	local film=Instance.new("ColorCorrectionEffect",l)
	film.Contrast=.06
	film.Saturation=.04
end
local function surface(p,w,h)
	local gui=Instance.new("SurfaceGui",p)
	gui.Face=Enum.NormalId.Back
	gui.CanvasSize=Vector2.new(w,h)
	gui.LightInfluence=0
	gui.MaxDistance=125
	return gui
end
local function text(gui,caption,tint,x,y,w,h,font)
	local line=Instance.new("TextLabel")
	line.Size=UDim2.fromScale(w,h)
	line.Position=UDim2.fromScale(x,y)
	line.BackgroundTransparency=1
	line.TextColor3=tint
	line.Font=font or Enum.Font.GothamBold
	line.TextScaled=true
	line.Text=caption
	line.Parent=gui
	return line
end
local function lamp(p,color,distance)
	local light=Instance.new("PointLight",p)
	light.Color=color
	light.Range=distance
	light.Brightness=1.25
	light.Shadows=false
end
local copy={
	Shop={"BELT MARKET","02    /    500 POINTS EACH"},
	Customize={"ARMORY","01    /    FITTING + COLOR"},
	Map={"MISSIONS","03    /    ZONE SELECTION"},
	Court={"DUEL COURT","04    /    ONE ON ONE"},
}
return function(W,shells,columns,zones)
	lighting()
	local icons
	local module=game.ReplicatedStorage.Shared:FindFirstChild("StormIcons")
	if module then
		local ok,result=pcall(require,module)
		if ok then icons=result end
	end
	local model=Instance.new("Model")
	model.Name="Meridian Observatory"
	model.Parent=workspace
	local function piece(cf,size,tint,material,shape)
		local p=Instance.new("Part")
		p.Anchored=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.CastShadow=material~=neon and size.Y&gt;1
		p.Material=material or metal
		p.Size=size
		p.Color=tint
		p.CFrame=cf
		if shape then p.Shape=shape end
		p.Parent=model
		return p
	end
	local function disc(cf,r,h,color,mat)
		return piece(cf*R(0,0,pi/2),V(h,2*r,2*r),color,mat,Enum.PartType.Cylinder)
	end
	-- A ring in the local XY plane. The open center keeps the sightline clear.
	local function ring(cf,r,width,depth,n,tint,mat,gap,group)
		for k=1,n do
			local link=piece(cf*R(0,0,k*2*pi/n)*C(0,r,0),
				V((r+width/2)*2*math.tan(pi/n)*(gap or 1),width,depth),tint,mat)
			if group then link.Parent=group end
		end
	end
	local function dial(cf,r,color)
		disc(cf,r,.08,steel)
		disc(cf*C(0,.045,0),r-.24,.08,dark)
		disc(cf*C(0,.09,0),r*.69,.08,color,neon)
		disc(cf*C(0,.14,0),r*.69-.12,.08,dark)
		for i=1,12 do
			piece(cf*R(0,i*pi/6,0)*C(0,.12,r*.82),V(i%3==0 and .31 or .13,.05,r*.14),i%3==0 and color or ceramic,i%3==0 and neon or satin)
		end
	end
	-- Upper windows, perimeter trusses, layered parapets, overhead annulus.
	for index,shell in ipairs(shells) do
		local origin=C(shell.origin)
		local accent=index==3 and amber or cyan
		shell.floor.Material=metal
		shell.floor.Color=rgb(32,46,66)
		for _,wall in ipairs(shell.walls) do
			wall.Transparency=1
			wall.CastShadow=false
		end
		for q=1,4 do
			local side=origin*R(0,q*pi/2,0)
			piece(side*C(0,1.8,-64.5),V(130,3.6,2.4),dark)
			piece(side*C(0,3.7,-64),V(130,.35,2.6),steel)
			piece(side*C(0,29,-64),V(130,3,4),steel)
			piece(side*C(0,27.4,-63),V(110,.3,1.25),ceramic,neon)
			piece(side*C(0,14,-65),V(126,25,.1),rgb(71,148,202),satin).Transparency=.84
			for j=-2,2 do
				local rib=side*C(25*j,0,-63)
				piece(rib*C(0,15,0),V(1.7,30,3.5),steel)
				piece(rib*C(0,13,1.8),V(.3,19,.1),ceramic)
				piece(rib*C(0,24,4)*R(-.74,0,0),V(2.3,12,2.4),dark)
			end
			for _,s in ipairs({-1,1}) do
				piece(side*C(30*s,.022,0),V(.16,.04,124),steel)
				piece(side*C(4.5*s,.032,37),V(.09,.04,46),accent,neon)
			end
		end
		ring(origin*C(0,30,0)*R(pi/2,0,0),49,10,2,16,dark)
		ring(origin*C(0,29,0)*R(pi/2,0,0),44,.4,.38,16,accent,neon,.84)
	end
	-- Skyline outside the long windows. Seeded arrangement, no per-frame updates.
	for _,s in ipairs({-1,1}) do
		for j=-13,13 do
			local h=9+(j*j*13+j*33)%64
			local cf=C(s*(108+(j*17)%37),-19,22*j)
			piece(cf*C(0,h/2,0),V(12,h,17),steel)
			piece(cf*C(0,h,0),V(12.3,.52,17.3),j%4==0 and amber or cyan,neon)
			if j%3==0 then piece(cf*C(0,h+5,0),V(.55,10,.55),dark) end
		end
	end
	-- Suspended storm generator. Superimposed inclined orbits frame a plasma core.
	local core=C(0,21,-40)
	ring(core,10,.86,1.2,24,ceramic,metal,.93)
	ring(core*C(0,0,.7),9.45,.24,.25,24,cyan,neon,.92)
	local orbit=Instance.new("Model",model)
	orbit.Name="SolarOrbit"
	orbit.WorldPivot=core
	ring(core*R(.5,.9,.2),8,.36,.42,20,amber,neon,.94,orbit)
	ring(core*R(-.45,-.85,.1),7.4,.65,.74,20,steel)
	piece(core,V(7.7,7.7,7.7),cyan,satin,Enum.PartType.Ball).Transparency=.58
	lamp(piece(core,V(5.5,5.5,5.5),white,neon,Enum.PartType.Ball),cyan,25)
	for _,s in ipairs({-1,1}) do
		piece(core*C(s*13,-6,0)*R(0,0,-s*.21),V(2.1,30,3),steel)
		piece(core*C(s*13,-6,1.57)*R(0,0,-s*.21),V(.28,27,.15),cyan,neon)
	end
	local board=W.Board.Parent.Parent
	local panel=surface(board,1100,500)
	local ranking=text(panel,"ZONE CLEARS",white,.06,.07,.88,.86)
	ranking.TextWrapped=true
	W.Board.Parent.Enabled=false
	W.Board=ranking
	piece(C(0,10.1,-42),V(22,.19,2.1),amber,neon)
	dial(C(0,0,0),12,cyan)
	dial(C(0,0,-220),10,cyan)
	dial(C(0,0,210),7,amber)
	-- Kiosks share a modular silhouette. Portals receive larger iris frames.
	for index,t in ipairs(W.Stations) do
		local action,p,prompt,caption,tint=t[2],t[3],t[4],t[5],t[6]
		local z=zones[action]
		local base=C(p.Position)*C(0,-3,0)
		local portal=index&gt;2
		local title=copy[action] and copy[action][1] or string.upper(action)
		local sub=copy[action] and copy[action][2] or
			string.format("RANK %d    /    LV %d    /    %d PTS    +    %d XP",z.Rank,z.Level,z.Coins,z.XP)
		local y=portal and 10.2 or 7.8
		local width=portal and 13 or 10.8
		for _,s in ipairs({-1,1}) do
			local x=s*(width/2-.43)
			piece(base*C(x,y/2,0),V(.9,y,2.1),steel)
			piece(base*C(x,y*.48,1.1),V(.19,y*.82,.15),tint,neon)
			piece(base*C(x,1.1,0),V(1.43,2.2,3.45),ceramic)
			piece(base*C(s*3.8,.058,6),V(.19,.06,10),tint,neon)
			for k=1,3 do
				piece(base*C(s*.82,.075,5+k*1.35)*R(0,-s*.46,0),V(1.8,.05,.25),tint,neon)
			end
		end
		local header=piece(base*C(0,y,0),V(width,2.8,2.8),dark)
		local gui=surface(header,1000,240)
		local hasIcon=false
		if copy[action] and icons then
			local box=Instance.new("Frame",gui)
			box.BackgroundTransparency=1
			box.Size=UDim2.fromScale(.17,.71)
			box.Position=UDim2.fromScale(.04,.145)
			hasIcon=pcall(function() icons.draw(box,action,tint) end)
		end
		local inset=hasIcon and .24 or .04
		text(gui,title,white,inset,.105,.96-inset,.45)
		text(gui,sub,tint,inset,.62,.96-inset,.24,Enum.Font.GothamMedium)
		piece(base*C(0,y+1.48,0),V(width,.16,2.8),tint,neon)
		if portal then
			local iris=base*C(0,4.5,.15)
			ring(iris,4.4,.63,1.95,12,ceramic,metal,.96)
			ring(iris*C(0,0,1),3.95,.18,.15,12,tint,neon,.91)
			disc(iris*R(pi/2,0,0),3.96,.35,tint,satin).Transparency=.41
			lamp(piece(iris*C(0,0,.25),V(.13,7.62,.14),tint,neon),tint,12)
		else
			piece(base*C(0,1.2,0),V(9,2.4,3.5),dark)
			piece(base*C(0,2.4,0),V(9.45,.35,3.75),ceramic)
			piece(base*C(0,1.96,1.79),V(8.8,.1,.08),tint,neon)
			piece(base*C(0,4.4,-1.25),V(9.5,4,.22),dark)
			local buckle=base*C(0,4.4,.57)
			piece(buckle,V(6,1,1),steel)
			for _,s in ipairs({-1,1}) do
				piece(buckle*C(s*2.15,0,.56),V(1.5,.39,.13),tint,neon)
				piece(buckle*C(s*1.55,0,.4)*R(0,0,-s*.32),V(.49,1.68,.66),ceramic)
			end
			local face=buckle*R(pi/2,0,0)
			disc(face,1.38,1.34,ceramic)
			disc(face*C(0,.72,0),1.18,.15,dark)
			lamp(disc(face*C(0,.85,0),.89,.15,tint,neon),tint,12)
			disc(face*C(0,.96,0),.63,.11,steel)
			piece(buckle*C(0,0,1.05)*R(0,0,pi/4),V(.6,.6,.12),white,neon)
		end
		p.Transparency=1
		p.CastShadow=false
		p.Name=action.." terminal"
		prompt.RequiresLineOfSight=false
		prompt.ActionText=portal and "Enter" or "Browse"
		caption.Parent.Enabled=false
	end
	-- Court: paired victory standards, inset gold capitals and marked queue pads.
	for _,pillar in ipairs(columns) do
		pillar.Color=steel
		pillar.Material=metal
		local cf=C(pillar.Position)
		for _,s in ipairs({-1,1}) do
			piece(cf*C(0,9*s,0),V(5,1.22,5),dark)
			piece(cf*C(0,8*s,0),V(4.2,.27,4.2),amber,neon)
		end
		piece(cf*C(0,0,2.04),V(.35,15,.1),ceramic)
	end
	for i,pad in ipairs(W.Pads) do
		local tint=pad.Color
		pad.Material=metal
		pad.Color=steel
		local cf=C(pad.Position)*C(0,.62,0)
		for j=1,4 do
			piece(cf*R(0,j*pi/2,0)*C(0,0,4.79),V(9.8,.06,.35),tint,neon)
		end
		disc(cf,3.66,.09,tint,neon)
		disc(cf*C(0,.06,0),3.34,.09,dark)
		piece(cf*C(0,.13,0)*R(0,pi/4,0),V(1.7,.08,1.7),tint,neon)
	end
end
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX19"><Properties><string name="Name">Profiles</string><ProtectedString name="Source">-- One renewable lease per user. Studio never writes production keys.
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
</ProtectedString></Properties></Item><Item class="Script" referent="RBX20"><Properties><string name="Name">PvPHandler</string><ProtectedString name="Source">-- Revalidate both occupants every tick. A changed pair restarts the countdown.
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
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX21"><Properties><string name="Name">Session</string><ProtectedString name="Source">-- Only server scripts share mutable session state.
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
	-- Equip the selected belt at PvE entry. Duel and lobby retain civilian starts.
	r.area=area
	r.suited=area=="Zone" and S.Data.Forms[r.data.Form]~=nil and r.data.Owned[r.data.Form]==true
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
	p:SetAttribute("Suited",r.suited)
	if S.live(p) then
		local stats=r.suited and S.Data.Forms[r.data.Form] or S.Data.Civilian
		S.Armor(r.h.Parent,r.suited and r.data or nil)
		r.h.MaxHealth=stats[1]
		r.h.Health=r.h.MaxHealth
		r.h.WalkSpeed=stats[2]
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
</ProtectedString></Properties></Item><Item class="Script" referent="RBX22"><Properties><string name="Name">WaveManager</string><ProtectedString name="Source">-- Server-owned drone rigs. Direct pursuit on clear ground, paths around cover.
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
					signal(true)
					local aim=delta.Magnitude&gt;.01 and delta.Unit or root.CFrame.LookVector
					task.wait(boss and .56 or .36)
					if not model.Parent or h.Health&lt;=0 or not S.live(p) or r.match~=a then break end
					signal(false)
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
</ProtectedString></Properties></Item><Item class="ModuleScript" referent="RBX23"><Properties><string name="Name">World</string><ProtectedString name="Source">-- All coordinates are local to a single place. Arenas have solid boundaries.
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
</ProtectedString></Properties></Item></Item><Item class="StarterPlayer" referent="RBX24"><Properties><string name="Name">StarterPlayer</string></Properties><Item class="StarterPlayerScripts" referent="RBX25"><Properties><string name="Name">StarterPlayerScripts</string></Properties><Item class="LocalScript" referent="RBX26"><Properties><string name="Name">CombatInput</string><ProtectedString name="Source">-- Independent of the shop, HUD refresh loop and cinematic. Read the replicated
-- area for each press. The server alone chooses damage, targets and cooldowns.
local player=game:GetService("Players").LocalPlayer
local net=game:GetService("ReplicatedStorage"):WaitForChild("Chrono")
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local keys={
	[Enum.KeyCode.J]="Strike", [Enum.KeyCode.ButtonR2]="Strike",
	[Enum.KeyCode.Q]="Kick", [Enum.KeyCode.ButtonY]="Kick",
	[Enum.KeyCode.LeftShift]="Dodge",[Enum.KeyCode.RightShift]="Dodge",
	[Enum.KeyCode.ButtonX]="Dodge",
}
local held,repeatAt
local function available()
	local area=player:GetAttribute("Area")
	return (area=="Zone" or area=="Duel") and not input:GetFocusedTextBox()
end
local function send(key)
	local character=player.Character
	local h=character and character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health&lt;=0 then return end
	net:FireServer(key,key=="Dodge" and h.MoveDirection or nil)
end
local function release() held=nil end
player:GetAttributeChangedSignal("Area"):Connect(release)
player.CharacterRemoving:Connect(release)
input.WindowFocusReleased:Connect(release)
input.InputBegan:Connect(function(i,processed)
	if processed or not available() then return end
	local key=keys[i.KeyCode]
	if i.UserInputType==Enum.UserInputType.MouseButton1 then key="Strike"
	elseif i.UserInputType==Enum.UserInputType.MouseButton2 then key="Kick" end
	if not key then return end
	if key=="Strike" then
		held=i
		repeatAt=os.clock()+.2
	end
	send(key)
end)
input.InputEnded:Connect(function(i)
	if held and (i==held or (held.KeyCode==i.KeyCode and held.UserInputType==i.UserInputType)) then release() end
end)
run.Heartbeat:Connect(function()
	if not held then return end
	if not available() then release() return end
	if os.clock()&gt;=repeatAt then
		repeatAt=os.clock()+.14
		send("Strike")
	end
end)
</ProtectedString></Properties></Item><Item class="LocalScript" referent="RBX27"><Properties><string name="Name">CustomizationGUI</string><ProtectedString name="Source">-- Chrono / Storm Observatory. Menus preview locally. Only server snapshots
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
	if not drag and os.clock()-since&gt;4 then angle=angle+dt*.17 end
	local size=preview.AbsoluteSize
	local r=math.max(13.4,10.8*size.Y/math.max(1,size.X))
	camera.CFrame=CFrame.lookAt(V(math.sin(angle)*r,1.08,-math.cos(angle)*r),V(0,.1,0))
end)
local function reflow()
	local portrait=shade.AbsoluteSize.Y&gt;shade.AbsoluteSize.X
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
local opened=false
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
	if not data.Owned[selected] and data.Coins&lt;D.Items[selected][2] then toast("Clear missions to earn more points.") return end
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
	draw()
	hud.Visible=false
	shade.Visible=true
end

-- Hide unavailable verbs. The duration bar counts down from server-confirmed FX.
local buttons,timers={},{}
local labels={Lock="Lock on",T="Henshin",Strike="Strike",Kick="Kick",Dodge="Dodge",Wave="Wave",Watch="Watch",Home="Lobby"}
local shortcuts={Lock="F",T="T",Strike="LMB / J",Kick="Q",Dodge="SHIFT",Wave="SOCIAL",Watch="DUEL",Home="RETURN"}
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
		if area~=b then
			dismiss()
			table.clear(timers)
			if b=="Zone" then toast("Armor active   •   LMB / J strike   •   Q kick   •   F lock") end
		end
		local previous=data and data.Form
		data,area=a,b
		if previous and previous~=data.Form then dismiss() end
		if area=="Lobby" and not opened and data.Belt=="None" then
			opened=true
			open("Shop")
		elseif shade.Visible then draw() end
		actions()
	elseif op=="Menu" and data then open(a)
	elseif op=="Impact" then
		toast(a)
	elseif op=="Notice" then toast(a)
	elseif op=="FX" and a==player and D.Cooldowns[b] then timers[b]=os.clock()+D.Cooldowns[b] end
end)
-- CombatInput runs independently from this screen, including during HUD refresh.
input.InputBegan:Connect(function(i,processed)
	if not processed and not input:GetFocusedTextBox() and not shade.Visible and i.KeyCode==Enum.KeyCode.T then send("T") end
end)
input.WindowFocusReleased:Connect(function() drag=nil end)

-- The HUD follows spectator health while retaining the local player's balance.
local locations={Lobby="Observatory",Map="Mission select",Court="Challenger court",Zone="Mission",Duel="Duel"}
net:FireServer("Sync")
while task.wait(.15) do
	if not data then net:FireServer("Sync")
	else
		local current=player:GetAttribute("Area")
		if current and current~=area then
			area=current
			dismiss()
			table.clear(timers)
			actions()
		end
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
			health.BackgroundColor3=fraction&lt;.3 and D.Colors.Ruby or cyan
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
		buttons.T.label.Text=player:GetAttribute("Suited") and "Revert" or "Henshin"
		for key,b in pairs(buttons) do
			local remainingTime=(timers[key] or 0)-os.clock()
			if remainingTime&gt;0 then
				b.hot.Text=string.format("%.1fs",remainingTime)
				b.fill.Size=UDim2.fromScale(.86*remainingTime/D.Cooldowns[key],.035)
			else
				b.hot.Text=shortcuts[key]
				b.fill.Size=UDim2.fromScale(0,.035)
			end
		end
	end
end
</ProtectedString></Properties></Item><Item class="LocalScript" referent="RBX28"><Properties><string name="Name">Motion</string><ProtectedString name="Source">-- Additive poses over the default Animator. Restore the previous pose before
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
	if elapsed&gt;=(r.duration or 0) then r.key=nil end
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
		if cross&lt;1 and r.blend[slot] then wanted=r.blend[slot]:Lerp(wanted,cross) end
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
		local near=root and (root.Position-camera.CFrame.Position).Magnitude&lt;115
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
	if op=="Hit" and p and p.Parent and (cam.CFrame.Position-p.Position).Magnitude&lt;100 then
		-- A short contact flash stays attached to the moving victim.
		local flash=Instance.new("Highlight")
		flash.Adornee=p.Parent
		flash.DepthMode=Enum.HighlightDepthMode.Occluded
		flash.OutlineTransparency=1
		flash.FillColor=key&gt;20 and D.Colors.Gold or Color3.new(1,1,1)
		flash.FillTransparency=.52
		flash.Parent=p.Parent
		game:GetService("TweenService"):Create(flash,TweenInfo.new(.115),{FillTransparency=1}):Play()
		debris:AddItem(flash,.13)
		local victim=fighters[p.Parent]
		if victim then
			victim.hit=os.clock()
			victim.power=key&gt;20 and 1 or .46
		end
		burst(p,D.Colors.Gold,key&gt;20 and 32 or 12)
		sound(p,"collide.wav",key&gt;20 and .65 or 1.4)
		if (cam.CFrame.Position-p.Position).Magnitude&lt;24 then shake=key&gt;20 and .32 or .12 end
	elseif op=="FX" and p then
		local c=p.Character
		local root=c and c:FindFirstChild("HumanoidRootPart")
		if not root or (cam.CFrame.Position-root.Position).Magnitude&gt;150 then return end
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
	local selected=target and target.Parent
	if mark.Adornee~=selected then
		mark.Adornee=selected
		mark.Enabled=selected~=nil
	end
	if assist and (not assist.Parent or os.clock()&gt;assistEnd or area~="Zone") then assist=nil end
	if assist and not target then
		local diff=(assist.Position-root.Position)*V(1,0,1)
		if diff.Magnitude&gt;.05 then
			root.CFrame=root.CFrame:Lerp(CFrame.lookAt(root.Position,root.Position+diff),1-math.exp(-33*dt))
		end
	end
	h.AutoRotate=target==nil and assist==nil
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
</ProtectedString></Properties></Item><Item class="LocalScript" referent="RBX29"><Properties><string name="Name">Reactor</string><ProtectedString name="Source">-- Preserve the server's static geometry. Animate only the nearby, visible
-- orbital rail, using elapsed time to skip offscreen frames without drift.
local hall=workspace:WaitForChild("Meridian Observatory",30)
local orbit=hall and hall:WaitForChild("SolarOrbit",10)
if not orbit then return end
local center=CFrame.new(0,21,-40)
local start=orbit:GetPivot()
local delta=center:ToObjectSpace(start)
local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed=elapsed+dt
	if elapsed&lt;1/30 then return end
	elapsed=0
	local camera=workspace.CurrentCamera
	if not camera or (camera.CFrame.Position-center.Position).Magnitude&gt;125 then return end
	local _,visible=camera:WorldToViewportPoint(center.Position)
	if visible then
		local t=workspace:GetServerTimeNow()%36
		orbit:PivotTo(center*CFrame.Angles(0,t*math.pi/18,0)*delta)
	end
end)
</ProtectedString></Properties></Item><Item class="LocalScript" referent="RBX30"><Properties><string name="Name">Transformation</string><ProtectedString name="Source">-- Private transformation stage. All pieces are local and the real camera,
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
				segment(line,bolt(j,n,beat),bolt(j,n+1,beat),j&lt;2 and .055 or .025)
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
		local portrait=aspect&lt;1.44
		for _,v in ipairs(cues) do
			if not v.done and t&gt;=v.at then
				v.done=true
				if t-v.at&lt;.2 then v.sound:Play() end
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
		emblem.Visible=t&gt;.69 and t&lt;.86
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
		if t&gt;=H.Duration or not h or h.Health&lt;=0 or h.MoveDirection.Magnitude&gt;.1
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
	if cam and (cam.CFrame.Position-root.Position).Magnitude&lt;90 then pulse(root,form,color) end
end)
</ProtectedString></Properties></Item></Item><Item class="StarterCharacterScripts" referent="RBX31"><Properties><string name="Name">StarterCharacterScripts</string></Properties><Item class="Script" referent="RBX32"><Properties><string name="Name">Health</string><ProtectedString name="Source">-- Disable automatic regeneration during timed duels and waves.
</ProtectedString></Properties></Item></Item></Item></roblox>