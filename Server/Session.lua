-- Only server scripts share mutable session state.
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
	return r and r.h and r.h.Health>0 and r.root and r.root.Parent and r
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
