-- Shared geometry for the live rig and preview mannequin.
local data = require(script.Parent.RiderData)
return function(rig,d)
	local old = rig:FindFirstChild("Suit")
	if old then old:Destroy() end
	if not d then return end
	local suit = Instance.new("Model")
	suit.Name="Suit"
	suit.Parent=rig
	local color=data.Colors[d.Color]
	local dark=Color3.fromRGB(24,30,46)
	local head=rig.Head
	local body=rig:FindFirstChild("UpperTorso") or rig.Torso
	local function plate(base,size,x,y,z,tint,angle)
		local p=Instance.new("Part")
		p.Size=size
		p.Color=tint
		p.Material=tint==dark and Enum.Material.Metal or Enum.Material.Neon
		p.CanCollide=false
		p.CanQuery=false
		p.CanTouch=false
		p.Massless=true
		p.CFrame=base.CFrame*CFrame.new(x,y,z)*CFrame.Angles(0,0,math.rad(angle or 0))
		p.Parent=suit
		local weld=Instance.new("WeldConstraint")
		weld.Part0=base
		weld.Part1=p
		weld.Parent=p
	end
	local v=Vector3.new
	plate(head,v(1.42,1.25,1.35),0,0,0,dark)
	plate(body,v(2.12,1.35,1.22),0,0,0,dark)
	plate(body,v(2.2,.32,1.3),0,-.7,0,dark)
	plate(body,v(.62,.43,.18),0,-.7,-.7,d.Belt=="Orbit" and data.Colors.Gold or color)
	local tilt=({Flare=25,Surge=-15,Bastion=0,Eclipse=45})[d.Form]
	for _,s in ipairs({-1,1}) do
		plate(head,v(.62,.2,.1),s*.32,0,-.7,color,s*tilt)
		plate(body,v(.94,.32,.12),s*.49,.12,-.65,color,s*tilt)
		plate(body,v(.5,d.Form=="Bastion" and .8 or .36,1.25),s*1.12,.52,0,color)
		if d.Trim=="Crown" then plate(head,v(.15,.78,.3),s*.48,.75,0,color,-s*18) end
	end
end
