--!strict
-- Centralized strict types for Hero Eggs: Toss & Assemble (Marvel-inspired).

export type VariantDef = {
	id: string,
	displayName: string,
	order: number,
	multiplier: number,
	color: Color3,
	badgeColor: Color3,
	nextVariant: string?,
	fuseRequired: number,
}

export type TrainPadDef = {
	level: number,
	name: string,
	cost: number,
	powerGain: number,
	color: Color3,
}

export type DailyRewardDef = {
	day: number,
	label: string,
	coins: number,
	gems: number,
	power: number,
	luckSec: number?,
	coinSec: number?,
	petVariant: string?,
}

export type CodeDef = {
	label: string,
	coins: number,
	gems: number,
	power: number,
	luckSec: number?,
	coinSec: number?,
	petVariant: string?,
}

export type MilestoneDef = {
	count: number,
	gems: number,
	coinBonus: number,
	luckBonus: number,
	label: string,
}

export type PlotConfig = {
	index: number,
	center: Vector3,
	penOffset: Vector3,
	pullUpOffset: Vector3,
	pushUpOffset: Vector3,
	padOffset: Vector3,
	spawnOffset: Vector3,
	color: Color3,
}

export type PetDef = {
	id: string,
	name: string,
	zoneId: string,
	rarity: string,
	income: number,
	weight: number,
	shape: string,
	primaryColor: Color3,
	secondaryColor: Color3,
	accentColor: Color3,
	desc: string,
}

export type ZoneDef = {
	id: string,
	name: string,
	order: number,
	startDist: number,
	endDist: number,
	topColor: Color3,
	wallColor: Color3,
	accentColor: Color3,
	trimColor: Color3,
	baseCoinRate: number,
	petIds: { string },
}

export type LureDef = {
	id: string,
	name: string,
	cost: number,
	luckMult: number,
	distBonus: number,
	coinMult: number,
	color: Color3,
	accent: Color3,
	desc: string,
}

export type TrailDef = {
	id: string,
	name: string,
	cost: number,
	currency: string,
	powerMult: number,
	speedBonus: number,
	color1: Color3,
	color2: Color3,
}

export type GiftDef = {
	tier: number,
	title: string,
	desc: string,
	coins: number,
	gems: number,
	power: number,
	luckSec: number?,
	coinSec: number?,
	petVariant: string?,
	icon: string,
}

export type PetRecord = {
	uid: string,
	petId: string,
	variant: string,
	locked: boolean,
}

export type CaughtPetInfo = {
	uid: string,
	petId: string,
	name: string,
	rarity: string,
	variant: string,
	income: number,
	isNew: boolean,
}

export type PlayerData = {
	Power: number,
	Coins: number,
	Gems: number,
	Rebirths: number,
	BestDistance: number,
	TotalThrows: number,
	PadLevel: number,
	PenSlots: number,
	StorageLimit: number,
	SpeedBoostOwned: boolean,
	TutorialDone: boolean,
	OwnedLures: { [string]: boolean },
	EquippedLure: string,
	OwnedTrails: { [string]: boolean },
	EquippedTrail: string,
	Pets: { PetRecord },
	PenPets: { string },
	Index: { [string]: boolean },
	ClaimedMilestones: { [string]: boolean },
	UnlockedZones: { [string]: boolean },
	FreeSpins: number,
	GiftsClaimed: number,
	DailyStreak: number,
	LastDailyClaim: number,
	TimeSlotsClaimed: { [string]: boolean },
	GroupClaimed: boolean,
	RedeemedCodes: { [string]: boolean },
	LuckBoostUntil: number,
	CoinBoostUntil: number,
	SaveVersion: number,
}

export type PlayerStats = {
	rank: string,
	nextRank: string,
	rebirthCostPower: number,
	rebirthBonusPct: number,
	nextRebirthBonusPct: number,
	rebirthGemReward: number,
	friendBoostPct: number,
	incomePerSec: number,
	coinMult: number,
	powerMult: number,
	luckMult: number,
	walkSpeed: number,
	indexCount: number,
	indexTotal: number,
	giftsReady: number,
	nextGiftSec: number,
	nextGiftTier: number,
	dailyReady: boolean,
	coinBoostLeft: number,
	luckBoostLeft: number,
	doomsdayActive: boolean,
	doomsdayTimeLeft: number,
}

export type StateSnapshot = {
	PlotIndex: number,
	Power: number,
	Coins: number,
	Gems: number,
	Rebirths: number,
	BestDistance: number,
	TotalThrows: number,
	PadLevel: number,
	PenSlots: number,
	StorageLimit: number,
	SpeedBoostOwned: boolean,
	TutorialDone: boolean,
	OwnedLures: { [string]: boolean },
	EquippedLure: string,
	OwnedTrails: { [string]: boolean },
	EquippedTrail: string,
	Pets: { PetRecord },
	PenPets: { string },
	Index: { [string]: boolean },
	ClaimedMilestones: { [string]: boolean },
	GiftsClaimed: number,
	DailyStreak: number,
	LastDailyClaim: number,
	TimeSlotsClaimed: { [string]: boolean },
	GroupClaimed: boolean,
	SessionSeconds: number,
	RedeemedCodes: { [string]: boolean },
	Stats: PlayerStats,
}

export type PlotPetPreview = {
	uid: string,
	petId: string,
	variant: string,
}

export type PlotSnapshot = {
	index: number,
	ownerUserId: number?,
	ownerName: string?,
	padLevel: number,
	penSlots: number,
	incomePerSec: number,
	penPets: { PlotPetPreview },
}

export type LaunchPayload = {
	ok: boolean,
	err: string?,
	distance: number,
	meter: number,
	quality: string,
	sweetSpot: boolean,
	zoneId: string,
	zoneName: string,
	zoneColor: Color3,
	lureId: string,
	lureColor: Color3,
	lureAccent: Color3,
	bonusCoins: number,
	newRecord: boolean?,
	newZoneName: string?,
	pet: CaughtPetInfo,
}

export type ApiResult = {
	ok: boolean,
	err: string?,
	msg: string?,
	[string]: any,
}

export type RemoteMap = {
	Folder: Folder,
	StateUpdated: RemoteEvent,
	PlotsUpdated: RemoteEvent,
	Notify: RemoteEvent,
	LaunchFX: RemoteEvent,
	TrainFX: RemoteEvent,
	PenIncomeFX: RemoteEvent,
	HUDNotify: RemoteEvent?,
	GetState: RemoteFunction,
	GetPlots: RemoteFunction,
	TeleportToPad: RemoteFunction,
	TeleportToLaunch: RemoteFunction,
	TrainPower: RemoteFunction,
	UpgradePad: RemoteFunction,
	LaunchToy: RemoteFunction,
	BuyLure: RemoteFunction,
	EquipLure: RemoteFunction,
	BuyTrail: RemoteFunction,
	EquipTrail: RemoteFunction,
	PlacePet: RemoteFunction,
	RemovePetFromPen: RemoteFunction,
	PlaceBestPets: RemoteFunction,
	ToggleLock: RemoteFunction,
	DeletePet: RemoteFunction,
	FusePets: RemoteFunction,
	BuyPenSlot: RemoteFunction,
	BuySpeedBoost: RemoteFunction,
	Rebirth: RemoteFunction,
	ClaimGift: RemoteFunction,
	ClaimDaily: RemoteFunction,
	RedeemCode: RemoteFunction,
	ClaimIndexMilestone: RemoteFunction,
	CompleteTutorial: RemoteFunction,
}

return nil
