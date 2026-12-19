-- Native geometry. Only arena boundaries and actor hitboxes participate in physics.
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
	p.CastShadow=material~=neon and size.Y>1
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
