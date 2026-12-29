--!strict
-- Strictly typed controller for MainHUD:
--   - Hides DailyButton, TimeButton, CodesButton, LuckyWheelButton, WheelWindow, CodesWindow,
--     DailyWindow, TimeWindow, RewardsWindow!
--   - Keeps ONLY ShopButton + RewardsButton on the left (Rewards opens our cartoony 3-Tab Rewards Hub!)
--   - Injects a cartoony black-outlined "REDEEM CODES!" section at the bottom of ShopMenu!
--   - Removes Lucky Wheel offers completely (RightOffers rotates Avenger Pack / Infinity Pack / Cash / VIP)!
--   - Drives CashCounter, Settings sliders/toggles, GiftWindow, ShopMenu buys, and Toasts!

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local HUDConfig = require(ReplicatedStorage:WaitForChild("HUDConfig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UITheme = require(script.Parent.UITheme)

local MainHUDBridge = {}

local localPlayer = Players.LocalPlayer
local rgb = Color3.fromRGB
local OUTLINE = Config.OutlineColor

local function formatShort(n: number): string
	local rounded = math.floor(n + 0.5)
	if math.abs(rounded) < 1000 then
		return tostring(rounded)
	end
	local suffixes = { "", "K", "M", "B", "T", "Qd", "Qn" }
	local i = 1
	local v = rounded
	while math.abs(v) >= 1000 and i < #suffixes do
		v /= 1000
		i += 1
	end
	return string.format("%.2f", math.floor(v * 100) / 100) .. suffixes[i]
end

local function productPriceText(key: string): string
	local p = HUDConfig.Products[key]
	if not p then
		return "BUY"
	end
	if p.Id ~= 0 then
		return "R$ " .. tostring(p.Price)
	end
	local cur = if p.InGameCurrency == "Gems" then " Gems" else " Cash"
	return formatShort(p.InGameCost or 50) .. cur
end

local function cleanBadGlyphs(root: Instance)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, utf8.char(0xE002), 1, true) then
			local parent = d.Parent
			if parent and string.find(string.lower(parent.Name), "settings", 1, true) then
				d.Visible = false
			else
				d.Text = ""
			end
		end
	end
end

local function injectCodesAtShopBottom(shopFrame: Frame, request: RemoteFunction?, showToast: (string, boolean?) -> ())
	local scroll = shopFrame:FindFirstChild("ScrollingFrame")
	if not scroll or not scroll:IsA("ScrollingFrame") then
		return
	end
	if scroll:FindFirstChild("ComicCodesSection") then
		return
	end

	local wrap = Instance.new("Frame")
	wrap.Name = "ComicCodesSection"
	wrap.Size = UDim2.new(0.96, 0, 0, 126)
	wrap.BackgroundColor3 = rgb(52, 58, 78)
	wrap.BorderSizePixel = 0
	wrap.LayoutOrder = 9999
	wrap.ZIndex = 6
	UITheme.Corner(wrap, 16)
	UITheme.Stroke(wrap, OUTLINE, 4, 5)
	wrap.Parent = scroll

	local title =
		UITheme.Text(wrap, "PROMO CODES!", UDim2.new(0.94, 0, 0, 30), UDim2.fromOffset(14, 8), rgb(255, 224, 62), 3, 7)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local hint = UITheme.Text(
		wrap,
		"Try: AVENGERS • HEROES • STARK • WAKANDA",
		UDim2.new(0.94, 0, 0, 18),
		UDim2.fromOffset(14, 38),
		rgb(200, 214, 240),
		2,
		7
	)
	hint.TextXAlignment = Enum.TextXAlignment.Left

	local box = Instance.new("TextBox")
	box.Name = "CodeInput"
	box.Size = UDim2.new(0.64, 0, 0, 44)
	box.Position = UDim2.fromOffset(14, 64)
	box.BackgroundColor3 = rgb(252, 253, 255)
	box.FontFace = UITheme.FONT_MAIN
	box.PlaceholderText = "ENTER CODE..."
	box.PlaceholderColor3 = rgb(132, 140, 162)
	box.Text = ""
	box.TextColor3 = OUTLINE
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.ZIndex = 8
	UITheme.Corner(box, 12)
	UITheme.Stroke(box, OUTLINE, 3, 7)
	box.Parent = wrap

	local redeem = UITheme.Button(
		wrap,
		"RedeemCodeBtn",
		"REDEEM!",
		nil,
		UDim2.new(0.3, -10, 0, 44),
		UDim2.new(0.68, 0, 0, 64),
		"Green",
		12,
		function()
			if not request then
				return
			end
			local raw = box.Text
			if raw == "" then
				showToast("Type a code first!", true)
				return
			end
			local res = request:InvokeServer("RedeemCode", raw)
			if res and typeof(res.msg) == "string" then
				showToast(res.msg, res.ok ~= true)
			end
			if res and res.ok then
				box.Text = ""
			end
		end
	)
	redeem.ZIndex = 8

	-- If ScrollingFrame doesn't use UIListLayout, place cleanly below existing content!
	if not scroll:FindFirstChildOfClass("UIListLayout") then
		task.defer(function()
			local maxY = 0
			for _, c in ipairs(scroll:GetChildren()) do
				if c ~= wrap and c:IsA("GuiObject") and c.Visible then
					local bot = c.Position.Y.Offset + c.Size.Y.Offset
					if bot > maxY then
						maxY = bot
					end
				end
			end
			wrap.Position = UDim2.fromOffset(10, math.max(maxY + 20, scroll.CanvasSize.Y.Offset))
			scroll.CanvasSize = UDim2.fromOffset(0, wrap.Position.Y.Offset + 150)
		end)
	end
end

function MainHUDBridge.Start(onBeforeOpen: (() -> ())?, onOpenRewards: (() -> ())?): () -> ()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local guiInst = playerGui:WaitForChild("MainHUD", 15)
	if not guiInst or not guiInst:IsA("ScreenGui") then
		warn("[HeroEggs] MainHUD not found in PlayerGui")
		return function() end
	end
	local gui = guiInst :: ScreenGui
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1

	local hudScale = gui:FindFirstChild("HUDScale")
	local function fit()
		local cam = workspace.CurrentCamera
		if cam and hudScale and hudScale:IsA("UIScale") then
			hudScale.Scale = math.clamp(cam.ViewportSize.Y / 760, 0.55, 1.25)
		end
	end
	fit()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fit)
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	-- Remove Lucky Wheel, Codes, standalone Daily, and standalone Time buttons from LeftMenu!
	local leftMenu = gui:FindFirstChild("LeftMenu")
	if leftMenu then
		for _, hideName in ipairs({ "DailyButton", "CodesButton", "LuckyWheelButton", "TimeButton" }) do
			local b = leftMenu:FindFirstChild(hideName)
			if b and b:IsA("GuiObject") then
				b.Visible = false
			end
		end
		-- Tidy Shop + Rewards side-by-side / stacked cleanly on left!
		local shopB = leftMenu:FindFirstChild("ShopButton")
		local rewB = leftMenu:FindFirstChild("RewardsButton")
		if shopB and shopB:IsA("GuiObject") then
			shopB.Visible = true
			shopB.Position = UDim2.fromOffset(0, 0)
		end
		if rewB and rewB:IsA("GuiObject") then
			rewB.Visible = true
			rewB.Position = UDim2.fromOffset(0, 108)
		end
	end

	local windows = gui:WaitForChild("Windows")
	for _, hideWin in ipairs({ "WheelWindow", "CodesWindow", "DailyWindow", "TimeWindow", "RewardsWindow" }) do
		local w = windows:FindFirstChild(hideWin)
		if w and w:IsA("GuiObject") then
			w.Visible = false
		end
	end

	local function ensureGroup(name: string, parent: Instance): SoundGroup
		local g = parent:FindFirstChild(name)
		if g and g:IsA("SoundGroup") then
			return g
		end
		local ng = Instance.new("SoundGroup")
		ng.Name = name
		ng.Parent = parent
		return ng
	end
	local musicGroup = ensureGroup("Music", SoundService)
	local sfxGroup = ensureGroup("SFX", SoundService)
	local eventMusicGroup = ensureGroup("EventSounds", musicGroup)

	local function makeSound(name: string, id: string, vol: number, spd: number?): Sound
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		s.Volume = vol
		s.PlaybackSpeed = spd or 1
		s.SoundGroup = sfxGroup
		s.Parent = gui
		return s
	end
	local hoverSound = makeSound("MainHover", "rbxassetid://106623224876186", 0.25)
	local pressSound = makeSound("MainPress", "rbxassetid://106984966606682", 0.45)
	local openSound = makeSound("MainOpen", "rbxassetid://80984744279155", 0.18, 1.35)
	local closeSound = makeSound("MainClose", "rbxassetid://138409154614452", 0.42, 0.9)
	local plusSound = makeSound("MainPlus", "rbxassetid://1169806635", 0.32)
	local minusSound = makeSound("MainMinus", "rbxassetid://91501650514390", 0.28)
	local countTick = makeSound("MainCountTick", "rbxassetid://122966251252708", 0.1)

	local function playSfx(s: Sound, baseSpd: number?, vary: boolean?)
		s.PlaybackSpeed = (baseSpd or 1) + (if vary then (math.random() - 0.5) * 0.08 else 0)
		s.TimePosition = 0
		s:Play()
	end

	local requestInst = ReplicatedStorage:WaitForChild("HUDRequest", 15)
	local notifyInst = ReplicatedStorage:WaitForChild("HUDNotify", 15)
	local toast = gui:FindFirstChild("Toast") :: Frame?
	local settingsPanel = gui:FindFirstChild("Settings") :: Frame?
	local shopPanel = gui:FindFirstChild("ShopMenu") :: Frame?
	local giftTemplate = ReplicatedStorage:FindFirstChild("GiftRowTemplate")

	local request = if requestInst and requestInst:IsA("RemoteFunction") then requestInst else nil
	local notify = if notifyInst and notifyInst:IsA("RemoteEvent") then notifyInst else nil

	cleanBadGlyphs(gui)

	local toastStamp = 0
	local function showToast(text: string, isBad: boolean?)
		if not toast then
			return
		end
		toastStamp += 1
		local stamp = toastStamp
		local base = if isBad then rgb(150, 10, 40) else rgb(20, 120, 30)
		local fill = if isBad
			then ColorSequence.new(rgb(255, 90, 120), rgb(225, 25, 60))
			else ColorSequence.new(rgb(150, 255, 90), rgb(50, 205, 40))
		toast.BackgroundColor3 = base
		local bg = toast:FindFirstChild("ButtonBackground")
		if bg then
			local g = bg:FindFirstChild("BackgroundGradient")
			if g and g:IsA("UIGradient") then
				g.Color = fill
			end
		end
		local msg = toast:FindFirstChild("Message")
		if msg and msg:IsA("TextLabel") then
			msg.Text = text
		end
		local sc = toast:FindFirstChild("ToastScale") :: UIScale?
		toast.Visible = true
		if sc then
			sc.Scale = 0.4
			TweenService:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
		task.delay(2.6, function()
			if stamp ~= toastStamp or not toast then
				return
			end
			if sc then
				local hide = TweenService:Create(
					sc,
					TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In),
					{ Scale = 0 }
				)
				hide:Play()
				hide.Completed:Wait()
			end
			if stamp == toastStamp and toast then
				toast.Visible = false
			end
		end)
	end

	local function showResult(res: any)
		if res and typeof(res.msg) == "string" then
			showToast(res.msg, res.ok ~= true)
		end
	end

	if notify then
		notify.OnClientEvent:Connect(function(kind: unknown, text: unknown)
			if kind == "Toast" and typeof(text) == "string" then
				showToast(text, false)
			end
		end)
	end

	local activeFrame: Frame? = nil
	local function closeCurrent()
		local f = activeFrame
		if not f then
			return
		end
		activeFrame = nil
		playSfx(closeSound, 0.9, false)
		TweenService:Create(UITheme.GetBlur(), TweenInfo.new(0.2), { Size = 0 }):Play()
		local pop = f:FindFirstChild("PopScale")
		if pop and pop:IsA("UIScale") then
			local tw = TweenService:Create(
				pop,
				TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In),
				{ Scale = 0 }
			)
			tw:Play()
			tw.Completed:Wait()
		end
		if activeFrame ~= f and f.Parent then
			f.Visible = false
		end
	end

	local function openTarget(name: string)
		-- Redirect Rewards button straight to our unified 3-tab cartoony Rewards Hub!
		if name == "RewardsWindow" or name == "DailyWindow" or name == "TimeWindow" then
			closeCurrent()
			if onOpenRewards then
				onOpenRewards()
			end
			return
		end
		if name == "WheelWindow" or name == "CodesWindow" then
			return
		end
		local target: Frame? = nil
		if name == "Settings" and settingsPanel then
			local fr = settingsPanel:FindFirstChild("Frame")
			if fr and fr:IsA("Frame") then
				target = fr
			end
		elseif name == "ShopMenu" and shopPanel then
			local fr = shopPanel:FindFirstChild("Frame")
			if fr and fr:IsA("Frame") then
				target = fr
			end
		else
			local win = windows:FindFirstChild(name)
			if win and win:IsA("Frame") then
				target = win
			end
		end
		if not target then
			return
		end
		if activeFrame == target then
			closeCurrent()
			return
		end
		if onBeforeOpen then
			onBeforeOpen()
		end
		if activeFrame then
			activeFrame.Visible = false
		end
		activeFrame = target
		playSfx(openSound, 1.35, false)
		local scroll = target:FindFirstChild("ScrollingFrame")
		if scroll and scroll:IsA("ScrollingFrame") then
			scroll.CanvasPosition = Vector2.zero
		end
		target.Visible = true
		target.Rotation = -2
		local pop = target:FindFirstChild("PopScale")
		if pop and pop:IsA("UIScale") then
			pop.Scale = 0.52
			TweenService
				:Create(pop, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
		TweenService
			:Create(target, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })
			:Play()
		TweenService:Create(UITheme.GetBlur(), TweenInfo.new(0.25), { Size = 14 }):Play()
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.KeyCode == Enum.KeyCode.Escape then
			closeCurrent()
		end
	end)

	local giftWindow = windows:FindFirstChild("GiftWindow") :: Frame?
	local giftKey: string? = nil
	local function openGift(key: string)
		if not giftWindow then
			return
		end
		giftKey = key
		local prod = HUDConfig.Products[key]
		local nice = if prod then prod.Label else key
		local sec = giftWindow:FindFirstChild("Section", true)
		if sec and sec:IsA("TextLabel") then
			sec.Text = '- Gift "' .. nice .. '" (+100 Cash) -'
		end
		local list = giftWindow:FindFirstChild("PlayerList", true)
		if list then
			for _, child in ipairs(list:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			local count = 0
			if giftTemplate and giftTemplate:IsA("Frame") then
				for _, other in ipairs(Players:GetPlayers()) do
					if other ~= localPlayer then
						count += 1
						local row = giftTemplate:Clone()
						row.Name = "Row_" .. tostring(other.UserId)
						row.LayoutOrder = count
						local dn = row:FindFirstChild("DisplayName")
						if dn and dn:IsA("TextLabel") then
							dn.Text = other.DisplayName
						end
						local un = row:FindFirstChild("UserName")
						if un and un:IsA("TextLabel") then
							un.Text = other.Name
						end
						local gb = row:FindFirstChild("GiftButton")
						if gb then
							gb:SetAttribute("Action", "GiftTo:" .. tostring(other.UserId))
						end
						local av = row:FindFirstChild("Avatar")
						if av and av:IsA("ImageLabel") then
							task.spawn(function()
								local ok, img = pcall(
									Players.GetUserThumbnailAsync,
									Players,
									other.UserId,
									Enum.ThumbnailType.HeadShot,
									Enum.ThumbnailSize.Size150x150
								)
								if ok and av.Parent then
									av.Image = img
								end
							end)
						end
						row.Parent = list
					end
				end
			end
			local emptyLbl = giftWindow:FindFirstChild("Empty", true)
			if emptyLbl and emptyLbl:IsA("GuiObject") then
				emptyLbl.Visible = count == 0
			end
		end
		openTarget("GiftWindow")
	end

	local function handleBuy(key: string)
		if not request then
			return
		end
		local product = HUDConfig.Products[key]
		if not product then
			showToast("Item coming soon!", true)
			return
		end
		if product.Id ~= 0 then
			if product.Kind == "Pass" then
				MarketplaceService:PromptGamePassPurchase(localPlayer, product.Id)
			else
				MarketplaceService:PromptProductPurchase(localPlayer, product.Id)
			end
			return
		end
		showResult(request:InvokeServer("Buy", key))
	end

	local function dispatchAction(root: Instance)
		local actionRaw = root:GetAttribute("Action")
		if typeof(actionRaw) ~= "string" then
			return
		end
		local verb, arg = string.match(actionRaw, "^(%w+):?(.*)$")
		if verb == "Open" and arg then
			openTarget(arg)
		elseif verb == "Close" then
			closeCurrent()
		elseif verb == "Buy" and arg then
			handleBuy(arg)
		elseif verb == "Gift" and arg then
			openGift(arg)
		elseif verb == "GiftTo" and request and giftKey then
			showResult(request:InvokeServer("Gift", { UserId = tonumber(arg), Key = giftKey }))
		elseif verb == "GiftToName" and request and giftKey and giftWindow then
			local box = giftWindow:FindFirstChild("UserBox", true)
			if box and box:IsA("TextBox") then
				showResult(request:InvokeServer("Gift", { Name = box.Text, Key = giftKey }))
			end
		end
	end

	local rings: { UIGradient } = {}
	local offers: { { shine: ImageLabel?, icon: GuiObject?, base: UDim2?, phase: number } } = {}
	local hooked: { [Instance]: boolean } = {}
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

	local function hookInteractive(root: Instance, isOffer: boolean)
		if hooked[root] or not root:IsA("GuiObject") then
			return
		end
		local hit = root:FindFirstChild("HitTarget")
		if not hit or not hit:IsA("GuiButton") then
			return
		end
		hooked[root] = true

		local scaleObj: Instance
		local existingScale = root:FindFirstChild("ButtonScale")
		if existingScale and existingScale:IsA("UIScale") then
			scaleObj = existingScale
		else
			local s = Instance.new("UIScale")
			s.Name = "ButtonScale"
			s.Parent = root
			scaleObj = s
		end
		local icon = root:FindFirstChild("Icon")
		local iconGui = if icon and icon:IsA("GuiObject") then icon else nil
		local baseRot = if iconGui then iconGui.Rotation else 0

		local hovered, pressed = false, false
		local sTw: Tween? = nil
		local iTw: Tween? = nil
		local function refresh()
			local target = if pressed then 0.92 elseif hovered then 1.08 else 1.0
			local info = TweenInfo.new(if pressed then 0.08 else 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			if sTw then
				sTw:Cancel()
			end
			sTw = TweenService:Create(scaleObj, info, { Scale = target })
			if sTw then
				sTw:Play()
			end
			if iconGui then
				if iTw then
					iTw:Cancel()
				end
				iTw =
					TweenService:Create(iconGui, info, { Rotation = baseRot + (if hovered or pressed then -12 else 0) })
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
			playSfx(hoverSound, 1.0, true)
			refresh()
		end)
		hit.MouseLeave:Connect(function()
			hovered = false
			pressed = false
			refresh()
		end)
		hit.MouseButton1Down:Connect(function()
			pressed = true
			playSfx(pressSound, 1.0, true)
			refresh()
		end)
		hit.MouseButton1Up:Connect(function()
			pressed = false
			refresh()
		end)
		hit.Activated:Connect(function()
			pressed = false
			refresh()
			dispatchAction(root)
		end)

		local face = root:FindFirstChild("ButtonBackground")
		local inner = face and face:FindFirstChild("InnerStroke")
		local ring = inner and inner:FindFirstChildOfClass("UIGradient")
		if ring then
			table.insert(rings, ring)
		end
		if isOffer then
			local sh = root:FindFirstChild("Shine")
			table.insert(offers, {
				shine = if sh and sh:IsA("ImageLabel") then sh else nil,
				icon = iconGui,
				base = if iconGui then iconGui.Position else nil,
				phase = math.random() * math.pi * 2,
			})
		end
	end

	for _, item in ipairs(gui:GetDescendants()) do
		if item:GetAttribute("HUDButton") then
			hookInteractive(item, false)
		elseif item:GetAttribute("HUDOffer") then
			hookInteractive(item, true)
		end
	end
	gui.DescendantAdded:Connect(function(item)
		if item:GetAttribute("HUDButton") then
			task.defer(hookInteractive, item, false)
		end
	end)

	-- ShopMenu: hide Spin cards (Lucky Wheel removed!), rewrite prices, inject PROMO CODES at bottom!
	if shopPanel then
		local sf = shopPanel:FindFirstChild("Frame")
		if sf and sf:IsA("Frame") then
			local closeBtn = sf:FindFirstChild("Close")
			if closeBtn and closeBtn:IsA("GuiButton") then
				closeBtn.Activated:Connect(closeCurrent)
			end
			for _, desc in ipairs(sf:GetDescendants()) do
				local itemKey = desc:GetAttribute("ShopItem")
				if typeof(itemKey) == "string" then
					if string.find(itemKey, "Spin", 1, true) and desc:IsA("GuiObject") then
						desc.Visible = false
					else
						local btns = desc:FindFirstChild("Btns")
						local buyBtn = btns and btns:FindFirstChild("Buy")
						if buyBtn and buyBtn:IsA("GuiButton") then
							local priceLbl = buyBtn:FindFirstChild("Price")
							if priceLbl and priceLbl:IsA("TextLabel") then
								priceLbl.Text = productPriceText(itemKey)
							end
							buyBtn.Activated:Connect(function()
								playSfx(pressSound, 1.0, true)
								handleBuy(itemKey)
							end)
						end
						local giftBtn = btns and btns:FindFirstChild("Gift")
						if giftBtn and giftBtn:IsA("GuiButton") then
							giftBtn.Activated:Connect(function()
								playSfx(pressSound, 1.0, true)
								openGift(itemKey)
							end)
						end
					end
				elseif desc:IsA("GuiButton") and typeof(desc:GetAttribute("Action")) == "string" then
					local act = tostring(desc:GetAttribute("Action"))
					if string.find(act, "Spin", 1, true) then
						desc.Visible = false
					else
						local key = string.match(act, ":(.+)$")
						local priceLbl = desc:FindFirstChild("Price")
						if priceLbl and priceLbl:IsA("TextLabel") and key then
							priceLbl.Text = productPriceText(key)
						end
						desc.Activated:Connect(function()
							playSfx(pressSound, 1.0, true)
							dispatchAction(desc)
						end)
					end
				end
			end
			injectCodesAtShopBottom(sf, request, showToast)
		end
	end

	-- Settings panel wiring
	if settingsPanel then
		local fr = settingsPanel:FindFirstChild("Frame")
		if fr then
			local closeBtn = fr:FindFirstChild("Close")
			if closeBtn and closeBtn:IsA("GuiButton") then
				closeBtn.Activated:Connect(closeCurrent)
			end
			local rows = fr:FindFirstChild("ScrollingFrame")
			if rows then
				local function wireSlider(rowName: string, grp: SoundGroup)
					local row = rows:FindFirstChild(rowName)
					local bar = row and row:FindFirstChild("ControlBar") :: GuiObject?
					local fill = bar and bar:FindFirstChild("Fill") :: GuiObject?
					local stick = bar and bar:FindFirstChild("Stick") :: GuiObject?
					if not bar or not fill or not stick then
						return
					end
					bar.Active = true
					stick.Active = true
					local dragging = false
					local function apply(f: number)
						local c = math.clamp(f, 0, 1)
						fill.Size = UDim2.new(c, 0, fill.Size.Y.Scale, fill.Size.Y.Offset)
						fill.Position = UDim2.new(c / 2, 0, fill.Position.Y.Scale, fill.Position.Y.Offset)
						stick.Position = UDim2.new(c, 0, stick.Position.Y.Scale, stick.Position.Y.Offset)
						grp.Volume = c
					end
					apply(grp.Volume)
					local function fromInput(inp: InputObject)
						apply((inp.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1))
					end
					local function begin(inp: InputObject)
						if
							inp.UserInputType == Enum.UserInputType.MouseButton1
							or inp.UserInputType == Enum.UserInputType.Touch
						then
							dragging = true
							fromInput(inp)
						end
					end
					bar.InputBegan:Connect(begin)
					stick.InputBegan:Connect(begin)
					UserInputService.InputChanged:Connect(function(inp)
						if
							dragging
							and (
								inp.UserInputType == Enum.UserInputType.MouseMovement
								or inp.UserInputType == Enum.UserInputType.Touch
							)
						then
							fromInput(inp)
						end
					end)
					UserInputService.InputEnded:Connect(function(inp)
						if
							inp.UserInputType == Enum.UserInputType.MouseButton1
							or inp.UserInputType == Enum.UserInputType.Touch
						then
							dragging = false
						end
					end)
				end
				wireSlider("Music", musicGroup)
				wireSlider("SFX", sfxGroup)

				local onGrad = ColorSequence.new(rgb(212, 255, 0), rgb(0, 255, 8))
				local offGrad = ColorSequence.new(rgb(255, 120, 60), rgb(230, 30, 30))
				local showOthers, showMine = true, true
				local function refreshVis()
					local folder = workspace:FindFirstChild("Pets")
					if not folder then
						return
					end
					for _, m in ipairs(folder:GetChildren()) do
						if m:IsA("Model") and m:GetAttribute("PetUid") then
							local mine = m:GetAttribute("OwnerUserId") == localPlayer.UserId
							local shown = (mine and showMine) or (not mine and showOthers)
							for _, d in ipairs(m:GetDescendants()) do
								if d:IsA("BasePart") then
									d.LocalTransparencyModifier = if shown then 0 else 1
								elseif d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Highlight") then
									d.Enabled = shown
								end
							end
						end
					end
				end
				local function wireSwitch(rowName: string, onChange: (boolean) -> ())
					local row = rows:FindFirstChild(rowName)
					local bar = row and row:FindFirstChild("ControlBar")
					local btn = bar and bar:FindFirstChild("Btn") :: GuiButton?
					if not row or not btn then
						return
					end
					local label = row:FindFirstChild("Description")
					local grad = btn:FindFirstChildOfClass("UIGradient")
					local onX = btn.Position.X.Scale
					local offX = 1 - onX - btn.Size.X.Scale
					local enabled = true
					local function apply(animate: boolean)
						local pos =
							UDim2.new(if enabled then onX else offX, 0, btn.Position.Y.Scale, btn.Position.Y.Offset)
						if animate then
							TweenService:Create(btn, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Position = pos })
								:Play()
						else
							btn.Position = pos
						end
						if grad then
							grad.Color = if enabled then onGrad else offGrad
						end
						if label and label:IsA("TextLabel") then
							label.Text = if enabled then "ON" else "OFF"
						end
						onChange(enabled)
					end
					apply(false)
					btn.Activated:Connect(function()
						enabled = not enabled
						playSfx(pressSound, 1.0, true)
						apply(true)
					end)
				end
				wireSwitch("EventMusic", function(on)
					eventMusicGroup.Volume = if on then 1 else 0
				end)
				wireSwitch("HideOtherPets", function(on)
					showOthers = on
					refreshVis()
				end)
				wireSwitch("HideSelfPets", function(on)
					showMine = on
					refreshVis()
				end)
				task.spawn(function()
					while gui.Parent do
						task.wait(0.6)
						if not (showOthers and showMine) then
							refreshVis()
						end
					end
				end)
			end
		end
	end

	-- Spin inner gloss rings & hide Lucky Wheel offer slot in RightOffers
	local right = gui:FindFirstChild("RightOffers")
	if right then
		local spinsOffer = right:FindFirstChild("SpinsOffer") :: Frame?
		if spinsOffer then
			spinsOffer:SetAttribute("Action", "Buy:StarterPack")
			local lbl = spinsOffer:FindFirstChild("Label")
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = "Avenger Pack"
			end
		end
		local secretOffer = right:FindFirstChild("SecretPackOffer") :: Frame?
		if secretOffer then
			local lbl = secretOffer:FindFirstChild("Label")
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = "Infinity Pack"
			end
		end
	end

	local clk = 0
	RunService.RenderStepped:Connect(function(rawDt)
		clk += math.min(rawDt, 0.1)
		local rAng = (clk * 70) % 360
		for _, g in ipairs(rings) do
			if g.Parent then
				g.Rotation = rAng
			end
		end
		for _, o in ipairs(offers) do
			if o.shine and o.shine.Parent then
				o.shine.Rotation = (clk * 35) % 360
				o.shine.ImageTransparency = 0.15 + 0.12 * math.sin(clk * 2 + o.phase)
			end
			if o.icon and o.base and o.icon.Parent then
				o.icon.Position = o.base + UDim2.fromOffset(0, math.sin(clk * 2.2 + o.phase) * 4)
			end
		end
	end)

	-- Smooth CashCounter
	local counter = gui:FindFirstChild("CashCounter")
	if counter then
		local amountLbl = counter:FindFirstChild("Amount") :: TextLabel?
		local popupLbl = counter:FindFirstChild("GainPopup") :: TextLabel?
		if amountLbl and popupLbl then
			local popupBase = popupLbl.Position
			local shownVal = Instance.new("NumberValue")
			local popupVal = Instance.new("NumberValue")
			local popupSign = 1
			local lastTick = 0
			shownVal.Changed:Connect(function(v)
				amountLbl.Text = formatShort(v)
				if os.clock() - lastTick > 0.08 then
					lastTick = os.clock()
					playSfx(countTick, 1.45, true)
				end
			end)
			popupVal.Changed:Connect(function(v)
				popupLbl.Text = (if popupSign > 0 then "+" else "-") .. formatShort(v)
			end)
			local pending, stamp = 0, 0
			local function showDelta(delta: number)
				local sign = if delta > 0 then 1 else -1
				if sign ~= popupSign or pending == 0 then
					pending = 0
					popupVal.Value = 0
					popupSign = sign
				end
				pending += math.abs(delta)
				stamp += 1
				local myStamp = stamp
				playSfx(if sign > 0 then plusSound else minusSound, 1.0, false)
				popupLbl.TextColor3 = if sign > 0 then rgb(150, 255, 110) else rgb(255, 70, 70)
				popupLbl.Visible = true
				popupLbl.TextTransparency = 0
				local outline = popupLbl:FindFirstChild("TextOutline")
				if outline and outline:IsA("UIStroke") then
					outline.Transparency = 0
				end
				popupLbl.Position = popupBase + UDim2.fromOffset(0, 6)
				TweenService:Create(
					popupLbl,
					TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Position = popupBase, Rotation = 0 }
				):Play()
				TweenService:Create(
					popupVal,
					TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Value = pending }
				):Play()
				task.delay(1.2, function()
					if stamp ~= myStamp then
						return
					end
					pending = 0
					TweenService:Create(
						popupLbl,
						TweenInfo.new(0.35),
						{ TextTransparency = 1, Position = popupBase + UDim2.fromOffset(0, -12) }
					):Play()
					if outline and outline:IsA("UIStroke") then
						TweenService:Create(outline, TweenInfo.new(0.35), { Transparency = 1 }):Play()
					end
				end)
			end
			task.spawn(function()
				local ls = localPlayer:WaitForChild("leaderstats", 20)
				local cash = ls and ls:WaitForChild("Cash", 20)
				if cash and cash:IsA("NumberValue") then
					shownVal.Value = cash.Value
					amountLbl.Text = formatShort(cash.Value)
					local last = cash.Value
					local cTw: Tween? = nil
					cash.Changed:Connect(function(v)
						local delta = v - last
						last = v
						if delta ~= 0 then
							showDelta(delta)
						end
						if cTw then
							cTw:Cancel()
						end
						cTw = TweenService:Create(
							shownVal,
							TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ Value = v }
						)
						if cTw then
							cTw:Play()
						end
					end)
				end
			end)
		end
	end

	return function()
		if activeFrame then
			activeFrame.Visible = false
			activeFrame = nil
		end
	end
end

return MainHUDBridge
