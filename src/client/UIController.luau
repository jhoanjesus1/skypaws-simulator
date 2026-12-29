--!strict
-- Cartoony comic-book UI for Hero Eggs: Toss & Assemble:
--   - First-Time Tutorial Speech-Bubble Card with SKIP button!
--   - Unified 3-Tab Rewards Hub (side tabs: Community, Playtime, Daily) with cartoony bounce animations!
--   - Tab-switch squash/stretch + overshoot + staggered card pop-in on every panel!
--   - Contextual Pull-Up / Push-Up workout pills + Egg Launch pill!
--   - My Heroes / Fuse / Index (with Milestones), Hero Eggs & Gym Upgrades, Power Trails, Rebirth!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pets = require(Shared:WaitForChild("Pets"))
local Lures = require(Shared:WaitForChild("Lures"))
local Trails = require(Shared:WaitForChild("Trails"))
local Zones = require(Shared:WaitForChild("Zones"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))
local HUDConfig = require(ReplicatedStorage:WaitForChild("HUDConfig"))

local UITheme = require(script.Parent.UITheme)
local SoundController = require(script.Parent.SoundController)

local UIController = {}

local player = Players.LocalPlayer
local screenGui: ScreenGui? = nil
local remotesRef: Types.RemoteMap? = nil
local latestState: Types.StateSnapshot? = nil

local activePanel: string? = nil
local lastPanelSig = ""
local panels: { [string]: Frame } = {}
local hudLabels: { [string]: TextLabel } = {}
local notifDots: { [string]: Frame } = {}
local buffLuckPill: Frame? = nil
local buffCoinPill: Frame? = nil
local doomsdayPill: Frame? = nil
local repComboFrame: Frame? = nil
local repComboToken = 0
local padCtxFrame: Frame? = nil
local padCtxUpgradeBtn: Frame? = nil
local padCtxTrainBtn: Frame? = nil
local launchCtxFrame: Frame? = nil
local tutorialBanner: Frame? = nil
local tutorialLbl: TextLabel? = nil
local tutorialStepLbl: TextLabel? = nil

local autoTrainBtnFrame: Frame? = nil
local autoLaunchBtnFrame: Frame? = nil
local launchStripFrame: Frame? = nil
local meterMarker: Frame? = nil
local meterNumLbl: TextLabel? = nil
local catchOverlay: Frame? = nil
local catchSpinConn: RBXScriptConnection? = nil
local toastFrame: Frame? = nil

local petsTab = "Pets"
local rewardsTab = "Community" -- "Community" | "Playtime" | "Daily"
local indexVariantTab = "Normal"
local autoTrainOn = false
local autoLaunchOn = false
local meterValue = 0
local currentWorkoutLabel = "PULL-UP! [E]"

local onTrainCallback: (() -> ())? = nil
local onLaunchCallback: ((number) -> ())? = nil
local onAutoChanged: ((boolean, boolean) -> ())? = nil
local onWindowOpened: (() -> ())? = nil
local onSkipTutorial: (() -> ())? = nil
local onHeroesOpened: (() -> ())? = nil

local rgb = Color3.fromRGB
local WHITE = UITheme.WHITE
local OUTLINE = Config.OutlineColor

function UIController.SetWindowOpenHook(fn: () -> ())
	onWindowOpened = fn
end

function UIController.SetTutorialHooks(onSkip: () -> (), onHeroesTab: () -> ())
	onSkipTutorial = onSkip
	onHeroesOpened = onHeroesTab
end

function UIController.SetTutorialBanner(visible: boolean, stepText: string?, bodyText: string?)
	if not tutorialBanner then
		return
	end
	if visible and not tutorialBanner.Visible then
		tutorialBanner.Visible = true
		local sc = tutorialBanner:FindFirstChild("PopScale")
		if sc and sc:IsA("UIScale") then
			sc.Scale = 0.5
			TweenService:Create(sc, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
	elseif not visible then
		tutorialBanner.Visible = false
	end
	if stepText and tutorialStepLbl then
		tutorialStepLbl.Text = stepText
	end
	if bodyText and tutorialLbl then
		tutorialLbl.Text = bodyText
	end
end

local function clear(inst: Instance)
	for _, c in ipairs(inst:GetChildren()) do
		c:Destroy()
	end
end

-- Playful cartoony bounce + tilt animation whenever opening ANY tab!
local function animateTabContent(container: GuiObject)
	local scObj: UIScale
	local existing = container:FindFirstChild("TabPopScale")
	if existing and existing:IsA("UIScale") then
		scObj = existing
	else
		local ns = Instance.new("UIScale")
		ns.Name = "TabPopScale"
		ns.Parent = container
		scObj = ns
	end
	scObj.Scale = 0.82
	container.Rotation = -1.8
	UITheme.PlayOpen()
	TweenService:Create(scObj, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	TweenService
		:Create(container, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })
		:Play()
end

function UIController.Notify(msg: string, col: Color3?)
	if not screenGui then
		return
	end
	if toastFrame then
		toastFrame:Destroy()
	end
	local themeName = if col and col.R > col.B + 0.15 then "Red" elseif col and col.G > col.R then "Green" else "Blue"
	local f = UITheme.Button(
		screenGui,
		"SkyToast",
		msg,
		nil,
		UDim2.fromOffset(410, 48),
		UDim2.new(0.5, -205, 0, 168),
		themeName,
		14,
		function() end
	)
	f.ZIndex = 60
	local sc = f:FindFirstChild("ButtonScale")
	if sc and sc:IsA("UIScale") then
		sc.Scale = 0.45
		TweenService:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	toastFrame = f
	task.delay(2.5, function()
		if toastFrame == f then
			if sc and sc:IsA("UIScale") then
				local tw = TweenService:Create(
					sc,
					TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In),
					{ Scale = 0 }
				)
				tw:Play()
				tw.Completed:Wait()
			end
			if f.Parent then
				f:Destroy()
			end
			if toastFrame == f then
				toastFrame = nil
			end
		end
	end)
end

function UIController.ShowRepCombo(combo: number)
	local f = repComboFrame
	if not f or combo < 2 then
		return
	end
	repComboToken += 1
	local myToken = repComboToken
	f.Visible = true
	local lbl = f:FindFirstChild("Label")
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = "REP COMBO x" .. tostring(combo) .. "!"
	end
	UITheme.ApplyGlossTheme(f, if combo >= 10 then "Purple" elseif combo >= 5 then "Gold" else "Orange")
	local sc = f:FindFirstChild("ButtonScale")
	if sc and sc:IsA("UIScale") then
		sc.Scale = 1.28
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	task.delay(2.4, function()
		if repComboToken == myToken and f.Parent then
			f.Visible = false
		end
	end)
end

local function closeAll()
	if not activePanel then
		return
	end
	local p = panels[activePanel]
	activePanel = nil
	if p then
		UITheme.PlayClose()
		TweenService:Create(UITheme.GetBlur(), TweenInfo.new(0.2), { Size = 0 }):Play()
		local pop = p:FindFirstChild("PopScale")
		if pop and pop:IsA("UIScale") then
			local tw = TweenService:Create(
				pop,
				TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In),
				{ Scale = 0 }
			)
			tw:Play()
			tw.Completed:Wait()
		end
		if activePanel == nil and p.Parent then
			p.Visible = false
		end
	end
end

function UIController.CloseAll()
	closeAll()
end

local function canFuseAny(state: Types.StateSnapshot): boolean
	local counts: { [string]: number } = {}
	for _, rec in ipairs(state.Pets) do
		if not rec.locked and Format.VariantInfo(rec.variant).nextVariant then
			local k = rec.petId .. ":" .. rec.variant
			counts[k] = (counts[k] or 0) + 1
			if counts[k] >= 3 then
				return true
			end
		end
	end
	return false
end

local function canClaimAnyMilestone(state: Types.StateSnapshot): boolean
	for _, m in ipairs(Config.IndexMilestones) do
		if not state.ClaimedMilestones[tostring(m.count)] and state.Stats.indexCount >= m.count then
			return true
		end
	end
	return false
end

-- ---------------------------------------------------------------------------
-- UNIFIED 3-TAB REWARDS HUB (Side Tabs: Community, Playtime, Daily!)
-- ---------------------------------------------------------------------------
local function renderRewardsHub(playAnim: boolean?)
	local win = panels.Rewards
	local state = latestState
	local remotes = remotesRef
	if not win or not state or not remotes then
		return
	end
	local body = win:FindFirstChild("Body")
	if not body then
		return
	end
	clear(body)

	-- Side tab rail (left column)
	local rail = Instance.new("Frame")
	rail.Name = "SideTabs"
	rail.Size = UDim2.new(0, 152, 1, 0)
	rail.BackgroundTransparency = 1
	rail.ZIndex = 23
	rail.Parent = body

	local now = os.time()
	local commReady = not state.GroupClaimed
	local dailyReady = (now - state.LastDailyClaim) >= 20 * 3600
	local playReady = false
	for i, rew in ipairs(HUDConfig.Time) do
		if not state.TimeSlotsClaimed[tostring(i)] and state.SessionSeconds >= rew.At then
			playReady = true
			break
		end
	end

	local sideTabs = {
		{ id = "Community", label = "Community", icon = "⭐", theme = "Orange", dot = commReady },
		{ id = "Playtime", label = "Playtime", icon = "🎁", theme = "Blue", dot = playReady },
		{ id = "Daily", label = "Daily", icon = "📅", theme = "Pink", dot = dailyReady },
	}
	for i, t in ipairs(sideTabs) do
		local active = rewardsTab == t.id
		local btn = UITheme.Button(
			rail,
			"SideTab_" .. t.id,
			t.label,
			t.icon,
			UDim2.new(1, -6, 0, 108),
			UDim2.fromOffset(0, (i - 1) * 120 + 6),
			if active then t.theme else "Gray",
			16,
			function()
				rewardsTab = t.id
				renderRewardsHub(true)
			end
		)
		if t.dot then
			UITheme.AddNotifDot(btn).Visible = true
		end
	end

	-- Right content area with cartoony bounce on switch!
	local content = Instance.new("Frame")
	content.Name = "TabContent"
	content.Size = UDim2.new(1, -166, 1, 0)
	content.Position = UDim2.fromOffset(166, 0)
	content.BackgroundTransparency = 1
	content.ZIndex = 23
	content.Parent = body
	if playAnim then
		animateTabContent(content)
	end

	if rewardsTab == "Community" then
		local card = UITheme.Card(content, UDim2.new(1, -8, 1, -12), UDim2.fromOffset(4, 6), rgb(255, 206, 62))
		UITheme.Text(
			card,
			"JOIN THE HERO SQUAD!",
			UDim2.new(1, -24, 0, 44),
			UDim2.fromOffset(12, 24),
			rgb(255, 224, 62),
			3.5,
			25
		)
		UITheme.Text(
			card,
			"Support our community for a huge starter bonus:",
			UDim2.new(1, -24, 0, 28),
			UDim2.fromOffset(12, 82),
			WHITE,
			2.5,
			25
		)
		UITheme.Text(
			card,
			"+500 Cash  +  +25 Gems!",
			UDim2.new(1, -24, 0, 42),
			UDim2.fromOffset(12, 130),
			rgb(132, 255, 112),
			3.2,
			25
		)

		local claimed = state.GroupClaimed
		UITheme.Button(
			card,
			"ClaimCommBtn",
			if claimed then "CLAIMED!" else "CLAIM REWARD!",
			nil,
			UDim2.fromOffset(260, 62),
			UDim2.new(0.5, -130, 1, -96),
			if claimed then "Gray" else "Green",
			16,
			function()
				if claimed then
					return
				end
				local req = ReplicatedStorage:FindFirstChild("HUDRequest")
				if req and req:IsA("RemoteFunction") then
					local res = req:InvokeServer("JoinGroup")
					if res and res.msg then
						SoundController.Upgrade()
						UIController.Notify(res.msg, if res.ok then rgb(90, 255, 100) else rgb(255, 70, 90))
					end
				end
			end
		)
	elseif rewardsTab == "Playtime" then
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.fromScale(1, 1)
		scroll.BackgroundTransparency = 1
		scroll.ScrollBarThickness = 6
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new()
		scroll.BorderSizePixel = 0
		scroll.ZIndex = 23
		scroll.Parent = content

		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, -10, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.BackgroundTransparency = 1
		grid.ZIndex = 23
		grid.Parent = scroll

		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(156, 146)
		gl.CellPadding = UDim2.fromOffset(10, 10)
		gl.Parent = grid

		for i, rew in ipairs(HUDConfig.Time) do
			local claimed = state.TimeSlotsClaimed[tostring(i)] == true
			local ready = (not claimed) and state.SessionSeconds >= rew.At
			local left = math.max(0, math.ceil(rew.At - state.SessionSeconds))
			local card = UITheme.Card(
				grid,
				UDim2.fromOffset(156, 146),
				UDim2.new(),
				if ready then rgb(90, 255, 100) elseif claimed then rgb(88, 178, 255) else OUTLINE
			)
			UITheme.Text(
				card,
				"GIFT #" .. tostring(i),
				UDim2.new(1, -10, 0, 24),
				UDim2.fromOffset(5, 8),
				rgb(255, 224, 72),
				2.2,
				24
			)
			UITheme.Text(card, rew.Label, UDim2.new(1, -12, 0, 46), UDim2.fromOffset(6, 36), WHITE, 2, 24)
			local btnTxt = if claimed then "DONE!" elseif ready then "CLAIM!" else Format.Duration(left)
			UITheme.Button(
				card,
				"ClaimPlay_" .. tostring(i),
				btnTxt,
				nil,
				UDim2.new(1, -16, 0, 42),
				UDim2.fromOffset(8, 94),
				if ready then "Green" elseif claimed then "Blue" else "Gray",
				12,
				function()
					if not ready then
						return
					end
					local req = ReplicatedStorage:FindFirstChild("HUDRequest")
					if req and req:IsA("RemoteFunction") then
						local res = req:InvokeServer("Claim", { Kind = "Time", Index = i })
						if res and res.ok then
							SoundController.Upgrade()
						end
						if res and res.msg then
							UIController.Notify(res.msg, if res.ok then rgb(90, 255, 100) else rgb(255, 70, 90))
						end
					end
				end
			)
		end
	else
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.fromScale(1, 1)
		scroll.BackgroundTransparency = 1
		scroll.ScrollBarThickness = 6
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new()
		scroll.BorderSizePixel = 0
		scroll.ZIndex = 23
		scroll.Parent = content

		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, -10, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.BackgroundTransparency = 1
		grid.ZIndex = 23
		grid.Parent = scroll

		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(156, 146)
		gl.CellPadding = UDim2.fromOffset(10, 10)
		gl.Parent = grid

		local nextDay = (state.DailyStreak % 7) + 1
		for i, rew in ipairs(HUDConfig.Daily) do
			local claimed = i < nextDay and not dailyReady
			local ready = i == nextDay and dailyReady
			local card = UITheme.Card(
				grid,
				UDim2.fromOffset(156, 146),
				UDim2.new(),
				if ready then rgb(90, 255, 100) elseif claimed then rgb(88, 178, 255) else OUTLINE
			)
			UITheme.Text(
				card,
				"DAY " .. tostring(i),
				UDim2.new(1, -10, 0, 24),
				UDim2.fromOffset(5, 8),
				rgb(255, 142, 212),
				2.2,
				24
			)
			UITheme.Text(card, rew.Label, UDim2.new(1, -12, 0, 46), UDim2.fromOffset(6, 36), WHITE, 2, 24)
			local btnTxt = if claimed then "CLAIMED" elseif ready then "CLAIM!" else "LOCKED"
			UITheme.Button(
				card,
				"ClaimDaily_" .. tostring(i),
				btnTxt,
				nil,
				UDim2.new(1, -16, 0, 42),
				UDim2.fromOffset(8, 94),
				if ready then "Green" elseif claimed then "Blue" else "Gray",
				12,
				function()
					if not ready then
						return
					end
					local req = ReplicatedStorage:FindFirstChild("HUDRequest")
					if req and req:IsA("RemoteFunction") then
						local res = req:InvokeServer("Claim", { Kind = "Daily", Index = i })
						if res and res.ok then
							SoundController.Upgrade()
						end
						if res and res.msg then
							UIController.Notify(res.msg, if res.ok then rgb(90, 255, 100) else rgb(255, 70, 90))
						end
					end
				end
			)
		end
	end
end

local function renderRebirth()
	local win = panels.Rebirth
	local state = latestState
	local remotes = remotesRef
	if not win or not state or not remotes then
		return
	end
	local body = win:FindFirstChild("Body")
	if not body then
		return
	end
	clear(body)

	local s = state.Stats
	local canRebirth = state.Power >= s.rebirthCostPower
	local pct = math.clamp(state.Power / math.max(1, s.rebirthCostPower), 0, 1)

	local function arrow(y: number)
		UITheme.Text(body, "->", UDim2.fromOffset(46, 36), UDim2.new(0.5, -23, 0, y), rgb(255, 200, 60), 2.5, 24)
	end
	for i, txt in ipairs({ "Power: " .. Format.Number(state.Power), "Power: 0" }) do
		UITheme.Button(
			body,
			"P" .. tostring(i),
			txt,
			nil,
			UDim2.fromOffset(220, 44),
			UDim2.new(if i == 1 then 0.05 else 0.56, 0, 0, 14),
			"Orange",
			12,
			function() end
		).ZIndex =
			23
	end
	arrow(18)
	for i, txt in ipairs({
		"Boost: " .. tostring(s.rebirthBonusPct) .. "%",
		"Boost: " .. tostring(s.nextRebirthBonusPct) .. "%",
	}) do
		UITheme.Button(
			body,
			"B" .. tostring(i),
			txt,
			nil,
			UDim2.fromOffset(220, 44),
			UDim2.new(if i == 1 then 0.05 else 0.56, 0, 0, 72),
			"Blue",
			12,
			function() end
		).ZIndex =
			23
	end
	arrow(76)
	UITheme.Text(body, s.rank, UDim2.fromOffset(220, 38), UDim2.new(0.05, 0, 0, 128), rgb(255, 215, 75), 3, 24)
	UITheme.Text(body, s.nextRank, UDim2.fromOffset(220, 38), UDim2.new(0.56, 0, 0, 128), rgb(255, 165, 55), 3, 24)
	arrow(130)
	UITheme.Text(
		body,
		"Keep all heroes, eggs & trails!",
		UDim2.new(0.58, 0, 0, 26),
		UDim2.fromOffset(10, 180),
		rgb(150, 255, 110),
		2.2,
		24
	)

	local barBg = UITheme.Card(body, UDim2.new(0.56, 0, 0, 36), UDim2.fromOffset(10, 214), OUTLINE)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(pct, 1)
	fill.BackgroundColor3 = if canRebirth then rgb(70, 225, 60) else rgb(255, 175, 45)
	fill.BorderSizePixel = 0
	fill.ZIndex = 24
	UITheme.Corner(fill, 10)
	fill.Parent = barBg
	UITheme.Text(
		barBg,
		Format.Number(state.Power) .. " / " .. Format.Number(s.rebirthCostPower) .. " Power",
		UDim2.fromScale(1, 0.8),
		UDim2.fromScale(0, 0.1),
		WHITE,
		2.2,
		25
	)
	UITheme.Text(
		body,
		"+" .. tostring(s.rebirthGemReward) .. " Gems & +10% Cash/Power!",
		UDim2.new(0.58, 0, 0, 26),
		UDim2.fromOffset(10, 258),
		rgb(255, 225, 90),
		2.2,
		24
	)

	UITheme.Button(
		body,
		"GemRebirth",
		"Skip • " .. tostring(Config.GemRebirthSkipCost) .. " Gems",
		nil,
		UDim2.new(0.37, 0, 0, 48),
		UDim2.new(0.61, 0, 0, 180),
		"Purple",
		12,
		function()
			local res = remotes.Rebirth:InvokeServer(true)
			if res and res.ok then
				SoundController.Upgrade()
				UIController.Notify("RANK UP! " .. tostring(res.rank) .. "!", rgb(90, 255, 100))
			elseif res then
				SoundController.Error()
				UIController.Notify(res.err or "Need more Gems!", rgb(255, 70, 90))
			end
		end
	)
	UITheme.Button(
		body,
		"DoRebirth",
		"REBIRTH!",
		nil,
		UDim2.new(0.37, 0, 0, 56),
		UDim2.new(0.61, 0, 0, 236),
		if canRebirth then "Green" else "Gray",
		14,
		function()
			if not canRebirth then
				SoundController.Error()
				UIController.Notify("Need " .. Format.Number(s.rebirthCostPower) .. " Power!", rgb(255, 70, 90))
				return
			end
			local res = remotes.Rebirth:InvokeServer(false)
			if res and res.ok then
				SoundController.Upgrade()
				UIController.Notify(
					"REBIRTH #" .. tostring(res.rebirths) .. " -> " .. tostring(res.rank) .. "!",
					rgb(90, 255, 100)
				)
				closeAll()
			end
		end
	)
end

local function renderPets(playAnim: boolean?)
	local win = panels.Pets
	local state = latestState
	local remotes = remotesRef
	if not win or not state or not remotes then
		return
	end
	local body = win:FindFirstChild("Body")
	if not body then
		return
	end
	clear(body)

	local hasFuse = canFuseAny(state)
	local hasMs = canClaimAnyMilestone(state)
	for i, tab in ipairs({ "Pets", "Fuse", "Index" }) do
		local active = petsTab == tab
		local label = if tab == "Pets" then "HEROES" elseif tab == "Fuse" then "FUSE 3->1" else "INDEX"
		local tb = UITheme.Button(
			body,
			"Tab_" .. tab,
			label,
			nil,
			UDim2.fromOffset(136, 38),
			UDim2.fromOffset((i - 1) * 144, 0),
			if active then "Gold" else "Gray",
			10,
			function()
				petsTab = tab
				renderPets(true)
			end
		)
		if (tab == "Fuse" and hasFuse) or (tab == "Index" and hasMs) then
			UITheme.AddNotifDot(tb).Visible = true
		end
	end

	if state.PenSlots < Config.MaxPenSlots then
		local slotCost = Config.GetPenSlotCost(state.PenSlots)
		UITheme.Button(
			body,
			"BuySlot",
			"+1 Slot • $" .. Format.Number(slotCost),
			nil,
			UDim2.fromOffset(172, 38),
			UDim2.new(1, -172, 0, 0),
			if state.Coins >= slotCost then "Blue" else "Gray",
			10,
			function()
				local res = remotes.BuyPenSlot:InvokeServer()
				if res and res.ok then
					SoundController.Upgrade()
					UIController.Notify(
						"Hero Base expanded to " .. tostring(res.penSlots) .. " slots!",
						rgb(90, 255, 100)
					)
				elseif res then
					SoundController.Error()
					UIController.Notify(res.err or "Need more Cash!", rgb(255, 70, 90))
				end
			end
		)
	end

	local content = Instance.new("Frame")
	content.Size = UDim2.new(1, 0, 1, -48)
	content.Position = UDim2.fromOffset(0, 48)
	content.BackgroundTransparency = 1
	content.ZIndex = 23
	content.Parent = body
	if playAnim then
		animateTabContent(content)
	end

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.BorderSizePixel = 0
	scroll.ZIndex = 23
	scroll.Parent = content

	if petsTab == "Pets" then
		local penSet: { [string]: boolean } = {}
		for _, uid in ipairs(state.PenPets) do
			penSet[uid] = true
		end
		UITheme.Text(
			scroll,
			string.format(
				"Base: %d/%d  •  +$%s/s  •  Roster: %d/%d",
				#state.PenPets,
				state.PenSlots,
				Format.Number(state.Stats.incomePerSec),
				#state.Pets,
				state.StorageLimit
			),
			UDim2.new(0.68, 0, 0, 32),
			UDim2.fromOffset(2, 2),
			WHITE,
			2.2,
			24
		).TextXAlignment =
			Enum.TextXAlignment.Left
		UITheme.Button(
			scroll,
			"PlaceBest",
			"DEPLOY BEST",
			nil,
			UDim2.fromOffset(162, 36),
			UDim2.new(1, -168, 0, 0),
			"Green",
			10,
			function()
				remotes.PlaceBestPets:InvokeServer()
				SoundController.Upgrade()
				UIController.Notify("Deployed strongest heroes!", rgb(90, 255, 100))
			end
		)

		local gridWrap = Instance.new("Frame")
		gridWrap.Size = UDim2.new(1, -8, 0, 0)
		gridWrap.Position = UDim2.fromOffset(0, 46)
		gridWrap.AutomaticSize = Enum.AutomaticSize.Y
		gridWrap.BackgroundTransparency = 1
		gridWrap.ZIndex = 23
		gridWrap.Parent = scroll

		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(156, 174)
		gl.CellPadding = UDim2.fromOffset(10, 10)
		gl.Parent = gridWrap

		local sorted = table.clone(state.Pets)
		table.sort(sorted, function(a: Types.PetRecord, b: Types.PetRecord)
			local pa = if penSet[a.uid] then 1 else 0
			local pb = if penSet[b.uid] then 1 else 0
			if pa ~= pb then
				return pa > pb
			end
			local da, db = Pets.ById[a.petId], Pets.ById[b.petId]
			return ((if da then da.income else 1) * Format.VariantInfo(a.variant).multiplier)
				> ((if db then db.income else 1) * Format.VariantInfo(b.variant).multiplier)
		end)

		for _, rec in ipairs(sorted) do
			local def = Pets.ById[rec.petId] or Pets.List[1]
			local vi = Format.VariantInfo(rec.variant)
			local inPen = penSet[rec.uid] == true
			local inc = def.income * vi.multiplier
			local card = UITheme.Card(
				gridWrap,
				UDim2.fromOffset(156, 174),
				UDim2.new(),
				if inPen then rgb(90, 255, 100) else Format.RarityColor(def.rarity)
			)
			local vpW = Instance.new("Frame")
			vpW.Size = UDim2.new(1, -12, 0, 78)
			vpW.Position = UDim2.fromOffset(6, 10)
			vpW.BackgroundTransparency = 1
			vpW.ZIndex = 24
			vpW.Parent = card
			UITheme.PetViewport(vpW, def.id, rec.variant, false)
			UITheme.Text(card, def.name, UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 88), WHITE, 2, 24)
			UITheme.Text(
				card,
				"+$" .. Format.Number(inc) .. "/s • " .. vi.displayName,
				UDim2.new(1, -8, 0, 18),
				UDim2.fromOffset(4, 110),
				rgb(255, 220, 80),
				2,
				24
			)
			UITheme.Button(
				card,
				"Eq",
				if inPen then "REMOVE" else "DEPLOY",
				nil,
				UDim2.fromOffset(80, 30),
				UDim2.fromOffset(8, 136),
				if inPen then "Gray" else "Green",
				8,
				function()
					local res = if inPen
						then remotes.RemovePetFromPen:InvokeServer(rec.uid)
						else remotes.PlacePet:InvokeServer(rec.uid)
					if res and not res.ok then
						UIController.Notify(res.err or "Base full!", rgb(255, 70, 90))
					end
				end
			)
			UITheme.Button(
				card,
				"Lk",
				if rec.locked then "🔒" else "🔓",
				nil,
				UDim2.fromOffset(28, 30),
				UDim2.fromOffset(92, 136),
				if rec.locked then "Gold" else "Gray",
				8,
				function()
					remotes.ToggleLock:InvokeServer(rec.uid)
				end
			)
			UITheme.Button(
				card,
				"Dl",
				"X",
				nil,
				UDim2.fromOffset(28, 30),
				UDim2.fromOffset(122, 136),
				"Red",
				8,
				function()
					local res = remotes.DeletePet:InvokeServer(rec.uid)
					if res and not res.ok then
						UIController.Notify(res.err or "Unlock first!", rgb(255, 70, 90))
					end
				end
			)
		end
	elseif petsTab == "Fuse" then
		local groups: { [string]: { petId: string, variant: string, count: number } } = {}
		for _, p in ipairs(state.Pets) do
			if not p.locked and Format.VariantInfo(p.variant).nextVariant then
				local k = p.petId .. ":" .. p.variant
				if not groups[k] then
					groups[k] = { petId = p.petId, variant = p.variant, count = 0 }
				end
				groups[k].count += 1
			end
		end
		local y = 4
		local any = false
		for _, g in pairs(groups) do
			any = true
			local def = Pets.ById[g.petId] or Pets.List[1]
			local curV = Format.VariantInfo(g.variant)
			local nxtV = Format.VariantInfo(curV.nextVariant or "Rainbow")
			local ready = g.count >= 3
			local row = UITheme.Card(
				scroll,
				UDim2.new(1, -12, 0, 74),
				UDim2.fromOffset(4, y),
				if ready then rgb(200, 120, 255) else OUTLINE
			)
			UITheme.Text(
				row,
				def.name .. " (" .. curV.displayName .. " -> " .. nxtV.displayName .. ")",
				UDim2.new(0.62, 0, 0, 28),
				UDim2.fromOffset(14, 10),
				WHITE,
				2.2,
				24
			).TextXAlignment =
				Enum.TextXAlignment.Left
			UITheme.Text(
				row,
				tostring(g.count) .. "/3 Copies • +$" .. Format.Number(def.income * nxtV.multiplier) .. "/s",
				UDim2.new(0.62, 0, 0, 22),
				UDim2.fromOffset(14, 42),
				rgb(210, 165, 255),
				2,
				24
			).TextXAlignment =
				Enum.TextXAlignment.Left
			UITheme.Button(
				row,
				"Fuse",
				if ready then "FUSE 3->1!" else "NEED " .. tostring(3 - g.count),
				nil,
				UDim2.fromOffset(142, 46),
				UDim2.new(1, -154, 0.5, -23),
				if ready then "Purple" else "Gray",
				10,
				function()
					if not ready then
						return
					end
					local res = remotes.FusePets:InvokeServer(g.petId, g.variant)
					if res and res.ok and res.pet then
						SoundController.Catch(res.pet.rarity)
						UIController.ShowCatchCard(res.pet, "UPGRADED!")
					end
				end
			)
			y += 84
		end
		if not any then
			UITheme.Text(
				scroll,
				"Hatch more eggs to fuse 3 matching heroes!",
				UDim2.new(1, -20, 0, 56),
				UDim2.fromOffset(10, 44),
				WHITE,
				2.5,
				24
			)
		end
	else
		for i, vId in ipairs(Config.VariantOrder) do
			local active = indexVariantTab == vId
			local theme = if vId == "Golden"
				then "Gold"
				elseif vId == "Shiny" then "Blue"
				elseif vId == "Rainbow" then "Pink"
				else "Gray"
			UITheme.Button(
				scroll,
				"V_" .. vId,
				Format.VariantInfo(vId).displayName,
				nil,
				UDim2.fromOffset(118, 34),
				UDim2.fromOffset((i - 1) * 126, 2),
				if active then theme else "Gray",
				9,
				function()
					indexVariantTab = vId
					renderPets(true)
				end
			)
		end
		UITheme.Text(
			scroll,
			string.format("%d / %d", state.Stats.indexCount, state.Stats.indexTotal),
			UDim2.fromOffset(120, 32),
			UDim2.new(1, -128, 0, 2),
			rgb(255, 225, 80),
			2.5,
			24
		)
		local msBar = Instance.new("Frame")
		msBar.Size = UDim2.new(1, -8, 0, 42)
		msBar.Position = UDim2.fromOffset(0, 44)
		msBar.BackgroundTransparency = 1
		msBar.ZIndex = 23
		msBar.Parent = scroll
		local ml = Instance.new("UIListLayout")
		ml.FillDirection = Enum.FillDirection.Horizontal
		ml.Padding = UDim.new(0, 6)
		ml.Parent = msBar
		for _, m in ipairs(Config.IndexMilestones) do
			local claimed = state.ClaimedMilestones[tostring(m.count)] == true
			local ready = (not claimed) and state.Stats.indexCount >= m.count
			UITheme.Button(
				msBar,
				"Ms_" .. tostring(m.count),
				if claimed then (tostring(m.count) .. " OK") else (tostring(m.count) .. ": " .. tostring(m.gems) .. "G"),
				nil,
				UDim2.fromOffset(104, 34),
				UDim2.new(),
				if ready then "Green" elseif claimed then "Blue" else "Gray",
				8,
				function()
					if not ready then
						return
					end
					local res = remotes.ClaimIndexMilestone:InvokeServer(m.count)
					if res and res.ok then
						SoundController.Upgrade()
						UIController.Notify(
							"Claimed " .. m.label .. "! +" .. tostring(m.gems) .. " Gems!",
							rgb(90, 255, 100)
						)
					end
				end
			)
		end
		local gridWrap = Instance.new("Frame")
		gridWrap.Size = UDim2.new(1, -8, 0, 0)
		gridWrap.Position = UDim2.fromOffset(0, 90)
		gridWrap.AutomaticSize = Enum.AutomaticSize.Y
		gridWrap.BackgroundTransparency = 1
		gridWrap.ZIndex = 23
		gridWrap.Parent = scroll
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(118, 128)
		gl.CellPadding = UDim2.fromOffset(10, 10)
		gl.Parent = gridWrap
		for _, def in ipairs(Pets.List) do
			local found = state.Index[Format.IndexKey(def.id, indexVariantTab)] == true
			local c = UITheme.Card(
				gridWrap,
				UDim2.fromOffset(118, 128),
				UDim2.new(),
				if found then Format.RarityColor(def.rarity) else OUTLINE
			)
			local vpW = Instance.new("Frame")
			vpW.Size = UDim2.new(1, -8, 0, 78)
			vpW.Position = UDim2.fromOffset(4, 4)
			vpW.BackgroundTransparency = 1
			vpW.ZIndex = 24
			vpW.Parent = c
			UITheme.PetViewport(vpW, def.id, indexVariantTab, not found)
			UITheme.Text(
				c,
				if found then def.name else "???",
				UDim2.new(1, -6, 0, 20),
				UDim2.fromOffset(3, 84),
				if found then WHITE else rgb(140, 148, 170),
				2,
				24
			)
			UITheme.Text(
				c,
				def.rarity,
				UDim2.new(1, -6, 0, 16),
				UDim2.fromOffset(3, 104),
				Format.RarityColor(def.rarity),
				1.8,
				24
			)
		end
	end
end

local function renderLures()
	local win = panels.Lures
	local state = latestState
	local remotes = remotesRef
	if not win or not state or not remotes then
		return
	end
	local body = win:FindFirstChild("Body")
	if not body then
		return
	end
	clear(body)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.BorderSizePixel = 0
	scroll.ZIndex = 23
	scroll.Parent = body

	local y = 4
	local curPad = Config.TrainPads[state.PadLevel] or Config.TrainPads[1]
	local nextPad = Config.TrainPads[state.PadLevel + 1]
	local padRow = UITheme.Card(scroll, UDim2.new(1, -12, 0, 74), UDim2.fromOffset(4, y), curPad.color)
	UITheme.Text(
		padRow,
		if nextPad
			then ("Gym LV." .. tostring(state.PadLevel) .. " -> " .. nextPad.name .. " (+" .. Format.Number(
				nextPad.powerGain
			) .. "/rep)")
			else ("Gym MAX: " .. curPad.name),
		UDim2.new(0.66, 0, 0, 28),
		UDim2.fromOffset(14, 10),
		rgb(255, 224, 92),
		2.2,
		24
	).TextXAlignment =
		Enum.TextXAlignment.Left
	UITheme.Text(
		padRow,
		"Upgrades both your Pull-Up Bar & Push-Up Mat!",
		UDim2.new(0.66, 0, 0, 22),
		UDim2.fromOffset(14, 40),
		rgb(200, 212, 238),
		1.8,
		24
	).TextXAlignment =
		Enum.TextXAlignment.Left
	UITheme.Button(
		padRow,
		"UpgradeGymBtn",
		if nextPad then ("$" .. Format.Number(nextPad.cost)) else "MAXED",
		nil,
		UDim2.fromOffset(142, 46),
		UDim2.new(1, -154, 0.5, -23),
		if nextPad and state.Coins >= nextPad.cost then "Green" elseif nextPad then "Gold" else "Gray",
		12,
		function()
			if not nextPad then
				return
			end
			local res = remotes.UpgradePad:InvokeServer()
			if res and res.ok then
				SoundController.Upgrade()
				UIController.Notify(res.msg or "Gym Upgraded!", rgb(90, 255, 100))
			elseif res then
				SoundController.Error()
				UIController.Notify(res.err or "Need more Cash!", rgb(255, 70, 90))
			end
		end
	)
	y += 86

	for _, egg in ipairs(Lures.List) do
		local owned = state.OwnedLures[egg.id] == true
		local eq = state.EquippedLure == egg.id
		local row = UITheme.Card(
			scroll,
			UDim2.new(1, -12, 0, 76),
			UDim2.fromOffset(4, y),
			if eq then rgb(90, 255, 100) else OUTLINE
		)
		local swatch = Instance.new("Frame")
		swatch.Size = UDim2.fromOffset(44, 54)
		swatch.Position = UDim2.fromOffset(16, 11)
		swatch.BackgroundColor3 = egg.color
		swatch.ZIndex = 24
		UITheme.Corner(swatch, 22)
		UITheme.Stroke(swatch, OUTLINE, 3, 23)
		swatch.Parent = row

		UITheme.Text(
			row,
			egg.name .. string.format("  (%.1fx Luck • +%dm)", egg.luckMult, egg.distBonus),
			UDim2.new(0.58, 0, 0, 26),
			UDim2.fromOffset(74, 12),
			WHITE,
			2.2,
			24
		).TextXAlignment =
			Enum.TextXAlignment.Left
		UITheme.Text(row, egg.desc, UDim2.new(0.58, 0, 0, 22), UDim2.fromOffset(74, 42), rgb(190, 204, 232), 1.8, 24).TextXAlignment =
			Enum.TextXAlignment.Left
		UITheme.Button(
			row,
			"BuyEgg",
			if eq then "EQUIPPED" elseif owned then "EQUIP" else ("$" .. Format.Number(egg.cost)),
			nil,
			UDim2.fromOffset(142, 46),
			UDim2.new(1, -154, 0.5, -23),
			if eq then "Green" elseif owned then "Blue" else "Gold",
			12,
			function()
				local res = if owned
					then remotes.EquipLure:InvokeServer(egg.id)
					else remotes.BuyLure:InvokeServer(egg.id)
				if res and res.ok then
					SoundController.Upgrade()
					UIController.Notify(
						if owned then ("Equipped " .. egg.name .. "!") else ("Unlocked " .. egg.name .. "!"),
						rgb(90, 255, 100)
					)
				elseif res then
					SoundController.Error()
					UIController.Notify(res.err or "Need more Cash!", rgb(255, 70, 90))
				end
			end
		)
		y += 86
	end
end

local function renderTrails()
	local win = panels.Trails
	local state = latestState
	local remotes = remotesRef
	if not win or not state or not remotes then
		return
	end
	local body = win:FindFirstChild("Body")
	if not body then
		return
	end
	clear(body)

	local y = 4
	for _, tr in ipairs(Trails.List) do
		local owned = state.OwnedTrails[tr.id] == true
		local eq = state.EquippedTrail == tr.id
		local row = UITheme.Card(
			body,
			UDim2.new(1, -12, 0, 62),
			UDim2.fromOffset(4, y),
			if eq then rgb(90, 255, 100) else OUTLINE
		)
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(58, 28)
		bar.Position = UDim2.fromOffset(12, 17)
		bar.BackgroundColor3 = tr.color1
		bar.ZIndex = 24
		UITheme.Corner(bar, 14)
		UITheme.Stroke(bar, OUTLINE, 3, 23)
		bar.Parent = row
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(tr.color1, tr.color2)
		g.Parent = bar
		UITheme.Text(
			row,
			tr.name .. string.format("  (%.2fx Power • +%d Spd)", tr.powerMult, tr.speedBonus),
			UDim2.new(0.58, 0, 0, 28),
			UDim2.fromOffset(82, 17),
			WHITE,
			2.2,
			24
		).TextXAlignment =
			Enum.TextXAlignment.Left
		local priceTxt = if tr.currency == "Gems"
			then (Format.Number(tr.cost) .. " Gems")
			else ("$" .. Format.Number(tr.cost))
		UITheme.Button(
			row,
			"BuyTrail",
			if eq then "EQUIPPED" elseif owned then "EQUIP" else priceTxt,
			nil,
			UDim2.fromOffset(136, 42),
			UDim2.new(1, -148, 0.5, -21),
			if eq then "Green" elseif owned then "Blue" elseif tr.currency == "Gems" then "Purple" else "Gold",
			10,
			function()
				local res = if owned
					then remotes.EquipTrail:InvokeServer(tr.id)
					else remotes.BuyTrail:InvokeServer(tr.id)
				if res and res.ok then
					SoundController.Upgrade()
					UIController.Notify("Power Trail: " .. tr.name .. "!", rgb(90, 255, 100))
				elseif res then
					SoundController.Error()
					UIController.Notify(res.err or "Need more currency!", rgb(255, 70, 90))
				end
			end
		)
		y += 70
	end
end

local function refreshActive(playAnim: boolean?)
	if activePanel == "Rebirth" then
		renderRebirth()
	elseif activePanel == "Pets" then
		renderPets(playAnim)
	elseif activePanel == "Lures" then
		renderLures()
	elseif activePanel == "Trails" then
		renderTrails()
	elseif activePanel == "Rewards" then
		renderRewardsHub(playAnim)
	end
end

function UIController.OpenPanel(id: string)
	if activePanel == id then
		closeAll()
		return
	end
	if activePanel then
		local prev = panels[activePanel]
		if prev then
			prev.Visible = false
		end
	end
	local w = panels[id]
	if w then
		if onWindowOpened then
			onWindowOpened()
		end
		activePanel = id
		lastPanelSig = ""
		if id == "Pets" and onHeroesOpened then
			onHeroesOpened()
		end
		UITheme.PlayOpen()
		w.Visible = true
		w.Rotation = -2.2
		local pop = w:FindFirstChild("PopScale")
		if pop and pop:IsA("UIScale") then
			pop.Scale = 0.52
			TweenService
				:Create(pop, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
		TweenService:Create(w, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })
			:Play()
		TweenService:Create(UITheme.GetBlur(), TweenInfo.new(0.25), { Size = 14 }):Play()
		refreshActive(true)
	end
end

function UIController.ShowCatchCard(pet: Types.CaughtPetInfo, headline: string?)
	if not screenGui then
		return
	end
	if catchSpinConn then
		catchSpinConn:Disconnect()
		catchSpinConn = nil
	end
	if catchOverlay then
		catchOverlay:Destroy()
	end
	local ov = Instance.new("Frame")
	ov.Size = UDim2.fromScale(1, 1)
	ov.BackgroundColor3 = OUTLINE
	ov.BackgroundTransparency = 0.45
	ov.ZIndex = 50
	ov.Parent = screenGui
	catchOverlay = ov

	local isSecret = pet.rarity == "Secret"
	local card =
		UITheme.Card(ov, UDim2.fromOffset(330, 366), UDim2.new(0.5, -165, 0.5, -183), Format.RarityColor(pet.rarity))
	card.BackgroundColor3 = UITheme.WIN_BG
	card.ZIndex = 2
	local cardStroke = card:FindFirstChildOfClass("UIStroke")
	local pop = Instance.new("UIScale")
	pop.Scale = 0.48
	pop.Parent = card
	card.Rotation = if isSecret then -7 else -4
	TweenService:Create(pop, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(card, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })
		:Play()

	local studs = Instance.new("ImageLabel")
	studs.Size = UDim2.fromScale(1, 1)
	studs.BackgroundTransparency = 1
	studs.Image = UITheme.TEX_BODY_STUDS
	studs.ImageTransparency = 0.72
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(75, 75)
	studs.ZIndex = 1
	UITheme.Corner(studs, 12)
	studs.Parent = card

	local shine = Instance.new("ImageLabel")
	shine.Size = UDim2.fromOffset(224, 224)
	shine.Position = UDim2.fromOffset(53, 6)
	shine.BackgroundTransparency = 1
	shine.Image = UITheme.TEX_STAR_SHINE
	shine.ImageColor3 = Format.RarityColor(pet.rarity)
	shine.ImageTransparency = if isSecret then 0.2 else 0.45
	shine.ZIndex = 2
	shine.Parent = card
	table.insert(UITheme.SpinningShines, { image = shine, phase = 0 })

	local headlineLbl = UITheme.Text(
		card,
		headline or (if isSecret then "SECRET HERO!!" elseif pet.isNew then "NEW HERO!" else "HATCHED!"),
		UDim2.fromOffset(320, if isSecret then 50 else 44),
		UDim2.fromOffset(5, -24),
		if isSecret then rgb(255, 68, 108) else rgb(255, 225, 70),
		4.0,
		8
	)

	local vpW = Instance.new("Frame")
	vpW.Size = UDim2.fromOffset(224, 182)
	vpW.Position = UDim2.fromOffset(53, 24)
	vpW.BackgroundTransparency = 1
	vpW.ZIndex = 5
	vpW.Parent = card
	local vp = UITheme.PetViewport(vpW, pet.petId, pet.variant, false)
	vp.ZIndex = 5
	local wm = vp:FindFirstChildOfClass("WorldModel")
	local petModel = if wm then wm:FindFirstChildOfClass("Model") else nil
	local center = Vector3.new(0, 1.5, 0)
	local camDist = 5.4
	if petModel then
		local boxCf, boxSize = petModel:GetBoundingBox()
		center = boxCf.Position
		camDist = math.max(boxSize.X, boxSize.Y, boxSize.Z, 1.5) * 1.9
	end
	local cam = vp.CurrentCamera
	local spinAngle = 0.45
	catchSpinConn = RunService.RenderStepped:Connect(function(dt)
		if not vp.Parent or not cam then
			if catchSpinConn then
				catchSpinConn:Disconnect()
				catchSpinConn = nil
			end
			return
		end
		spinAngle += math.min(dt, 0.1) * (if isSecret then 2.1 else 1.45)
		cam.CFrame = CFrame.lookAt(
			center + Vector3.new(math.sin(spinAngle) * camDist, camDist * 0.16, -math.cos(spinAngle) * camDist),
			center
		)
		if isSecret then
			local flash = Color3.fromHSV((spinAngle * 0.42) % 1, 0.85, 1)
			shine.ImageColor3 = flash
			headlineLbl.TextColor3 = if math.sin(spinAngle * 6) > 0 then rgb(255, 224, 62) else rgb(255, 58, 108)
			if cardStroke then
				cardStroke.Color = flash
			end
		end
	end)

	local vi = Format.VariantInfo(pet.variant)
	UITheme.Text(card, pet.name, UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, 208), WHITE, 3, 6)
	UITheme.Text(
		card,
		pet.rarity .. " • " .. vi.displayName,
		UDim2.new(1, -16, 0, 26),
		UDim2.fromOffset(8, 242),
		if pet.variant ~= "Normal" then vi.color else Format.RarityColor(pet.rarity),
		2.5,
		6
	)
	UITheme.Text(
		card,
		"+$" .. Format.Number(pet.income) .. "/sec in HQ!",
		UDim2.new(1, -16, 0, 26),
		UDim2.fromOffset(8, 270),
		rgb(130, 255, 110),
		2.4,
		6
	)

	UITheme.Button(
		card,
		"OkCatch",
		"AWESOME!",
		nil,
		UDim2.fromOffset(192, 46),
		UDim2.fromOffset(69, 306),
		"Green",
		12,
		function()
			if catchSpinConn then
				catchSpinConn:Disconnect()
				catchSpinConn = nil
			end
			if catchOverlay then
				catchOverlay:Destroy()
				catchOverlay = nil
			end
		end
	).ZIndex =
		10
end

function UIController.SetMeter(val: number)
	meterValue = val
	if meterMarker then
		meterMarker.Position = UDim2.new(math.clamp(val / Config.MeterMax, 0, 1), -13, 0.5, -20)
	end
	if meterNumLbl then
		meterNumLbl.Text = tostring(math.floor(val + 0.5))
		meterNumLbl.TextColor3 = if val >= Config.PerfectThreshold then rgb(255, 224, 48) else WHITE
	end
end

function UIController.GetMeter(): number
	return meterValue
end

function UIController.SetLaunchOpen(open: boolean)
	if launchStripFrame then
		launchStripFrame.Visible = open
	end
end

function UIController.IsLaunchOpen(): boolean
	return launchStripFrame ~= nil and launchStripFrame.Visible
end

function UIController.SetProximityPrompts(onGym: boolean, workoutKind: string?, onLaunch: boolean)
	if workoutKind == "PushUp" then
		currentWorkoutLabel = "PUSH-UP! [E]"
	else
		currentWorkoutLabel = "PULL-UP! [E]"
	end
	if padCtxTrainBtn then
		local lbl = padCtxTrainBtn:FindFirstChild("Label")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = currentWorkoutLabel
		end
	end
	if padCtxFrame then
		padCtxFrame.Visible = onGym and not UIController.IsLaunchOpen()
	end
	if launchCtxFrame then
		launchCtxFrame.Visible = onLaunch and not UIController.IsLaunchOpen()
	end
end

function UIController.SetAutoTrainState(on: boolean)
	autoTrainOn = on
	if autoTrainBtnFrame then
		local lbl = autoTrainBtnFrame:FindFirstChild("Label")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = if on then "AUTO TRAIN ON" else "AUTO TRAIN OFF"
		end
		UITheme.ApplyGlossTheme(autoTrainBtnFrame, if on then "Green" else "Red")
	end
end

function UIController.SetAutoLaunchState(on: boolean)
	autoLaunchOn = on
	if autoLaunchBtnFrame then
		local lbl = autoLaunchBtnFrame:FindFirstChild("Label")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = if on then "AUTO LAUNCH ON" else "AUTO LAUNCH OFF"
		end
		UITheme.ApplyGlossTheme(autoLaunchBtnFrame, if on then "Green" else "Red")
	end
end

function UIController.Update(snapshot: Types.StateSnapshot)
	latestState = snapshot
	if not hudLabels.Rebirths then
		return
	end
	local s = snapshot.Stats
	hudLabels.Rebirths.Text = Format.Number(snapshot.Rebirths)
	hudLabels.Power.Text = Format.Number(snapshot.Power)
	hudLabels.Friend.Text = tostring(s.friendBoostPct) .. "% Friend Boost"

	local nextZ = Zones.GetNextZone(snapshot.BestDistance)
	if hudLabels.BestDist then
		hudLabels.BestDist.Text = if nextZ
			then ("Best: " .. tostring(snapshot.BestDistance) .. "m • Next: " .. nextZ.name .. " (" .. tostring(
				nextZ.startDist
			) .. "m)")
			else ("Best: " .. tostring(snapshot.BestDistance) .. "m • COSMIC MASTER!")
	end

	if doomsdayPill then
		local lbl = doomsdayPill:FindFirstChild("Label")
		if s.doomsdayActive then
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = "DOOMSDAY 2x LUCK & CASH! " .. Format.Duration(s.doomsdayTimeLeft)
			end
			UITheme.ApplyGlossTheme(doomsdayPill, if s.doomsdayTimeLeft % 2 == 0 then "Red" else "Gold")
		else
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = "Doomsday Surge in " .. Format.Duration(s.doomsdayTimeLeft)
			end
			UITheme.ApplyGlossTheme(doomsdayPill, "Purple")
		end
	end

	if buffLuckPill then
		buffLuckPill.Visible = s.luckBoostLeft > 0
		local lbl = buffLuckPill:FindFirstChild("Label")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = "2x LUCK " .. Format.Duration(s.luckBoostLeft)
		end
	end
	if buffCoinPill then
		buffCoinPill.Visible = s.coinBoostLeft > 0
		local lbl = buffCoinPill:FindFirstChild("Label")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = "2x CASH " .. Format.Duration(s.coinBoostLeft)
		end
	end

	if padCtxUpgradeBtn then
		local nextPad = Config.TrainPads[snapshot.PadLevel + 1]
		local lbl = padCtxUpgradeBtn:FindFirstChild("Label")
		if nextPad then
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = "GYM $" .. Format.Number(nextPad.cost)
			end
			UITheme.ApplyGlossTheme(padCtxUpgradeBtn, if snapshot.Coins >= nextPad.cost then "Green" else "Gold")
		else
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = "GYM MAX!"
			end
			UITheme.ApplyGlossTheme(padCtxUpgradeBtn, "Blue")
		end
	end

	if notifDots.Pets then
		notifDots.Pets.Visible = canFuseAny(snapshot) or canClaimAnyMilestone(snapshot)
	end
	if notifDots.Rebirth then
		notifDots.Rebirth.Visible = snapshot.Power >= s.rebirthCostPower
	end
	if notifDots.Lures then
		local np = Config.TrainPads[snapshot.PadLevel + 1]
		local canGym = np ~= nil and snapshot.Coins >= np.cost
		local canEgg = false
		for _, egg in ipairs(Lures.List) do
			if not snapshot.OwnedLures[egg.id] and snapshot.Coins >= egg.cost then
				canEgg = true
				break
			end
		end
		notifDots.Lures.Visible = canGym or canEgg
	end

	if activePanel then
		local sig = table.concat({
			tostring(#snapshot.Pets),
			tostring(#snapshot.PenPets),
			tostring(snapshot.PenSlots),
			tostring(snapshot.PadLevel),
			tostring(snapshot.Rebirths),
			tostring(snapshot.EquippedLure),
			tostring(snapshot.EquippedTrail),
			tostring(s.indexCount),
			tostring(snapshot.Gems),
			tostring(snapshot.GroupClaimed),
			tostring(snapshot.GiftsClaimed),
			if activePanel == "Rewards" then tostring(math.floor(snapshot.SessionSeconds)) else "",
			if activePanel == "Rebirth" then tostring(math.floor(snapshot.Power)) else "",
			if activePanel == "Lures" then tostring(math.floor(snapshot.Coins / 50)) else "",
		}, "|")
		if sig ~= lastPanelSig then
			lastPanelSig = sig
			refreshActive(false)
		end
	end
end

function UIController.Init(
	remotes: Types.RemoteMap,
	onTrain: () -> (),
	onLaunch: (number) -> (),
	onAutoChange: (boolean, boolean) -> ()
)
	remotesRef = remotes
	onTrainCallback = onTrain
	onLaunchCallback = onLaunch
	onAutoChanged = onAutoChange

	local gui = Instance.new("ScreenGui")
	gui.Name = "HeroEggsHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2
	gui.Parent = player:WaitForChild("PlayerGui")
	screenGui = gui

	UITheme.InitSounds(gui)

	local hudScale = Instance.new("UIScale")
	hudScale.Parent = gui
	local function fit()
		local cam = workspace.CurrentCamera
		if cam then
			hudScale.Scale = math.clamp(cam.ViewportSize.Y / 760, 0.55, 1.25)
		end
	end
	fit()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fit)
	local initCam = workspace.CurrentCamera
	if initCam then
		initCam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	local clk = 0
	RunService.RenderStepped:Connect(function(rawDt)
		clk += math.min(rawDt, 0.1)
		local ang = (clk * 70) % 360
		for i = #UITheme.SpinningRings, 1, -1 do
			local g = UITheme.SpinningRings[i]
			if g.Parent then
				g.Rotation = ang
			else
				table.remove(UITheme.SpinningRings, i)
			end
		end
		for i = #UITheme.SpinningShines, 1, -1 do
			local s = UITheme.SpinningShines[i]
			if s.image.Parent then
				s.image.Rotation = (s.phase + clk * 28) % 360
			else
				table.remove(UITheme.SpinningShines, i)
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape then
			closeAll()
		end
	end)

	-- TOP CENTER STATS
	local topWrap = Instance.new("Frame")
	topWrap.Size = UDim2.fromOffset(460, 170)
	topWrap.Position = UDim2.new(0.5, -230, 0, 8)
	topWrap.BackgroundTransparency = 1
	topWrap.Parent = gui

	local function makeStatPill(x: number, w: number, icon: string, themeName: string, key: string)
		local p = UITheme.Button(
			topWrap,
			"Stat_" .. key,
			"0",
			nil,
			UDim2.fromOffset(w, 44),
			UDim2.fromOffset(x, 6),
			themeName,
			22,
			function()
				if key == "Rebirths" then
					UIController.OpenPanel("Rebirth")
				end
			end
		)
		local valLbl = p:FindFirstChild("Label")
		if valLbl and valLbl:IsA("TextLabel") then
			valLbl.Position = UDim2.fromOffset(42, 6)
			valLbl.Size = UDim2.new(1, -50, 0.74, 0)
			hudLabels[key] = valLbl
		end
		UITheme.Button(
			p,
			"IconBadge",
			"",
			icon,
			UDim2.fromOffset(50, 50),
			UDim2.fromOffset(-14, -3),
			themeName,
			25,
			function()
				if key == "Rebirths" then
					UIController.OpenPanel("Rebirth")
				end
			end
		).ZIndex =
			7
	end
	makeStatPill(38, 146, "🔄", "Pink", "Rebirths")
	makeStatPill(228, 190, "💪", "Gold", "Power")
	hudLabels.Friend =
		UITheme.Text(topWrap, "0% Friend Boost", UDim2.fromOffset(190, 20), UDim2.fromOffset(228, 56), WHITE, 2.2, 6)
	hudLabels.BestDist = UITheme.Text(
		topWrap,
		"Best: 0m • Next: Avengers HQ (120m)",
		UDim2.fromOffset(446, 22),
		UDim2.fromOffset(7, 82),
		rgb(255, 236, 132),
		2.2,
		6
	)

	doomsdayPill = UITheme.Button(
		topWrap,
		"DoomsdayPill",
		"Doomsday Surge in 4:00",
		nil,
		UDim2.fromOffset(316, 26),
		UDim2.fromOffset(72, 106),
		"Purple",
		10,
		function() end
	)
	buffLuckPill = UITheme.Button(
		topWrap,
		"LuckBuff",
		"2x LUCK 0:00",
		nil,
		UDim2.fromOffset(132, 26),
		UDim2.fromOffset(88, 138),
		"Green",
		10,
		function() end
	)
	buffLuckPill.Visible = false
	buffCoinPill = UITheme.Button(
		topWrap,
		"CoinBuff",
		"2x CASH 0:00",
		nil,
		UDim2.fromOffset(132, 26),
		UDim2.fromOffset(232, 138),
		"Purple",
		10,
		function() end
	)
	buffCoinPill.Visible = false

	-- FIRST-TIME TUTORIAL COMIC SPEECH BANNER!
	local tut = UITheme.Card(gui, UDim2.fromOffset(486, 86), UDim2.new(0.5, -243, 0, 174), rgb(255, 224, 62))
	tut.Name = "TutorialBanner"
	tut.BackgroundColor3 = rgb(255, 250, 226)
	tut.Visible = false
	tut.ZIndex = 14
	local tutScale = Instance.new("UIScale")
	tutScale.Name = "PopScale"
	tutScale.Parent = tut
	tutorialStepLbl = UITheme.Text(
		tut,
		"TUTORIAL 1/4",
		UDim2.fromOffset(156, 26),
		UDim2.fromOffset(12, -13),
		rgb(255, 224, 62),
		3,
		16
	)
	tutorialLbl =
		UITheme.Text(tut, "Welcome Hero!", UDim2.new(1, -110, 0, 56), UDim2.fromOffset(14, 18), OUTLINE, 0, 15)
	local tutStroke = tutorialLbl:FindFirstChildOfClass("UIStroke")
	if tutStroke then
		tutStroke.Thickness = 0
	end
	UITheme.Button(
		tut,
		"SkipTutBtn",
		"SKIP",
		nil,
		UDim2.fromOffset(80, 38),
		UDim2.new(1, -92, 0.5, -19),
		"Gray",
		10,
		function()
			if onSkipTutorial then
				onSkipTutorial()
			end
		end
	)
	tutorialBanner = tut

	-- BOTTOM-RIGHT DOCK: Heroes, Rebirth, Trails, Eggs + AUTO TRAIN / AUTO LAUNCH
	local dock = Instance.new("Frame")
	dock.Size = UDim2.fromOffset(308, 134)
	dock.Position = UDim2.new(1, -322, 1, -148)
	dock.BackgroundTransparency = 1
	dock.Parent = gui

	local tiles = {
		{
			x = 0,
			name = "Pets",
			label = "Heroes",
			icon = "🦸",
			theme = "Green",
			fn = function()
				petsTab = "Pets"
				UIController.OpenPanel("Pets")
			end,
		},
		{
			x = 78,
			name = "Rebirth",
			label = "Rebirth",
			icon = "🔄",
			theme = "Pink",
			fn = function()
				UIController.OpenPanel("Rebirth")
			end,
		},
		{
			x = 156,
			name = "Trails",
			label = "Trails",
			icon = "⚡",
			theme = "Orange",
			fn = function()
				UIController.OpenPanel("Trails")
			end,
		},
		{
			x = 234,
			name = "Lures",
			label = "Eggs",
			icon = "🥚",
			theme = "Blue",
			fn = function()
				UIController.OpenPanel("Lures")
			end,
		},
	}
	for _, item in ipairs(tiles) do
		local btn = UITheme.Button(
			dock,
			item.name .. "Btn",
			item.label,
			item.icon,
			UDim2.fromOffset(70, 70),
			UDim2.fromOffset(item.x, 4),
			item.theme,
			16,
			item.fn
		)
		if item.name == "Pets" or item.name == "Rebirth" or item.name == "Lures" then
			notifDots[item.name] = UITheme.AddNotifDot(btn)
		end
	end

	autoTrainBtnFrame = UITheme.Button(
		dock,
		"AutoTrainBtn",
		"AUTO TRAIN OFF",
		nil,
		UDim2.fromOffset(146, 36),
		UDim2.fromOffset(0, 86),
		"Red",
		12,
		function()
			UIController.SetAutoTrainState(not autoTrainOn)
			if autoTrainOn then
				UIController.SetAutoLaunchState(false)
				UIController.SetLaunchOpen(false)
			end
			if onAutoChanged then
				onAutoChanged(autoTrainOn, autoLaunchOn)
			end
		end
	)
	autoLaunchBtnFrame = UITheme.Button(
		dock,
		"AutoLaunchBtn",
		"AUTO LAUNCH OFF",
		nil,
		UDim2.fromOffset(152, 36),
		UDim2.fromOffset(152, 86),
		"Red",
		12,
		function()
			UIController.SetAutoLaunchState(not autoLaunchOn)
			if autoLaunchOn then
				UIController.SetAutoTrainState(false)
				UIController.SetLaunchOpen(true)
			else
				UIController.SetLaunchOpen(false)
			end
			if onAutoChanged then
				onAutoChanged(autoTrainOn, autoLaunchOn)
			end
		end
	)

	-- CONTEXTUAL WORKOUT & EGG LAUNCH PILLS
	local comboBadge = UITheme.Button(
		gui,
		"RepComboBadge",
		"REP COMBO x2!",
		nil,
		UDim2.fromOffset(220, 40),
		UDim2.new(0.5, -110, 1, -138),
		"Orange",
		12,
		function() end
	)
	comboBadge.Visible = false
	comboBadge.ZIndex = 18
	repComboFrame = comboBadge

	local padWrap = Instance.new("Frame")
	padWrap.Name = "GymContext"
	padWrap.Size = UDim2.fromOffset(366, 56)
	padWrap.Position = UDim2.new(0.5, -183, 1, -86)
	padWrap.BackgroundTransparency = 1
	padWrap.Visible = false
	padWrap.Parent = gui
	padCtxFrame = padWrap
	padCtxTrainBtn = UITheme.Button(
		padWrap,
		"TapTrainBtn",
		"PULL-UP! [E]",
		nil,
		UDim2.fromOffset(202, 52),
		UDim2.fromOffset(0, 2),
		"Gold",
		14,
		function()
			if onTrainCallback then
				onTrainCallback()
			end
		end
	)
	padCtxUpgradeBtn = UITheme.Button(
		padWrap,
		"CtxUpgradeGym",
		"GYM $250",
		nil,
		UDim2.fromOffset(152, 52),
		UDim2.fromOffset(212, 2),
		"Green",
		14,
		function()
			local res = remotes.UpgradePad:InvokeServer()
			if res and res.ok then
				SoundController.Upgrade()
				UIController.Notify(res.msg or "Gym Upgraded!", rgb(90, 255, 100))
			elseif res then
				SoundController.Error()
				UIController.Notify(res.err or "Need more Cash!", rgb(255, 70, 90))
			end
		end
	)

	local launchWrap = Instance.new("Frame")
	launchWrap.Name = "LaunchContext"
	launchWrap.Size = UDim2.fromOffset(252, 56)
	launchWrap.Position = UDim2.new(0.5, -126, 1, -86)
	launchWrap.BackgroundTransparency = 1
	launchWrap.Visible = false
	launchWrap.Parent = gui
	launchCtxFrame = launchWrap
	UITheme.Button(
		launchWrap,
		"OpenLaunchBtn",
		"THROW EGG! [E]",
		nil,
		UDim2.fromOffset(248, 52),
		UDim2.fromOffset(2, 2),
		"Red",
		14,
		function()
			UIController.SetLaunchOpen(true)
		end
	)

	-- LAUNCH METER STRIP
	local bottom = Instance.new("Frame")
	bottom.Name = "LaunchMeterStrip"
	bottom.Size = UDim2.fromOffset(500, 72)
	bottom.Position = UDim2.new(0.5, -250, 1, -92)
	bottom.BackgroundTransparency = 1
	bottom.Visible = false
	bottom.Parent = gui
	launchStripFrame = bottom

	local meterBg = UITheme.Card(bottom, UDim2.fromOffset(278, 36), UDim2.fromOffset(4, 20), OUTLINE)
	meterBg.BackgroundColor3 = WHITE
	local mg = Instance.new("UIGradient")
	mg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 70, 90)),
		ColorSequenceKeypoint.new(0.55, rgb(255, 168, 38)),
		ColorSequenceKeypoint.new(0.82, rgb(70, 224, 92)),
		ColorSequenceKeypoint.new(1, rgb(255, 224, 52)),
	})
	mg.Parent = meterBg

	meterMarker = Instance.new("Frame")
	meterMarker.Size = UDim2.fromOffset(26, 40)
	meterMarker.Position = UDim2.new(0, -13, 0.5, -20)
	meterMarker.BackgroundColor3 = WHITE
	meterMarker.ZIndex = 26
	UITheme.Corner(meterMarker, 8)
	UITheme.Stroke(meterMarker, OUTLINE, 3, 25)
	meterMarker.Parent = meterBg
	meterNumLbl = UITheme.Text(meterMarker, "0", UDim2.fromScale(1, 1), UDim2.new(), WHITE, 2.2, 27)
	UITheme.Text(
		bottom,
		"HIT 19-20 FOR SUPER THROW! [SPACE]",
		UDim2.fromOffset(286, 20),
		UDim2.fromOffset(2, -2),
		WHITE,
		2.2,
		6
	)
	UITheme.Button(
		bottom,
		"LaunchBtn",
		"THROW EGG!",
		nil,
		UDim2.fromOffset(152, 52),
		UDim2.fromOffset(292, 12),
		"Red",
		14,
		function()
			if onLaunchCallback then
				onLaunchCallback(meterValue)
			end
		end
	)
	UITheme.Button(
		bottom,
		"CloseMeter",
		"X",
		nil,
		UDim2.fromOffset(44, 44),
		UDim2.fromOffset(450, 16),
		"Orange",
		12,
		function()
			UIController.SetLaunchOpen(false)
			if autoLaunchOn then
				UIController.SetAutoLaunchState(false)
				if onAutoChanged then
					onAutoChanged(autoTrainOn, false)
				end
			end
		end
	)

	panels.Rebirth = UITheme.Window(gui, "Rebirth!", "🔄", "Pink", 580, 354, closeAll)
	panels.Pets = UITheme.Window(gui, "My Heroes!", "🦸", "Green", 720, 460, closeAll)
	panels.Lures = UITheme.Window(gui, "Eggs & Gym!", "🥚", "Blue", 660, 440, closeAll)
	panels.Trails = UITheme.Window(gui, "Power Trails!", "⚡", "Orange", 630, 496, closeAll)
	panels.Rewards = UITheme.Window(gui, "Rewards!", "🎁", "Gold", 720, 444, closeAll)
end

return UIController
