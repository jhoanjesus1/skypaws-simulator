--!strict
-- Core balance, superhero ranks, mutations, workout stations, codes, and plot layout.

local Types = require(script.Parent.Types)

local Config = {}

Config.GameName = "Hero Eggs: Toss & Assemble"
Config.DataStoreName = "HeroEggsAssemble_v3"
Config.SchemaVersion = 3
Config.AutoSaveInterval = 90

Config.StartingCoins = 50
Config.StartingGems = 20
Config.StartingPower = 1
Config.StartingPenSlots = 4
Config.MaxPenSlots = 12
Config.StartingStorage = 60
Config.StartingWalkSpeed = 24
Config.TutorialRewardCoins = 250
Config.TutorialRewardGems = 15

-- Launch Meter & Distance Math
Config.MeterMax = 20
Config.PerfectThreshold = 19
Config.GreatThreshold = 16
Config.BaseThrowDistance = 42
Config.TrainCooldown = 0.36
Config.LaunchCooldown = 1.65
Config.GiftIntervalSeconds = 180
Config.ActionCooldown = 0.12

-- Cartoon Outline Color (used across 3D parts, Highlights, and comic UI!)
Config.OutlineColor = Color3.fromRGB(16, 18, 28)

Config.RebirthRanks = {
	"Recruit",
	"Sidekick",
	"Vigilante",
	"Defender",
	"Avenger",
	"Captain",
	"Sorcerer",
	"Guardian",
	"Legend",
	"Cosmic",
	"Celestial",
	"Infinity",
} :: { string }

function Config.GetRankName(rebirths: number): string
	local idx = math.clamp(rebirths + 1, 1, #Config.RebirthRanks)
	if rebirths + 1 > #Config.RebirthRanks then
		return "Infinity " .. tostring(rebirths - #Config.RebirthRanks + 2)
	end
	return Config.RebirthRanks[idx]
end

function Config.GetRebirthCostPower(rebirths: number): number
	return math.floor(2500 * (3.1 ^ rebirths))
end

function Config.GetRebirthBonusPercent(rebirths: number): number
	return rebirths * 10
end

function Config.GetRebirthGemReward(rebirths: number): number
	return 35 * (rebirths + 1)
end

-- Hero Power Tiers / Mutations
Config.Variants = {
	Normal = {
		id = "Normal",
		displayName = "Classic",
		order = 1,
		multiplier = 1.0,
		color = Color3.fromRGB(235, 240, 248),
		badgeColor = Color3.fromRGB(110, 128, 152),
		nextVariant = "Golden",
		fuseRequired = 3,
	},
	Golden = {
		id = "Golden",
		displayName = "Gold Armor",
		order = 2,
		multiplier = 2.5,
		color = Color3.fromRGB(255, 212, 48),
		badgeColor = Color3.fromRGB(232, 154, 18),
		nextVariant = "Shiny",
		fuseRequired = 3,
	},
	Shiny = {
		id = "Shiny",
		displayName = "Cosmic",
		order = 3,
		multiplier = 5.0,
		color = Color3.fromRGB(92, 242, 255),
		badgeColor = Color3.fromRGB(32, 178, 224),
		nextVariant = "Rainbow",
		fuseRequired = 3,
	},
	Rainbow = {
		id = "Rainbow",
		displayName = "Infinity",
		order = 4,
		multiplier = 10.0,
		color = Color3.fromRGB(255, 118, 218),
		badgeColor = Color3.fromRGB(206, 72, 214),
		nextVariant = nil,
		fuseRequired = 0,
	},
} :: { [string]: Types.VariantDef }

Config.VariantOrder = { "Normal", "Golden", "Shiny", "Rainbow" } :: { string }

Config.VariantHatchChances = {
	Rainbow = 0.005,
	Shiny = 0.028,
	Golden = 0.105,
}

Config.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" } :: { string }

Config.RarityColors = {
	Common = Color3.fromRGB(142, 166, 200),
	Uncommon = Color3.fromRGB(62, 218, 112),
	Rare = Color3.fromRGB(52, 158, 255),
	Epic = Color3.fromRGB(186, 82, 255),
	Legendary = Color3.fromRGB(255, 184, 28),
	Mythic = Color3.fromRGB(255, 68, 148),
	Secret = Color3.fromRGB(255, 42, 86),
} :: { [string]: Color3 }

-- Server-wide Doomsday Surge event (2x Luck + 2x Cash for 60s every 4 minutes!)
Config.DoomsdayInterval = 240
Config.DoomsdayDuration = 60
Config.NewZoneGemBonus = 25
Config.NewRecordGemBonus = 8

-- Workout Stations (Pull-Up Bar + Push-Up Mat tier upgrades!)
Config.TrainPads = {
	{ level = 1, name = "Rookie Gym", cost = 0, powerGain = 2, color = Color3.fromRGB(72, 168, 255) },
	{ level = 2, name = "Shield Rig", cost = 250, powerGain = 6, color = Color3.fromRGB(255, 86, 98) },
	{ level = 3, name = "Stark Bench", cost = 2200, powerGain = 18, color = Color3.fromRGB(255, 206, 52) },
	{ level = 4, name = "Wakanda Set", cost = 18000, powerGain = 52, color = Color3.fromRGB(192, 92, 255) },
	{ level = 5, name = "Asgard Bar", cost = 120000, powerGain = 160, color = Color3.fromRGB(82, 242, 255) },
	{ level = 6, name = "Cosmic Gym", cost = 750000, powerGain = 520, color = Color3.fromRGB(255, 108, 198) },
} :: { Types.TrainPadDef }

Config.PenSlotBaseCost = 180
function Config.GetPenSlotCost(currentSlots: number): number
	local extra = math.max(0, currentSlots - Config.StartingPenSlots)
	return math.floor(Config.PenSlotBaseCost * (2.35 ^ extra))
end

Config.SpeedBoostGemCost = 45
Config.GemRebirthSkipCost = 65

Config.DailyRewards = {
	{ day = 1, label = "600 Cash + 20 Gems", coins = 600, gems = 20, power = 50 },
	{ day = 2, label = "1,500 Cash + 150 Power", coins = 1500, gems = 15, power = 150 },
	{ day = 3, label = "2x Luck (5m) + 3K Cash", coins = 3000, gems = 25, power = 0, luckSec = 300 },
	{ day = 4, label = "6,000 Cash + 50 Gems", coins = 6000, gems = 50, power = 300 },
	{ day = 5, label = "Gold Armor Hero!", coins = 10000, gems = 35, power = 0, petVariant = "Golden" },
	{ day = 6, label = "2x Cash (8m) + 80 Gems", coins = 22000, gems = 80, power = 700, coinSec = 480 },
	{ day = 7, label = "COSMIC EPIC HERO!", coins = 50000, gems = 150, power = 1600, petVariant = "Shiny" },
} :: { Types.DailyRewardDef }

Config.Codes = {
	AVENGERS = { label = "+1,000 Cash, +100 Power & +30 Gems!", coins = 1000, gems = 30, power = 100 },
	HEROES = { label = "+2,000 Cash & 2x Luck (4m)!", coins = 2000, gems = 25, power = 0, luckSec = 240 },
	STARK = { label = "2x Cash & 2x Luck (5m)!", coins = 1500, gems = 40, power = 150, luckSec = 300, coinSec = 300 },
	WAKANDA = { label = "Gold Armor Hero + 50 Gems!", coins = 2500, gems = 50, power = 0, petVariant = "Golden" },
	INFINITY = { label = "Cosmic Hero + 80 Gems!", coins = 5000, gems = 80, power = 300, petVariant = "Shiny" },
	-- Legacy aliases
	RELEASE = { label = "+1,000 Cash, +80 Power & +20 Gems!", coins = 1000, gems = 20, power = 80 },
	SKYPAWS = { label = "+1,500 Cash & 2x Luck (3m)!", coins = 1500, gems = 25, power = 0, luckSec = 180 },
} :: { [string]: Types.CodeDef }

Config.IndexMilestones = {
	{ count = 5, gems = 25, coinBonus = 0.0, luckBonus = 0.14, label = "Recruit I" },
	{ count = 12, gems = 55, coinBonus = 0.22, luckBonus = 0.0, label = "Squad Leader" },
	{ count = 20, gems = 110, coinBonus = 0.0, luckBonus = 0.30, label = "Cosmic Seeker" },
	{ count = 30, gems = 210, coinBonus = 0.45, luckBonus = 0.0, label = "Multiverse Ace" },
	{ count = 45, gems = 420, coinBonus = 0.35, luckBonus = 0.55, label = "Avenger Prime" },
	{ count = 60, gems = 1200, coinBonus = 1.00, luckBonus = 0.65, label = "Infinity Hall" },
} :: { Types.MilestoneDef }

Config.BaseCenter = Vector3.new(0, 0, 48)
Config.PenCenter = Vector3.new(-62, 3, 24)
Config.TrainPadPos = Vector3.new(-48, 3, 38)
Config.LaunchPadPos = Vector3.new(0, 3, 2)
Config.LaneWidth = 36
Config.LaneStartZ = -4
Config.LaneLength = 980
Config.MaxPlayers = 8
Config.TrainMaxDistance = 26
Config.LaunchMaxDistance = 26

-- 12 symmetrical Display Pedestal offsets inside each player's Hero HQ Base (relative to penCenter)!
Config.PedestalOffsets = {
	Vector3.new(-8.6, 0, -8.2),
	Vector3.new(-8.6, 0, -2.8),
	Vector3.new(-8.6, 0, 2.8),
	Vector3.new(-8.6, 0, 8.2),
	Vector3.new(8.6, 0, -8.2),
	Vector3.new(8.6, 0, -2.8),
	Vector3.new(8.6, 0, 2.8),
	Vector3.new(8.6, 0, 8.2),
	Vector3.new(-3.2, 0, -8.2),
	Vector3.new(3.2, 0, -8.2),
	Vector3.new(-3.2, 0, 8.2),
	Vector3.new(3.2, 0, 8.2),
} :: { Vector3 }

-- 8 Player Plots: Hero HQ Base + Pull-Up Bar Rig + Push-Up Mat Station
Config.Plots = {
	{
		index = 1,
		center = Vector3.new(-64, 3, 24),
		penOffset = Vector3.new(-10, 0, 0),
		pullUpOffset = Vector3.new(15, 0, -7),
		pushUpOffset = Vector3.new(15, 0, 7),
		padOffset = Vector3.new(15, 0, 0),
		spawnOffset = Vector3.new(15, 3, 15),
		color = Color3.fromRGB(255, 198, 52),
	},
	{
		index = 2,
		center = Vector3.new(64, 3, 24),
		penOffset = Vector3.new(10, 0, 0),
		pullUpOffset = Vector3.new(-15, 0, -7),
		pushUpOffset = Vector3.new(-15, 0, 7),
		padOffset = Vector3.new(-15, 0, 0),
		spawnOffset = Vector3.new(-15, 3, 15),
		color = Color3.fromRGB(72, 206, 255),
	},
	{
		index = 3,
		center = Vector3.new(-126, 3, 24),
		penOffset = Vector3.new(-10, 0, 0),
		pullUpOffset = Vector3.new(15, 0, -7),
		pushUpOffset = Vector3.new(15, 0, 7),
		padOffset = Vector3.new(15, 0, 0),
		spawnOffset = Vector3.new(15, 3, 15),
		color = Color3.fromRGB(98, 224, 98),
	},
	{
		index = 4,
		center = Vector3.new(126, 3, 24),
		penOffset = Vector3.new(10, 0, 0),
		pullUpOffset = Vector3.new(-15, 0, -7),
		pushUpOffset = Vector3.new(-15, 0, 7),
		padOffset = Vector3.new(-15, 0, 0),
		spawnOffset = Vector3.new(-15, 3, 15),
		color = Color3.fromRGB(255, 112, 168),
	},
	{
		index = 5,
		center = Vector3.new(-64, 3, 76),
		penOffset = Vector3.new(-10, 0, 0),
		pullUpOffset = Vector3.new(15, 0, -7),
		pushUpOffset = Vector3.new(15, 0, 7),
		padOffset = Vector3.new(15, 0, 0),
		spawnOffset = Vector3.new(15, 3, -15),
		color = Color3.fromRGB(186, 108, 255),
	},
	{
		index = 6,
		center = Vector3.new(64, 3, 76),
		penOffset = Vector3.new(10, 0, 0),
		pullUpOffset = Vector3.new(-15, 0, -7),
		pushUpOffset = Vector3.new(-15, 0, 7),
		padOffset = Vector3.new(-15, 0, 0),
		spawnOffset = Vector3.new(-15, 3, -15),
		color = Color3.fromRGB(255, 128, 56),
	},
	{
		index = 7,
		center = Vector3.new(-126, 3, 76),
		penOffset = Vector3.new(-10, 0, 0),
		pullUpOffset = Vector3.new(15, 0, -7),
		pushUpOffset = Vector3.new(15, 0, 7),
		padOffset = Vector3.new(15, 0, 0),
		spawnOffset = Vector3.new(15, 3, -15),
		color = Color3.fromRGB(78, 158, 255),
	},
	{
		index = 8,
		center = Vector3.new(126, 3, 76),
		penOffset = Vector3.new(10, 0, 0),
		pullUpOffset = Vector3.new(-15, 0, -7),
		pushUpOffset = Vector3.new(-15, 0, 7),
		padOffset = Vector3.new(-15, 0, 0),
		spawnOffset = Vector3.new(-15, 3, -15),
		color = Color3.fromRGB(255, 86, 98),
	},
} :: { Types.PlotConfig }

return Config
