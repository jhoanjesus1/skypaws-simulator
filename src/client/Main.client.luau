--!strict
-- Client bootstrap for Hero Eggs: Toss & Assemble.
-- Drives the 4-step first-time player tutorial (with 3D guiding beam!),
-- Pull-Up & Push-Up workouts, Hero Egg throws & hatch animations, and unified Rewards Hub!

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RemotesModule = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local UIController = require(script.Parent.UIController)
local LaunchVisualController = require(script.Parent.LaunchVisualController)
local SoundController = require(script.Parent.SoundController)
local MainHUDBridge = require(script.Parent.MainHUDBridge)

local remotes = RemotesModule.Get()
local localPlayer = Players.LocalPlayer

local autoTrain = false
local autoLaunch = false
local teleportingNow = false
local meterPhase = 0
local busyLaunching = false
local currentSpeedBoost = false
local myPlotIndex = 1
local activeWorkoutKind = "PullUp"
local repCombo = 0
local lastRepTime = 0

-- 4-Step First-Time Player Tutorial State
local tutorialActive = false
local tutorialStep = 1 -- 1: Work out 3 reps, 2: Walk to Egg Launch Pad, 3: Throw 1 Egg, 4: Open Heroes tab
local tutorialReps = 0

local function getMyPlot(): Types.PlotConfig
	return Config.Plots[myPlotIndex] or Config.Plots[1]
end

local function updateTutorialUI()
	if not tutorialActive then
		UIController.SetTutorialBanner(false)
		LaunchVisualController.SetTutorialGuide(nil)
		return
	end
	local cfg = getMyPlot()
	if tutorialStep == 1 then
		UIController.SetTutorialBanner(
			true,
			"TUTORIAL 1/4",
			"Do 3 reps at your Pull-Up Bar or Push-Up Mat! (" .. tostring(tutorialReps) .. "/3) [E]"
		)
		LaunchVisualController.SetTutorialGuide(cfg.center + cfg.pullUpOffset)
	elseif tutorialStep == 2 then
		UIController.SetTutorialBanner(
			true,
			"TUTORIAL 2/4",
			"Awesome strength! Follow the glowing beam to the Egg Launch Pad!"
		)
		LaunchVisualController.SetTutorialGuide(Config.LaunchPadPos)
	elseif tutorialStep == 3 then
		UIController.SetTutorialBanner(true, "TUTORIAL 3/4", "Open the Launcher & throw your first Hero Egg! [SPACE]")
		LaunchVisualController.SetTutorialGuide(Config.LaunchPadPos)
	else
		UIController.SetTutorialBanner(
			true,
			"TUTORIAL 4/4",
			"Sweet hatch! Click 'Heroes' (bottom right) to view your squad!"
		)
		LaunchVisualController.SetTutorialGuide(nil)
	end
end

local function finishTutorial()
	if not tutorialActive then
		return
	end
	tutorialActive = false
	updateTutorialUI()
	local res = remotes.CompleteTutorial:InvokeServer()
	if res and res.ok and res.msg then
		SoundController.Upgrade()
		UIController.Notify(res.msg, Color3.fromRGB(90, 255, 100))
	end
end

local function doTrain(overrideKind: string?)
	local kind = overrideKind or activeWorkoutKind
	local res = remotes.TrainPower:InvokeServer(kind)
	if res and res.ok then
		SoundController.Train()
		local nowClk = os.clock()
		if (nowClk - lastRepTime) <= 3.5 then
			repCombo += 1
		else
			repCombo = 1
		end
		lastRepTime = nowClk
		if repCombo >= 2 then
			UIController.ShowRepCombo(repCombo)
		end
		if tutorialActive and tutorialStep == 1 then
			tutorialReps += 1
			if tutorialReps >= 3 then
				tutorialStep = 2
				SoundController.Upgrade()
			end
			updateTutorialUI()
		end
	elseif res and res.err and res.err ~= "cooldown" then
		UIController.Notify(res.err, Color3.fromRGB(255, 162, 34))
	end
end

local function doLaunch(meterVal: number)
	if busyLaunching then
		return
	end
	busyLaunching = true
	local res = remotes.LaunchToy:InvokeServer(meterVal)
	if not res or not res.ok then
		busyLaunching = false
		if res and res.err then
			SoundController.Error()
			UIController.Notify(res.err, Color3.fromRGB(255, 162, 34))
		end
		return
	end
	local payload = res :: Types.LaunchPayload
	SoundController.Launch(payload.quality == "PERFECT!")
	task.spawn(function()
		LaunchVisualController.PlayLaunchArc(payload, function()
			SoundController.Land()
		end, function()
			busyLaunching = false
			SoundController.Catch(payload.pet.rarity)
			local headline = if payload.pet.rarity == "Secret"
				then "SECRET HERO!!"
				elseif payload.newZoneName then ("NEW ZONE: " .. string.upper(payload.newZoneName) .. "!")
				elseif payload.newRecord then "NEW RECORD!"
				elseif payload.sweetSpot then "SUPER HATCH!"
				elseif payload.pet.isNew then "NEW HERO!"
				else (payload.quality .. " HATCH!")
			UIController.ShowCatchCard(payload.pet, headline)
			if payload.newZoneName then
				UIController.Notify(
					"Unlocked " .. payload.newZoneName .. "! +" .. tostring(Config.NewZoneGemBonus) .. " Gems!",
					Color3.fromRGB(112, 255, 132)
				)
			elseif payload.newRecord then
				UIController.Notify(
					"NEW RECORD ("
						.. tostring(payload.distance)
						.. "m)! +"
						.. tostring(Config.NewRecordGemBonus)
						.. " Gems!",
					Color3.fromRGB(255, 224, 62)
				)
			end
			if tutorialActive and tutorialStep <= 3 then
				tutorialStep = 4
				updateTutorialUI()
			end
		end)
	end)
end

UIController.Init(
	remotes,
	function()
		doTrain(activeWorkoutKind)
	end,
	doLaunch,
	function(at: boolean, al: boolean)
		local turnedTrainOn = at and not autoTrain
		local turnedLaunchOn = al and not autoLaunch
		autoTrain = at
		autoLaunch = al

		if turnedTrainOn then
			teleportingNow = true
			remotes.TeleportToPad:InvokeServer()
			task.wait(0.15)
			teleportingNow = false
			UIController.Notify("Teleported to your Hero Gym!", Color3.fromRGB(72, 212, 92))
		elseif turnedLaunchOn then
			teleportingNow = true
			remotes.TeleportToLaunch:InvokeServer()
			task.wait(0.15)
			teleportingNow = false
			UIController.SetLaunchOpen(true)
			UIController.Notify("AUTO LAUNCH active at Egg Launch Zone!", Color3.fromRGB(255, 108, 104))
		end
	end
)

UIController.SetTutorialHooks(function()
	finishTutorial()
end, function()
	if tutorialActive and tutorialStep == 4 then
		finishTutorial()
	end
end)

LaunchVisualController.Start()
local closeMainHUD = MainHUDBridge.Start(function()
	UIController.CloseAll()
end, function()
	UIController.OpenPanel("Rewards")
end)
UIController.SetWindowOpenHook(closeMainHUD)

local tutorialInitialized = false
local function applySnapshot(snap: Types.StateSnapshot?)
	if not snap then
		return
	end
	myPlotIndex = snap.PlotIndex
	LaunchVisualController.SetMyPlotIndex(myPlotIndex)
	currentSpeedBoost = snap.SpeedBoostOwned == true
	if not tutorialInitialized then
		tutorialInitialized = true
		tutorialActive = snap.TutorialDone == false
		updateTutorialUI()
	end
	UIController.Update(snap)
	LaunchVisualController.ApplyTrail(snap.EquippedTrail)
	LaunchVisualController.UpdateHeroPet(snap)
	LaunchVisualController.SetBestDistance(snap.BestDistance)
	LaunchVisualController.SetDoomsdayActive(snap.Stats.doomsdayActive)
end

remotes.StateUpdated.OnClientEvent:Connect(applySnapshot)
remotes.Notify.OnClientEvent:Connect(function(msg: unknown)
	if typeof(msg) == "string" then
		UIController.Notify(msg, Color3.fromRGB(255, 186, 62))
	end
end)
remotes.PlotsUpdated.OnClientEvent:Connect(function(plotsPayload: { Types.PlotSnapshot })
	LaunchVisualController.SyncAllPlots(plotsPayload)
end)
remotes.TrainFX.OnClientEvent:Connect(function(gain: number, kind: unknown)
	LaunchVisualController.ShowTrainGain(gain, if typeof(kind) == "string" then kind else "PullUp")
end)
remotes.PenIncomeFX.OnClientEvent:Connect(function(gain: number)
	LaunchVisualController.ShowPenCoin(gain)
end)

RunService.RenderStepped:Connect(function(rawDt)
	if UIController.IsLaunchOpen() then
		local dt = math.min(rawDt, 0.1)
		meterPhase += dt * (if currentSpeedBoost then 3.4 else 2.5)
		UIController.SetMeter(((math.sin(meterPhase) + 1) * 0.5) * Config.MeterMax)
	end
end)

task.spawn(function()
	while true do
		task.wait(if currentSpeedBoost then 0.24 else 0.36)
		local char = localPlayer.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		local onGym = false
		local onLaunch = false
		if hrp and hrp:IsA("BasePart") then
			local cfg = getMyPlot()
			local dPull = (hrp.Position - (cfg.center + cfg.pullUpOffset)).Magnitude
			local dPush = (hrp.Position - (cfg.center + cfg.pushUpOffset)).Magnitude
			onGym = math.min(dPull, dPush) <= Config.TrainMaxDistance
			activeWorkoutKind = if dPush < dPull then "PushUp" else "PullUp"
			onLaunch = (hrp.Position - Config.LaunchPadPos).Magnitude <= Config.LaunchMaxDistance
			if tutorialActive and tutorialStep == 2 and onLaunch then
				tutorialStep = 3
				UIController.SetLaunchOpen(true)
				updateTutorialUI()
			end
		end
		UIController.SetProximityPrompts(onGym, activeWorkoutKind, onLaunch)

		if autoTrain and not teleportingNow then
			if not onGym then
				autoTrain = false
				UIController.SetAutoTrainState(false)
				UIController.Notify("Left Gym — Auto Train paused!", Color3.fromRGB(255, 162, 34))
			else
				doTrain(activeWorkoutKind)
			end
		end
		if
			UIController.IsLaunchOpen()
			and not autoLaunch
			and not busyLaunching
			and not teleportingNow
			and not onLaunch
		then
			UIController.SetLaunchOpen(false)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.16)
		if autoLaunch and not busyLaunching then
			if not UIController.IsLaunchOpen() then
				UIController.SetLaunchOpen(true)
			end
			if UIController.GetMeter() >= 18.5 then
				doLaunch(UIController.GetMeter())
			end
		end
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
	if who ~= localPlayer then
		return
	end
	local act = prompt:GetAttribute("ActionType")
	local id = prompt:GetAttribute("TargetId")
	if act == "Train" and typeof(id) == "string" then
		local idxStr, kind = string.match(id, "^(%d+):(%a+)$")
		if tonumber(idxStr) ~= myPlotIndex then
			UIController.Notify("Use YOUR Hero Gym (#" .. tostring(myPlotIndex) .. ")!", Color3.fromRGB(255, 162, 34))
			return
		end
		doTrain(kind or "PullUp")
	elseif act == "OpenLaunch" then
		UIController.SetLaunchOpen(true)
	elseif act == "OpenPanel" and typeof(id) == "string" then
		UIController.OpenPanel(id)
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space and UIController.IsLaunchOpen() then
		doLaunch(UIController.GetMeter())
	elseif input.KeyCode == Enum.KeyCode.E then
		local char = localPlayer.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") then
			local cfg = getMyPlot()
			local dPull = (hrp.Position - (cfg.center + cfg.pullUpOffset)).Magnitude
			local dPush = (hrp.Position - (cfg.center + cfg.pushUpOffset)).Magnitude
			if math.min(dPull, dPush) <= Config.TrainMaxDistance then
				doTrain(if dPush < dPull then "PushUp" else "PullUp")
			elseif (hrp.Position - Config.LaunchPadPos).Magnitude <= Config.LaunchMaxDistance then
				UIController.SetLaunchOpen(true)
			end
		end
	elseif input.KeyCode == Enum.KeyCode.P then
		UIController.OpenPanel("Pets")
	elseif input.KeyCode == Enum.KeyCode.R then
		UIController.OpenPanel("Rebirth")
	elseif input.KeyCode == Enum.KeyCode.L then
		UIController.OpenPanel("Lures")
	elseif input.KeyCode == Enum.KeyCode.T then
		UIController.OpenPanel("Trails")
	elseif input.KeyCode == Enum.KeyCode.Escape then
		UIController.SetLaunchOpen(false)
		if autoLaunch then
			autoLaunch = false
			UIController.SetAutoLaunchState(false)
		end
	end
end)

task.spawn(function()
	local snap = remotes.GetState:InvokeServer()
	if snap then
		applySnapshot(snap)
	end
	local plots = remotes.GetPlots:InvokeServer()
	if plots then
		LaunchVisualController.SyncAllPlots(plots)
	end
end)

print("[Hero Eggs: Toss & Assemble] Rebuilt Client ready!")
