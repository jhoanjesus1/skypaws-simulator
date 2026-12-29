--!strict
-- 5 comic-book superhero Launch Lane biomes stretching down -Z from the Launch Pad!

local Types = require(script.Parent.Types)

local Zones = {}

Zones.List = {
	{
		id = "MidtownCity",
		name = "Midtown City",
		order = 1,
		startDist = 0,
		endDist = 120,
		topColor = Color3.fromRGB(98, 186, 248),
		wallColor = Color3.fromRGB(52, 86, 152),
		accentColor = Color3.fromRGB(255, 76, 82),
		trimColor = Color3.fromRGB(255, 255, 255),
		baseCoinRate = 1.0,
		petIds = { "SpiderHero", "HawkHero", "WidowHero" },
	},
	{
		id = "AvengersHQ",
		name = "Avengers HQ",
		order = 2,
		startDist = 120,
		endDist = 260,
		topColor = Color3.fromRGB(228, 62, 68),
		wallColor = Color3.fromRGB(142, 34, 42),
		accentColor = Color3.fromRGB(255, 218, 56),
		trimColor = Color3.fromRGB(244, 248, 255),
		baseCoinRate = 4.2,
		petIds = { "CaptainHero", "IronHero", "HulkHero" },
	},
	{
		id = "WakandaRidge",
		name = "Wakanda Ridge",
		order = 3,
		startDist = 260,
		endDist = 440,
		topColor = Color3.fromRGB(72, 52, 128),
		wallColor = Color3.fromRGB(38, 28, 72),
		accentColor = Color3.fromRGB(196, 108, 255),
		trimColor = Color3.fromRGB(88, 242, 255),
		baseCoinRate = 18.0,
		petIds = { "PantherHero", "RocketHero", "GrootHero" },
	},
	{
		id = "AsgardBifrost",
		name = "Asgard Bifrost",
		order = 4,
		startDist = 440,
		endDist = 660,
		topColor = Color3.fromRGB(255, 208, 68),
		wallColor = Color3.fromRGB(198, 138, 28),
		accentColor = Color3.fromRGB(88, 232, 255),
		trimColor = Color3.fromRGB(255, 255, 255),
		baseCoinRate = 75.0,
		petIds = { "ThorHero", "WolverineHero", "DeadpoolHero" },
	},
	{
		id = "CosmicSummit",
		name = "Cosmic Summit",
		order = 5,
		startDist = 660,
		endDist = 980,
		topColor = Color3.fromRGB(148, 56, 224),
		wallColor = Color3.fromRGB(78, 26, 138),
		accentColor = Color3.fromRGB(255, 92, 198),
		trimColor = Color3.fromRGB(255, 228, 72),
		baseCoinRate = 320.0,
		petIds = { "StrangeHero", "WitchHero", "ThanosHero" },
	},
} :: { Types.ZoneDef }

Zones.ById = {} :: { [string]: Types.ZoneDef }
for _, z in ipairs(Zones.List) do
	Zones.ById[z.id] = z
end

function Zones.GetByDistance(dist: number): (Types.ZoneDef, number)
	local clamped = math.max(0, dist)
	for _, z in ipairs(Zones.List) do
		if clamped >= z.startDist and clamped < z.endDist then
			local len = z.endDist - z.startDist
			local depthRatio = math.clamp((clamped - z.startDist) / len, 0, 1)
			return z, depthRatio
		end
	end
	return Zones.List[#Zones.List], 1.0
end

function Zones.GetNextZone(dist: number): Types.ZoneDef?
	local clamped = math.max(0, dist)
	for _, z in ipairs(Zones.List) do
		if z.startDist > clamped then
			return z
		end
	end
	return nil
end

return Zones
