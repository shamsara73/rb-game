-- One renewable lease per user. Studio never writes production keys.
local studio=game:GetService("RunService"):IsStudio()
local db
if not studio then db=game:GetService("DataStoreService"):GetDataStore("Chrono_v1") end
local profiles={}
local function fresh()
	return {Owned={Flare=true,Core=true,Plain=true},Form="Flare",Color="Ruby",Belt="Core",Trim="Plain",
		Coins=100,XP=0,Clears=0,History={}}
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
					if old and old.owner~=record.id and old.expires>os.time() then return nil end
				elseif not old or old.owner~=record.id then return nil end
				return {owner=record.id,expires=closing and 0 or os.time()+180,
					data=opening and old and old.data or record.data}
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
