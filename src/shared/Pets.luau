--!strict
-- 17 iconic Marvel-inspired cartoony heroes (including 2 Secret heroes!) mapped to the 5 Hero Egg biomes!

local Types = require(script.Parent.Types)

local Pets = {}

Pets.List = {
	-- Biome 1: Midtown City (0 - 120m)
	{
		id = "SpiderHero",
		name = "Spider-Man",
		zoneId = "MidtownCity",
		rarity = "Common",
		income = 4,
		weight = 56,
		shape = "spider",
		primaryColor = Color3.fromRGB(232, 42, 48),
		secondaryColor = Color3.fromRGB(32, 92, 224),
		accentColor = Color3.fromRGB(255, 255, 255),
		desc = "Friendly neighborhood web-slinger!",
	},
	{
		id = "HawkHero",
		name = "Hawkeye",
		zoneId = "MidtownCity",
		rarity = "Uncommon",
		income = 9,
		weight = 30,
		shape = "archer",
		primaryColor = Color3.fromRGB(98, 56, 178),
		secondaryColor = Color3.fromRGB(34, 34, 48),
		accentColor = Color3.fromRGB(204, 132, 255),
		desc = "Never misses a bullseye down the lane!",
	},
	{
		id = "WidowHero",
		name = "Black Widow",
		zoneId = "MidtownCity",
		rarity = "Rare",
		income = 20,
		weight = 14,
		shape = "widow",
		primaryColor = Color3.fromRGB(36, 38, 48),
		secondaryColor = Color3.fromRGB(224, 68, 42),
		accentColor = Color3.fromRGB(255, 48, 58),
		desc = "Stealth spy armed with glowing stingers.",
	},

	-- Biome 2: Avengers HQ (120 - 260m)
	{
		id = "CaptainHero",
		name = "Captain America",
		zoneId = "AvengersHQ",
		rarity = "Uncommon",
		income = 38,
		weight = 54,
		shape = "captain",
		primaryColor = Color3.fromRGB(38, 108, 228),
		secondaryColor = Color3.fromRGB(232, 48, 56),
		accentColor = Color3.fromRGB(255, 255, 255),
		desc = "Wields an indestructible star shield!",
	},
	{
		id = "IronHero",
		name = "Iron Man",
		zoneId = "AvengersHQ",
		rarity = "Rare",
		income = 88,
		weight = 32,
		shape = "iron",
		primaryColor = Color3.fromRGB(218, 36, 42),
		secondaryColor = Color3.fromRGB(255, 206, 44),
		accentColor = Color3.fromRGB(92, 242, 255),
		desc = "Powered by a blazing arc reactor core!",
	},
	{
		id = "HulkHero",
		name = "Hulk",
		zoneId = "AvengersHQ",
		rarity = "Epic",
		income = 195,
		weight = 14,
		shape = "hulk",
		primaryColor = Color3.fromRGB(72, 198, 68),
		secondaryColor = Color3.fromRGB(116, 56, 178),
		accentColor = Color3.fromRGB(132, 255, 112),
		desc = "Smash! Giant gamma-powered heavyweight!",
	},

	-- Biome 3: Wakanda Ridge (260 - 440m)
	{
		id = "PantherHero",
		name = "Black Panther",
		zoneId = "WakandaRidge",
		rarity = "Rare",
		income = 380,
		weight = 54,
		shape = "panther",
		primaryColor = Color3.fromRGB(32, 30, 44),
		secondaryColor = Color3.fromRGB(152, 82, 255),
		accentColor = Color3.fromRGB(204, 152, 255),
		desc = "Kinetic vibranium suit glowing bright violet.",
	},
	{
		id = "RocketHero",
		name = "Rocket",
		zoneId = "WakandaRidge",
		rarity = "Epic",
		income = 820,
		weight = 32,
		shape = "rocket",
		primaryColor = Color3.fromRGB(148, 102, 68),
		secondaryColor = Color3.fromRGB(255, 132, 42),
		accentColor = Color3.fromRGB(92, 242, 255),
		desc = "Tiny raccoon genius with a mega blaster!",
	},
	{
		id = "GrootHero",
		name = "Groot",
		zoneId = "WakandaRidge",
		rarity = "Legendary",
		income = 1850,
		weight = 14,
		shape = "groot",
		primaryColor = Color3.fromRGB(142, 98, 56),
		secondaryColor = Color3.fromRGB(88, 198, 72),
		accentColor = Color3.fromRGB(168, 255, 112),
		desc = "I am Groot! Sprouting lucky leaves!",
	},

	-- Biome 4: Asgard Bifrost (440 - 660m)
	{
		id = "ThorHero",
		name = "Thor",
		zoneId = "AsgardBifrost",
		rarity = "Rare",
		income = 3600,
		weight = 52,
		shape = "thor",
		primaryColor = Color3.fromRGB(48, 62, 102),
		secondaryColor = Color3.fromRGB(224, 42, 48),
		accentColor = Color3.fromRGB(98, 232, 255),
		desc = "Swings a thunder hammer off the Bifrost!",
	},
	{
		id = "WolverineHero",
		name = "Wolverine",
		zoneId = "AsgardBifrost",
		rarity = "Epic",
		income = 7600,
		weight = 34,
		shape = "wolverine",
		primaryColor = Color3.fromRGB(255, 206, 42),
		secondaryColor = Color3.fromRGB(32, 86, 198),
		accentColor = Color3.fromRGB(224, 236, 255),
		desc = "Adamantium claws ready for action!",
	},
	{
		id = "DeadpoolHero",
		name = "Deadpool",
		zoneId = "AsgardBifrost",
		rarity = "Legendary",
		income = 17500,
		weight = 14,
		shape = "deadpool",
		primaryColor = Color3.fromRGB(218, 36, 42),
		secondaryColor = Color3.fromRGB(28, 28, 36),
		accentColor = Color3.fromRGB(255, 255, 255),
		desc = "Maximum effort and twin shiny katanas!",
	},

	-- Biome 5: Cosmic Summit (660 - 980m+)
	{
		id = "StrangeHero",
		name = "Doctor Strange",
		zoneId = "CosmicSummit",
		rarity = "Epic",
		income = 36000,
		weight = 52,
		shape = "strange",
		primaryColor = Color3.fromRGB(36, 82, 186),
		secondaryColor = Color3.fromRGB(218, 42, 52),
		accentColor = Color3.fromRGB(255, 198, 42),
		desc = "Spins mystic shields across dimensions!",
	},
	{
		id = "WitchHero",
		name = "Scarlet Witch",
		zoneId = "CosmicSummit",
		rarity = "Legendary",
		income = 84000,
		weight = 34,
		shape = "witch",
		primaryColor = Color3.fromRGB(186, 26, 62),
		secondaryColor = Color3.fromRGB(98, 18, 42),
		accentColor = Color3.fromRGB(255, 72, 118),
		desc = "Channels blazing chaos energy!",
	},
	{
		id = "ThanosHero",
		name = "Thanos",
		zoneId = "CosmicSummit",
		rarity = "Mythic",
		income = 240000,
		weight = 14,
		shape = "thanos",
		primaryColor = Color3.fromRGB(132, 82, 186),
		secondaryColor = Color3.fromRGB(255, 206, 48),
		accentColor = Color3.fromRGB(255, 86, 224),
		desc = "Mythic titan wearing the Infinity Gauntlet!",
	},
	-- SECRET HEROES (Ultra-rare chase heroes inspired by Throw Powers for Superheroes!)
	{
		id = "VenomHero",
		name = "Venom",
		zoneId = "WakandaRidge",
		rarity = "Secret",
		income = 68000,
		weight = 2.5,
		shape = "venom",
		primaryColor = Color3.fromRGB(22, 22, 30),
		secondaryColor = Color3.fromRGB(255, 255, 255),
		accentColor = Color3.fromRGB(178, 72, 255),
		desc = "SECRET symbiote powerhouse!",
	},
	{
		id = "PhoenixHero",
		name = "Phoenix",
		zoneId = "CosmicSummit",
		rarity = "Secret",
		income = 520000,
		weight = 2.0,
		shape = "phoenix",
		primaryColor = Color3.fromRGB(255, 92, 32),
		secondaryColor = Color3.fromRGB(255, 218, 48),
		accentColor = Color3.fromRGB(255, 252, 198),
		desc = "SECRET blazing cosmic force!",
	},
} :: { Types.PetDef }

Pets.ById = {} :: { [string]: Types.PetDef }
Pets.ByZone = {} :: { [string]: { Types.PetDef } }

for _, def in ipairs(Pets.List) do
	Pets.ById[def.id] = def
	if not Pets.ByZone[def.zoneId] then
		Pets.ByZone[def.zoneId] = {}
	end
	table.insert(Pets.ByZone[def.zoneId], def)
end

function Pets.TotalIndexEntries(): number
	return #Pets.List * 4
end

return Pets
