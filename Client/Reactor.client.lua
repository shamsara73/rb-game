-- Preserve the server's static geometry. Animate only the nearby, visible
-- orbital rail, using elapsed time to skip offscreen frames without drift.
local hall=workspace:WaitForChild("Meridian Observatory",30)
local orbit=hall and hall:WaitForChild("SolarOrbit",10)
if not orbit then return end
local center=CFrame.new(0,21,-40)
local start=orbit:GetPivot()
local delta=center:ToObjectSpace(start)
local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed=elapsed+dt
	if elapsed<1/30 then return end
	elapsed=0
	local camera=workspace.CurrentCamera
	if not camera or (camera.CFrame.Position-center.Position).Magnitude>125 then return end
	local _,visible=camera:WorldToViewportPoint(center.Position)
	if visible then
		local t=workspace:GetServerTimeNow()%36
		orbit:PivotTo(center*CFrame.Angles(0,t*math.pi/18,0)*delta)
	end
end)
