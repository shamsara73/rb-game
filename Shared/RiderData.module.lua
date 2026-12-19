-- HP, speed and base strike power. Equipment is cosmetic.
local forms = {
	Flare = {150, 23, 18},
	Surge = {135, 28, 17},
	Bastion = {195, 19, 16},
	Eclipse = {145, 22, 21},
}
return {
	Forms = forms, Civilian = {90,16,8}, Duel = {160,23,18},
	Colors = {Ruby=Color3.fromRGB(242,61,78), Ice=Color3.fromRGB(57,221,255),
		Gold=Color3.fromRGB(255,185,52), Violet=Color3.fromRGB(162,105,255)},
	-- slot, price, icon, description
	Items = {
		Flare={"Form",0,"☀","Balanced solar armor"},
		Surge={"Form",150,"ϟ","Fast pursuit armor"},
		Bastion={"Form",250,"⬟","Heavy siege plating"},
		Eclipse={"Form",350,"☾","High impact strikes"},
		Core={"Belt",0,"◉","Standard drive"},
		Orbit={"Belt",100,"◎","Gold reactor buckle"},
		Plain={"Trim",0,"◇","Remove crest"},
		Crown={"Trim",120,"♛","Twin luminous fins"},
	},
	Cooldowns = {Strike=0.38,Kick=10,Dodge=2,T=15},
	KickPower=3, Combo={1,1.15,1.6},
	-- Optional published animation URIs, keyed by Strike1..3, Kick, Dodge, T, Idle, Wave.
	Animations={},
}
