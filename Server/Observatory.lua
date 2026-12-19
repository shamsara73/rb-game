-- Meridian Observatory. Solid collision and game logic live in World.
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
		p.CastShadow=material~=neon and size.Y>1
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
		local portal=index>2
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
