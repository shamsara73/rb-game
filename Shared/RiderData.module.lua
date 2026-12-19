-- HP, movement speed, base strike. All belts use the Duel profile in PvP.
local rgb=Color3.fromRGB
return {
	Forms={Voltus={155,24,20},Cyclone={135,29,17},Deluge={205,19,16}},
	Civilian={90,16,8}, Duel={160,23,18},
	Colors={Ruby=rgb(242,61,78),Ice=rgb(57,221,255),Gold=rgb(255,185,52),Violet=rgb(162,105,255),
		Voltus=rgb(255,222,22),Cyclone=rgb(52,235,210),Deluge=rgb(70,162,255)},
	Order={"Voltus","Cyclone","Deluge"},
	Items={
		Voltus={"Belt",500,"ϟ","Lightning  •  Striker"},
		Cyclone={"Belt",500,"◎","Hurricane  •  Speed"},
		Deluge={"Belt",500,"≈","Flood  •  Defense"},
	},
	-- Seconds from commit to contact and next legal action. Both sides use these.
	Beats={Strike1={.10,.38},Strike2={.13,.40},Strike3={.20,.64},Kick={.31,.82}},
	Cooldowns={Strike=.38,Kick=10,Dodge=2,T=15},
	KickPower=3,Combo={1,1.15,1.6},Animations={},
}
