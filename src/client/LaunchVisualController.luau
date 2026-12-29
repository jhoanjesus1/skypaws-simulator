--!strict
-- Handles procedural Pull-Up / Push-Up workout animations (R15 & R6),
-- comic black-outlined avatar Highlight, 3D Tutorial guide beam/arrow,
-- hero egg throw wind-up -> rocket arc -> wobble-crack-POP hatch reveal -> 3-bounce hero spin!

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Trails = require(Shared:WaitForChild("Trails"))
local Pets = require(Shared:WaitForChild("Pets"))
local Format = require(Shared:WaitForChild("Format"))
local ModelBuilder = require(Shared:WaitForChild("ModelBuilder"))
local Types = require(Shared:WaitForChild("Types"))
local Zones = require(Shared:WaitForChild("Zones"))

local LaunchVisualController = {}

local localPlayer = Players.LocalPlayer
local penFolder: Folder? = nil
local fxFolder: Folder? = nil

type PenPetActor = {
	uid: string,
	plotIndex: number,
	model: Model,
	standPos: Vector3,
	faceDir: Vector3,
	phase: number,
}

type SpinBobItem = { part: BasePart, baseY: number }
type ShowcaseItem = { model: Model, basePos: Vector3, phase: number }
type CloudItem = { model: Model, basePos: Vector3, phase: number }
type ChevronItem = { part: BasePart, index: number }

local penActorsByPlot: { [number]: { PenPetActor } } = {}
local plotSigs: { [number]: string } = {}
local myPlotIndex = 1
local rainbowParts: { BasePart } = {}
local currentTrailId = ""

local heroPetModel: Model? = nil
local heroPetSig = ""
local heroPos = Vector3.new(0, 5, 40)

local spinBobItems: { SpinBobItem } = {}
local showcaseItems: { ShowcaseItem } = {}
local cloudItems: { CloudItem } = {}
local chevronItems: { ChevronItem } = {}
local worldCacheBuilt = false

-- Best-distance Launch Lane flag & Doomsday sky tint state
local bestFlagModel: Model? = nil
local lastBestDist = -1
local lastDoomsdayActive: boolean? = nil

-- 3D tutorial guide beam target
local guideTargetPos: Vector3? = nil
local guidePart: Part? = nil
local guideBeam: Beam? = nil
local guideA0: Attachment? = nil
local guideA1: Attachment? = nil

local spinTime = 0
local shakeIntensity = 0
local launchingNow = false
local workingOut = false
local started = false

local function ensureFolders()
	if not penFolder or not penFolder.Parent then
		local old = Workspace:FindFirstChild("Pets")
		if old and old:IsA("Folder") then
			penFolder = old
		else
			local f = Instance.new("Folder")
			f.Name = "Pets"
			f.Parent = Workspace
			penFolder = f
		end
	end
	if not fxFolder or not fxFolder.Parent then
		local old = Workspace:FindFirstChild("ClientFX")
		if old and old:IsA("Folder") then
			fxFolder = old
		else
			local f = Instance.new("Folder")
			f.Name = "ClientFX"
			f.Parent = Workspace
			fxFolder = f
		end
	end
end

local function applyAvatarOutline(char: Model)
	if char:FindFirstChild("ComicAvatarOutline") then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "ComicAvatarOutline"
	hl.FillTransparency = 1
	hl.OutlineColor = Config.OutlineColor
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = char
	hl.Parent = char
end

local function cacheWorldProps()
	local world = Workspace:FindFirstChild("SkyPawsWorld")
	if not world then
		return
	end
	spinBobItems = {}
	showcaseItems = {}
	cloudItems = {}
	chevronItems = {}
	for _, d in ipairs(world:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("SpinBob") then
			table.insert(spinBobItems, { part = d, baseY = tonumber(d:GetAttribute("BaseY")) or d.Position.Y })
		elseif d:IsA("BasePart") and d:GetAttribute("PulseChevron") then
			table.insert(chevronItems, { part = d, index = tonumber(d:GetAttribute("PulseChevron")) or 1 })
		elseif d:IsA("Model") and d:GetAttribute("ShowcaseSpin") then
			table.insert(showcaseItems, {
				model = d,
				basePos = Vector3.new(
					tonumber(d:GetAttribute("BaseX")) or 0,
					tonumber(d:GetAttribute("BaseY")) or 0,
					tonumber(d:GetAttribute("BaseZ")) or 0
				),
				phase = tonumber(d:GetAttribute("SpinPhase")) or 0,
			})
		elseif d:IsA("Model") and d:GetAttribute("CloudDrift") then
			table.insert(cloudItems, {
				model = d,
				basePos = Vector3.new(
					tonumber(d:GetAttribute("BaseX")) or 0,
					tonumber(d:GetAttribute("BaseY")) or 0,
					tonumber(d:GetAttribute("BaseZ")) or 0
				),
				phase = tonumber(d:GetAttribute("DriftPhase")) or 0,
			})
		end
	end
	worldCacheBuilt = #spinBobItems > 0 or #showcaseItems > 0 or #cloudItems > 0
end

local function makeFloatingText(worldPos: Vector3, text: string, color: Color3, life: number?)
	ensureFolders()
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Position = worldPos
	anchor.Parent = fxFolder

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 44)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextColor3 = color
	lbl.TextStrokeColor3 = Config.OutlineColor
	lbl.TextStrokeTransparency = 0
	lbl.Text = text
	lbl.Parent = bb

	local dur = life or 0.9
	TweenService:Create(anchor, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = worldPos + Vector3.new(0, 4.4, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(dur, Enum.EasingStyle.Linear), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(dur + 0.06, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

local function spawnShockwave(pos: Vector3, color: Color3, maxDiameter: number)
	ensureFolders()
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.1
	ring.Size = Vector3.new(0.38, 2.5, 2.5)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)
	ring.Parent = fxFolder

	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, maxDiameter, maxDiameter),
		Transparency = 1,
	}):Play()
	task.delay(0.5, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)
end

local function spawnLightPillar(pos: Vector3, color: Color3, height: number)
	ensureFolders()
	local pillar = Instance.new("Part")
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.Material = Enum.Material.Neon
	pillar.Color = color
	pillar.Transparency = 0.3
	pillar.Size = Vector3.new(height, 4.6, 4.6)
	pillar.CFrame = CFrame.new(pos + Vector3.new(0, height * 0.5, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)
	pillar.Parent = fxFolder

	TweenService:Create(pillar, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(height, 0.2, 0.2),
		Transparency = 1,
	}):Play()
	task.delay(0.9, function()
		if pillar.Parent then
			pillar:Destroy()
		end
	end)
end

local function findJoints(char: Model): (Motor6D?, Motor6D?, Motor6D?, CFrame?, CFrame?, CFrame?, BasePart?)
	local rShoulder = char:FindFirstChild("RightShoulder", true)
	local lShoulder = char:FindFirstChild("LeftShoulder", true)
	local waist = char:FindFirstChild("Waist", true)
	local rightHand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")

	if not (rShoulder and rShoulder:IsA("Motor6D")) then
		rShoulder = char:FindFirstChild("Right Shoulder", true)
	end
	if not (lShoulder and lShoulder:IsA("Motor6D")) then
		lShoulder = char:FindFirstChild("Left Shoulder", true)
	end
	if not (waist and waist:IsA("Motor6D")) then
		waist = char:FindFirstChild("RootJoint", true)
	end

	local rM = if rShoulder and rShoulder:IsA("Motor6D") then rShoulder else nil
	local lM = if lShoulder and lShoulder:IsA("Motor6D") then lShoulder else nil
	local wM = if waist and waist:IsA("Motor6D") then waist else nil
	local hand = if rightHand and rightHand:IsA("BasePart") then rightHand else nil
	return rM, lM, wM, if rM then rM.C0 else nil, if lM then lM.C0 else nil, if wM then wM.C0 else nil, hand
end

local function tweenMotor(m: Motor6D?, dur: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, target: CFrame)
	if m and m.Parent then
		TweenService:Create(m, TweenInfo.new(dur, style, dir), { C0 = target }):Play()
	end
end

function LaunchVisualController.SetTutorialGuide(target: Vector3?)
	guideTargetPos = target
	if not target then
		if guideBeam then
			guideBeam.Enabled = false
		end
		if guidePart then
			guidePart.Transparency = 1
		end
		return
	end
	ensureFolders()
	if not guidePart or not guidePart.Parent then
		local gp = Instance.new("Part")
		gp.Name = "TutorialBeacon"
		gp.Size = Vector3.new(2.2, 2.2, 2.2)
		gp.Material = Enum.Material.Neon
		gp.Color = Color3.fromRGB(255, 224, 56)
		gp.Anchored = true
		gp.CanCollide = false
		gp.CanQuery = false
		gp.Shape = Enum.PartType.Ball
		gp.Parent = fxFolder
		guidePart = gp
		local a1 = Instance.new("Attachment")
		a1.Parent = gp
		guideA1 = a1
	end
	if guidePart then
		guidePart.Transparency = 0.2
		guidePart.Position = target + Vector3.new(0, 6.5, 0)
	end
end

function LaunchVisualController.ShowTrainGain(gain: number, kind: string?)
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not (char and hrp and hrp:IsA("BasePart")) then
		return
	end
	local verb = if kind == "PushUp" then "PUSH-UP!" else "PULL-UP!"
	local off = Vector3.new((math.random() - 0.5) * 3.5, 3.0, (math.random() - 0.5) * 2.0)
	makeFloatingText(hrp.Position + off, "+" .. Format.Number(gain) .. " " .. verb, Color3.fromRGB(255, 214, 54), 0.8)
	shakeIntensity = math.max(shakeIntensity, 0.16)
	spawnShockwave(
		hrp.Position - Vector3.new(0, 2.4, 0),
		if kind == "PushUp" then Color3.fromRGB(255, 98, 118) else Color3.fromRGB(72, 206, 255),
		9
	)

	-- Snappy procedural Pull-Up or Push-Up rep animation!
	if workingOut or launchingNow then
		return
	end
	workingOut = true
	task.spawn(function()
		local rM, lM, wM, rBase, lBase, wBase = findJoints(char)
		local isR15 = rM ~= nil and rM.Name == "RightShoulder"
		if kind == "PushUp" then
			-- Drop into plank pump!
			if isR15 then
				if rBase then
					tweenMotor(
						rM,
						0.12,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						rBase * CFrame.Angles(math.rad(-88), 0, math.rad(14))
					)
				end
				if lBase then
					tweenMotor(
						lM,
						0.12,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						lBase * CFrame.Angles(math.rad(-88), 0, math.rad(-14))
					)
				end
				if wBase then
					tweenMotor(
						wM,
						0.12,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						wBase * CFrame.Angles(math.rad(-75), 0, 0)
					)
				end
			else
				if rBase then
					tweenMotor(
						rM,
						0.12,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						rBase * CFrame.Angles(0, 0, math.rad(88))
					)
				end
				if lBase then
					tweenMotor(
						lM,
						0.12,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						lBase * CFrame.Angles(0, 0, math.rad(-88))
					)
				end
				if wBase then
					tweenMotor(
						wM,
						0.12,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						wBase * CFrame.Angles(math.rad(-65), 0, 0)
					)
				end
			end
			task.wait(0.14)
			if rBase then
				tweenMotor(rM, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, rBase)
			end
			if lBase then
				tweenMotor(lM, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, lBase)
			end
			if wBase then
				tweenMotor(wM, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, wBase)
			end
			task.wait(0.12)
		else
			-- Arms reach sky-high & pull down sharply for Pull-Up rep!
			if isR15 then
				if rBase then
					tweenMotor(
						rM,
						0.1,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						rBase * CFrame.Angles(math.rad(-165), 0, math.rad(14))
					)
				end
				if lBase then
					tweenMotor(
						lM,
						0.1,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						lBase * CFrame.Angles(math.rad(-165), 0, math.rad(-14))
					)
				end
				if wBase then
					tweenMotor(wM, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, wBase * CFrame.new(0, 0.65, 0))
				end
			else
				if rBase then
					tweenMotor(
						rM,
						0.1,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						rBase * CFrame.Angles(0, 0, math.rad(165))
					)
				end
				if lBase then
					tweenMotor(
						lM,
						0.1,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out,
						lBase * CFrame.Angles(0, 0, math.rad(-165))
					)
				end
				if wBase then
					tweenMotor(wM, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, wBase * CFrame.new(0, 0, 0.65))
				end
			end
			task.wait(0.13)
			if rBase then
				tweenMotor(rM, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, rBase)
			end
			if lBase then
				tweenMotor(lM, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, lBase)
			end
			if wBase then
				tweenMotor(wM, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, wBase)
			end
			task.wait(0.12)
		end
		workingOut = false
	end)
end

function LaunchVisualController.SetMyPlotIndex(idx: number)
	myPlotIndex = idx
end

function LaunchVisualController.SetBestDistance(dist: number)
	local rounded = math.floor(dist + 0.5)
	if rounded == lastBestDist then
		return
	end
	lastBestDist = rounded
	if bestFlagModel then
		bestFlagModel:Destroy()
		bestFlagModel = nil
	end
	if rounded < 15 then
		return
	end
	ensureFolders()
	local m = Instance.new("Model")
	m.Name = "BestDistanceFlag"
	local fx = Config.LaneWidth * 0.5 - 2.6
	local fz = Config.LaneStartZ - rounded

	local pole = Instance.new("Part")
	pole.Name = "FlagPole"
	pole.Size = Vector3.new(0.6, 11.5, 0.6)
	pole.Position = Vector3.new(fx, 8.75, fz)
	pole.Color = Config.OutlineColor
	pole.Material = Enum.Material.SmoothPlastic
	pole.Anchored = true
	pole.CanCollide = false
	pole.Parent = m

	local flag = Instance.new("Part")
	flag.Name = "FlagBanner"
	flag.Size = Vector3.new(0.4, 3.0, 5.2)
	flag.Position = Vector3.new(fx, 13.0, fz + 2.6)
	flag.Color = Color3.fromRGB(255, 214, 52)
	flag.Material = Enum.Material.Neon
	flag.Anchored = true
	flag.CanCollide = false
	flag.Parent = m

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(190, 52)
	bb.StudsOffset = Vector3.new(0, 3.8, 0)
	bb.MaxDistance = 320
	bb.AlwaysOnTop = false
	bb.Parent = flag

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(255, 214, 52)
	card.BorderSizePixel = 0
	card.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.28, 0)
	c.Parent = card

	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Color = Config.OutlineColor
	st.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.92, 0.84)
	lbl.Position = UDim2.fromScale(0.04, 0.08)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeColor3 = Config.OutlineColor
	lbl.TextStrokeTransparency = 0
	lbl.Text = "YOUR BEST: " .. tostring(rounded) .. "m"
	lbl.Parent = card

	m.Parent = fxFolder
	bestFlagModel = m
end

function LaunchVisualController.SetDoomsdayActive(active: boolean)
	if lastDoomsdayActive == active then
		return
	end
	lastDoomsdayActive = active
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local ti = TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if active then
		if cc then
			TweenService:Create(cc, ti, {
				TintColor = Color3.fromRGB(255, 198, 212),
				Saturation = 0.45,
			}):Play()
		end
		if atmo then
			TweenService:Create(atmo, ti, {
				Color = Color3.fromRGB(255, 138, 178),
				Decay = Color3.fromRGB(168, 42, 118),
				Density = 0.24,
			}):Play()
		end
	else
		if cc then
			TweenService:Create(cc, ti, {
				TintColor = Color3.fromRGB(255, 252, 245),
				Saturation = 0.32,
			}):Play()
		end
		if atmo then
			TweenService:Create(atmo, ti, {
				Color = Color3.fromRGB(186, 226, 255),
				Decay = Color3.fromRGB(128, 176, 255),
				Density = 0.16,
			}):Play()
		end
	end
end

function LaunchVisualController.ShowPenCoin(gain: number)
	local mine = penActorsByPlot[myPlotIndex]
	if mine and #mine > 0 then
		local pick = mine[math.random(1, #mine)]
		makeFloatingText(
			pick.standPos + Vector3.new(0, 3.0, 0),
			"+$" .. Format.Number(gain),
			Color3.fromRGB(255, 224, 62),
			0.95
		)
	end
end

function LaunchVisualController.ApplyTrail(trailId: string)
	if trailId == currentTrailId then
		return
	end
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	currentTrailId = trailId
	for _, name in ipairs({ "SkyTrailA0", "SkyTrailA1", "SkyTrail" }) do
		local old = hrp:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local trDef = Trails.ById[trailId] or Trails.List[1]
	local a0 = Instance.new("Attachment")
	a0.Name = "SkyTrailA0"
	a0.Position = Vector3.new(0, 1.15, 0.4)
	a0.Parent = hrp
	local a1 = Instance.new("Attachment")
	a1.Name = "SkyTrailA1"
	a1.Position = Vector3.new(0, -1.15, 0.4)
	a1.Parent = hrp

	local trail = Instance.new("Trail")
	trail.Name = "SkyTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.58
	trail.LightEmission = 0.72
	trail.Color = ColorSequence.new(trDef.color1, trDef.color2)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0.08) })
	trail.Parent = hrp
end

local function refreshRainbowCache()
	rainbowParts = {}
	if penFolder then
		for _, d in ipairs(penFolder:GetDescendants()) do
			if d:IsA("BasePart") and d:GetAttribute("RainbowCycle") then
				table.insert(rainbowParts, d)
			end
		end
	end
end

function LaunchVisualController.UpdateHeroPet(snap: Types.StateSnapshot)
	ensureFolders()
	if #snap.PenPets == 0 then
		if heroPetModel then
			heroPetModel:Destroy()
			heroPetModel = nil
			heroPetSig = ""
		end
		return
	end
	local byUid: { [string]: Types.PetRecord } = {}
	for _, r in ipairs(snap.Pets) do
		byUid[r.uid] = r
	end
	local bestRec: Types.PetRecord? = nil
	local bestScore = -1
	for _, uid in ipairs(snap.PenPets) do
		local rec = byUid[uid]
		if rec then
			local def = Pets.ById[rec.petId]
			local score = (if def then def.income else 1) * Format.VariantInfo(rec.variant).multiplier
			if score > bestScore then
				bestScore = score
				bestRec = rec
			end
		end
	end
	if not bestRec then
		return
	end
	local sig = bestRec.uid .. ":" .. bestRec.petId .. ":" .. bestRec.variant
	if sig == heroPetSig and heroPetModel and heroPetModel.Parent then
		return
	end
	heroPetSig = sig
	if heroPetModel then
		heroPetModel:Destroy()
	end
	local m = ModelBuilder.BuildPet(bestRec.petId, bestRec.variant, 0.72)
	m.Name = "HeroCompanion"
	m:SetAttribute("PetUid", bestRec.uid)
	m:SetAttribute("OwnerUserId", localPlayer.UserId)
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		heroPos = hrp.Position + Vector3.new(3.5, 0, 2.5)
	end
	m:PivotTo(CFrame.new(heroPos))
	m.Parent = penFolder
	heroPetModel = m
	refreshRainbowCache()
end

function LaunchVisualController.SyncAllPlots(plotsPayload: { Types.PlotSnapshot })
	ensureFolders()
	local changedAny = false
	for _, plotInfo in ipairs(plotsPayload) do
		local idx = plotInfo.index
		local cfg = Config.Plots[idx]
		if not cfg then
			continue
		end
		local parts: { string } = {}
		for _, rec in ipairs(plotInfo.penPets) do
			table.insert(parts, rec.uid .. ":" .. rec.petId .. ":" .. rec.variant)
		end
		local sig = table.concat(parts, "|")
		if sig == (plotSigs[idx] or "") then
			continue
		end
		plotSigs[idx] = sig
		changedAny = true

		local oldList = penActorsByPlot[idx]
		if oldList then
			for _, actor in ipairs(oldList) do
				actor.model:Destroy()
			end
		end
		local newList: { PenPetActor } = {}
		penActorsByPlot[idx] = newList

		local pc = cfg.center + cfg.penOffset
		local isWest = cfg.center.X < 0
		local faceDir = if isWest then Vector3.new(1, 0, 0) else Vector3.new(-1, 0, 0)
		for i, rec in ipairs(plotInfo.penPets) do
			local def = Pets.ById[rec.petId] or Pets.List[1]
			local model = ModelBuilder.BuildPet(rec.petId, rec.variant, 0.85)
			model.Name = "HQ" .. tostring(idx) .. "_" .. rec.petId
			model:SetAttribute("PetUid", rec.uid)
			model:SetAttribute("OwnerUserId", plotInfo.ownerUserId or 0)
			local pedOff = Config.PedestalOffsets[i] or Vector3.new(0, 0, 0)
			local standBase = pc + pedOff + Vector3.new(0, 1.62, 0)
			model:PivotTo(CFrame.lookAt(standBase, standBase + faceDir))
			local boxCf, boxSize = model:GetBoundingBox()
			local footOffset = standBase.Y - (boxCf.Position.Y - boxSize.Y * 0.5)
			local standPos = Vector3.new(standBase.X, standBase.Y + footOffset + 0.08, standBase.Z)
			model:PivotTo(CFrame.lookAt(standPos, standPos + faceDir))

			-- Crisp rarity glow ring under each hero's pedestal!
			local ring = Instance.new("Part")
			ring.Name = "RarityRing"
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.14, 2.75, 2.75)
			ring.Color = Config.RarityColors[def.rarity] or Color3.fromRGB(255, 224, 62)
			ring.Material = Enum.Material.Neon
			ring.Transparency = 0.25
			ring.Anchored = true
			ring.CanCollide = false
			ring.CanQuery = false
			ring.CFrame = CFrame.new(pc + pedOff + Vector3.new(0, 1.64, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)
			ring.Parent = model

			model.Parent = penFolder

			local vInfo = Format.VariantInfo(rec.variant)
			local head = model.PrimaryPart
			if head then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(96, 26)
				bb.StudsOffset = Vector3.new(0, 3.2, 0)
				bb.MaxDistance = 68
				bb.Parent = head
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.FredokaOne
				lbl.TextScaled = true
				lbl.TextColor3 = Color3.fromRGB(255, 224, 62)
				lbl.TextStrokeColor3 = Config.OutlineColor
				lbl.TextStrokeTransparency = 0
				lbl.Text = "+$" .. Format.Number(def.income * vInfo.multiplier) .. "/s"
				lbl.Parent = bb
			end
			table.insert(newList, {
				uid = rec.uid,
				plotIndex = idx,
				model = model,
				standPos = standPos,
				faceDir = faceDir,
				phase = idx * 0.7 + i * 1.15,
			})
		end
	end
	if changedAny then
		refreshRainbowCache()
	end
end

function LaunchVisualController.PlayLaunchArc(payload: Types.LaunchPayload, onLand: () -> (), onComplete: () -> ())
	ensureFolders()
	if launchingNow then
		onLand()
		onComplete()
		return
	end
	launchingNow = true

	local isPerfect = payload.quality == "PERFECT!"
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	local cam = Workspace.CurrentCamera
	local oldType = if cam then cam.CameraType else Enum.CameraType.Custom
	local oldFov = if cam then cam.FieldOfView else 70

	local launchStart = Config.LaunchPadPos + Vector3.new(0, 4.0, -2)
	local heldEgg = ModelBuilder.BuildLure(payload.lureId, payload.lureColor, payload.lureAccent)
	heldEgg:ScaleTo(heldEgg:GetScale() * 0.72)

	-- Hero wind-up & throw animation!
	if char and hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(0, 0, -10))
		local rM, lM, wM, rBase, lBase, wBase, hand = findJoints(char)
		local isR15 = rM ~= nil and rM.Name == "RightShoulder"
		if hand then
			heldEgg:PivotTo(hand.CFrame)
			heldEgg.Parent = fxFolder
		end
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
			TweenService:Create(cam, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.lookAt(
					hrp.Position + Vector3.new(5.5, 2.2, 5.2),
					hrp.Position + Vector3.new(0, 1.0, -4)
				),
				FieldOfView = 64,
			}):Play()
		end
		spawnShockwave(
			hrp.Position - Vector3.new(0, 2.6, 0),
			if isPerfect then Color3.fromRGB(255, 224, 62) else payload.lureColor,
			14
		)

		if isR15 then
			if rBase then
				tweenMotor(
					rM,
					0.24,
					Enum.EasingStyle.Back,
					Enum.EasingDirection.Out,
					rBase * CFrame.Angles(math.rad(-145), math.rad(20), math.rad(-25))
				)
			end
			if lBase then
				tweenMotor(
					lM,
					0.24,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out,
					lBase * CFrame.Angles(math.rad(35), 0, math.rad(-28))
				)
			end
			if wBase then
				tweenMotor(
					wM,
					0.24,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out,
					wBase * CFrame.Angles(math.rad(-12), math.rad(-32), 0)
				)
			end
		else
			if rBase then
				tweenMotor(
					rM,
					0.24,
					Enum.EasingStyle.Back,
					Enum.EasingDirection.Out,
					rBase * CFrame.Angles(0, 0, math.rad(135))
				)
			end
			if lBase then
				tweenMotor(
					lM,
					0.24,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out,
					lBase * CFrame.Angles(0, 0, math.rad(-35))
				)
			end
			if wBase then
				tweenMotor(
					wM,
					0.24,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out,
					wBase * CFrame.Angles(0, 0, math.rad(-28))
				)
			end
		end
		local ws = os.clock()
		local sc = RunService.RenderStepped:Connect(function()
			if hand and hand.Parent and heldEgg.Parent then
				heldEgg:PivotTo(hand.CFrame * CFrame.new(0, -0.5, 0) * CFrame.Angles(0, (os.clock() - ws) * 14, 0))
			end
		end)
		task.wait(0.28)
		if isR15 then
			if rBase then
				tweenMotor(
					rM,
					0.11,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In,
					rBase * CFrame.Angles(math.rad(68), math.rad(-12), math.rad(18))
				)
			end
			if lBase then
				tweenMotor(
					lM,
					0.11,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In,
					lBase * CFrame.Angles(math.rad(-42), 0, math.rad(14))
				)
			end
			if wBase then
				tweenMotor(
					wM,
					0.11,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In,
					wBase * CFrame.Angles(math.rad(18), math.rad(34), 0)
				)
			end
		else
			if rBase then
				tweenMotor(
					rM,
					0.11,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In,
					rBase * CFrame.Angles(0, 0, math.rad(-75))
				)
			end
			if lBase then
				tweenMotor(
					lM,
					0.11,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In,
					lBase * CFrame.Angles(0, 0, math.rad(35))
				)
			end
			if wBase then
				tweenMotor(
					wM,
					0.11,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In,
					wBase * CFrame.Angles(0, 0, math.rad(28))
				)
			end
		end
		task.wait(0.09)
		sc:Disconnect()
		if hand and hand.Parent then
			launchStart = hand.Position
		end
		heldEgg:Destroy()
		if isPerfect then
			spawnShockwave(hrp.Position, Color3.fromRGB(255, 224, 62), 26)
			task.wait(0.06)
		end
		task.delay(0.28, function()
			if rBase then
				tweenMotor(rM, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, rBase)
			end
			if lBase then
				tweenMotor(lM, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, lBase)
			end
			if wBase then
				tweenMotor(wM, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, wBase)
			end
		end)
	else
		heldEgg:Destroy()
	end

	-- Parabolic Hero Egg flight!
	local endZ = Config.LaneStartZ - payload.distance
	local endPos = Vector3.new((math.random() - 0.5) * 10, 3.6, endZ)
	local peakHeight = math.clamp(24 + payload.distance * 0.145, 28, 134)

	local egg = ModelBuilder.BuildLure(payload.lureId, payload.lureColor, payload.lureAccent)
	egg:PivotTo(CFrame.new(launchStart))
	egg.Parent = fxFolder

	local primary = egg.PrimaryPart or egg:FindFirstChildWhichIsA("BasePart")
	local distLbl: TextLabel? = nil
	if primary and primary:IsA("BasePart") then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.9, 0)
		a0.Parent = primary
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.9, 0)
		a1.Parent = primary
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Lifetime = 0.65
		tr.LightEmission = 0.95
		tr.Color =
			ColorSequence.new(if isPerfect then Color3.fromRGB(255, 224, 56) else payload.lureColor, payload.lureAccent)
		tr.Parent = primary

		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(175, 42)
		bb.StudsOffset = Vector3.new(0, 3.2, 0)
		bb.AlwaysOnTop = true
		bb.Parent = primary
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.TextStrokeColor3 = Config.OutlineColor
		lbl.TextStrokeTransparency = 0
		lbl.Text = "0m"
		lbl.Parent = bb
		distLbl = lbl
	end

	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		TweenService:Create(cam, TweenInfo.new(0.28), { FieldOfView = if isPerfect then 88 else 78 }):Play()
	end

	local duration = math.clamp(1.0 + payload.distance / 520, 1.05, 2.05)
	local t0 = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - t0) / duration, 0, 1)
		local horiz = launchStart:Lerp(endPos, u)
		local arcY = (1 - u) * launchStart.Y + u * endPos.Y + math.sin(u * math.pi) * peakHeight
		local cur = Vector3.new(horiz.X, arcY, horiz.Z)

		egg:PivotTo(CFrame.new(cur) * CFrame.Angles(u * 14, u * 9, u * 6))
		if distLbl then
			local dNow = math.floor(payload.distance * u + 0.5)
			local zNow = Zones.GetByDistance(dNow)
			distLbl.Text = tostring(dNow) .. "m • " .. zNow.name
			distLbl.TextColor3 = zNow.accentColor
		end
		if cam then
			cam.CFrame = CFrame.lookAt(cur + Vector3.new(13, 10, 23), cur)
		end

		if u >= 1 then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			onLand()
			local rarityCol = Config.RarityColors[payload.pet.rarity] or payload.zoneColor
			if cam then
				TweenService:Create(cam, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.lookAt(endPos + Vector3.new(5.5, 4.2, 11.5), endPos + Vector3.new(0, 2.4, 0)),
				}):Play()
			end

			-- EGG WOBBLE -> CRACK -> POP HATCH REVEAL!
			task.spawn(function()
				for w = 1, 3 do
					local dir = if w % 2 == 1 then 1 else -1
					egg:PivotTo(CFrame.new(endPos + Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(20 * dir)))
					task.wait(0.11)
				end
				egg:Destroy()

				local isSecret = payload.pet.rarity == "Secret"
				local isEpicPlus = isSecret or payload.pet.rarity == "Mythic" or payload.pet.rarity == "Legendary"
				shakeIntensity = math.max(
					shakeIntensity,
					if isSecret then 1.35 elseif payload.pet.variant ~= "Normal" then 1.0 else 0.55
				)
				spawnShockwave(
					endPos,
					rarityCol,
					if isSecret then 48 elseif payload.pet.variant ~= "Normal" then 36 else 24
				)
				if payload.newRecord then
					spawnShockwave(endPos + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 224, 52), 42)
				end
				spawnLightPillar(endPos, rarityCol, if isSecret then 115 elseif isEpicPlus then 72 else 30)

				local burst = Instance.new("Part")
				burst.Size = Vector3.new(1, 1, 1)
				burst.Transparency = 1
				burst.Anchored = true
				burst.CanCollide = false
				burst.Position = endPos
				burst.Parent = fxFolder
				local em = Instance.new("ParticleEmitter")
				em.Rate = 0
				em.Lifetime = NumberRange.new(0.55, 1.15)
				em.Speed = NumberRange.new(12, 30)
				em.SpreadAngle = Vector2.new(180, 180)
				em.Color = ColorSequence.new(rarityCol, Color3.fromRGB(255, 255, 255))
				em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
				em.LightEmission = 0.9
				em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				em.Parent = burst
				em:Emit(if isSecret then 80 elseif payload.pet.variant ~= "Normal" then 64 else 36)

				local revealHero =
					ModelBuilder.BuildPet(payload.pet.petId, payload.pet.variant, if isSecret then 1.52 else 1.38)
				revealHero:PivotTo(CFrame.new(endPos + Vector3.new(0, 1.0, 0)))
				revealHero.Parent = fxFolder
				makeFloatingText(
					endPos + Vector3.new(0, 4.8, 0),
					payload.pet.name .. "! (" .. tostring(payload.distance) .. "m)",
					rarityCol,
					1.35
				)
				if payload.newZoneName then
					makeFloatingText(
						endPos + Vector3.new(0, 7.6, 0),
						"NEW ZONE: " .. payload.newZoneName .. "! +" .. tostring(Config.NewZoneGemBonus) .. "G",
						Color3.fromRGB(112, 255, 132),
						1.65
					)
				elseif payload.newRecord then
					makeFloatingText(
						endPos + Vector3.new(0, 7.6, 0),
						"NEW RECORD! +" .. tostring(Config.NewRecordGemBonus) .. "G",
						Color3.fromRGB(255, 224, 62),
						1.55
					)
				end

				local rs = os.clock()
				local hc = RunService.RenderStepped:Connect(function()
					local e = os.clock() - rs
					if revealHero.Parent then
						local bounce = math.abs(math.sin(e * 11)) * 2.5 * (1 - e * 0.5)
						revealHero:PivotTo(
							CFrame.new(endPos + Vector3.new(0, 1.0 + bounce, 0)) * CFrame.Angles(0, e * 5.2, 0)
						)
					end
				end)
				task.wait(0.85)
				hc:Disconnect()
				burst:Destroy()
				revealHero:Destroy()
				if cam then
					cam.CameraType = oldType
					TweenService:Create(cam, TweenInfo.new(0.28), { FieldOfView = oldFov }):Play()
				end
				launchingNow = false
				onComplete()
			end)
		end
	end)
end

function LaunchVisualController.Start()
	if started then
		return
	end
	started = true
	ensureFolders()
	cacheWorldProps()

	localPlayer.CharacterAdded:Connect(function(char)
		currentTrailId = ""
		task.defer(applyAvatarOutline, char)
	end)
	if localPlayer.Character then
		applyAvatarOutline(localPlayer.Character)
	end

	RunService.RenderStepped:Connect(function(rawDt)
		local dt = math.min(rawDt, 0.1)
		spinTime += dt

		if not worldCacheBuilt then
			cacheWorldProps()
		end

		if #rainbowParts > 0 then
			local col = Color3.fromHSV((spinTime * 0.45) % 1, 0.88, 1)
			for i = #rainbowParts, 1, -1 do
				local p = rainbowParts[i]
				if p.Parent then
					p.Color = col
				else
					table.remove(rainbowParts, i)
				end
			end
		end

		for i = #spinBobItems, 1, -1 do
			local item = spinBobItems[i]
			if item.part.Parent then
				item.part.CFrame = CFrame.new(
					item.part.Position.X,
					item.baseY + math.sin(spinTime * 2.5 + i * 0.6) * 0.65,
					item.part.Position.Z
				) * CFrame.Angles(0.5 + spinTime * 0.9, spinTime * 1.25, 0.25)
			else
				table.remove(spinBobItems, i)
			end
		end

		for i = #showcaseItems, 1, -1 do
			local sc = showcaseItems[i]
			if sc.model.Parent then
				sc.model:PivotTo(
					CFrame.new(sc.basePos + Vector3.new(0, math.sin(spinTime * 2.0 + sc.phase) * 0.45, 0))
						* CFrame.Angles(0, spinTime * 0.85 + sc.phase, 0)
				)
			else
				table.remove(showcaseItems, i)
			end
		end

		for i = #chevronItems, 1, -1 do
			local ch = chevronItems[i]
			if ch.part.Parent then
				local wave = (math.sin(spinTime * 4.2 - ch.index * 0.85) + 1) * 0.5
				ch.part.Transparency = 0.08 + (1 - wave) * 0.58
			else
				table.remove(chevronItems, i)
			end
		end

		for i = #cloudItems, 1, -1 do
			local cl = cloudItems[i]
			if cl.model.Parent then
				cl.model:PivotTo(
					CFrame.new(
						cl.basePos
							+ Vector3.new(
								math.sin(spinTime * 0.12 + cl.phase) * 14,
								math.cos(spinTime * 0.22 + cl.phase) * 2.2,
								0
							)
					)
				)
			else
				table.remove(cloudItems, i)
			end
		end

		-- Tutorial guiding beacon & beam!
		local gt = guideTargetPos
		if gt and guidePart and guidePart.Parent then
			guidePart.Position = gt + Vector3.new(0, 6.0 + math.sin(spinTime * 5) * 1.2, 0)
			local char = localPlayer.Character
			local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if hrp and hrp:IsA("BasePart") then
				if not guideA0 or guideA0.Parent ~= hrp then
					if guideA0 then
						guideA0:Destroy()
					end
					local a0 = Instance.new("Attachment")
					a0.Parent = hrp
					guideA0 = a0
					if guideBeam then
						guideBeam:Destroy()
					end
					local b = Instance.new("Beam")
					b.Attachment0 = a0
					b.Attachment1 = guideA1
					b.Width0 = 0.65
					b.Width1 = 0.65
					b.FaceCamera = true
					b.LightEmission = 0.9
					b.Color = ColorSequence.new(Color3.fromRGB(255, 224, 62))
					b.Parent = hrp
					guideBeam = b
				end
				if guideBeam then
					guideBeam.Enabled = true
				end
			end
		end

		-- Heroes posed proudly on their Display Pedestals across all 8 HQ Bases!
		for _, list in pairs(penActorsByPlot) do
			for _, a in ipairs(list) do
				if not a.model.Parent then
					continue
				end
				local bob = math.sin(spinTime * 3.0 + a.phase) * 0.16
				local yawSway = math.sin(spinTime * 1.4 + a.phase) * 0.2
				local p = a.standPos + Vector3.new(0, bob, 0)
				a.model:PivotTo(CFrame.lookAt(p, p + a.faceDir) * CFrame.Angles(0, yawSway, 0))
			end
		end

		-- Hero companion following player
		if heroPetModel and heroPetModel.Parent then
			local char = localPlayer.Character
			local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if hrp and hrp:IsA("BasePart") then
				local desired = (hrp.CFrame * CFrame.new(3.2, 0, 2.4)).Position
				local delta = desired - heroPos
				local flat = Vector3.new(delta.X, 0, delta.Z)
				if flat.Magnitude > 22 then
					heroPos = desired
				elseif flat.Magnitude > 0.4 then
					heroPos += delta * math.min(1, dt * 6.5)
				end
				local moving = flat.Magnitude > 0.9
				local hop = math.abs(math.sin(spinTime * (if moving then 8.5 else 3.8)))
					* (if moving then 0.85 else 0.22)
				local targetLook = Vector3.new(hrp.Position.X, hrp.Position.Y - 2.0 + hop, hrp.Position.Z)
				local atPos = Vector3.new(heroPos.X, hrp.Position.Y - 2.0 + hop, heroPos.Z)
				if (targetLook - atPos).Magnitude > 0.05 then
					heroPetModel:PivotTo(CFrame.lookAt(atPos, targetLook))
				end
			end
		end

		if shakeIntensity > 0.01 then
			local cam = Workspace.CurrentCamera
			if cam and cam.CameraType == Enum.CameraType.Custom then
				cam.CFrame = cam.CFrame
					* CFrame.new((math.random() - 0.5) * shakeIntensity, (math.random() - 0.5) * shakeIntensity, 0)
			end
			shakeIntensity = math.max(0, shakeIntensity - dt * 2.8)
		end
	end)
end

return LaunchVisualController
