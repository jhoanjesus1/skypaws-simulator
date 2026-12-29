--!strict
-- Persistent player data for Hero Eggs: Toss & Assemble.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pets = require(Shared:WaitForChild("Pets"))
local Lures = require(Shared:WaitForChild("Lures"))
local Trails = require(Shared:WaitForChild("Trails"))
local Format = require(Shared:WaitForChild("Format"))
local Gifts = require(Shared:WaitForChild("Gifts"))
local Types = require(Shared:WaitForChild("Types"))

local DataService = {}

local dataStore: DataStore? = nil
local storeChecked = false
local warnedNoStore = false

local sessions: { [number]: Types.PlayerData } = {}
local saveLocked: { [number]: boolean } = {}
local sessionSeconds: { [number]: number } = {}
local friendBoosts: { [number]: number } = {}
local plotByUserId: { [number]: number } = {}
local userIdByPlot: { [number]: number } = {}

local function retryAsync(fn: () -> any, attempts: number?): (boolean, any)
	local maxAttempts = attempts or 3
	local delaySec = 0.4
	local lastErr: any = "unknown"
	for i = 1, maxAttempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		if i < maxAttempts then
			task.wait(delaySec)
			delaySec *= 2
		end
	end
	return false, lastErr
end

function DataService.AssignPlot(userId: number): number
	local existing = plotByUserId[userId]
	if existing then
		return existing
	end
	for i = 1, #Config.Plots do
		if not userIdByPlot[i] then
			userIdByPlot[i] = userId
			plotByUserId[userId] = i
			return i
		end
	end
	return 1
end

function DataService.GetPlotIndex(userId: number): number?
	return plotByUserId[userId]
end

function DataService.ReleasePlot(userId: number): number?
	local idx = plotByUserId[userId]
	if idx then
		plotByUserId[userId] = nil
		if userIdByPlot[idx] == userId then
			userIdByPlot[idx] = nil
		end
	end
	return idx
end

function DataService.GetAllPlotsPayload(): { Types.PlotSnapshot }
	local list: { Types.PlotSnapshot } = {}
	for _, cfg in ipairs(Config.Plots) do
		local uid = userIdByPlot[cfg.index]
		local ownerName: string? = nil
		local pets: { Types.PlotPetPreview } = {}
		local income = 0
		local padLevel = 1
		local penSlots = Config.StartingPenSlots
		if uid then
			local p = Players:GetPlayerByUserId(uid)
			local d = sessions[uid]
			if p and d then
				ownerName = if p.DisplayName ~= "" then p.DisplayName else p.Name
				padLevel = d.PadLevel
				penSlots = d.PenSlots
				local byUid: { [string]: Types.PetRecord } = {}
				for _, rec in ipairs(d.Pets) do
					byUid[rec.uid] = rec
				end
				for _, pUid in ipairs(d.PenPets) do
					local rec = byUid[pUid]
					if rec then
						table.insert(pets, { uid = rec.uid, petId = rec.petId, variant = rec.variant })
					end
				end
				income = DataService.ComputeStats(p, d).incomePerSec
			end
		end
		table.insert(list, {
			index = cfg.index,
			ownerUserId = uid,
			ownerName = ownerName,
			padLevel = padLevel,
			penSlots = penSlots,
			incomePerSec = income,
			penPets = pets,
		})
	end
	return list
end

local function getDataStore(): DataStore?
	if storeChecked then
		return dataStore
	end
	storeChecked = true
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		dataStore = store :: DataStore
		return dataStore
	end
	if not warnedNoStore then
		warnedNoStore = true
		warn("[HeroEggs] DataStore unavailable (local unpublished place). Using temporary session saves.")
	end
	return nil
end

function DataService.NewPetRecord(petId: string, variantId: string): Types.PetRecord
	return {
		uid = HttpService:GenerateGUID(false),
		petId = petId,
		variant = variantId,
		locked = false,
	}
end

function DataService.DefaultData(): Types.PlayerData
	local starter = DataService.NewPetRecord("SpiderHero", "Normal")
	return {
		Power = Config.StartingPower,
		Coins = Config.StartingCoins,
		Gems = Config.StartingGems,
		Rebirths = 0,
		BestDistance = 0,
		TotalThrows = 0,
		PadLevel = 1,
		PenSlots = Config.StartingPenSlots,
		StorageLimit = Config.StartingStorage,
		SpeedBoostOwned = false,
		TutorialDone = false,
		OwnedLures = { WebEgg = true },
		EquippedLure = "WebEgg",
		OwnedTrails = { WebStreak = true },
		EquippedTrail = "WebStreak",
		Pets = { starter },
		PenPets = { starter.uid },
		Index = { [Format.IndexKey("SpiderHero", "Normal")] = true },
		ClaimedMilestones = {},
		UnlockedZones = { MidtownCity = true },
		FreeSpins = 0,
		GiftsClaimed = 0,
		DailyStreak = 0,
		LastDailyClaim = 0,
		TimeSlotsClaimed = {},
		GroupClaimed = false,
		RedeemedCodes = {},
		LuckBoostUntil = 0,
		CoinBoostUntil = 0,
		SaveVersion = Config.SchemaVersion,
	}
end

local function migrate(raw: any): Types.PlayerData
	local template: any = DataService.DefaultData()
	local target: any = if typeof(raw) == "table" then raw else template
	for k, v in pairs(template) do
		if target[k] == nil then
			if typeof(v) == "table" then
				target[k] = HttpService:JSONDecode(HttpService:JSONEncode(v))
			else
				target[k] = v
			end
		end
	end
	target.OwnedLures.WebEgg = true
	if not Lures.ById[target.EquippedLure] then
		target.EquippedLure = "WebEgg"
	end
	target.OwnedTrails.WebStreak = true
	if not Trails.ById[target.EquippedTrail] then
		target.EquippedTrail = "WebStreak"
	end
	target.StorageLimit = math.max(Config.StartingStorage, tonumber(target.StorageLimit) or Config.StartingStorage)
	target.PadLevel = math.clamp(math.floor(tonumber(target.PadLevel) or 1), 1, #Config.TrainPads)
	target.PenSlots = math.clamp(
		math.floor(tonumber(target.PenSlots) or Config.StartingPenSlots),
		Config.StartingPenSlots,
		Config.MaxPenSlots
	)
	target.SaveVersion = Config.SchemaVersion
	return target :: Types.PlayerData
end

function DataService.Load(player: Player): Types.PlayerData
	local store = getDataStore()
	local key = "player_" .. tostring(player.UserId)
	local loaded: any = nil
	saveLocked[player.UserId] = false

	if store then
		local ok, result = retryAsync(function()
			return store:GetAsync(key)
		end, 3)
		if ok then
			loaded = result
		else
			saveLocked[player.UserId] = true
			warn(
				"[HeroEggs] Load failed for "
					.. player.Name
					.. " ("
					.. tostring(result)
					.. "); saving locked this session."
			)
		end
	end

	local data = migrate(loaded)
	-- Validate hero records still exist in roster
	local keptPets: { Types.PetRecord } = {}
	for _, rec in ipairs(data.Pets) do
		if Pets.ById[rec.petId] then
			table.insert(keptPets, rec)
		end
	end
	if #keptPets == 0 then
		local starter = DataService.NewPetRecord("SpiderHero", "Normal")
		table.insert(keptPets, starter)
		data.Index[Format.IndexKey("SpiderHero", "Normal")] = true
	end
	data.Pets = keptPets

	local validUids: { [string]: boolean } = {}
	for _, p in ipairs(data.Pets) do
		validUids[p.uid] = true
	end
	local cleanPen: { string } = {}
	local seenPen: { [string]: boolean } = {}
	for _, uid in ipairs(data.PenPets) do
		if validUids[uid] and not seenPen[uid] and #cleanPen < data.PenSlots then
			seenPen[uid] = true
			table.insert(cleanPen, uid)
		end
	end
	data.PenPets = cleanPen

	sessions[player.UserId] = data
	sessionSeconds[player.UserId] = 0
	friendBoosts[player.UserId] = 0
	return data
end

function DataService.Get(player: Player): Types.PlayerData?
	return sessions[player.UserId]
end

function DataService.AddSessionTime(userId: number, dt: number)
	sessionSeconds[userId] = (sessionSeconds[userId] or 0) + dt
end

function DataService.GetSessionTime(userId: number): number
	return sessionSeconds[userId] or 0
end

function DataService.SetFriendBoost(userId: number, pct: number)
	friendBoosts[userId] = pct
end

function DataService.GetFriendBoost(userId: number): number
	return friendBoosts[userId] or 0
end

function DataService.Save(player: Player): boolean
	local data = sessions[player.UserId]
	if not data or saveLocked[player.UserId] then
		return false
	end
	local store = getDataStore()
	if not store then
		return false
	end
	local snapshot = HttpService:JSONDecode(HttpService:JSONEncode(data))
	local ok, err = retryAsync(function()
		return store:UpdateAsync("player_" .. tostring(player.UserId), function(_old: any)
			return snapshot
		end)
	end, 3)
	if not ok then
		warn("[HeroEggs] Save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

function DataService.Unload(player: Player)
	DataService.Save(player)
	sessions[player.UserId] = nil
	saveLocked[player.UserId] = nil
	sessionSeconds[player.UserId] = nil
	friendBoosts[player.UserId] = nil
end

function DataService.GetPetIncome(petRecord: Types.PetRecord): number
	local def = Pets.ById[petRecord.petId]
	if not def then
		return 1
	end
	local v = Config.Variants[petRecord.variant] or Config.Variants.Normal
	return def.income * v.multiplier
end

function DataService.ComputeStats(player: Player, data: Types.PlayerData): Types.PlayerStats
	local now = os.time()
	local indexCount = 0
	for _, flag in pairs(data.Index) do
		if flag then
			indexCount += 1
		end
	end

	local mCoin = 0
	local mLuck = 0
	for _, m in ipairs(Config.IndexMilestones) do
		if data.ClaimedMilestones[tostring(m.count)] then
			mCoin += m.coinBonus
			mLuck += m.luckBonus
		end
	end

	local byUid: { [string]: Types.PetRecord } = {}
	for _, p in ipairs(data.Pets) do
		byUid[p.uid] = p
	end

	local rawIncomePerSec = 0
	for _, uid in ipairs(data.PenPets) do
		local rec = byUid[uid]
		if rec then
			rawIncomePerSec += DataService.GetPetIncome(rec)
		end
	end

	local lure = Lures.ById[data.EquippedLure] or Lures.List[1]
	local trail = Trails.ById[data.EquippedTrail] or Trails.List[1]
	local rebirthPct = Config.GetRebirthBonusPercent(data.Rebirths)
	local friendPct = DataService.GetFriendBoost(player.UserId)

	local coinPotionActive = data.CoinBoostUntil > now
	local luckPotionActive = data.LuckBoostUntil > now

	local cycle = now % Config.DoomsdayInterval
	local doomsdayActive = cycle < Config.DoomsdayDuration
	local doomsdayTimeLeft = if doomsdayActive
		then (Config.DoomsdayDuration - cycle)
		else (Config.DoomsdayInterval - cycle)
	local doomsdayMult = if doomsdayActive then 2.0 else 1.0

	local globalMult = (1 + rebirthPct / 100) * (1 + friendPct / 100)
	local coinMult = globalMult * lure.coinMult * (1 + mCoin) * (if coinPotionActive then 2.0 else 1.0) * doomsdayMult
	local powerMult = globalMult * trail.powerMult * (if data.SpeedBoostOwned then 2.0 else 1.0)
	local luckMult = lure.luckMult
		* (1 + rebirthPct / 150)
		* (1 + mLuck)
		* (if luckPotionActive then 2.0 else 1.0)
		* doomsdayMult
	local walkSpeed = Config.StartingWalkSpeed + trail.speedBonus

	local incomePerSec = rawIncomePerSec * coinMult
	local elapsed = DataService.GetSessionTime(player.UserId)
	local totalUnlocked = math.floor(elapsed / Gifts.IntervalSeconds)
	local giftsReady = math.max(0, totalUnlocked - data.GiftsClaimed)
	local nextUnlockAt = (math.max(data.GiftsClaimed, totalUnlocked) + 1) * Gifts.IntervalSeconds
	local nextGiftSec = if giftsReady > 0 then 0 else math.max(0, math.ceil(nextUnlockAt - elapsed))

	return {
		rank = Config.GetRankName(data.Rebirths),
		nextRank = Config.GetRankName(data.Rebirths + 1),
		rebirthCostPower = Config.GetRebirthCostPower(data.Rebirths),
		rebirthBonusPct = rebirthPct,
		nextRebirthBonusPct = Config.GetRebirthBonusPercent(data.Rebirths + 1),
		rebirthGemReward = Config.GetRebirthGemReward(data.Rebirths),
		friendBoostPct = friendPct,
		incomePerSec = incomePerSec,
		coinMult = coinMult,
		powerMult = powerMult,
		luckMult = luckMult,
		walkSpeed = walkSpeed,
		indexCount = indexCount,
		indexTotal = Pets.TotalIndexEntries(),
		giftsReady = giftsReady,
		nextGiftSec = nextGiftSec,
		nextGiftTier = data.GiftsClaimed + 1,
		dailyReady = (now - data.LastDailyClaim) >= 20 * 3600,
		coinBoostLeft = math.max(0, data.CoinBoostUntil - now),
		luckBoostLeft = math.max(0, data.LuckBoostUntil - now),
		doomsdayActive = doomsdayActive,
		doomsdayTimeLeft = doomsdayTimeLeft,
	}
end

function DataService.BuildSnapshot(player: Player): Types.StateSnapshot?
	local data = sessions[player.UserId]
	if not data then
		return nil
	end
	return {
		PlotIndex = DataService.GetPlotIndex(player.UserId) or 1,
		Power = data.Power,
		Coins = data.Coins,
		Gems = data.Gems,
		Rebirths = data.Rebirths,
		BestDistance = data.BestDistance,
		TotalThrows = data.TotalThrows,
		PadLevel = data.PadLevel,
		PenSlots = data.PenSlots,
		StorageLimit = data.StorageLimit,
		SpeedBoostOwned = data.SpeedBoostOwned,
		TutorialDone = data.TutorialDone,
		OwnedLures = data.OwnedLures,
		EquippedLure = data.EquippedLure,
		OwnedTrails = data.OwnedTrails,
		EquippedTrail = data.EquippedTrail,
		Pets = data.Pets,
		PenPets = data.PenPets,
		Index = data.Index,
		ClaimedMilestones = data.ClaimedMilestones,
		GiftsClaimed = data.GiftsClaimed,
		DailyStreak = data.DailyStreak,
		LastDailyClaim = data.LastDailyClaim,
		TimeSlotsClaimed = data.TimeSlotsClaimed,
		GroupClaimed = data.GroupClaimed,
		SessionSeconds = DataService.GetSessionTime(player.UserId),
		RedeemedCodes = data.RedeemedCodes,
		Stats = DataService.ComputeStats(player, data),
	}
end

function DataService.StartAutoSave()
	task.spawn(function()
		while true do
			task.wait(Config.AutoSaveInterval)
			for _, player in ipairs(Players:GetPlayers()) do
				if sessions[player.UserId] then
					DataService.Save(player)
				end
			end
		end
	end)
	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			if sessions[player.UserId] then
				task.spawn(DataService.Save, player)
			end
		end
		task.wait(2.5)
	end)
end

return DataService
