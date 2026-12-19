-- Horizontal constraint preserves gravity and collision response. Supersede an
-- existing lunge on stagger, then release control to normal Humanoid movement.
return function(root,velocity,duration)
	local old=root:FindFirstChild("ChronoDrive")
	if old then old:Destroy() end
	local attachment=Instance.new("Attachment")
	attachment.Name="ChronoDrive"
	attachment.Parent=root
	local drive=Instance.new("LinearVelocity")
	drive.Attachment0=attachment
	drive.RelativeTo=Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode=Enum.VelocityConstraintMode.Plane
	drive.PrimaryTangentAxis=Vector3.xAxis
	drive.SecondaryTangentAxis=Vector3.zAxis
	drive.PlaneVelocity=Vector2.new(velocity.X,velocity.Z)
	drive.MaxForce=root.AssemblyMass*1250
	drive.Parent=attachment
	game:GetService("Debris"):AddItem(attachment,duration)
end
