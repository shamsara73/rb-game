-- Independent of the shop, HUD refresh loop and cinematic. Read the replicated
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
	if not h or h.Health<=0 then return end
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
	if os.clock()>=repeatAt then
		repeatAt=os.clock()+.14
		send("Strike")
	end
end)
