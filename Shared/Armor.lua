-- Local-space plating on both preview and live rigs. No collidable cosmetics.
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
