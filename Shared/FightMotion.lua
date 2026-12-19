-- Angles are authored in character space, in degrees. Independent curves
-- let hips lead the shoulders and let the wrist finish after contact.
local M={}
local function ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
local function ramp(t,a,b)
	return ease((t-a)/(b-a))
end
function M.beat(t,contact,recovery)
	local release=contact*.52
	local hold=contact+math.min(.09,recovery*.15)
	local load=ramp(t,0,release)*(1-ramp(t,release,contact))
	local extension=ramp(t,release,contact)*(1-ramp(t,hold,recovery*.93))
	local drive=ramp(t,release*.56,contact*.88)*(1-ramp(t,hold+.025,recovery))
	local follow=ramp(t,contact,hold+.034)*(1-ramp(t,hold+.034,recovery))
	return load,extension,drive,follow
end

-- Pose output is consumed directly by the client and can also be sampled
-- in plain Lua. The final three arguments are translation in studs.
function M.sample(emit,key,elapsed,beats,clock,forward,side)
	local breath=math.sin(clock*3.6)
	local moving=math.min(1,math.abs(forward)+math.abs(side))
	local lean=-5-10*forward+1.6*breath
	local twist=-12+side*9
	local bank=-9*side
	local height=-.115+.024*breath+.07*moving
	local travel=0
	local rx,rz,re=37+2*breath,13,76
	local lx,lz,le=48-2*breath,-16,68
	local rh,lh,rk,lk=9,22,-22,-30
	local width=10
	local legWeight=1-moving*.9
	local armWeight=1-moving*.34
	local roll=0
	local planted=1
	local kicking=0
	local b=beats[key]
	if b then
		local load,hit,drive,follow=M.beat(elapsed,b[1],b[2])
		local weight=math.max(load,drive,hit)
		armWeight=armWeight+(1-armWeight)*weight
		legWeight=legWeight+(1-legWeight)*weight
		if key=="Kick" then
			-- Bring the heel under the hip first, then unfold into a side kick.
			local knee=ramp(elapsed,.04,.22)*(1-ramp(elapsed,.46,.74))
			kicking=knee
			legWeight=math.max(legWeight,knee)
			rh=rh+88*knee+8*hit
			rk=rk-89*knee+103*hit
			lh=lh+21*load-26*drive
			lk=lk-35*load+19*drive
			lean=lean-18*load+29*drive
			twist=twist-26*load+47*drive+12*follow
			bank=bank+17*drive
			height=height-.25*load-.17*follow
			travel=-.26*drive
			rx,rz,re=rx-79*drive,rz+43*drive,re-49*drive
			lx,lz,le=lx+21*load,lz-55*drive,le-36*drive
		else
			local left=key=="Strike2"
			local heavy=key=="Strike3"
			local sign=left and -1 or 1
			-- Jab, opposite cross, rising hook. Hip counter-rotation keeps
			-- the feet set through the upper-body follow-through.
			twist=twist+sign*(-18*load+(heavy and 55 or 34)*drive+12*follow)
			lean=lean-(heavy and 25 or 6)*load-(heavy and 9 or 20)*drive+9*follow
			bank=bank+sign*(9*load-8*drive)
			height=height-(heavy and .39 or .12)*load+(heavy and .21 or -.07)*drive
			travel=.08*load-.34*drive
			local punch=left and lx or rx
			punch=punch-40*load+(heavy and 62 or (left and 58 or 70))*hit+17*follow
			local elbow=(left and le or re)+14*load-(heavy and 44 or (left and 63 or 71))*hit
			local flare=(left and -lz or rz)+18*load-10*hit+(heavy and 23 or 0)*follow
			if left then
				lx,lz,le=punch,-flare,elbow
				rx,re=rx-18*drive,re+29*drive
			else
				rx,rz,re=punch,flare,elbow
				lx,le=lx-18*drive,le+29*drive
			end
			rh,lh=rh-14*drive,lh+17*drive
			rk,lk=rk+12*drive-24*load,lk-16*drive-18*load
			width=width+5*drive
		end
	elseif key=="Dodge" then
		local t=elapsed/.46
		local tuck=ramp(t,0,.26)*(1-ramp(t,.66,1))
		planted=1-tuck
		roll=-360*ramp(t,.05,.94)
		height=height-.74*tuck
		rx,lx=rx+35*tuck,lx+26*tuck
		rh,lh=rh+98*tuck,lh+71*tuck
		rk,lk=rk-90*tuck,lk-73*tuck
		legWeight=legWeight+(1-legWeight)*tuck
	end
	-- Approximate the ankle height of a two-link leg in the sagittal
	-- plane. Counter the pelvis pitch so the support foot stays grounded.
	local pitch=lean*.46
	local balance=planted*(1-moving*.95)
	lh=lh-pitch*planted
	rh=rh-pitch*planted
	local function drop(hip,knee)
		return math.cos(math.rad(hip))+math.cos(math.rad(hip+knee))
	end
	local extension=drop(lh,lk)
	extension=extension+math.max(0,drop(rh,rk)-extension)*(1-kicking)
	local support=extension*math.cos(math.rad(width))-2
	height=height+(support-height)*balance
	emit("Root",pitch+roll,twist*.38,bank*.5,0,height,travel)
	emit("Waist",lean*.54,twist*.62,bank*.5)
	emit("Head",-lean*.72,-twist*.78,-bank*.6)
	emit("RA",rx*armWeight,-twist*.39,rz)
	emit("LA",lx*armWeight,-twist*.39,lz)
	emit("RE",re*armWeight,0,0)
	emit("LE",le*armWeight,0,0)
	emit("RH",rh*legWeight,-twist*.31,width*legWeight)
	emit("LH",lh*legWeight,-twist*.31,-width*legWeight)
	emit("RK",rk*legWeight,0,0)
	emit("LK",lk*legWeight,0,0)
	emit("RF",-(rh+rk+pitch)*legWeight*.85,0,-width*legWeight)
	emit("LF",-(lh+lk+pitch)*legWeight*.85,0,width*legWeight)
end
return M
