--!strict
-- Reusable MainHUD-matched glossy studded UI component kit for SkyPaws.

local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelBuilder = require(Shared:WaitForChild("ModelBuilder"))

local UITheme = {}

UITheme.TEX_BUTTON_STUDS = "rbxassetid://6927295847"
UITheme.TEX_BODY_STUDS = "rbxassetid://112234904981076"
UITheme.TEX_SHINE_LINES = "rbxassetid://107162305967952"
UITheme.TEX_STAR_SHINE = "rbxassetid://131090264316783"

local SND_HOVER = "rbxassetid://106623224876186"
local SND_PRESS = "rbxassetid://106984966606682"
local SND_OPEN = "rbxassetid://80984744279155"
local SND_CLOSE = "rbxassetid://138409154614452"

UITheme.FONT_MAIN = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Normal)

local rgb = Color3.fromRGB
UITheme.WHITE = Color3.new(1, 1, 1)
UITheme.BLACK = Color3.new(0, 0, 0)
UITheme.WIN_BG = rgb(50, 50, 65)
UITheme.WIN_EDGE = rgb(16, 18, 28)
UITheme.WIN_SHADOW = rgb(8, 10, 16)
UITheme.CARD_BG = rgb(40, 46, 64)
UITheme.CARD_EDGE = rgb(16, 18, 28)

export type Theme = { base: Color3, gradTop: Color3, gradBot: Color3, ringA: Color3, ringB: Color3 }

UITheme.THEMES = {
	Gold = {
		base = rgb(170, 95, 0),
		gradTop = rgb(255, 230, 90),
		gradBot = rgb(255, 150, 20),
		ringA = rgb(255, 200, 40),
		ringB = UITheme.WHITE,
	},
	Orange = {
		base = rgb(170, 70, 0),
		gradTop = rgb(255, 195, 70),
		gradBot = rgb(245, 105, 15),
		ringA = rgb(255, 180, 70),
		ringB = UITheme.WHITE,
	},
	Green = {
		base = rgb(20, 120, 30),
		gradTop = rgb(150, 255, 90),
		gradBot = rgb(50, 205, 40),
		ringA = rgb(90, 255, 100),
		ringB = UITheme.WHITE,
	},
	Red = {
		base = rgb(150, 10, 40),
		gradTop = rgb(255, 95, 125),
		gradBot = rgb(220, 25, 60),
		ringA = rgb(255, 80, 105),
		ringB = UITheme.WHITE,
	},
	Blue = {
		base = rgb(15, 55, 160),
		gradTop = rgb(105, 195, 255),
		gradBot = rgb(25, 100, 235),
		ringA = rgb(85, 175, 255),
		ringB = UITheme.WHITE,
	},
	Purple = {
		base = rgb(90, 30, 140),
		gradTop = rgb(210, 115, 255),
		gradBot = rgb(130, 45, 225),
		ringA = rgb(200, 120, 255),
		ringB = UITheme.WHITE,
	},
	Pink = {
		base = rgb(150, 20, 95),
		gradTop = rgb(255, 125, 205),
		gradBot = rgb(220, 40, 130),
		ringA = rgb(255, 140, 210),
		ringB = UITheme.WHITE,
	},
	Gray = {
		base = rgb(40, 42, 50),
		gradTop = rgb(148, 152, 166),
		gradBot = rgb(88, 92, 106),
		ringA = rgb(140, 146, 160),
		ringB = rgb(220, 225, 235),
	},
} :: { [string]: Theme }

UITheme.SpinningRings = {} :: { UIGradient }
UITheme.SpinningShines = {} :: { { image: ImageLabel, phase: number } }

local hoverSnd: Sound? = nil
local pressSnd: Sound? = nil
local openSnd: Sound? = nil
local closeSnd: Sound? = nil

local function getSfxGroup(): SoundGroup
	local g = SoundService:FindFirstChild("SFX")
	if g and g:IsA("SoundGroup") then
		return g
	end
	local created = Instance.new("SoundGroup")
	created.Name = "SFX"
	created.Parent = SoundService
	return created
end

function UITheme.InitSounds(gui: ScreenGui)
	local sfx = getSfxGroup()
	local function mk(name: string, id: string, vol: number, spd: number): Sound
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		s.Volume = vol
		s.PlaybackSpeed = spd
		s.SoundGroup = sfx
		s.Parent = gui
		return s
	end
	hoverSnd = mk("SkyHover", SND_HOVER, 0.25, 1.0)
	pressSnd = mk("SkyPress", SND_PRESS, 0.45, 1.0)
	openSnd = mk("SkyOpen", SND_OPEN, 0.18, 1.35)
	closeSnd = mk("SkyClose", SND_CLOSE, 0.42, 0.9)
end

local function playUi(s: Sound?, baseSpd: number, vary: boolean)
	if not s then
		return
	end
	s.PlaybackSpeed = baseSpd + (if vary then (math.random() - 0.5) * 0.08 else 0)
	s.TimePosition = 0
	s:Play()
end

function UITheme.PlayOpen()
	playUi(openSnd, 1.35, false)
end

function UITheme.PlayClose()
	playUi(closeSnd, 0.9, false)
end

function UITheme.GetBlur(): BlurEffect
	local b = Lighting:FindFirstChild("HUDBlur")
	if b and b:IsA("BlurEffect") then
		return b
	end
	local created = Instance.new("BlurEffect")
	created.Name = "HUDBlur"
	created.Size = 0
	created.Parent = Lighting
	return created
end

function UITheme.Corner(inst: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
end

function UITheme.Stroke(inst: Instance, col: Color3, thick: number, z: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if z then
		s.ZIndex = z
	end
	s.Parent = inst
	return s
end

function UITheme.Text(
	parent: Instance,
	txt: string,
	size: UDim2,
	pos: UDim2,
	col: Color3?,
	outlineThick: number?,
	z: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.FontFace = UITheme.FONT_MAIN
	l.Text = txt
	l.TextColor3 = col or UITheme.WHITE
	l.TextScaled = true
	l.ZIndex = z or 6
	local st = Instance.new("UIStroke")
	st.Color = UITheme.BLACK
	st.Thickness = outlineThick or 2.5
	st.Parent = l
	l.Parent = parent
	return l
end

function UITheme.Card(parent: Instance, size: UDim2, pos: UDim2, strokeCol: Color3?): Frame
	local c = Instance.new("Frame")
	c.Size = size
	c.Position = pos
	c.BackgroundColor3 = UITheme.CARD_BG
	c.BorderSizePixel = 0
	c.ZIndex = 23
	UITheme.Corner(c, 12)
	UITheme.Stroke(c, strokeCol or UITheme.CARD_EDGE, 2.5, 22)
	c.Parent = parent
	return c
end

function UITheme.AddGlossBars(parent: Instance, radius: number)
	local cg = Instance.new("CanvasGroup")
	cg.Name = "BackgroundHighlights"
	cg.Size = UDim2.fromScale(1, 1)
	cg.BackgroundTransparency = 1
	cg.ZIndex = 3
	UITheme.Corner(cg, radius)
	cg.Parent = parent

	local narrow = Instance.new("Frame")
	narrow.Size = UDim2.fromScale(0.11, 1.8)
	narrow.Position = UDim2.fromScale(0.18, -0.4)
	narrow.Rotation = 18
	narrow.BackgroundColor3 = UITheme.WHITE
	narrow.BackgroundTransparency = 0.62
	narrow.BorderSizePixel = 0
	narrow.Parent = cg

	local wide = Instance.new("Frame")
	wide.Size = UDim2.fromScale(0.24, 1.8)
	wide.Position = UDim2.fromScale(0.36, -0.4)
	wide.Rotation = 18
	wide.BackgroundColor3 = UITheme.WHITE
	wide.BackgroundTransparency = 0.78
	wide.BorderSizePixel = 0
	wide.Parent = cg
end

function UITheme.ApplyGlossTheme(btnFrame: Frame, themeName: string)
	local t = UITheme.THEMES[themeName] or UITheme.THEMES.Blue
	btnFrame:SetAttribute("Theme", themeName)
	btnFrame.BackgroundColor3 = t.base
	local bg = btnFrame:FindFirstChild("ButtonBackground")
	if bg then
		local gr = bg:FindFirstChild("BackgroundGradient")
		if gr and gr:IsA("UIGradient") then
			gr.Color = ColorSequence.new(t.gradTop, t.gradBot)
		end
		local inner = bg:FindFirstChild("InnerStroke")
		local ig = inner and inner:FindFirstChild("InnerStrokeGradient")
		if ig and ig:IsA("UIGradient") then
			ig.Color = ColorSequence.new(t.ringA, t.ringB)
		end
	end
end

function UITheme.Button(
	parent: Instance,
	name: string,
	labelText: string,
	iconEmoji: string?,
	size: UDim2,
	pos: UDim2,
	themeName: string,
	radius: number,
	onClick: () -> ()
): Frame
	local t = UITheme.THEMES[themeName] or UITheme.THEMES.Blue
	local root = Instance.new("Frame")
	root.Name = name
	root.Size = size
	root.Position = pos
	root.BackgroundColor3 = t.base
	root.BorderSizePixel = 0
	root.ZIndex = 2
	UITheme.Corner(root, radius)
	UITheme.Stroke(root, UITheme.BLACK, 3, 1)
	root.Parent = parent

	local scale = Instance.new("UIScale")
	scale.Name = "ButtonScale"
	scale.Parent = root

	local bg = Instance.new("ImageLabel")
	bg.Name = "ButtonBackground"
	bg.Size = UDim2.new(1, -2, 1, -4)
	bg.Position = UDim2.fromOffset(1, 1)
	bg.BackgroundColor3 = UITheme.WHITE
	bg.Image = UITheme.TEX_BUTTON_STUDS
	bg.ImageTransparency = 0.5
	bg.ScaleType = Enum.ScaleType.Tile
	bg.TileSize = UDim2.fromOffset(46, 46)
	bg.BorderSizePixel = 0
	bg.ZIndex = 2
	UITheme.Corner(bg, math.max(2, radius - 2))
	bg.Parent = root

	local bGrad = Instance.new("UIGradient")
	bGrad.Name = "BackgroundGradient"
	bGrad.Rotation = 90
	bGrad.Color = ColorSequence.new(t.gradTop, t.gradBot)
	bGrad.Parent = bg

	local inner = UITheme.Stroke(bg, UITheme.WHITE, 3, 1)
	inner.Name = "InnerStroke"
	local iGrad = Instance.new("UIGradient")
	iGrad.Name = "InnerStrokeGradient"
	iGrad.Rotation = -90
	iGrad.Color = ColorSequence.new(t.ringA, t.ringB)
	iGrad.Parent = inner
	table.insert(UITheme.SpinningRings, iGrad)

	UITheme.AddGlossBars(bg, math.max(2, radius - 2))

	local iconLbl: TextLabel? = nil
	if iconEmoji and iconEmoji ~= "" then
		local ic = Instance.new("TextLabel")
		ic.Name = "Icon"
		if labelText == "" then
			ic.Size = UDim2.fromScale(0.74, 0.74)
			ic.Position = UDim2.fromScale(0.13, 0.13)
		else
			ic.Size = UDim2.fromScale(0.62, 0.58)
			ic.Position = UDim2.fromScale(0.19, 0.08)
		end
		ic.BackgroundTransparency = 1
		ic.Text = iconEmoji
		ic.TextScaled = true
		ic.ZIndex = 5
		ic.Parent = root
		iconLbl = ic

		if labelText ~= "" then
			local lb = UITheme.Text(
				root,
				labelText,
				UDim2.new(1, -4, 0.30, 0),
				UDim2.new(0, 2, 0.67, 0),
				UITheme.WHITE,
				2.5,
				6
			)
			lb.Name = "Label"
		end
	else
		local lb =
			UITheme.Text(root, labelText, UDim2.new(1, -10, 0.74, 0), UDim2.new(0, 5, 0.13, 0), UITheme.WHITE, 2.5, 6)
		lb.Name = "Label"
	end

	local hit = Instance.new("TextButton")
	hit.Name = "HitTarget"
	hit.Size = UDim2.fromScale(1, 1)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.ZIndex = 20
	hit.Parent = root

	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local hovered, pressed = false, false
	local sTw: Tween? = nil
	local iTw: Tween? = nil
	local function refresh()
		local target = if pressed then 0.92 elseif hovered then 1.08 else 1.0
		local info = TweenInfo.new(if pressed then 0.08 else 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if sTw then
			sTw:Cancel()
		end
		sTw = TweenService:Create(scale, info, { Scale = target })
		if sTw then
			sTw:Play()
		end
		if iconLbl then
			if iTw then
				iTw:Cancel()
			end
			iTw = TweenService:Create(iconLbl, info, { Rotation = if hovered or pressed then -12 else 0 })
			if iTw then
				iTw:Play()
			end
		end
	end
	hit.MouseEnter:Connect(function()
		if touchOnly then
			return
		end
		hovered = true
		playUi(hoverSnd, 1.0, true)
		refresh()
	end)
	hit.MouseLeave:Connect(function()
		hovered = false
		pressed = false
		refresh()
	end)
	hit.MouseButton1Down:Connect(function()
		pressed = true
		playUi(pressSnd, 1.0, true)
		refresh()
	end)
	hit.MouseButton1Up:Connect(function()
		pressed = false
		refresh()
	end)
	hit.Activated:Connect(function()
		pressed = false
		refresh()
		onClick()
	end)

	return root
end

function UITheme.AddNotifDot(btnFrame: Frame): Frame
	local dot = Instance.new("Frame")
	dot.Name = "NotifDot"
	dot.Size = UDim2.fromOffset(18, 18)
	dot.Position = UDim2.new(1, -12, 0, -6)
	dot.BackgroundColor3 = rgb(255, 58, 72)
	dot.Visible = false
	dot.ZIndex = 24
	UITheme.Corner(dot, 9)
	UITheme.Stroke(dot, UITheme.WHITE, 2, 23)
	dot.Parent = btnFrame
	local ex = UITheme.Text(dot, "!", UDim2.fromScale(1, 1), UDim2.new(), UITheme.WHITE, 1.5, 25)
	ex.Name = "Excl"
	return dot
end

function UITheme.PetViewport(parent: Instance, petId: string, variantId: string, silhouette: boolean?): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	vp.Ambient = if silhouette then Color3.new(0, 0, 0) else rgb(212, 220, 240)
	vp.LightColor = if silhouette then Color3.new(0, 0, 0) else rgb(255, 252, 244)
	vp.LightDirection = Vector3.new(-1, -1, 1)
	vp.Parent = parent

	local wm = Instance.new("WorldModel")
	wm.Parent = vp
	local m = ModelBuilder.BuildPet(petId, if silhouette then "Normal" else variantId, 0.85)
	if silhouette then
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Color = rgb(24, 28, 40)
				d.Material = Enum.Material.SmoothPlastic
			elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
				d:Destroy()
			end
		end
	end
	m:PivotTo(CFrame.new(0, 0.05, 0) * CFrame.Angles(0, math.rad(28), 0))
	m.Parent = wm

	-- Auto-frame ANY pet cleanly from its bounding box so small Bees and wide Dragons fill the viewport!
	local boxCf, boxSize = m:GetBoundingBox()
	local center = boxCf.Position
	local maxDim = math.max(boxSize.X, boxSize.Y, boxSize.Z, 1.5)
	local dist = maxDim * 1.95

	local cam = Instance.new("Camera")
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, boxSize.Y * 0.12, -dist), center)
	cam.FieldOfView = 36
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

function UITheme.Window(
	screenGui: ScreenGui,
	title: string,
	iconEmoji: string,
	headerTheme: string,
	w: number,
	h: number,
	onClose: () -> ()
): (Frame, Frame)
	local t = UITheme.THEMES[headerTheme] or UITheme.THEMES.Orange
	local win = Instance.new("Frame")
	win.Name = "SkyWindow_" .. title
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.fromScale(0.5, 0.5)
	win.Size = UDim2.fromOffset(w, h)
	win.BackgroundColor3 = UITheme.WIN_BG
	win.BorderSizePixel = 0
	win.Visible = false
	win.ZIndex = 20
	UITheme.Corner(win, 18)
	UITheme.Stroke(win, UITheme.WIN_EDGE, 5, 1)
	local sh = UITheme.Stroke(win, UITheme.WIN_SHADOW, 9, 0)
	sh.Name = "ShadowStroke"
	win.Parent = screenGui

	local pop = Instance.new("UIScale")
	pop.Name = "PopScale"
	pop.Scale = 1
	pop.Parent = win

	local studs = Instance.new("ImageLabel")
	studs.Name = "BodyStuds"
	studs.Size = UDim2.fromScale(1, 1)
	studs.BackgroundTransparency = 1
	studs.Image = UITheme.TEX_BODY_STUDS
	studs.ImageTransparency = 0.75
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(75, 75)
	studs.ZIndex = 0
	UITheme.Corner(studs, 18)
	studs.Parent = win

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, -16, 0, 62)
	header.Position = UDim2.fromOffset(8, -22)
	header.BackgroundColor3 = t.base
	header.BorderSizePixel = 0
	header.ZIndex = 22
	UITheme.Corner(header, 14)
	UITheme.Stroke(header, UITheme.BLACK, 4, 21)
	header.Parent = win

	local hBg = Instance.new("ImageLabel")
	hBg.Name = "ButtonBackground"
	hBg.Size = UDim2.new(1, -2, 1, -4)
	hBg.Position = UDim2.fromOffset(1, 1)
	hBg.BackgroundColor3 = UITheme.WHITE
	hBg.Image = UITheme.TEX_BUTTON_STUDS
	hBg.ImageTransparency = 0.5
	hBg.ScaleType = Enum.ScaleType.Tile
	hBg.TileSize = UDim2.fromOffset(52, 52)
	hBg.BorderSizePixel = 0
	hBg.ZIndex = 22
	UITheme.Corner(hBg, 12)
	hBg.Parent = header

	local hGrad = Instance.new("UIGradient")
	hGrad.Rotation = 90
	hGrad.Color = ColorSequence.new(t.gradTop, t.gradBot)
	hGrad.Parent = hBg

	local hInner = UITheme.Stroke(hBg, UITheme.WHITE, 4, 21)
	local hiGrad = Instance.new("UIGradient")
	hiGrad.Rotation = -90
	hiGrad.Color = ColorSequence.new(t.ringA, t.ringB)
	hiGrad.Parent = hInner
	table.insert(UITheme.SpinningRings, hiGrad)

	local shineLines = Instance.new("ImageLabel")
	shineLines.Name = "ShineLines"
	shineLines.Size = UDim2.fromScale(1, 1)
	shineLines.BackgroundTransparency = 1
	shineLines.Image = UITheme.TEX_SHINE_LINES
	shineLines.ImageTransparency = 0.25
	shineLines.ZIndex = 23
	UITheme.Corner(shineLines, 12)
	shineLines.Parent = header

	local ic = Instance.new("TextLabel")
	ic.Size = UDim2.fromOffset(50, 50)
	ic.Position = UDim2.fromOffset(10, 6)
	ic.BackgroundTransparency = 1
	ic.Text = iconEmoji
	ic.TextScaled = true
	ic.ZIndex = 26
	ic.Parent = header

	local ts = UITheme.Text(header, title, UDim2.fromScale(0.7, 0.72), UDim2.fromOffset(70, 12), UITheme.BLACK, 3.5, 25)
	ts.TextXAlignment = Enum.TextXAlignment.Left
	ts.Name = "TitleShadow"
	local tl = UITheme.Text(header, title, UDim2.fromScale(0.7, 0.72), UDim2.fromOffset(68, 8), UITheme.WHITE, 3.5, 26)
	tl.TextXAlignment = Enum.TextXAlignment.Left
	tl.Name = "Title"

	local closeBtn = UITheme.Button(
		header,
		"CloseButton",
		"X",
		nil,
		UDim2.fromOffset(48, 48),
		UDim2.new(1, -56, 0.5, -24),
		"Red",
		12,
		onClose
	)
	closeBtn.ZIndex = 28

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Size = UDim2.new(1, -28, 1, -64)
	body.Position = UDim2.fromOffset(14, 50)
	body.BackgroundTransparency = 1
	body.ZIndex = 22
	body.Parent = win

	return win, body
end

return UITheme
