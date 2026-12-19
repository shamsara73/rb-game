-- Storm shells. All geometry is defined in joint-local space and shared by the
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
		local side=s>0 and "Right" or "Left"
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
