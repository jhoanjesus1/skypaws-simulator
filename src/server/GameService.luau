--!strict
-- Authoritative gameplay service for Hero Eggs: Toss & Assemble.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pets = require(Shared:WaitForChild("Pets"))
local Lures = require(Shared:WaitForChild("Lures"))
local Trails = require(Shared:WaitForChild("Trails"))
local Zones = require(Shared:WaitForChild("Zones"))
local Gifts = require(Shared:WaitForChild("Gifts"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))
local HUDConfig = require(ReplicatedStorage:WaitForChild("HUDConfig"))

local DataService = require(script.Parent.DataService)

local GameService = {}

local rng = Random.new()
local lastTrain: { [number]: number } = {}
local lastLaunch: { [number]: number } = {}
local lastAction: { [number]: number } = {}
local remotesRef: Types.RemoteMap? = nil

function GameService.Init(remotes: Types.RemoteMap)
	remotesRef = remotes
end

local function allowAction(userId: number, cooldown: number?): boolean
	local now = os.clock()
	local cd = cooldown or Config.ActionCooldown
	local prev = lastAction[userId]
	if prev and (now - prev) < cd then
		return false
	end
	lastAction[userId] = now
	return true
end

local function getWeakestRemovableIndex(data: Types.PlayerData): number?
	local inPen: { [string]: boolean } = {}
	for _, uid in ipairs(data.PenPets) do
		inPen[uid] = true
	end
	local worstIdx: number? = nil
	local worstIncome = math.huge
	for i, rec in ipairs(data.Pets) do
		if not rec.locked and not inPen[rec.uid] then
			local inc = DataService.GetPetIncome(rec)
			if inc < worstIncome then
				worstIncome = inc
				worstIdx = i
			end
		end
	end
	return worstIdx
end

local function grantPet(
	data: Types.PlayerData,
	petId: string,
	variantId: string,
	replaceWeakest: boolean?
): Types.CaughtPetInfo
	local def = Pets.ById[petId] or Pets.List[1]
	local rec = DataService.NewPetRecord(def.id, variantId)
	if #data.Pets >= data.StorageLimit and replaceWeakest then
		local dropIdx = getWeakestRemovableIndex(data)
		if dropIdx then
			table.remove(data.Pets, dropIdx)
		end
	end
	table.insert(data.Pets, rec)
	local key = Format.IndexKey(def.id, variantId)
	local isNew = not data.Index[key]
	data.Index[key] = true
	if #data.PenPets < data.PenSlots then
		table.insert(data.PenPets, rec.uid)
	end
	return {
		uid = rec.uid,
		petId = def.id,
		name = def.name,
		rarity = def.rarity,
		variant = variantId,
		income = DataService.GetPetIncome(rec),
		isNew = isNew,
	}
end

local function pickRandomPetByMinRarity(minRarity: string): Types.PetDef
	local minIdx = table.find(Config.RarityOrder, minRarity) or 1
	local pool: { Types.PetDef } = {}
	for _, p in ipairs(Pets.List) do
		local rIdx = table.find(Config.RarityOrder, p.rarity) or 1
		if rIdx >= minIdx then
			table.insert(pool, p)
		end
	end
	return if #pool > 0 then pool[rng:NextInteger(1, #pool)] else Pets.List[1]
end

local function rollPetFromZone(
	zoneId: string,
	luckMult: number,
	depthRatio: number,
	isSweetSpot: boolean,
	isPerfect: boolean,
	doomsdayActive: boolean
): Types.PetDef
	local pool = Pets.ByZone[zoneId] or Pets.ByZone.MidtownCity
	local boost = math.clamp((luckMult - 1) * 0.35 + depthRatio * 1.4, 0, 5.0)
	local weights: { number } = {}
	local total = 0
	for i, def in ipairs(pool) do
		local w = def.weight
		if def.rarity == "Secret" then
			local secretBonus = 1
				+ (if isSweetSpot then 0.45 else 0)
				+ (if isPerfect then 0.55 else 0)
				+ (if doomsdayActive then 0.85 else 0)
			w *= secretBonus
		elseif i == 2 then
			w *= (1 + boost * 0.55)
		elseif i >= 3 then
			w *= (1 + boost * 1.25)
		end
		weights[i] = w
		total += w
	end
	local pick = rng:NextNumber(0, total)
	local acc = 0
	for i, def in ipairs(pool) do
		acc += weights[i]
		if pick <= acc then
			return def
		end
	end
	return pool[#pool]
end

local function rollVariant(luckMult: number, depthRatio: number): string
	local roll = rng:NextNumber()
	local m = math.clamp(luckMult * (1 + depthRatio * 0.45), 1, 8.0)
	local rc = Config.VariantHatchChances.Rainbow * m
	local sc = Config.VariantHatchChances.Shiny * m
	local gc = Config.VariantHatchChances.Golden * (1 + (m - 1) * 0.5)
	if roll < rc then
		return "Rainbow"
	elseif roll < rc + sc then
		return "Shiny"
	elseif roll < rc + sc + gc then
		return "Golden"
	end
	return "Normal"
end

function GameService.ApplyCharacterStats(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local stats = DataService.ComputeStats(player, data)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = stats.walkSpeed
	end
end

function GameService.RefreshFriendBoosts()
	local list = Players:GetPlayers()
	for _, p in ipairs(list) do
		local count = 0
		for _, other in ipairs(list) do
			if other ~= p then
				local ok, isFriend = pcall(function()
					return p:IsFriendsWithAsync(other.UserId)
				end)
				if ok and isFriend then
					count += 1
				end
			end
		end
		DataService.SetFriendBoost(p.UserId, math.min(100, count * 10))
	end
end

function GameService.TeleportToPad(player: Player): Types.ApiResult
	if not allowAction(player.UserId, 0.35) then
		return { ok = false, err = "Too fast!" }
	end
	local plotIdx = DataService.GetPlotIndex(player.UserId) or 1
	local cfg = Config.Plots[plotIdx] or Config.Plots[1]
	local pos = cfg.center + cfg.pullUpOffset
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3.6, 0))
	end
	return { ok = true, padPos = pos, plotIndex = cfg.index }
end

function GameService.TeleportToLaunch(player: Player): Types.ApiResult
	if not allowAction(player.UserId, 0.35) then
		return { ok = false, err = "Too fast!" }
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.lookAt(
			Config.LaunchPadPos + Vector3.new(0, 3.8, 3.5),
			Config.LaunchPadPos + Vector3.new(0, 3.8, -30)
		)
	end
	return { ok = true, launchPos = Config.LaunchPadPos }
end

function GameService.TrainPower(player: Player, workoutKind: string?): Types.ApiResult
	local data = DataService.Get(player)
	if not data then
		return { ok = false, err = "Data not ready." }
	end
	local plotIdx = DataService.GetPlotIndex(player.UserId) or 1
	local cfg = Config.Plots[plotIdx] or Config.Plots[1]
	local pullPos = cfg.center + cfg.pullUpOffset
	local pushPos = cfg.center + cfg.pushUpOffset
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return { ok = false, err = "Character not ready." }
	end
	local dPull = (hrp.Position - pullPos).Magnitude
	local dPush = (hrp.Position - pushPos).Magnitude
	if math.min(dPull, dPush) > Config.TrainMaxDistance then
		return { ok = false, err = "Stand at your Gym (Plot #" .. tostring(cfg.index) .. ") to work out!" }
	end

	local kind = if workoutKind == "PushUp" or workoutKind == "PullUp"
		then workoutKind
		elseif dPush < dPull then "PushUp"
		else "PullUp"

	local now = os.clock()
	local cd = if data.SpeedBoostOwned then Config.TrainCooldown * 0.5 else Config.TrainCooldown
	local prev = lastTrain[player.UserId]
	if prev and (now - prev) < cd then
		return { ok = false, err = "cooldown" }
	end
	lastTrain[player.UserId] = now

	local pad = Config.TrainPads[data.PadLevel] or Config.TrainPads[1]
	local stats = DataService.ComputeStats(player, data)
	local gain = math.max(1, math.floor(pad.powerGain * stats.powerMult + 0.5))
	data.Power += gain
	local remotes = remotesRef
	if remotes then
		remotes.TrainFX:FireClient(player, gain, kind)
	end
	return { ok = true, gain = gain, power = data.Power, kind = kind }
end

function GameService.UpgradePad(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false, err = "Data not ready." }
	end
	local nextPad = Config.TrainPads[data.PadLevel + 1]
	if not nextPad then
		return { ok = false, err = "Gym is MAX level!" }
	end
	if data.Coins < nextPad.cost then
		return { ok = false, err = "Need " .. Format.Number(nextPad.cost) .. " Cash!" }
	end
	data.Coins -= nextPad.cost
	data.PadLevel += 1
	return { ok = true, pad = nextPad, msg = "Upgraded to " .. nextPad.name .. "!" }
end

function GameService.LaunchToy(player: Player, meterValue: number): Types.ApiResult
	if not Format.IsFiniteNumber(meterValue) then
		return { ok = false, err = "Invalid meter." }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false, err = "Data not ready." }
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if
		not hrp
		or not hrp:IsA("BasePart")
		or (hrp.Position - Config.LaunchPadPos).Magnitude > Config.LaunchMaxDistance
	then
		return { ok = false, err = "Walk to the Egg Launch Zone!" }
	end
	local now = os.clock()
	local cd = if data.SpeedBoostOwned then Config.LaunchCooldown * 0.65 else Config.LaunchCooldown
	local prev = lastLaunch[player.UserId]
	if prev and (now - prev) < cd then
		return { ok = false, err = "Wait for egg to hatch!" }
	end
	lastLaunch[player.UserId] = now

	local clampedMeter = math.clamp(meterValue, 0, Config.MeterMax)
	local isPerfect = clampedMeter >= Config.PerfectThreshold
	local isGreat = (not isPerfect) and clampedMeter >= Config.GreatThreshold
	local quality = if isPerfect then "PERFECT!" elseif isGreat then "GREAT!" else "GOOD"
	local meterMult = if isPerfect then 1.35 elseif isGreat then 1.15 else (0.78 + 0.018 * clampedMeter)

	local egg = Lures.ById[data.EquippedLure] or Lures.List[1]
	local stats = DataService.ComputeStats(player, data)
	local rawDist = Config.BaseThrowDistance + math.sqrt(math.max(0, data.Power)) * 14.5 + egg.distBonus
	local distance = math.floor(math.clamp(rawDist * meterMult, 20, 975))

	local prevBest = data.BestDistance
	local newRecord = false
	if distance > data.BestDistance then
		data.BestDistance = distance
		if prevBest >= 50 then
			newRecord = true
			data.Gems += Config.NewRecordGemBonus
		end
	end
	data.TotalThrows += 1

	local zone, depthRatio = Zones.GetByDistance(distance)
	local newZoneName: string? = nil
	if not data.UnlockedZones[zone.id] then
		data.UnlockedZones[zone.id] = true
		data.Gems += Config.NewZoneGemBonus
		newZoneName = zone.name
	end
	local isSweetSpot = depthRatio >= 0.66
	local effectiveLuck = stats.luckMult * (if isPerfect then 1.25 else 1.0)

	local heroDef = rollPetFromZone(zone.id, effectiveLuck, depthRatio, isSweetSpot, isPerfect, stats.doomsdayActive)
	local variantId = rollVariant(effectiveLuck, depthRatio)
	local replaced = #data.Pets >= data.StorageLimit
	local caught = grantPet(data, heroDef.id, variantId, true)

	local bonusCoins =
		math.max(5, math.floor(zone.baseCoinRate * 14 * stats.coinMult * (if isPerfect then 1.4 else 1.0)))
	data.Coins += bonusCoins

	local payload: Types.LaunchPayload = {
		ok = true,
		distance = distance,
		meter = clampedMeter,
		quality = quality,
		sweetSpot = isSweetSpot,
		zoneId = zone.id,
		zoneName = zone.name,
		zoneColor = zone.accentColor,
		lureId = egg.id,
		lureColor = egg.color,
		lureAccent = egg.accent,
		bonusCoins = bonusCoins,
		newRecord = newRecord,
		newZoneName = newZoneName,
		pet = caught,
	}

	local remotes = remotesRef
	if remotes then
		remotes.LaunchFX:FireClient(player, payload)
		if replaced then
			remotes.Notify:FireClient(player, "Roster full! Auto-released weakest unlocked hero.")
		end
	end
	return payload :: any
end

function GameService.CompleteTutorial(player: Player): Types.ApiResult
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	if data.TutorialDone then
		return { ok = true, already = true }
	end
	data.TutorialDone = true
	data.Coins += Config.TutorialRewardCoins
	data.Gems += Config.TutorialRewardGems
	return {
		ok = true,
		msg = "Tutorial complete! +" .. tostring(Config.TutorialRewardCoins) .. " Cash & +" .. tostring(
			Config.TutorialRewardGems
		) .. " Gems!",
	}
end

function GameService.BuyLure(player: Player, lureId: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	local egg = Lures.ById[lureId]
	if not data or not egg then
		return { ok = false, err = "Unknown egg." }
	end
	if data.OwnedLures[lureId] then
		data.EquippedLure = lureId
		return { ok = true, equipped = lureId }
	end
	if data.Coins < egg.cost then
		return { ok = false, err = "Need " .. Format.Number(egg.cost) .. " Cash!" }
	end
	data.Coins -= egg.cost
	data.OwnedLures[lureId] = true
	data.EquippedLure = lureId
	return { ok = true, equipped = lureId, name = egg.name }
end

function GameService.EquipLure(player: Player, lureId: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data or not data.OwnedLures[lureId] then
		return { ok = false, err = "Buy this egg first!" }
	end
	data.EquippedLure = lureId
	return { ok = true }
end

function GameService.BuyTrail(player: Player, trailId: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	local tr = Trails.ById[trailId]
	if not data or not tr then
		return { ok = false, err = "Unknown trail." }
	end
	if data.OwnedTrails[trailId] then
		data.EquippedTrail = trailId
		GameService.ApplyCharacterStats(player)
		return { ok = true, equipped = trailId }
	end
	local bal = if tr.currency == "Gems" then data.Gems else data.Coins
	if bal < tr.cost then
		return { ok = false, err = "Need " .. Format.Number(tr.cost) .. " " .. tr.currency .. "!" }
	end
	if tr.currency == "Gems" then
		data.Gems -= tr.cost
	else
		data.Coins -= tr.cost
	end
	data.OwnedTrails[trailId] = true
	data.EquippedTrail = trailId
	GameService.ApplyCharacterStats(player)
	return { ok = true, equipped = trailId, name = tr.name }
end

function GameService.EquipTrail(player: Player, trailId: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data or not data.OwnedTrails[trailId] then
		return { ok = false, err = "Buy this trail first!" }
	end
	data.EquippedTrail = trailId
	GameService.ApplyCharacterStats(player)
	return { ok = true }
end

local function findPetIndex(data: Types.PlayerData, uid: string): number?
	for i, p in ipairs(data.Pets) do
		if p.uid == uid then
			return i
		end
	end
	return nil
end

local function isInPen(data: Types.PlayerData, uid: string): boolean
	for _, eq in ipairs(data.PenPets) do
		if eq == uid then
			return true
		end
	end
	return false
end

local function removeFromPen(data: Types.PlayerData, uid: string)
	for i = #data.PenPets, 1, -1 do
		if data.PenPets[i] == uid then
			table.remove(data.PenPets, i)
		end
	end
end

function GameService.PlacePet(player: Player, uid: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data or not findPetIndex(data, uid) then
		return { ok = false, err = "Hero not found." }
	end
	if isInPen(data, uid) then
		return { ok = true }
	end
	if #data.PenPets >= data.PenSlots then
		return { ok = false, err = "Base is full! Buy another slot!" }
	end
	table.insert(data.PenPets, uid)
	return { ok = true }
end

function GameService.RemovePetFromPen(player: Player, uid: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	removeFromPen(data, uid)
	return { ok = true }
end

function GameService.PlaceBestPets(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	local sorted = table.clone(data.Pets)
	table.sort(sorted, function(a, b)
		local ia = DataService.GetPetIncome(a)
		local ib = DataService.GetPetIncome(b)
		if ia == ib then
			return a.uid < b.uid
		end
		return ia > ib
	end)
	data.PenPets = {}
	for i = 1, math.min(data.PenSlots, #sorted) do
		table.insert(data.PenPets, sorted[i].uid)
	end
	return { ok = true }
end

function GameService.ToggleLock(player: Player, uid: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	local idx = if data then findPetIndex(data, uid) else nil
	if not data or not idx then
		return { ok = false }
	end
	data.Pets[idx].locked = not data.Pets[idx].locked
	return { ok = true, locked = data.Pets[idx].locked }
end

function GameService.DeletePet(player: Player, uid: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	local idx = if data then findPetIndex(data, uid) else nil
	if not data or not idx then
		return { ok = false }
	end
	if data.Pets[idx].locked then
		return { ok = false, err = "Unlock hero first!" }
	end
	if #data.Pets <= 1 then
		return { ok = false, err = "Keep at least 1 hero!" }
	end
	removeFromPen(data, uid)
	table.remove(data.Pets, idx)
	return { ok = true }
end

function GameService.FusePets(player: Player, petId: string, variantId: string): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	local vInfo = Config.Variants[variantId]
	if not data or not vInfo or not vInfo.nextVariant then
		return { ok = false, err = "Already max tier!" }
	end
	local cands: { Types.PetRecord } = {}
	for _, p in ipairs(data.Pets) do
		if p.petId == petId and p.variant == variantId and not p.locked then
			table.insert(cands, p)
		end
	end
	table.sort(cands, function(a, b)
		return (if isInPen(data, a.uid) then 1 else 0) < (if isInPen(data, b.uid) then 1 else 0)
	end)
	if #cands < vInfo.fuseRequired then
		return { ok = false, err = "Need 3 unlocked copies!" }
	end
	local killSet: { [string]: boolean } = {}
	for i = 1, vInfo.fuseRequired do
		killSet[cands[i].uid] = true
		removeFromPen(data, cands[i].uid)
	end
	for i = #data.Pets, 1, -1 do
		if killSet[data.Pets[i].uid] then
			table.remove(data.Pets, i)
		end
	end
	local fused = grantPet(data, petId, vInfo.nextVariant)
	return { ok = true, pet = fused }
end

function GameService.BuyPenSlot(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	if data.PenSlots >= Config.MaxPenSlots then
		return { ok = false, err = "Base already MAX size!" }
	end
	local cost = Config.GetPenSlotCost(data.PenSlots)
	if data.Coins < cost then
		return { ok = false, err = "Need " .. Format.Number(cost) .. " Cash!" }
	end
	data.Coins -= cost
	data.PenSlots += 1
	return { ok = true, penSlots = data.PenSlots }
end

function GameService.BuySpeedBoost(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	if data.SpeedBoostOwned then
		return { ok = true, already = true }
	end
	if data.Gems < Config.SpeedBoostGemCost then
		return { ok = false, err = "Need " .. tostring(Config.SpeedBoostGemCost) .. " Gems!" }
	end
	data.Gems -= Config.SpeedBoostGemCost
	data.SpeedBoostOwned = true
	return { ok = true }
end

function GameService.Rebirth(player: Player, useGemsBoost: boolean?): Types.ApiResult
	if not allowAction(player.UserId, 0.35) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	if useGemsBoost then
		if data.Gems < Config.GemRebirthSkipCost then
			return { ok = false, err = "Need " .. tostring(Config.GemRebirthSkipCost) .. " Gems!" }
		end
		data.Gems -= Config.GemRebirthSkipCost
	else
		local cost = Config.GetRebirthCostPower(data.Rebirths)
		if data.Power < cost then
			return { ok = false, err = "Need " .. Format.Number(cost) .. " Power!" }
		end
	end
	local gemReward = Config.GetRebirthGemReward(data.Rebirths)
	data.Power = 0
	data.Coins = Config.StartingCoins
	data.Gems += gemReward
	data.Rebirths += 1
	return { ok = true, rebirths = data.Rebirths, rank = Config.GetRankName(data.Rebirths), gemReward = gemReward }
end

function GameService.ClaimGift(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	local stats = DataService.ComputeStats(player, data)
	if stats.giftsReady <= 0 then
		return { ok = false, err = "Next gift in " .. Format.Duration(stats.nextGiftSec) .. "!" }
	end
	local tier = data.GiftsClaimed + 1
	local gift = Gifts.GetTier(tier)
	data.GiftsClaimed = tier
	data.TimeSlotsClaimed[tostring(tier)] = true
	local now = os.time()
	data.Coins += gift.coins
	data.Gems += gift.gems
	data.Power += gift.power
	if gift.luckSec then
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + gift.luckSec
	end
	if gift.coinSec then
		data.CoinBoostUntil = math.max(data.CoinBoostUntil, now) + gift.coinSec
	end
	local petReward: Types.CaughtPetInfo? = nil
	if gift.petVariant then
		local minRar = if gift.petVariant == "Rainbow"
			then "Epic"
			elseif gift.petVariant == "Shiny" then "Rare"
			else "Uncommon"
		local def = pickRandomPetByMinRarity(minRar)
		petReward = grantPet(data, def.id, gift.petVariant, true)
	end
	return { ok = true, gift = gift, pet = petReward, msg = "Claimed: " .. gift.title .. "!" }
end

function GameService.ClaimDaily(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, err = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	local now = os.time()
	if (now - data.LastDailyClaim) < 20 * 3600 then
		return { ok = false, err = "Come back tomorrow for your next Daily!" }
	end
	local nextDay = (data.DailyStreak % #Config.DailyRewards) + 1
	local rew = Config.DailyRewards[nextDay]
	data.DailyStreak = nextDay
	data.LastDailyClaim = now
	data.Coins += rew.coins
	data.Gems += rew.gems
	data.Power += rew.power
	if rew.luckSec then
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + rew.luckSec
	end
	if rew.coinSec then
		data.CoinBoostUntil = math.max(data.CoinBoostUntil, now) + rew.coinSec
	end
	local petReward: Types.CaughtPetInfo? = nil
	if rew.petVariant then
		local def = pickRandomPetByMinRarity(if rew.petVariant == "Shiny" then "Epic" else "Rare")
		petReward = grantPet(data, def.id, rew.petVariant, true)
	end
	return {
		ok = true,
		day = nextDay,
		reward = rew,
		pet = petReward,
		msg = "Day " .. tostring(nextDay) .. ": " .. rew.label,
	}
end

function GameService.RedeemCode(player: Player, rawCode: string): Types.ApiResult
	if not allowAction(player.UserId, 0.35) then
		return { ok = false, err = "Slow down!" }
	end
	if #rawCode > 32 then
		return { ok = false, err = "Code too long." }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	local code = string.upper((string.gsub(rawCode, "%s+", "")))
	local reward = Config.Codes[code]
	if not reward then
		return { ok = false, err = "Invalid code! Try: AVENGERS, HEROES, STARK, WAKANDA" }
	end
	if data.RedeemedCodes[code] then
		return { ok = false, err = "Code already redeemed!" }
	end
	data.RedeemedCodes[code] = true
	local now = os.time()
	data.Coins += reward.coins
	data.Gems += reward.gems
	data.Power += reward.power
	if reward.luckSec then
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + reward.luckSec
	end
	if reward.coinSec then
		data.CoinBoostUntil = math.max(data.CoinBoostUntil, now) + reward.coinSec
	end
	local petReward: Types.CaughtPetInfo? = nil
	if reward.petVariant then
		local def = pickRandomPetByMinRarity("Rare")
		petReward = grantPet(data, def.id, reward.petVariant, true)
	end
	return { ok = true, code = code, label = reward.label, pet = petReward }
end

function GameService.ClaimIndexMilestone(player: Player, targetCount: number): Types.ApiResult
	if not allowAction(player.UserId) or not Format.IsFiniteNumber(targetCount) then
		return { ok = false, err = "Invalid request." }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false }
	end
	local rounded = math.floor(targetCount)
	local key = tostring(rounded)
	if data.ClaimedMilestones[key] then
		return { ok = false, err = "Already claimed!" }
	end
	local ms: Types.MilestoneDef? = nil
	for _, m in ipairs(Config.IndexMilestones) do
		if m.count == rounded then
			ms = m
			break
		end
	end
	if not ms then
		return { ok = false, err = "Invalid milestone." }
	end
	local stats = DataService.ComputeStats(player, data)
	if stats.indexCount < ms.count then
		return { ok = false, err = "Unlock " .. tostring(ms.count) .. " heroes first!" }
	end
	data.ClaimedMilestones[key] = true
	data.Gems += ms.gems
	return { ok = true, milestone = ms }
end

function GameService.ClaimHUDTime(player: Player, index: number): Types.ApiResult
	if not allowAction(player.UserId) or not Format.IsFiniteNumber(index) then
		return { ok = false, msg = "Invalid request." }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false, msg = "Data not ready!" }
	end
	local idx = math.floor(index)
	local rew = HUDConfig.Time[idx]
	if not rew then
		return { ok = false, msg = "Invalid reward." }
	end
	if data.TimeSlotsClaimed[tostring(idx)] then
		return { ok = false, msg = "Already claimed!" }
	end
	local played = DataService.GetSessionTime(player.UserId)
	if played < rew.At then
		return { ok = false, msg = "Keep playing to unlock!" }
	end
	data.TimeSlotsClaimed[tostring(idx)] = true
	data.GiftsClaimed = math.max(data.GiftsClaimed, idx)
	local now = os.time()
	data.Coins += rew.Coins
	data.Power += rew.Power
	data.Gems += rew.Gems
	local ls = rew.LuckSec
	if ls then
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + ls
	end
	local cs = rew.CoinSec
	if cs then
		data.CoinBoostUntil = math.max(data.CoinBoostUntil, now) + cs
	end
	local pv = rew.PetVariant
	if pv then
		local minRar = if pv == "Rainbow" then "Epic" elseif pv == "Shiny" then "Rare" else "Uncommon"
		local def = pickRandomPetByMinRarity(minRar)
		grantPet(data, def.id, pv, true)
	end
	return { ok = true, msg = "Claimed: " .. rew.Label }
end

function GameService.ClaimHUDDaily(player: Player, index: number): Types.ApiResult
	if not allowAction(player.UserId) or not Format.IsFiniteNumber(index) then
		return { ok = false, msg = "Invalid request." }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false, msg = "Data not ready!" }
	end
	local day = (data.DailyStreak % 7) + 1
	if math.floor(index) ~= day then
		return { ok = false, msg = "Claim Day " .. tostring(day) .. " first!" }
	end
	local now = os.time()
	if (now - data.LastDailyClaim) < 20 * 3600 then
		return { ok = false, msg = "Daily reward not ready yet!" }
	end
	local rew = HUDConfig.Daily[day]
	if not rew then
		return { ok = false, msg = "Invalid daily reward." }
	end
	data.DailyStreak = day
	data.LastDailyClaim = now
	data.Coins += rew.Coins
	data.Gems += rew.Gems
	data.Power += rew.Power
	local ls = rew.LuckSec
	if ls then
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + ls
	end
	local cs = rew.CoinSec
	if cs then
		data.CoinBoostUntil = math.max(data.CoinBoostUntil, now) + cs
	end
	local pv = rew.PetVariant
	if pv then
		local def = pickRandomPetByMinRarity(if pv == "Shiny" then "Epic" else "Rare")
		grantPet(data, def.id, pv, true)
	end
	return { ok = true, msg = "Day " .. tostring(day) .. ": " .. rew.Label }
end

function GameService.ClaimHUDGroup(player: Player): Types.ApiResult
	if not allowAction(player.UserId) then
		return { ok = false, msg = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false, msg = "Data not ready!" }
	end
	if data.GroupClaimed then
		return { ok = false, msg = "Already claimed!" }
	end
	if HUDConfig.GroupId ~= 0 then
		local ok, inGroup = pcall(function()
			return player:IsInGroupAsync(HUDConfig.GroupId)
		end)
		if not (ok and inGroup) then
			return { ok = false, needJoin = true, msg = "Join the community first!" }
		end
	end
	data.GroupClaimed = true
	data.Coins += 500
	data.Gems += 25
	return { ok = true, msg = "Community bonus: +500 Cash & +25 Gems!" }
end

local CASH_AMOUNTS: { [string]: number } = {
	Cash24K = 24000,
	Cash100K = 100000,
	Cash200K = 200000,
	Cash800K = 800000,
	Cash4M = 4000000,
	Cash8M = 8000000,
}

function GameService.BuyHUDProduct(player: Player, key: string): Types.ApiResult
	if not allowAction(player.UserId, 0.25) then
		return { ok = false, msg = "Slow down!" }
	end
	local data = DataService.Get(player)
	local product = HUDConfig.Products[key]
	if not data or not product then
		return { ok = false, msg = "Item unavailable!" }
	end
	if product.Kind == "Pass" and player:GetAttribute("Pass_" .. key) == true then
		if key == "Teleporter" then
			GameService.TeleportToLaunch(player)
			return { ok = true, msg = "Teleported to Egg Launch Zone!" }
		end
		return { ok = true, msg = product.Label .. " already owned!" }
	end
	local currency = product.InGameCurrency or "Gems"
	local cost = product.InGameCost or 50
	local bal = if currency == "Gems" then data.Gems else data.Coins
	if bal < cost then
		return {
			ok = false,
			msg = "Need " .. Format.Number(cost) .. " " .. (if currency == "Gems" then "Gems" else "Cash") .. "!",
		}
	end
	if currency == "Gems" then
		data.Gems -= cost
	else
		data.Coins -= cost
	end
	local now = os.time()
	if CASH_AMOUNTS[key] then
		data.Coins += CASH_AMOUNTS[key]
		return { ok = true, msg = "+" .. Format.Number(CASH_AMOUNTS[key]) .. " Cash added!" }
	elseif string.sub(key, 1, 5) == "Speed" then
		local tier = tonumber(string.sub(key, 6)) or 1
		data.Power += 60 * (tier * tier)
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + 180 * tier
		GameService.ApplyCharacterStats(player)
		return { ok = true, msg = product.Label .. "! +" .. tostring(60 * tier * tier) .. " Power & Luck!" }
	elseif key == "SecretPack" then
		local def = pickRandomPetByMinRarity("Epic")
		local hero = grantPet(data, def.id, "Shiny", true)
		data.Coins += 20000
		return { ok = true, msg = "Infinity Pack! Cosmic " .. hero.name .. " + 20K!", pet = hero }
	elseif key == "StarterPack" then
		local def = pickRandomPetByMinRarity("Rare")
		local hero = grantPet(data, def.id, "Golden", true)
		data.Coins += 5000
		data.LuckBoostUntil = math.max(data.LuckBoostUntil, now) + 300
		return { ok = true, msg = "Avenger Pack! Gold " .. hero.name .. " + 5K!", pet = hero }
	elseif key == "x2Growth" then
		data.SpeedBoostOwned = true
		player:SetAttribute("Pass_x2Growth", true)
		return { ok = true, msg = "Unlocked permanent x2 Power & Speed!" }
	elseif key == "x2Money" then
		data.CoinBoostUntil = math.max(data.CoinBoostUntil, now) + 3600
		player:SetAttribute("Pass_x2Money", true)
		return { ok = true, msg = "x2 Cash active for 1 hour!" }
	elseif key == "x2Speed" then
		player:SetAttribute("Pass_x2Speed", true)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed += 10
		end
		return { ok = true, msg = "Unlocked x2 WalkSpeed!" }
	elseif key == "Teleporter" then
		player:SetAttribute("Pass_Teleporter", true)
		GameService.TeleportToLaunch(player)
		return { ok = true, msg = "Portal unlocked! Sent to Launch Zone!" }
	elseif key == "VIP" then
		player:SetAttribute("Pass_VIP", true)
		data.Coins += 25000
		data.Gems += 60
		local def = pickRandomPetByMinRarity("Legendary")
		local hero = grantPet(data, def.id, "Golden", true)
		return { ok = true, msg = "Hero VIP! +25K Cash, +60G & " .. hero.name .. "!", pet = hero }
	end
	return { ok = true, msg = "Unlocked " .. product.Label .. "!" }
end

function GameService.SendHUDGift(player: Player, targetData: { [string]: any }): Types.ApiResult
	if not allowAction(player.UserId, 0.5) then
		return { ok = false, msg = "Slow down!" }
	end
	local data = DataService.Get(player)
	if not data then
		return { ok = false, msg = "Data not ready!" }
	end
	local target: Player? = nil
	if typeof(targetData.UserId) == "number" then
		target = Players:GetPlayerByUserId(math.floor(targetData.UserId))
	elseif typeof(targetData.Name) == "string" and targetData.Name ~= "" then
		local needle = string.lower(targetData.Name)
		for _, p in ipairs(Players:GetPlayers()) do
			if string.lower(p.Name) == needle or string.lower(p.DisplayName) == needle then
				target = p
				break
			end
		end
	end
	if not target or target == player then
		return { ok = false, msg = "Player not found in this server!" }
	end
	if data.Coins < 100 then
		return { ok = false, msg = "Need 100 Cash to gift!" }
	end
	local tData = DataService.Get(target)
	if not tData then
		return { ok = false, msg = "Player not ready!" }
	end
	data.Coins -= 100
	tData.Coins += 100
	local remotes = remotesRef
	local notifyEv = if remotes then remotes.HUDNotify else nil
	if notifyEv then
		notifyEv:FireClient(target, "Toast", player.DisplayName .. " gifted you +100 Cash!")
	end
	return { ok = true, msg = "Gifted +100 Cash to " .. target.DisplayName .. "!" }
end

function GameService.StartLoops(pushState: (Player) -> ())
	task.spawn(function()
		while true do
			task.wait(1.0)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = DataService.Get(player)
				if data then
					DataService.AddSessionTime(player.UserId, 1.0)
					local stats = DataService.ComputeStats(player, data)
					if stats.incomePerSec > 0 then
						local gain = math.max(1, math.floor(stats.incomePerSec + 0.5))
						data.Coins += gain
						local remotes = remotesRef
						if remotes then
							remotes.PenIncomeFX:FireClient(player, gain)
						end
					end
					pushState(player)
				end
			end
		end
	end)
end

function GameService.ClearPlayer(userId: number)
	lastTrain[userId] = nil
	lastLaunch[userId] = nil
	lastAction[userId] = nil
end

return GameService
