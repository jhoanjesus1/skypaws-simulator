--!strict
-- Escalating 3-Minute Playtime Gift System (no Lucky Wheel spins!).

local Types = require(script.Parent.Types)

local Gifts = {}

Gifts.IntervalSeconds = 180

local HANDCRAFTED: { Types.GiftDef } = {
	{
		tier = 1,
		title = "Recruit Pack",
		desc = "600 Cash + 30 Power",
		coins = 600,
		gems = 10,
		power = 30,
		icon = "🎁",
	},
	{
		tier = 2,
		title = "Shield Drop",
		desc = "1,800 Cash + 20 Gems!",
		coins = 1800,
		gems = 20,
		power = 80,
		icon = "🛡",
	},
	{
		tier = 3,
		title = "Luck Serum",
		desc = "3,800 Cash + 2x Luck (4m)",
		coins = 3800,
		gems = 25,
		power = 0,
		luckSec = 240,
		icon = "⚡",
	},
	{
		tier = 4,
		title = "Gem Vault",
		desc = "7,500 Cash + 45 Gems",
		coins = 7500,
		gems = 45,
		power = 180,
		icon = "💎",
	},
	{
		tier = 5,
		title = "Gold Armor Pod",
		desc = "GOLD HERO + 12K Cash!",
		coins = 12000,
		gems = 35,
		power = 0,
		petVariant = "Golden",
		icon = "✨",
	},
	{
		tier = 6,
		title = "Cash Surge",
		desc = "2x Cash (6m) + 55 Gems",
		coins = 22000,
		gems = 55,
		power = 320,
		coinSec = 360,
		icon = "💰",
	},
	{
		tier = 7,
		title = "Stark Supply",
		desc = "38K Cash + 80 Gems",
		coins = 38000,
		gems = 80,
		power = 520,
		icon = "🔥",
	},
	{
		tier = 8,
		title = "Cosmic Brew",
		desc = "2x Luck (8m) + 90 Gems",
		coins = 62000,
		gems = 90,
		power = 720,
		luckSec = 480,
		icon = "🌟",
	},
	{
		tier = 9,
		title = "Cosmic Crate",
		desc = "COSMIC HERO + 95K!",
		coins = 95000,
		gems = 110,
		power = 0,
		petVariant = "Shiny",
		icon = "💠",
	},
	{
		tier = 10,
		title = "Bifrost Cache",
		desc = "155K Cash + 150 Gems",
		coins = 155000,
		gems = 150,
		power = 1400,
		icon = "⚡",
	},
	{
		tier = 11,
		title = "Hero Fever",
		desc = "2x Cash + Luck (10m)!",
		coins = 240000,
		gems = 200,
		power = 2200,
		coinSec = 600,
		luckSec = 600,
		icon = "🚀",
	},
	{
		tier = 12,
		title = "Infinity Vault",
		desc = "INFINITY HERO + 350G!",
		coins = 400000,
		gems = 350,
		power = 4000,
		petVariant = "Rainbow",
		icon = "🌈",
	},
}

function Gifts.GetTier(tier: number): Types.GiftDef
	if tier <= #HANDCRAFTED then
		return HANDCRAFTED[math.max(1, tier)]
	end
	local extra = tier - #HANDCRAFTED
	local coins = math.floor(400000 * (1.42 ^ extra))
	local gems = 350 + extra * 60
	local power = math.floor(4000 * (1.35 ^ extra))
	local variant: string
	if extra % 3 == 0 then
		variant = "Rainbow"
	elseif extra % 2 == 0 then
		variant = "Shiny"
	else
		variant = "Golden"
	end
	return {
		tier = tier,
		title = "Cosmic Vault #" .. tostring(tier),
		desc = string.upper(variant) .. " HERO + " .. tostring(gems) .. " Gems!",
		coins = coins,
		gems = gems,
		power = power,
		petVariant = variant,
		coinSec = 420,
		luckSec = 420,
		icon = if variant == "Rainbow" then "🌈" elseif variant == "Shiny" then "💠" else "👑",
	}
end

function Gifts.GetWindow(claimedCount: number, count: number?): { Types.GiftDef }
	local size = count or 6
	local startTier = math.max(1, claimedCount + 1)
	local out: { Types.GiftDef } = {}
	for i = 0, size - 1 do
		table.insert(out, Gifts.GetTier(startTier + i))
	end
	return out
end

return Gifts
