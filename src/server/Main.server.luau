--!strict
-- Server bootstrap for Hero Eggs: Toss & Assemble.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RemotesModule = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local GameService = require(script.Parent.GameService)

local remotes = RemotesModule.Create()

local hudRequestInst = ReplicatedStorage:FindFirstChild("HUDRequest")
local hudRequest: RemoteFunction
if hudRequestInst and hudRequestInst:IsA("RemoteFunction") then
	hudRequest = hudRequestInst
else
	local rf = Instance.new("RemoteFunction")
	rf.Name = "HUDRequest"
	rf.Parent = ReplicatedStorage
	hudRequest = rf
end

local hudNotifyInst = ReplicatedStorage:FindFirstChild("HUDNotify")
local hudNotify: RemoteEvent
if hudNotifyInst and hudNotifyInst:IsA("RemoteEvent") then
	hudNotify = hudNotifyInst
else
	local ev = Instance.new("RemoteEvent")
	ev.Name = "HUDNotify"
	ev.Parent = ReplicatedStorage
	hudNotify = ev
end
remotes.HUDNotify = hudNotify

if not ReplicatedStorage:FindFirstChild("GiftRowTemplate") then
	local row = Instance.new("Frame")
	row.Name = "GiftRowTemplate"
	row.Size = UDim2.new(1, -8, 0, 56)
	row.BackgroundColor3 = Color3.fromRGB(245, 248, 255)
	row.BorderSizePixel = 0

	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0, 12)
	rc.Parent = row

	local st = Instance.new("UIStroke")
	st.Color = Config.OutlineColor
	st.Thickness = 3
	st.Parent = row

	local av = Instance.new("ImageLabel")
	av.Name = "Avatar"
	av.Size = UDim2.fromOffset(44, 44)
	av.Position = UDim2.fromOffset(6, 6)
	av.BackgroundColor3 = Color3.fromRGB(220, 226, 238)
	av.Parent = row

	local dn = Instance.new("TextLabel")
	dn.Name = "DisplayName"
	dn.Size = UDim2.new(0.5, 0, 0, 24)
	dn.Position = UDim2.fromOffset(58, 6)
	dn.BackgroundTransparency = 1
	dn.Font = Enum.Font.FredokaOne
	dn.TextScaled = true
	dn.TextXAlignment = Enum.TextXAlignment.Left
	dn.TextColor3 = Color3.fromRGB(24, 28, 42)
	dn.Parent = row

	local un = Instance.new("TextLabel")
	un.Name = "UserName"
	un.Size = UDim2.new(0.5, 0, 0, 18)
	un.Position = UDim2.fromOffset(58, 30)
	un.BackgroundTransparency = 1
	un.Font = Enum.Font.GothamBold
	un.TextScaled = true
	un.TextXAlignment = Enum.TextXAlignment.Left
	un.TextColor3 = Color3.fromRGB(96, 108, 132)
	un.Parent = row

	local gb = Instance.new("TextButton")
	gb.Name = "GiftButton"
	gb.Size = UDim2.fromOffset(82, 36)
	gb.Position = UDim2.new(1, -90, 0.5, -18)
	gb.BackgroundColor3 = Color3.fromRGB(72, 212, 92)
	gb.Font = Enum.Font.FredokaOne
	gb.Text = "GIFT"
	gb.TextScaled = true
	gb.TextColor3 = Color3.new(1, 1, 1)
	gb:SetAttribute("HUDButton", true)

	local gbs = Instance.new("UIScale")
	gbs.Name = "ButtonScale"
	gbs.Parent = gb

	local hit = Instance.new("TextButton")
	hit.Name = "HitTarget"
	hit.Size = UDim2.fromScale(1, 1)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Parent = gb

	gb.Parent = row
	row.Parent = ReplicatedStorage
end

WorldService.Build()
GameService.Init(remotes)
DataService.StartAutoSave()

local charConnections: { [number]: RBXScriptConnection } = {}

local function syncMainHUDAttributes(player: Player, data: Types.PlayerData)
	local now = os.time()
	player:SetAttribute("DailyDay", (data.DailyStreak % 7) + 1)
	local dailyNext = if data.LastDailyClaim > 0 then data.LastDailyClaim + 20 * 3600 else 0
	player:SetAttribute("DailyNext", dailyNext)
	player:SetAttribute("JoinTime", now - math.floor(DataService.GetSessionTime(player.UserId)))
	local claimedList: { string } = {}
	for k, v in pairs(data.TimeSlotsClaimed) do
		if v then
			table.insert(claimedList, k)
		end
	end
	player:SetAttribute("TimeClaimed", table.concat(claimedList, ","))
	player:SetAttribute("GroupClaimed", data.GroupClaimed == true)
end

local function updateLeaderstats(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	syncMainHUDAttributes(player, data)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	local power = ls:FindFirstChild("Power")
	local cash = ls:FindFirstChild("Cash")
	local best = ls:FindFirstChild("Best m")
	local rebirths = ls:FindFirstChild("Rebirths")
	if power and power:IsA("StringValue") then
		power.Value = Format.Number(data.Power)
	end
	if cash and cash:IsA("NumberValue") then
		cash.Value = math.floor(data.Coins + 0.5)
	end
	if best and best:IsA("IntValue") then
		best.Value = data.BestDistance
	end
	if rebirths and rebirths:IsA("IntValue") then
		rebirths.Value = data.Rebirths
	end
end

local function broadcastPlots()
	local payload = DataService.GetAllPlotsPayload()
	for _, info in ipairs(payload) do
		WorldService.UpdatePlotSign(info.index, info.ownerName, info.incomePerSec, info.padLevel, info.penSlots)
	end
	remotes.PlotsUpdated:FireAllClients(payload)
end

local function pushState(player: Player)
	local snap = DataService.BuildSnapshot(player)
	if snap then
		remotes.StateUpdated:FireClient(player, snap)
		updateLeaderstats(player)
	end
end

local function movePlayerToPlot(player: Player, plotIdx: number)
	local cfg = Config.Plots[plotIdx] or Config.Plots[1]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		local target = cfg.center + cfg.spawnOffset
		hrp.CFrame = CFrame.lookAt(target, Vector3.new(0, target.Y, -24))
	end
end

local function setupPlayer(player: Player)
	local data = DataService.Load(player)
	local plotIdx = DataService.AssignPlot(player.UserId)

	local existingLs = player:FindFirstChild("leaderstats")
	if existingLs then
		existingLs:Destroy()
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"

	local pVal = Instance.new("StringValue")
	pVal.Name = "Power"
	pVal.Value = Format.Number(data.Power)
	pVal.Parent = ls

	local cVal = Instance.new("NumberValue")
	cVal.Name = "Cash"
	cVal.Value = math.floor(data.Coins + 0.5)
	cVal.Parent = ls

	local bVal = Instance.new("IntValue")
	bVal.Name = "Best m"
	bVal.Value = data.BestDistance
	bVal.Parent = ls

	local rVal = Instance.new("IntValue")
	rVal.Name = "Rebirths"
	rVal.Value = data.Rebirths
	rVal.Parent = ls

	ls.Parent = player

	if charConnections[player.UserId] then
		charConnections[player.UserId]:Disconnect()
	end
	charConnections[player.UserId] = player.CharacterAdded:Connect(function()
		task.wait(0.25)
		if player.Parent then
			GameService.ApplyCharacterStats(player)
			movePlayerToPlot(player, plotIdx)
		end
	end)
	if player.Character then
		GameService.ApplyCharacterStats(player)
		movePlayerToPlot(player, plotIdx)
	end
	task.spawn(GameService.RefreshFriendBoosts)
	task.delay(0.4, function()
		if player.Parent then
			pushState(player)
			broadcastPlots()
		end
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(setupPlayer, p)
end

Players.PlayerRemoving:Connect(function(player)
	local conn = charConnections[player.UserId]
	if conn then
		conn:Disconnect()
		charConnections[player.UserId] = nil
	end
	GameService.ClearPlayer(player.UserId)
	local freed = DataService.ReleasePlot(player.UserId)
	DataService.Unload(player)
	if freed then
		WorldService.UpdatePlotSign(freed, nil, 0, 1, Config.StartingPenSlots)
	end
	broadcastPlots()
	task.spawn(GameService.RefreshFriendBoosts)
end)

local function wrapNoArg(fn: (Player) -> Types.ApiResult, syncPlots: boolean?): (Player) -> Types.ApiResult
	return function(player: Player): Types.ApiResult
		local res = fn(player)
		if res.ok then
			pushState(player)
			if syncPlots then
				broadcastPlots()
			end
		end
		return res
	end
end

remotes.GetState.OnServerInvoke = function(player: Player)
	return DataService.BuildSnapshot(player)
end
remotes.GetPlots.OnServerInvoke = function()
	return DataService.GetAllPlotsPayload()
end
remotes.TeleportToPad.OnServerInvoke = wrapNoArg(GameService.TeleportToPad)
remotes.TeleportToLaunch.OnServerInvoke = wrapNoArg(GameService.TeleportToLaunch)
remotes.TrainPower.OnServerInvoke = function(player: Player, kind: unknown): Types.ApiResult
	local workout = if typeof(kind) == "string" then kind else nil
	local res = GameService.TrainPower(player, workout)
	if res.ok then
		pushState(player)
	end
	return res
end
remotes.UpgradePad.OnServerInvoke = wrapNoArg(GameService.UpgradePad, true)
remotes.CompleteTutorial.OnServerInvoke = wrapNoArg(GameService.CompleteTutorial)
remotes.LaunchToy.OnServerInvoke = function(player: Player, meter: unknown): Types.ApiResult
	if typeof(meter) ~= "number" or not Format.IsFiniteNumber(meter) then
		return { ok = false, err = "Invalid meter." }
	end
	local res = GameService.LaunchToy(player, meter)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.BuyLure.OnServerInvoke = function(player: Player, id: unknown): Types.ApiResult
	if typeof(id) ~= "string" then
		return { ok = false, err = "Invalid egg." }
	end
	local res = GameService.BuyLure(player, id)
	if res.ok then
		pushState(player)
	end
	return res
end
remotes.EquipLure.OnServerInvoke = function(player: Player, id: unknown): Types.ApiResult
	if typeof(id) ~= "string" then
		return { ok = false, err = "Invalid egg." }
	end
	local res = GameService.EquipLure(player, id)
	if res.ok then
		pushState(player)
	end
	return res
end
remotes.BuyTrail.OnServerInvoke = function(player: Player, id: unknown): Types.ApiResult
	if typeof(id) ~= "string" then
		return { ok = false, err = "Invalid trail." }
	end
	local res = GameService.BuyTrail(player, id)
	if res.ok then
		pushState(player)
	end
	return res
end
remotes.EquipTrail.OnServerInvoke = function(player: Player, id: unknown): Types.ApiResult
	if typeof(id) ~= "string" then
		return { ok = false, err = "Invalid trail." }
	end
	local res = GameService.EquipTrail(player, id)
	if res.ok then
		pushState(player)
	end
	return res
end
remotes.PlacePet.OnServerInvoke = function(player: Player, uid: unknown): Types.ApiResult
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Invalid hero." }
	end
	local res = GameService.PlacePet(player, uid)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.RemovePetFromPen.OnServerInvoke = function(player: Player, uid: unknown): Types.ApiResult
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Invalid hero." }
	end
	local res = GameService.RemovePetFromPen(player, uid)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.PlaceBestPets.OnServerInvoke = wrapNoArg(GameService.PlaceBestPets, true)
remotes.ToggleLock.OnServerInvoke = function(player: Player, uid: unknown): Types.ApiResult
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Invalid hero." }
	end
	local res = GameService.ToggleLock(player, uid)
	if res.ok then
		pushState(player)
	end
	return res
end
remotes.DeletePet.OnServerInvoke = function(player: Player, uid: unknown): Types.ApiResult
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Invalid hero." }
	end
	local res = GameService.DeletePet(player, uid)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.FusePets.OnServerInvoke = function(player: Player, petId: unknown, variantId: unknown): Types.ApiResult
	if typeof(petId) ~= "string" or typeof(variantId) ~= "string" then
		return { ok = false, err = "Invalid fuse request." }
	end
	local res = GameService.FusePets(player, petId, variantId)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.BuyPenSlot.OnServerInvoke = wrapNoArg(GameService.BuyPenSlot, true)
remotes.BuySpeedBoost.OnServerInvoke = wrapNoArg(GameService.BuySpeedBoost)
remotes.Rebirth.OnServerInvoke = function(player: Player, useGems: unknown): Types.ApiResult
	local res = GameService.Rebirth(player, useGems == true)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.ClaimGift.OnServerInvoke = wrapNoArg(GameService.ClaimGift, true)
remotes.ClaimDaily.OnServerInvoke = wrapNoArg(GameService.ClaimDaily, true)
remotes.RedeemCode.OnServerInvoke = function(player: Player, code: unknown): Types.ApiResult
	if typeof(code) ~= "string" then
		return { ok = false, err = "Invalid code." }
	end
	local res = GameService.RedeemCode(player, code)
	if res.ok then
		pushState(player)
		broadcastPlots()
	end
	return res
end
remotes.ClaimIndexMilestone.OnServerInvoke = function(player: Player, count: unknown): Types.ApiResult
	if typeof(count) ~= "number" or not Format.IsFiniteNumber(count) then
		return { ok = false, err = "Invalid milestone." }
	end
	local res = GameService.ClaimIndexMilestone(player, count)
	if res.ok then
		pushState(player)
	end
	return res
end

hudRequest.OnServerInvoke = function(player: Player, verb: unknown, payload: unknown): Types.ApiResult
	if verb == "Claim" and typeof(payload) == "table" then
		local dataMap = payload :: { [string]: any }
		local idxNum = tonumber(dataMap.Index) or 1
		local res: Types.ApiResult = if dataMap.Kind == "Daily"
			then GameService.ClaimHUDDaily(player, idxNum)
			else GameService.ClaimHUDTime(player, idxNum)
		if res.ok then
			pushState(player)
			broadcastPlots()
		end
		return res
	elseif verb == "RedeemCode" and typeof(payload) == "string" then
		local res = GameService.RedeemCode(player, payload)
		if res.ok then
			pushState(player)
			broadcastPlots()
			return { ok = true, msg = tostring(res.code or "") .. ": " .. tostring(res.label or "Claimed!") }
		end
		return { ok = false, msg = res.err or "Invalid code!" }
	elseif verb == "JoinGroup" then
		local res = GameService.ClaimHUDGroup(player)
		if res.ok then
			pushState(player)
		end
		return res
	elseif verb == "Buy" and typeof(payload) == "string" then
		local res = GameService.BuyHUDProduct(player, payload)
		if res.ok then
			pushState(player)
			broadcastPlots()
		end
		return res
	elseif verb == "Gift" and typeof(payload) == "table" then
		local res = GameService.SendHUDGift(player, payload :: { [string]: any })
		if res.ok then
			pushState(player)
		end
		return res
	end
	return { ok = false, msg = "Unknown action." }
end

GameService.StartLoops(pushState)

task.spawn(function()
	while true do
		task.wait(3.0)
		broadcastPlots()
	end
end)

print(
	"[Hero Eggs: Toss & Assemble] Server running! Pedestals, Showcase Podiums, Doomsday Surge, Secret Heroes & 17 Heroes!"
)
