--!strict
-- 6 cartoony Hero Power Trails!

local Types = require(script.Parent.Types)

local Trails = {}

Trails.List = {
	{
		id = "WebStreak",
		name = "Web Streak",
		cost = 0,
		currency = "Coins",
		powerMult = 1.0,
		speedBonus = 0,
		color1 = Color3.fromRGB(255, 255, 255),
		color2 = Color3.fromRGB(232, 58, 68),
	},
	{
		id = "GammaSurge",
		name = "Gamma Surge",
		cost = 450,
		currency = "Coins",
		powerMult = 1.25,
		speedBonus = 3,
		color1 = Color3.fromRGB(118, 255, 92),
		color2 = Color3.fromRGB(168, 86, 255),
	},
	{
		id = "Repulsor",
		name = "Arc Repulsor",
		cost = 3200,
		currency = "Coins",
		powerMult = 1.6,
		speedBonus = 5,
		color1 = Color3.fromRGB(98, 246, 255),
		color2 = Color3.fromRGB(255, 206, 52),
	},
	{
		id = "VibraniumArc",
		name = "Vibranium Arc",
		cost = 18000,
		currency = "Coins",
		powerMult = 2.2,
		speedBonus = 7,
		color1 = Color3.fromRGB(204, 118, 255),
		color2 = Color3.fromRGB(48, 22, 86),
	},
	{
		id = "ChaosHex",
		name = "Chaos Magic",
		cost = 90,
		currency = "Gems",
		powerMult = 3.2,
		speedBonus = 9,
		color1 = Color3.fromRGB(255, 68, 128),
		color2 = Color3.fromRGB(255, 224, 92),
	},
	{
		id = "InfinityBeam",
		name = "Bifrost Infinity",
		cost = 240,
		currency = "Gems",
		powerMult = 5.0,
		speedBonus = 12,
		color1 = Color3.fromRGB(255, 88, 186),
		color2 = Color3.fromRGB(76, 242, 255),
	},
} :: { Types.TrailDef }

Trails.ById = {} :: { [string]: Types.TrailDef }
for _, t in ipairs(Trails.List) do
	Trails.ById[t.id] = t
end

return Trails
