--!strict
-- Cartoony comic-book world with bold BLACK OUTLINES on every structure!
--   - Crisp SmoothPlastic cel-shaded palette with baked dark outline shells (zero Highlight cap!)
--   - 8 Player Plots: Hero Base (white/pastel picket fence + mini HQ shelter)
--     + Pull-Up Bar Rig AND Push-Up Mat Station (tier-colored & animated!)
--   - Monumental Launch Arch with pulsing chevrons
--   - 5 Superhero Biomes: Midtown City, Avengers HQ, Wakanda Ridge, Asgard Bifrost, Cosmic Summit!

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Zones = require(Shared:WaitForChild("Zones"))
local Format = require(Shared:WaitForChild("Format"))
local ModelBuilder = require(Shared:WaitForChild("ModelBuilder"))

local WorldService = {}

local OUTLINE = Config.OutlineColor

type PedestalVisual = {
	top: Part,
	trim: Part,
}

type PlotVisuals = {
	plotColor: Color3,
	title: TextLabel,
	subtitle: TextLabel,
	pullTitle: TextLabel,
	pushTitle: TextLabel,
	pullBar: BasePart,
	pushTrim: BasePart,
	pedestals: { PedestalVisual },
}

local plotVisuals: { [number]: PlotVisuals } = {}

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	collide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.CanQuery = p.CanCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeOutlinedBox(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	collide: boolean?,
	outlineThick: number?
): Part
	local thick = outlineThick or 0.34
	-- Baked dark outer shell gives EVERY block a bold cartoon black outline with zero performance cap!
	makePart(
		parent,
		name .. "_OL",
		size + Vector3.new(thick, thick, thick),
		cf,
		OUTLINE,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		0,
		false
	)
	return makePart(parent, name, size, cf, color, Enum.Material.SmoothPlastic, Enum.PartType.Block, 0, collide)
end

local function makeOutlinedSphere(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	collide: boolean?,
	thick: number?
): Part
	local t = thick or 0.42
	local ol = makePart(
		parent,
		name .. "_OL",
		size + Vector3.new(t, t, t),
		cf,
		OUTLINE,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		0,
		false
	)
	local smOl = Instance.new("SpecialMesh")
	smOl.MeshType = Enum.MeshType.Sphere
	smOl.Parent = ol
	local p = makePart(parent, name, size, cf, color, Enum.Material.SmoothPlastic, Enum.PartType.Block, 0, collide)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end

local function makeWorldSign(
	parent: BasePart,
	title: string,
	subtitle: string,
	accent: Color3,
	offset: Vector3?,
	studSize: UDim2?,
	maxDist: number?
): (TextLabel, TextLabel)
	local bb = Instance.new("BillboardGui")
	bb.Name = "WorldSign"
	bb.Size = studSize or UDim2.fromScale(9.2, 2.7)
	bb.StudsOffset = offset or Vector3.new(0, 5.8, 0)
	bb.MaxDistance = maxDist or 68
	bb.AlwaysOnTop = false
	bb.Parent = parent

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	card.BorderSizePixel = 0
	card.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.24, 0)
	c.Parent = card

	local st = Instance.new("UIStroke")
	st.Thickness = 3.5
	st.Color = OUTLINE
	st.Parent = card

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(234, 240, 255))
	grad.Parent = card

	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.92, 0.56)
	t.Position = UDim2.fromScale(0.04, 0.06)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = accent
	t.TextStrokeColor3 = OUTLINE
	t.TextStrokeTransparency = 0
	t.Text = title
	t.Parent = card

	local s = Instance.new("TextLabel")
	s.Size = UDim2.fromScale(0.92, 0.34)
	s.Position = UDim2.fromScale(0.04, 0.6)
	s.BackgroundTransparency = 1
	s.Font = Enum.Font.GothamBlack
	s.TextScaled = true
	s.TextColor3 = Color3.fromRGB(36, 40, 56)
	s.Text = subtitle
	s.Parent = card

	return t, s
end

local function setupLighting()
	for _, child in ipairs(Lighting:GetChildren()) do
		if
			child:IsA("Sky")
			or child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("ColorCorrectionEffect")
			or child:IsA("SunRaysEffect")
		then
			child:Destroy()
		end
	end
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.05
	Lighting.Ambient = Color3.fromRGB(138, 148, 178)
	Lighting.OutdoorAmbient = Color3.fromRGB(168, 186, 224)
	Lighting.ShadowSoftness = 0.2
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.35

	local sky = Instance.new("Sky")
	sky.SkyboxBk = "rbxasset://textures/sky/sky512_bk.tex"
	sky.SkyboxDn = "rbxasset://textures/sky/sky512_dn.tex"
	sky.SkyboxFt = "rbxasset://textures/sky/sky512_ft.tex"
	sky.SkyboxLf = "rbxasset://textures/sky/sky512_lf.tex"
	sky.SkyboxRt = "rbxasset://textures/sky/sky512_rt.tex"
	sky.SkyboxUp = "rbxasset://textures/sky/sky512_up.tex"
	sky.SunAngularSize = 18
	sky.Parent = Lighting

	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.16
	atmo.Offset = 0.2
	atmo.Color = Color3.fromRGB(186, 226, 255)
	atmo.Decay = Color3.fromRGB(128, 176, 255)
	atmo.Glare = 0.15
	atmo.Haze = 0.38
	atmo.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.14
	bloom.Size = 14
	bloom.Threshold = 1.48
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.02
	cc.Contrast = 0.12
	cc.Saturation = 0.32
	cc.TintColor = Color3.fromRGB(255, 252, 245)
	cc.Parent = Lighting
end

local function addComicTree(parent: Instance, pos: Vector3, scale: number, leafColor: Color3)
	local m = Instance.new("Model")
	m.Name = "ComicTree"
	makeOutlinedBox(
		m,
		"Trunk",
		Vector3.new(2.1 * scale, 7.2 * scale, 2.1 * scale),
		CFrame.new(pos + Vector3.new(0, 3.6 * scale, 0)),
		Color3.fromRGB(152, 96, 56),
		true,
		0.32
	)
	makeOutlinedSphere(
		m,
		"Top1",
		Vector3.new(8.2 * scale, 6.2 * scale, 8.2 * scale),
		CFrame.new(pos + Vector3.new(0, 8.4 * scale, 0)),
		leafColor,
		true,
		0.5
	)
	makeOutlinedSphere(
		m,
		"Top2",
		Vector3.new(5.6 * scale, 4.8 * scale, 5.6 * scale),
		CFrame.new(pos + Vector3.new(1.8 * scale, 10.6 * scale, 0.8 * scale)),
		leafColor:Lerp(Color3.fromRGB(255, 255, 198), 0.25),
		false,
		0.44
	)
	m.Parent = parent
end

local function addComicBuilding(parent: Instance, pos: Vector3, w: number, h: number, col: Color3, winCol: Color3)
	local m = Instance.new("Model")
	m.Name = "CityTower"
	makeOutlinedBox(m, "Body", Vector3.new(w, h, w), CFrame.new(pos + Vector3.new(0, h * 0.5, 0)), col, false, 0.65)
	makeOutlinedBox(
		m,
		"Roof",
		Vector3.new(w + 1.4, 1.4, w + 1.4),
		CFrame.new(pos + Vector3.new(0, h + 0.7, 0)),
		winCol,
		false,
		0.4
	)
	for r = 1, 3 do
		local wy = pos.Y + h * (0.24 * r)
		makePart(
			m,
			"Win" .. tostring(r),
			Vector3.new(w * 0.65, 2.0, w + 0.75),
			CFrame.new(pos.X, wy, pos.Z),
			winCol,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0,
			false
		)
	end
	m.Parent = parent
end

local function addComicCloud(parent: Instance, pos: Vector3, scale: number, drift: boolean?)
	local m = Instance.new("Model")
	m.Name = "SkyCloud"
	local p1 = makeOutlinedSphere(
		m,
		"Puff1",
		Vector3.new(22 * scale, 8.8 * scale, 15 * scale),
		CFrame.new(pos),
		Color3.fromRGB(252, 254, 255),
		false,
		0.55
	)
	makeOutlinedSphere(
		m,
		"Puff2",
		Vector3.new(14 * scale, 7.0 * scale, 11 * scale),
		CFrame.new(pos + Vector3.new(-7.5 * scale, -1 * scale, 1 * scale)),
		Color3.fromRGB(246, 250, 255),
		false,
		0.5
	)
	makeOutlinedSphere(
		m,
		"Puff3",
		Vector3.new(15 * scale, 7.4 * scale, 12 * scale),
		CFrame.new(pos + Vector3.new(7.5 * scale, -0.8 * scale, -1 * scale)),
		Color3.fromRGB(246, 250, 255),
		false,
		0.5
	)
	m.PrimaryPart = p1
	if drift then
		m:SetAttribute("CloudDrift", true)
		m:SetAttribute("BaseX", pos.X)
		m:SetAttribute("BaseY", pos.Y)
		m:SetAttribute("BaseZ", pos.Z)
		m:SetAttribute("DriftPhase", math.random() * math.pi * 2)
	end
	m.Parent = parent
end

local function addWorkoutStations(folder: Instance, plotCfg: any): (TextLabel, TextLabel, BasePart, BasePart)
	local pullPos = plotCfg.center + plotCfg.pullUpOffset
	local pushPos = plotCfg.center + plotCfg.pushUpOffset
	local accent = plotCfg.color

	-- === PULL-UP BAR RIG (chunky cartoon outlined frame!) ===
	makeOutlinedBox(
		folder,
		"PullMat",
		Vector3.new(10.5, 0.7, 9.0),
		CFrame.new(pullPos + Vector3.new(0, 0.35, 0)),
		Color3.fromRGB(52, 118, 224),
		true,
		0.28
	)
	for _, sx in ipairs({ -3.8, 3.8 }) do
		makeOutlinedBox(
			folder,
			"PullPost",
			Vector3.new(1.0, 9.4, 1.0),
			CFrame.new(pullPos + Vector3.new(sx, 5.0, -2.2)),
			Color3.fromRGB(240, 244, 255),
			true,
			0.28
		)
		makeOutlinedBox(
			folder,
			"PullFoot",
			Vector3.new(2.0, 0.9, 2.8),
			CFrame.new(pullPos + Vector3.new(sx, 0.85, -2.2)),
			accent,
			true,
			0.25
		)
	end
	local pullBar = makeOutlinedBox(
		folder,
		"PullGripBar",
		Vector3.new(8.8, 0.72, 0.72),
		CFrame.new(pullPos + Vector3.new(0, 9.4, -2.2)),
		accent,
		false,
		0.28
	)
	makeOutlinedBox(
		folder,
		"PullSignBar",
		Vector3.new(6.8, 0.9, 0.45),
		CFrame.new(pullPos + Vector3.new(0, 10.6, -2.2)),
		Color3.fromRGB(255, 224, 62),
		false,
		0.26
	)
	local pullT, _ = makeWorldSign(
		pullBar,
		"PULL-UPS • LV.1",
		"[E] Reps!",
		accent,
		Vector3.new(0, 4.0, 0),
		UDim2.fromScale(6.8, 2.0),
		46
	)

	local ppPull = Instance.new("ProximityPrompt")
	ppPull.ActionText = "Do Pull-Ups!"
	ppPull.ObjectText = "Pull-Up Bar #" .. tostring(plotCfg.index)
	ppPull.MaxActivationDistance = 14
	ppPull.HoldDuration = 0
	ppPull.RequiresLineOfSight = false
	ppPull:SetAttribute("ActionType", "Train")
	ppPull:SetAttribute("TargetId", tostring(plotCfg.index) .. ":PullUp")
	ppPull.Parent = pullBar

	-- === PUSH-UP MAT STATION (with comic dumbbells!) ===
	local pushTrim = makeOutlinedBox(
		folder,
		"PushMatBorder",
		Vector3.new(10.8, 0.55, 9.2),
		CFrame.new(pushPos + Vector3.new(0, 0.28, 0)),
		accent,
		true,
		0.28
	)
	local pushMat = makeOutlinedBox(
		folder,
		"PushMat",
		Vector3.new(9.2, 0.65, 7.6),
		CFrame.new(pushPos + Vector3.new(0, 0.4, 0)),
		Color3.fromRGB(255, 98, 118),
		true,
		0.22
	)
	-- Cute twin dumbbells beside mat
	for _, dz in ipairs({ -2.8, 2.8 }) do
		makeOutlinedBox(
			folder,
			"DbBar",
			Vector3.new(2.2, 0.42, 0.42),
			CFrame.new(pushPos + Vector3.new(3.5, 1.0, dz)),
			Color3.fromRGB(220, 228, 244),
			false,
			0.16
		)
		for _, ox in ipairs({ -1.1, 1.1 }) do
			makeOutlinedBox(
				folder,
				"DbWeight",
				Vector3.new(0.7, 1.2, 1.2),
				CFrame.new(pushPos + Vector3.new(3.5 + ox, 1.0, dz)),
				accent,
				false,
				0.18
			)
		end
	end
	local pushT, _ = makeWorldSign(
		pushMat,
		"PUSH-UPS • LV.1",
		"[E] Reps!",
		Color3.fromRGB(255, 98, 118),
		Vector3.new(0, 4.4, 0),
		UDim2.fromScale(6.8, 2.0),
		46
	)

	local ppPush = Instance.new("ProximityPrompt")
	ppPush.ActionText = "Do Push-Ups!"
	ppPush.ObjectText = "Push-Up Mat #" .. tostring(plotCfg.index)
	ppPush.MaxActivationDistance = 14
	ppPush.HoldDuration = 0
	ppPush.RequiresLineOfSight = false
	ppPush:SetAttribute("ActionType", "Train")
	ppPush:SetAttribute("TargetId", tostring(plotCfg.index) .. ":PushUp")
	ppPush.Parent = pushMat

	return pullT, pushT, pullBar, pushTrim
end

local function buildPlayerPlot(parent: Instance, plotCfg: any)
	local folder = Instance.new("Folder")
	folder.Name = "Plot_" .. tostring(plotCfg.index)
	folder.Parent = parent

	local penCenter = plotCfg.center + plotCfg.penOffset
	local isWest = plotCfg.center.X < 0
	local penSize = 26

	-- Bold black-outlined terrace deck
	makeOutlinedBox(
		folder,
		"PlotDeck",
		Vector3.new(56, 0.55, 42),
		CFrame.new(plotCfg.center + Vector3.new(0, 0.18, 0)),
		Color3.fromRGB(250, 246, 232),
		true,
		0.55
	)
	makeOutlinedBox(
		folder,
		"PenFloor",
		Vector3.new(penSize, 0.65, penSize),
		CFrame.new(penCenter + Vector3.new(0, 0.36, 0)),
		Color3.fromRGB(108, 224, 92),
		true,
		0.4
	)

	-- Comic white-and-accent picket fence with thick black outlines!
	local postH = 4.0
	for i = -2, 2 do
		local off = i * 6.0
		for _, zEdge in ipairs({ penCenter.Z - penSize * 0.5, penCenter.Z + penSize * 0.5 }) do
			makeOutlinedBox(
				folder,
				"Post",
				Vector3.new(1.15, postH, 1.15),
				CFrame.new(penCenter.X + off, penCenter.Y + postH * 0.5, zEdge),
				Color3.fromRGB(255, 255, 255),
				true,
				0.24
			)
			makeOutlinedBox(
				folder,
				"Cap",
				Vector3.new(1.45, 0.38, 1.45),
				CFrame.new(penCenter.X + off, penCenter.Y + postH + 0.2, zEdge),
				plotCfg.color,
				false,
				0.2
			)
		end
		local backX = if isWest then penCenter.X - penSize * 0.5 else penCenter.X + penSize * 0.5
		makeOutlinedBox(
			folder,
			"Post",
			Vector3.new(1.15, postH, 1.15),
			CFrame.new(backX, penCenter.Y + postH * 0.5, penCenter.Z + off),
			Color3.fromRGB(255, 255, 255),
			true,
			0.24
		)
		if math.abs(i) >= 1 then
			local frontX = if isWest then penCenter.X + penSize * 0.5 else penCenter.X - penSize * 0.5
			makeOutlinedBox(
				folder,
				"Post",
				Vector3.new(1.15, postH, 1.15),
				CFrame.new(frontX, penCenter.Y + postH * 0.5, penCenter.Z + off),
				Color3.fromRGB(255, 255, 255),
				true,
				0.24
			)
		end
	end
	makeOutlinedBox(
		folder,
		"RailN",
		Vector3.new(penSize, 0.65, 0.55),
		CFrame.new(penCenter.X, penCenter.Y + 2.3, penCenter.Z - penSize * 0.5),
		Color3.fromRGB(255, 255, 255),
		true,
		0.2
	)
	makeOutlinedBox(
		folder,
		"RailS",
		Vector3.new(penSize, 0.65, 0.55),
		CFrame.new(penCenter.X, penCenter.Y + 2.3, penCenter.Z + penSize * 0.5),
		Color3.fromRGB(255, 255, 255),
		true,
		0.2
	)
	local backX = if isWest then penCenter.X - penSize * 0.5 else penCenter.X + penSize * 0.5
	makeOutlinedBox(
		folder,
		"RailBack",
		Vector3.new(0.55, 0.65, penSize),
		CFrame.new(backX, penCenter.Y + 2.3, penCenter.Z),
		Color3.fromRGB(255, 255, 255),
		true,
		0.2
	)

	-- Hero HQ gateway facade anchored at rear fence (leaves all 12 pedestals 100% clear!)
	local backWallX = backX + (if isWest then -1.8 else 1.8)
	makeOutlinedBox(
		folder,
		"HQBase",
		Vector3.new(3.6, 5.4, 9.2),
		CFrame.new(backWallX, penCenter.Y + 3.0, penCenter.Z),
		Color3.fromRGB(255, 250, 236),
		true,
		0.34
	)
	makeOutlinedBox(
		folder,
		"HQRoof",
		Vector3.new(4.8, 1.3, 10.6),
		CFrame.new(backWallX, penCenter.Y + 6.0, penCenter.Z),
		plotCfg.color,
		true,
		0.34
	)

	-- Central golden runway plaza + entrance runner between the 12 pedestals!
	makeOutlinedBox(
		folder,
		"HQPlazaTrim",
		Vector3.new(8.2, 0.14, 8.2),
		CFrame.new(penCenter + Vector3.new(0, 0.72, 0)),
		plotCfg.color,
		false,
		0.2
	)
	makeOutlinedBox(
		folder,
		"HQPlazaCarpet",
		Vector3.new(5.8, 0.18, 5.8),
		CFrame.new(penCenter + Vector3.new(0, 0.76, 0)),
		Color3.fromRGB(255, 224, 72),
		false,
		0.14
	)
	local runnerDir = if isWest then 1 else -1
	makeOutlinedBox(
		folder,
		"HQRunner",
		Vector3.new(9.2, 0.16, 2.1),
		CFrame.new(penCenter + Vector3.new(runnerDir * 8.3, 0.74, 0)),
		Color3.fromRGB(255, 214, 62),
		false,
		0.16
	)

	-- 12 symmetrical black-outlined Display Pedestals (slots 1..penSlots glow, locked slots dim!)
	local pedestals: { PedestalVisual } = {}
	for i, off in ipairs(Config.PedestalOffsets) do
		local pPos = penCenter + off
		makeOutlinedBox(
			folder,
			"PedBase_" .. tostring(i),
			Vector3.new(3.5, 0.75, 3.5),
			CFrame.new(pPos + Vector3.new(0, 0.85, 0)),
			Color3.fromRGB(244, 248, 255),
			true,
			0.24
		)
		local unlocked = i <= Config.StartingPenSlots
		local trim = makePart(
			folder,
			"PedTrim_" .. tostring(i),
			Vector3.new(3.25, 0.2, 3.25),
			CFrame.new(pPos + Vector3.new(0, 1.28, 0)),
			if unlocked then plotCfg.color else Color3.fromRGB(92, 98, 120),
			if unlocked then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			Enum.PartType.Block,
			if unlocked then 0.08 else 0.45,
			false
		)
		local top = makeOutlinedBox(
			folder,
			"PedTop_" .. tostring(i),
			Vector3.new(2.85, 0.34, 2.85),
			CFrame.new(pPos + Vector3.new(0, 1.44, 0)),
			if unlocked then Color3.fromRGB(255, 224, 92) else Color3.fromRGB(82, 88, 108),
			true,
			0.2
		)
		table.insert(pedestals, { top = top, trim = trim })
	end

	local signAnchor = makePart(
		folder,
		"PenSignAnchor",
		Vector3.new(2, 2, 2),
		CFrame.new(penCenter + Vector3.new(0, 6.8, 0)),
		plotCfg.color,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		1,
		false
	)
	local tLbl, sLbl = makeWorldSign(
		signAnchor,
		"HQ #" .. tostring(plotCfg.index) .. " (OPEN)",
		"Open Hero Base",
		plotCfg.color,
		Vector3.new(0, 2.8, 0),
		UDim2.fromScale(9.0, 2.6),
		44
	)

	local penPrompt = Instance.new("ProximityPrompt")
	penPrompt.ActionText = "Manage Heroes"
	penPrompt.ObjectText = "Hero Base"
	penPrompt.MaxActivationDistance = 18
	penPrompt.HoldDuration = 0
	penPrompt.RequiresLineOfSight = false
	penPrompt:SetAttribute("ActionType", "OpenPanel")
	penPrompt:SetAttribute("TargetId", "Pets")
	penPrompt.Parent = signAnchor

	local pullT, pushT, pullBar, pushTrim = addWorkoutStations(folder, plotCfg)
	plotVisuals[plotCfg.index] = {
		plotColor = plotCfg.color,
		title = tLbl,
		subtitle = sLbl,
		pullTitle = pullT,
		pushTitle = pushT,
		pullBar = pullBar,
		pushTrim = pushTrim,
		pedestals = pedestals,
	}
end

function WorldService.UpdatePlotSign(
	plotIndex: number,
	ownerName: string?,
	incomePerSec: number?,
	padLevel: number?,
	penSlots: number?
)
	local vis = plotVisuals[plotIndex]
	if not vis then
		return
	end
	local lvl = math.clamp(padLevel or 1, 1, #Config.TrainPads)
	local padDef = Config.TrainPads[lvl] or Config.TrainPads[1]
	local unlockedSlots = if ownerName
		then math.clamp(penSlots or Config.StartingPenSlots, 1, Config.MaxPenSlots)
		else Config.StartingPenSlots
	for i, ped in ipairs(vis.pedestals) do
		local isOpen = i <= unlockedSlots
		ped.top.Color = if isOpen then Color3.fromRGB(255, 224, 92) else Color3.fromRGB(82, 88, 108)
		ped.trim.Color = if isOpen then vis.plotColor else Color3.fromRGB(92, 98, 120)
		ped.trim.Material = if isOpen then Enum.Material.Neon else Enum.Material.SmoothPlastic
		ped.trim.Transparency = if isOpen then 0.08 else 0.45
	end
	if ownerName then
		vis.title.Text = ownerName .. "'s HQ"
		local inc = incomePerSec or 0
		vis.subtitle.Text = if inc > 0 then ("+$" .. Format.Number(inc) .. "/s!") else "Place heroes here!"
		vis.pullTitle.Text = "PULL-UPS • LV." .. tostring(lvl)
		vis.pushTitle.Text = "PUSH-UPS • LV." .. tostring(lvl)
		vis.pullBar.Color = padDef.color
		vis.pushTrim.Color = padDef.color
	else
		vis.title.Text = "HQ #" .. tostring(plotIndex) .. " (OPEN)"
		vis.subtitle.Text = "Open Hero Base"
		vis.pullTitle.Text = "PULL-UPS • LV.1"
		vis.pushTitle.Text = "PUSH-UPS • LV.1"
	end
end

local function addShowcasePodium(
	parent: Instance,
	basePos: Vector3,
	petId: string,
	badgeTitle: string,
	heroTitle: string,
	accent: Color3,
	scale: number,
	includePillar: boolean
)
	local topY = basePos.Y
	if includePillar then
		makeOutlinedBox(
			parent,
			"ShowcaseBase_" .. petId,
			Vector3.new(9.6, 2.2, 9.6),
			CFrame.new(basePos + Vector3.new(0, 1.1, 0)),
			Color3.fromRGB(246, 248, 255),
			true,
			0.45
		)
		makeOutlinedBox(
			parent,
			"ShowcaseStep_" .. petId,
			Vector3.new(7.4, 3.6, 7.4),
			CFrame.new(basePos + Vector3.new(0, 4.0, 0)),
			Color3.fromRGB(36, 40, 56),
			true,
			0.4
		)
		makePart(
			parent,
			"ShowcaseRim_" .. petId,
			Vector3.new(8.0, 0.55, 8.0),
			CFrame.new(basePos + Vector3.new(0, 5.9, 0)),
			accent,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0.05,
			false
		)
		topY = basePos.Y + 6.2
	else
		makeOutlinedBox(
			parent,
			"ShowcaseCrownBase_" .. petId,
			Vector3.new(8.6, 1.2, 8.6),
			CFrame.new(basePos + Vector3.new(0, 0.6, 0)),
			Color3.fromRGB(255, 214, 62),
			true,
			0.38
		)
		makePart(
			parent,
			"ShowcaseCrownRim_" .. petId,
			Vector3.new(9.1, 0.45, 9.1),
			CFrame.new(basePos + Vector3.new(0, 1.3, 0)),
			accent,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0.05,
			false
		)
		topY = basePos.Y + 1.55
	end

	local model = ModelBuilder.BuildPet(petId, "Normal", scale)
	model.Name = "ShowcaseHero_" .. petId
	model:PivotTo(CFrame.new(basePos.X, topY, basePos.Z))
	local boxCf, boxSize = model:GetBoundingBox()
	local bottomOffset = (topY - (boxCf.Position.Y - boxSize.Y * 0.5))
	local standPos = Vector3.new(basePos.X, topY + bottomOffset + 0.15, basePos.Z)
	model:PivotTo(CFrame.new(standPos))
	model:SetAttribute("ShowcaseSpin", true)
	model:SetAttribute("BaseX", standPos.X)
	model:SetAttribute("BaseY", standPos.Y)
	model:SetAttribute("BaseZ", standPos.Z)
	model:SetAttribute("SpinPhase", if includePillar then (if basePos.X < 0 then 0 else 1.8) else 0.9)
	model.Parent = parent

	local anchor = makePart(
		parent,
		"ShowcaseSign_" .. petId,
		Vector3.new(1, 1, 1),
		CFrame.new(basePos.X, topY + boxSize.Y + 2.8, basePos.Z),
		accent,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		1,
		false
	)
	makeWorldSign(anchor, badgeTitle, heroTitle, accent, Vector3.new(0, 0.6, 0), UDim2.fromScale(9.8, 2.8), 140)
end

local function buildLaunchPad(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LaunchPad"
	folder.Parent = parent

	local pos = Config.LaunchPadPos
	makeOutlinedBox(
		folder,
		"ThrowDeck",
		Vector3.new(28, 1.4, 15),
		CFrame.new(pos + Vector3.new(0, 0.7, 0)),
		Color3.fromRGB(255, 224, 62),
		true,
		0.45
	)
	makeOutlinedBox(
		folder,
		"InnerRing",
		Vector3.new(20, 0.4, 11),
		CFrame.new(pos + Vector3.new(0, 1.35, 0)),
		Color3.fromRGB(232, 48, 62),
		false,
		0.25
	)

	-- Comic Hero Launch Arch with thick black outlines!
	for _, sx in ipairs({ -16.5, 16.5 }) do
		makeOutlinedBox(
			folder,
			"ArchBase",
			Vector3.new(5.0, 2.0, 5.0),
			CFrame.new(pos + Vector3.new(sx, 1.0, -4.5)),
			Color3.fromRGB(255, 214, 62),
			true,
			0.4
		)
		makeOutlinedBox(
			folder,
			"ArchPillar",
			Vector3.new(3.4, 24, 3.4),
			CFrame.new(pos + Vector3.new(sx, 14, -4.5)),
			Color3.fromRGB(252, 253, 255),
			true,
			0.42
		)
		makeOutlinedBox(
			folder,
			"ArchCap",
			Vector3.new(5.0, 1.6, 5.0),
			CFrame.new(pos + Vector3.new(sx, 26.4, -4.5)),
			Color3.fromRGB(232, 48, 62),
			true,
			0.4
		)
	end
	makeOutlinedBox(
		folder,
		"ArchBeam",
		Vector3.new(39, 4.0, 4.0),
		CFrame.new(pos + Vector3.new(0, 28, -4.5)),
		Color3.fromRGB(232, 48, 62),
		true,
		0.45
	)

	-- 3 Giant Showcase Podiums flanking & crowning the Launch Arch!
	addShowcasePodium(
		folder,
		pos + Vector3.new(-26, 0, -4.5),
		"VenomHero",
		"SECRET!",
		"Venom • Wakanda",
		Color3.fromRGB(255, 42, 86),
		1.95,
		true
	)
	addShowcasePodium(
		folder,
		pos + Vector3.new(26, 0, -4.5),
		"PhoenixHero",
		"SECRET!",
		"Phoenix • Summit",
		Color3.fromRGB(255, 112, 32),
		1.95,
		true
	)
	addShowcasePodium(
		folder,
		pos + Vector3.new(0, 30.0, -4.5),
		"ThanosHero",
		"MYTHIC!",
		"Thanos • Cosmic",
		Color3.fromRGB(255, 68, 148),
		1.95,
		false
	)

	for i = 1, 5 do
		local chev = makeOutlinedBox(
			folder,
			"Chevron_" .. tostring(i),
			Vector3.new(6.8, 0.28, 2.2),
			CFrame.new(pos.X, 3.38, 36 - i * 8),
			Color3.fromRGB(255, 206, 52),
			false,
			0.2
		)
		chev:SetAttribute("PulseChevron", i)
	end

	local signAnchor = makePart(
		folder,
		"LaunchSign",
		Vector3.new(2, 2, 2),
		CFrame.new(pos + Vector3.new(0, 7.2, -3)),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		1,
		false
	)
	makeWorldSign(
		signAnchor,
		"EGG LAUNCH!",
		"[E] Throw Hero Egg!",
		Color3.fromRGB(232, 48, 62),
		Vector3.new(0, 2.6, 0),
		UDim2.fromScale(11.5, 3.2),
		115
	)

	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Throw Hero Egg!"
	pp.ObjectText = "Egg Launcher"
	pp.MaxActivationDistance = 18
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp:SetAttribute("ActionType", "OpenLaunch")
	pp:SetAttribute("TargetId", "Pad")
	pp.Parent = signAnchor
end

local function addDecorativeModel(parent: Instance, model: Model, pos: Vector3, yawDeg: number, scale: number)
	model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0))
	if scale ~= 1.0 then
		model:ScaleTo(model:GetScale() * scale)
	end
	model.Parent = parent
end

local function buildLaunchLane(parent: Instance)
	local lane = Instance.new("Folder")
	lane.Name = "LaunchLane"
	lane.Parent = parent

	local laneW = Config.LaneWidth
	local startZ = Config.LaneStartZ

	for _, z in ipairs(Zones.List) do
		local len = z.endDist - z.startDist
		local midZ = startZ - (z.startDist + len * 0.5)

		makeOutlinedBox(
			lane,
			"Lane_" .. z.id,
			Vector3.new(laneW, 4, len),
			CFrame.new(0, 1, midZ),
			z.topColor,
			true,
			0.55
		)
		makeOutlinedBox(
			lane,
			"LaneUnder_" .. z.id,
			Vector3.new(laneW - 3, 7.5, len),
			CFrame.new(0, -5, midZ),
			z.wallColor,
			true,
			0.5
		)

		for _, sx in ipairs({ -laneW * 0.5 - 1.6, laneW * 0.5 + 1.6 }) do
			makeOutlinedBox(
				lane,
				"Rail_" .. z.id,
				Vector3.new(3.2, 6.8, len),
				CFrame.new(sx, 2.7, midZ),
				z.wallColor,
				true,
				0.45
			)
			makePart(
				lane,
				"GlowRail_" .. z.id,
				Vector3.new(1.1, 0.9, len),
				CFrame.new(sx, 6.6, midZ),
				z.accentColor,
				Enum.Material.Neon,
				Enum.PartType.Block,
				0,
				false
			)
		end

		local sweetLen = len * 0.33
		local sweetZ = startZ - (z.endDist - sweetLen * 0.5)
		makePart(
			lane,
			"SweetSpot_" .. z.id,
			Vector3.new(laneW - 4, 0.25, sweetLen),
			CFrame.new(0, 3.06, sweetZ),
			z.accentColor,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0.58,
			false
		)

		local gateZ = startZ - z.startDist
		if z.startDist > 0 then
			for _, sx in ipairs({ -laneW * 0.5 - 1.6, laneW * 0.5 + 1.6 }) do
				makeOutlinedBox(
					lane,
					"GatePost",
					Vector3.new(3.6, 22, 3.6),
					CFrame.new(sx, 17, gateZ),
					Color3.fromRGB(252, 253, 255),
					true,
					0.45
				)
			end
			local bar = makeOutlinedBox(
				lane,
				"GateBeam",
				Vector3.new(laneW + 8, 4.2, 3.8),
				CFrame.new(0, 27, gateZ),
				z.accentColor,
				false,
				0.45
			)
			makeWorldSign(
				bar,
				z.name .. "!",
				tostring(z.startDist) .. "m+",
				z.accentColor,
				Vector3.new(0, 10.5, 0),
				UDim2.fromScale(16, 4.8),
				250
			)
		end

		local propSteps = math.max(3, math.floor(len / 44))
		for i = 1, propSteps do
			local pz = startZ - (z.startDist + (i - 0.5) * (len / propSteps))
			for _, sx in ipairs({ -laneW * 0.5 - 13, laneW * 0.5 + 13 }) do
				local pos = Vector3.new(sx, 2.5, pz)
				if z.order == 1 then
					addComicBuilding(
						lane,
						pos,
						11,
						18 + (i % 3) * 8,
						Color3.fromRGB(82, 148, 224),
						Color3.fromRGB(255, 232, 92)
					)
				elseif z.order == 2 then
					addComicBuilding(
						lane,
						pos,
						12,
						24 + (i % 2) * 10,
						Color3.fromRGB(218, 48, 56),
						Color3.fromRGB(92, 242, 255)
					)
				elseif z.order == 3 then
					makeOutlinedBox(
						lane,
						"WakandaPillar",
						Vector3.new(5.5, 20 + (i % 2) * 8, 5.5),
						CFrame.new(pos + Vector3.new(0, 10, 0)),
						Color3.fromRGB(48, 34, 88),
						false,
						0.45
					)
					makeOutlinedSphere(
						lane,
						"VibOrb",
						Vector3.new(4.2, 4.2, 4.2),
						CFrame.new(pos + Vector3.new(0, 24 + (i % 2) * 8, 0)),
						Color3.fromRGB(196, 108, 255),
						false,
						0.4
					)
				elseif z.order == 4 then
					makeOutlinedBox(
						lane,
						"AsgardPillar",
						Vector3.new(4.2, 18, 4.2),
						CFrame.new(pos + Vector3.new(0, 9, 0)),
						Color3.fromRGB(255, 214, 62),
						false,
						0.4
					)
					if i % 2 == 1 and sx > 0 then
						makePart(
							lane,
							"BifrostRing",
							Vector3.new(1.2, 28, 28),
							CFrame.new(0, 34, pz) * CFrame.Angles(0, math.pi * 0.5, 0),
							Color3.fromRGB(88, 232, 255),
							Enum.Material.Neon,
							Enum.PartType.Cylinder,
							0.25,
							false
						)
					end
				else
					makeOutlinedBox(
						lane,
						"CosmicObelisk",
						Vector3.new(5.0, 24 + (i % 3) * 6, 5.0),
						CFrame.new(pos + Vector3.new(0, 12, 0)),
						z.accentColor,
						false,
						0.5
					)
				end
			end
		end

		if z.order == 1 then
			addDecorativeModel(
				lane,
				ModelBuilder.BuildEgg("WebEgg"),
				Vector3.new(-laneW * 0.5 + 3.8, 3.0, startZ - 32),
				20,
				0.9
			)
			addDecorativeModel(
				lane,
				ModelBuilder.BuildBreakable("CoinPile"),
				Vector3.new(laneW * 0.5 - 3.8, 3.0, startZ - 64),
				0,
				1.0
			)
		elseif z.order == 3 then
			addDecorativeModel(
				lane,
				ModelBuilder.BuildEgg("VibraniumEgg"),
				Vector3.new(laneW * 0.5 - 4.0, 3.0, startZ - 310),
				-25,
				0.95
			)
			addDecorativeModel(
				lane,
				ModelBuilder.BuildBreakable("GemCluster", z.accentColor),
				Vector3.new(-laneW * 0.5 + 4.0, 3.0, startZ - 360),
				15,
				1.15
			)
		elseif z.order == 4 then
			addDecorativeModel(
				lane,
				ModelBuilder.BuildEgg("AsgardEgg"),
				Vector3.new(-laneW * 0.5 + 4.0, 3.0, startZ - 500),
				18,
				0.95
			)
			addDecorativeModel(
				lane,
				ModelBuilder.BuildBreakable("TreasureChest"),
				Vector3.new(laneW * 0.5 - 4.2, 3.0, startZ - 570),
				-180,
				1.1
			)
		end
	end

	-- Crisp 100m distance marker pylons along both edges of the Launch Lane!
	for d = 100, 900, 100 do
		local mz = startZ - d
		local pylon = makeOutlinedBox(
			lane,
			"DistPylon_" .. tostring(d),
			Vector3.new(2.2, 8.6, 2.2),
			CFrame.new(laneW * 0.5 + 1.6, 10.6, mz),
			Color3.fromRGB(255, 224, 62),
			false,
			0.3
		)
		makeOutlinedBox(
			lane,
			"DistPylonL_" .. tostring(d),
			Vector3.new(2.2, 8.6, 2.2),
			CFrame.new(-laneW * 0.5 - 1.6, 10.6, mz),
			Color3.fromRGB(255, 224, 62),
			false,
			0.3
		)
		makeWorldSign(
			pylon,
			tostring(d) .. "m",
			"MARK",
			Color3.fromRGB(255, 214, 62),
			Vector3.new(0, 6.2, 0),
			UDim2.fromScale(7.4, 2.6),
			125
		)
	end

	local summitPos = Vector3.new(0, 2, startZ - Config.LaneLength - 34)
	makeOutlinedBox(
		lane,
		"SummitIsland",
		Vector3.new(84, 6, 84),
		CFrame.new(summitPos),
		Color3.fromRGB(168, 78, 232),
		true,
		0.85
	)
	local trophy = makeOutlinedSphere(
		lane,
		"SummitCrownOrb",
		Vector3.new(12, 12, 12),
		CFrame.new(summitPos + Vector3.new(0, 22, 0)),
		Color3.fromRGB(255, 224, 62),
		false,
		0.7
	)
	trophy:SetAttribute("SpinBob", true)
	trophy:SetAttribute("BaseY", summitPos.Y + 22)
	makeWorldSign(
		trophy,
		"COSMIC SUMMIT!",
		"980m • Mythic Zone!",
		Color3.fromRGB(255, 224, 62),
		Vector3.new(0, 12, 0),
		UDim2.fromScale(24, 7.2),
		420
	)
end

function WorldService.Build()
	setupLighting()
	plotVisuals = {}

	local oldBase = Workspace:FindFirstChild("Baseplate")
	if oldBase then
		oldBase:Destroy()
	end
	local oldWorld = Workspace:FindFirstChild("SkyPawsWorld")
	if oldWorld then
		oldWorld:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "SkyPawsWorld"
	root.Parent = Workspace

	-- Bold comic-outlined floating Hub Island
	makeOutlinedBox(
		root,
		"HubDeck",
		Vector3.new(334, 6, 134),
		CFrame.new(0, 0, 50),
		Color3.fromRGB(108, 222, 92),
		true,
		0.9
	)
	makeOutlinedBox(
		root,
		"HubDirt",
		Vector3.new(316, 10, 118),
		CFrame.new(0, -8, 50),
		Color3.fromRGB(168, 112, 68),
		true,
		0.9
	)
	makeOutlinedBox(
		root,
		"HubUnder",
		Vector3.new(268, 16, 94),
		CFrame.new(0, -21, 50),
		Color3.fromRGB(122, 82, 54),
		true,
		0.9
	)

	-- Central Boulevard & Walkways with crisp black border strips
	makeOutlinedBox(
		root,
		"CentralBoulevard",
		Vector3.new(34, 0.38, 116),
		CFrame.new(0, 3.14, 48),
		Color3.fromRGB(250, 236, 198),
		true,
		0.3
	)
	makeOutlinedBox(
		root,
		"WalkRow1",
		Vector3.new(294, 0.38, 11),
		CFrame.new(0, 3.14, 24),
		Color3.fromRGB(250, 236, 198),
		true,
		0.3
	)
	makeOutlinedBox(
		root,
		"WalkRow2",
		Vector3.new(294, 0.38, 11),
		CFrame.new(0, 3.14, 76),
		Color3.fromRGB(250, 236, 198),
		true,
		0.3
	)

	-- Perimeter comic trees
	for _, x in ipairs({ -154, -96, -38, 38, 96, 154 }) do
		addComicTree(root, Vector3.new(x, 3, 108), 1.2, Color3.fromRGB(82, 208, 86))
	end

	-- Central Hero Monument behind spawn
	local mc = Vector3.new(0, 3.2, 66)
	makeOutlinedBox(
		root,
		"MonumentBase",
		Vector3.new(14, 2.0, 14),
		CFrame.new(mc + Vector3.new(0, 1.0, 0)),
		Color3.fromRGB(255, 214, 62),
		true,
		0.45
	)
	local orb = makeOutlinedSphere(
		root,
		"InfinityOrb",
		Vector3.new(5.6, 5.6, 5.6),
		CFrame.new(mc + Vector3.new(0, 7.2, 0)),
		Color3.fromRGB(92, 242, 255),
		false,
		0.5
	)
	orb:SetAttribute("SpinBob", true)
	orb:SetAttribute("BaseY", mc.Y + 7.2)

	local spawnLoc = Workspace:FindFirstChildOfClass("SpawnLocation")
	if not spawnLoc then
		local sl = Instance.new("SpawnLocation")
		sl.Parent = Workspace
		spawnLoc = sl
	end
	if spawnLoc then
		spawnLoc.Size = Vector3.new(10, 0.8, 10)
		spawnLoc.CFrame = CFrame.new(0, 3.35, 44)
		spawnLoc.Anchored = true
		spawnLoc.CanCollide = true
		spawnLoc.Material = Enum.Material.Neon
		spawnLoc.Color = Color3.fromRGB(255, 224, 92)
		spawnLoc.Transparency = 0.4
		spawnLoc.Neutral = true
	end

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "PlayerPlots"
	plotsFolder.Parent = root
	for _, plotCfg in ipairs(Config.Plots) do
		buildPlayerPlot(plotsFolder, plotCfg)
	end

	buildLaunchPad(root)
	buildLaunchLane(root)

	-- Soft comic outlined clouds flanking the canyon
	for i = 1, 14 do
		local side = if i % 2 == 0 then 1 else -1
		local zPos = -i * 72 + 80
		addComicCloud(
			root,
			Vector3.new(side * (68 + (i % 3) * 18), -14 - (i % 4) * 5, zPos),
			1.0 + (i % 2) * 0.28,
			true
		)
	end
end

return WorldService
