-- Pinhead Map Icons by Quincy Morgan, CC0 1.0. See CREDITS.md.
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
