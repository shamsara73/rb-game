-- Authored in seconds. Every track samples the same clock, even after a frame hitch.
local H={Duration=4.65,Impact=3.06}
H.Forms={
	Voltus={number="01",name="THUNDERSTRIKE",pitch=1.16,angle=-.37},
	Cyclone={number="02",name="EYE OF THE STORM",pitch=1.44,angle=.52},
	Deluge={number="03",name="ABYSSAL TIDE",pitch=.84,angle=-.49},
}
function H.ease(t,a,b)
	local x=math.clamp((t-a)/(b-a),0,1)
	return x*x*(3-2*x)
end
function H.frame(t)
	local ease=H.ease
	local charge=ease(t,.12,.68)
	local release=ease(t,1.1,1.62)
	local finish=ease(t,2.68,H.Impact+.08)
	return {
		charge=charge, brace=charge*(1-release),
		release=release,turn=ease(t,1.25,2.46),finish=finish,
		impact=math.exp(-6*math.abs(t-H.Impact)),
		title=ease(t,H.Impact,H.Impact+.24),
		fade=1-ease(t,0,.14)+ease(t,4.32,H.Duration),
		shot=t<.86 and "driver" or t<2.27 and "assemble" or t<H.Impact and "visor" or "hero"
	}
end
-- Assign the same materialization time to both sides of a joint.
function H.arrival(joint,neon)
	if joint=="LowerTorso" then return 0 end
	if joint=="Head" then return neon and 2.77 or 2.19 end
	if joint=="UpperTorso" then return neon and 1.97 or 1.71 end
	if joint:find("Leg") or joint:find("Foot") then return joint:find("Upper") and 1.46 or 1.29 end
	return joint:find("Upper") and 1.99 or 1.82
end
return H
