--!strict
-- Configuration module for Hero Eggs Shop, Rewards, Daily, and Playtime Gifts.
-- Lucky Wheel has been removed.

local HUDConfig = {}

HUDConfig.GroupId = 0

export type DailyEntry = {
	Coins: number,
	Gems: number,
	Power: number,
	LuckSec: number?,
	CoinSec: number?,
	PetVariant: string?,
	Label: string,
}

HUDConfig.Daily = {
	{ Coins = 600, Gems = 20, Power = 50, Label = "600 Cash + 20 Gems" },
	{ Coins = 1500, Gems = 15, Power = 150, Label = "1.5K Cash + 150 Power" },
	{ Coins = 3000, Gems = 25, Power = 0, LuckSec = 300, Label = "2x Luck (5m) + 3K" },
	{ Coins = 6000, Gems = 50, Power = 300, Label = "6K Cash + 50 Gems" },
	{ Coins = 10000, Gems = 35, Power = 0, PetVariant = "Golden", Label = "Gold Armor Hero!" },
	{ Coins = 22000, Gems = 80, Power = 700, CoinSec = 480, Label = "2x Cash + 80 Gems" },
	{ Coins = 50000, Gems = 150, Power = 1600, PetVariant = "Shiny", Label = "Cosmic Epic Hero!" },
} :: { DailyEntry }

export type TimeEntry = {
	At: number,
	Coins: number,
	Power: number,
	Gems: number,
	LuckSec: number?,
	CoinSec: number?,
	PetVariant: string?,
	Label: string,
}

HUDConfig.Time = {
	{ At = 180, Coins = 1000, Power = 40, Gems = 15, Label = "1K Cash + 15 Gems" },
	{ At = 360, Coins = 5000, Power = 120, Gems = 25, Label = "5K Cash + 25 Gems" },
	{ At = 540, Coins = 12000, Power = 220, Gems = 35, LuckSec = 240, Label = "12K + 2x Luck (4m)!" },
	{ At = 720, Coins = 28000, Power = 380, Gems = 50, PetVariant = "Golden", Label = "28K + Gold Hero!" },
	{ At = 900, Coins = 58000, Power = 650, Gems = 70, CoinSec = 360, Label = "58K + 2x Cash (6m)!" },
	{ At = 1080, Coins = 120000, Power = 1200, Gems = 100, PetVariant = "Shiny", Label = "120K + Cosmic Hero!" },
	{
		At = 1260,
		Coins = 500000,
		Power = 2800,
		Gems = 220,
		PetVariant = "Rainbow",
		CoinSec = 420,
		LuckSec = 420,
		Label = "500K + INFINITY HERO!",
	},
} :: { TimeEntry }

export type ProductEntry = {
	Id: number,
	Kind: string,
	Price: number,
	Label: string,
	InGameCurrency: string?,
	InGameCost: number?,
}

HUDConfig.Products = {
	Cash24K = { Id = 0, Kind = "Product", Price = 49, Label = "24K Cash", InGameCurrency = "Gems", InGameCost = 20 },
	Cash100K = { Id = 0, Kind = "Product", Price = 149, Label = "100K Cash", InGameCurrency = "Gems", InGameCost = 55 },
	Cash200K = { Id = 0, Kind = "Product", Price = 249, Label = "200K Cash", InGameCurrency = "Gems", InGameCost = 95 },
	Cash800K = { Id = 0, Kind = "Product", Price = 499, Label = "800K Cash", InGameCurrency = "Gems", InGameCost = 220 },
	Cash4M = { Id = 0, Kind = "Product", Price = 999, Label = "4M Cash", InGameCurrency = "Gems", InGameCost = 550 },
	Cash8M = { Id = 0, Kind = "Product", Price = 1699, Label = "8M Cash", InGameCurrency = "Gems", InGameCost = 900 },
	Speed1 = { Id = 0, Kind = "Product", Price = 29, Label = "Boost I", InGameCurrency = "Coins", InGameCost = 350 },
	Speed2 = { Id = 0, Kind = "Product", Price = 59, Label = "Boost II", InGameCurrency = "Coins", InGameCost = 1200 },
	Speed3 = { Id = 0, Kind = "Product", Price = 99, Label = "Boost III", InGameCurrency = "Coins", InGameCost = 4000 },
	Speed4 = { Id = 0, Kind = "Product", Price = 149, Label = "Boost IV", InGameCurrency = "Coins", InGameCost = 14000 },
	Speed5 = { Id = 0, Kind = "Product", Price = 249, Label = "Boost V", InGameCurrency = "Coins", InGameCost = 45000 },
	Speed6 = {
		Id = 0,
		Kind = "Product",
		Price = 399,
		Label = "Boost VI",
		InGameCurrency = "Coins",
		InGameCost = 120000,
	},
	SecretPack = {
		Id = 0,
		Kind = "Product",
		Price = 299,
		Label = "Infinity Pack",
		InGameCurrency = "Gems",
		InGameCost = 60,
	},
	StarterPack = {
		Id = 0,
		Kind = "Product",
		Price = 99,
		Label = "Avenger Pack",
		InGameCurrency = "Gems",
		InGameCost = 25,
	},
	x2Growth = { Id = 0, Kind = "Pass", Price = 199, Label = "x2 Power", InGameCurrency = "Gems", InGameCost = 45 },
	x2Money = { Id = 0, Kind = "Pass", Price = 249, Label = "x2 Cash", InGameCurrency = "Gems", InGameCost = 55 },
	x2Speed = { Id = 0, Kind = "Pass", Price = 149, Label = "x2 Speed", InGameCurrency = "Gems", InGameCost = 35 },
	Teleporter = { Id = 0, Kind = "Pass", Price = 129, Label = "Portal Pass", InGameCurrency = "Gems", InGameCost = 30 },
	VIP = { Id = 0, Kind = "Pass", Price = 399, Label = "Hero VIP", InGameCurrency = "Gems", InGameCost = 120 },
} :: { [string]: ProductEntry }

return HUDConfig
