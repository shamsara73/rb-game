-- No yielding between the balance check and the completed purchase.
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
		if not shop or d.Coins<item[2] then return false end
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
