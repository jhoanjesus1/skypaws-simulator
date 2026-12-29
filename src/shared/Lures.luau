--!strict
-- 8 throwable Marvel-inspired Hero Eggs!

local Types = require(script.Parent.Types)

local Lures = {}

Lures.List = {
	{
		id = "WebEgg",
		name = "Web Egg",
		cost = 0,
		luckMult = 1.0,
		distBonus = 0,
		coinMult = 1.0,
		color = Color3.fromRGB(232, 46, 54),
		accent = Color3.fromRGB(255, 255, 255),
		desc = "Classic webbed starter egg. Free forever!",
	},
	{
		id = "ShieldEgg",
		name = "Shield Egg",
		cost = 150,
		luckMult = 1.45,
		distBonus = 18,
		coinMult = 1.15,
		color = Color3.fromRGB(46, 118, 242),
		accent = Color3.fromRGB(242, 58, 66),
		desc = "Soars straight like a vibranium shield!",
	},
	{
		id = "StarkEgg",
		name = "Arc Tech Egg",
		cost = 800,
		luckMult = 2.0,
		distBonus = 36,
		coinMult = 1.35,
		color = Color3.fromRGB(218, 38, 46),
		accent = Color3.fromRGB(92, 242, 255),
		desc = "Jet-boosted egg packed with arc power!",
	},
	{
		id = "GammaEgg",
		name = "Gamma Egg",
		cost = 3800,
		luckMult = 3.1,
		distBonus = 60,
		coinMult = 1.65,
		color = Color3.fromRGB(72, 214, 76),
		accent = Color3.fromRGB(168, 86, 255),
		desc = "Radioactive shell boosting Gold & Cosmic odds!",
	},
	{
		id = "VibraniumEgg",
		name = "Wakanda Egg",
		cost = 16000,
		luckMult = 4.6,
		distBonus = 92,
		coinMult = 2.1,
		color = Color3.fromRGB(44, 38, 64),
		accent = Color3.fromRGB(192, 108, 255),
		desc = "Kinetic glow launching deep into Wakanda Ridge!",
	},
	{
		id = "AsgardEgg",
		name = "Bifrost Egg",
		cost = 65000,
		luckMult = 6.8,
		distBonus = 130,
		coinMult = 2.7,
		color = Color3.fromRGB(68, 168, 255),
		accent = Color3.fromRGB(255, 224, 62),
		desc = "Crackles with thunder for huge Epic odds!",
	},
	{
		id = "MysticEgg",
		name = "Mystic Egg",
		cost = 260000,
		luckMult = 10.0,
		distBonus = 175,
		coinMult = 3.6,
		color = Color3.fromRGB(255, 132, 42),
		accent = Color3.fromRGB(255, 232, 92),
		desc = "Spinning portal runes summon Legendaries!",
	},
	{
		id = "InfinityEgg",
		name = "Infinity Egg",
		cost = 1100000,
		luckMult = 16.0,
		distBonus = 230,
		coinMult = 5.0,
		color = Color3.fromRGB(255, 198, 48),
		accent = Color3.fromRGB(255, 86, 218),
		desc = "Ultimate cosmic egg holding Mythic titans!",
	},
} :: { Types.LureDef }

Lures.ById = {} :: { [string]: Types.LureDef }
for _, item in ipairs(Lures.List) do
	Lures.ById[item.id] = item
end

return Lures
