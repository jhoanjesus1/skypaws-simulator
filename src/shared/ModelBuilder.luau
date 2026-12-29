--!strict
-- Cartoony cel-shaded 3D model builder for Hero Eggs: Toss & Assemble.
-- Every hero & egg uses vibrant SmoothPlastic comic colors, crisp dark outline trims,
-- unmistakable superhero silhouettes, and Gold Armor / Cosmic / Infinity variant effects!

local Config = require(script.Parent.Config)
local Pets = require(script.Parent.Pets)

local ModelBuilder = {}

local OUTLINE = Config.OutlineColor

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeSphere(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?
): Part
	local p = makePart(parent, name, size, cf, color, material, Enum.PartType.Block, transparency)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function makeWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or Enum.Material.SmoothPlastic
	w.Anchored = true
	w.CanCollide = false
	w.CanQuery = false
	w.CanTouch = false
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

local function addHighlightOutline(model: Model, color: Color3?)
	-- Crisp comic-book black outline for focal hero/egg models (used sparingly on hero models!).
	local hl = Instance.new("Highlight")
	hl.Name = "ComicOutline"
	hl.FillTransparency = 1
	hl.OutlineColor = color or OUTLINE
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = model
	hl.Parent = model
end

local function addHeroEyes(
	model: Model,
	frontZ: number,
	eyeY: number,
	eyeColor: Color3,
	maskColor: Color3?,
	slanted: boolean?
)
	for _, sx in ipairs({ -1, 1 }) do
		if maskColor then
			makePart(
				model,
				"EyeMask",
				Vector3.new(0.46, 0.34, 0.12),
				CFrame.new(sx * 0.4, eyeY, frontZ + 0.01) * CFrame.Angles(0, 0, if slanted then sx * -0.22 else 0),
				maskColor
			)
		end
		makePart(
			model,
			"Eye",
			Vector3.new(0.32, 0.2, 0.14),
			CFrame.new(sx * 0.4, eyeY, frontZ - 0.03) * CFrame.Angles(0, 0, if slanted then sx * -0.24 else 0),
			eyeColor,
			if eyeColor == Color3.fromRGB(92, 242, 255) or eyeColor == Color3.fromRGB(255, 255, 255)
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
		)
	end
end

local function applyVariantStyling(model: Model, variantId: string, rarity: string)
	local variant = Config.Variants[variantId]
	if not variant then
		return
	end
	if variantId ~= "Normal" then
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") then
				local ln = string.lower(desc.Name)
				local keep = string.find(ln, "eye") ~= nil
					or string.find(ln, "outline") ~= nil
					or string.find(ln, "stone") ~= nil
				if not keep then
					if variantId == "Golden" then
						desc.Color = desc.Color:Lerp(Color3.fromRGB(255, 210, 48), 0.72)
						desc.Material = Enum.Material.SmoothPlastic
						desc.Reflectance = 0.22
					elseif variantId == "Shiny" then
						desc.Color = desc.Color:Lerp(Color3.fromRGB(98, 246, 255), 0.48)
						desc.Material = Enum.Material.Neon
					elseif variantId == "Rainbow" then
						desc.Material = Enum.Material.Neon
						desc:SetAttribute("RainbowCycle", true)
					end
				end
			end
		end
	end

	local root = model.PrimaryPart
	local isHigh = rarity == "Legendary" or rarity == "Mythic" or rarity == "Secret"
	if root and (variantId ~= "Normal" or isHigh) then
		local em = Instance.new("ParticleEmitter")
		em.Name = "VariantSparkles"
		em.Rate = if variantId == "Rainbow"
			then 18
			elseif variantId == "Shiny" then 11
			elseif variantId == "Golden" then 7
			else 5
		em.Lifetime = NumberRange.new(0.45, 0.95)
		em.Speed = NumberRange.new(0.8, 2.2)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.12),
			NumberSequenceKeypoint.new(0.5, 0.28),
			NumberSequenceKeypoint.new(1, 0),
		})
		local col = if variantId ~= "Normal" then variant.color else (Config.RarityColors[rarity] or variant.color)
		em.Color = ColorSequence.new(col, Color3.fromRGB(255, 255, 255))
		em.LightEmission = 0.85
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Parent = root
	end
end

function ModelBuilder.BuildPet(petId: string, variantId: string?, scale: number?): Model
	local variant = variantId or "Normal"
	local sc = scale or 1.0
	local def = Pets.ById[petId] or Pets.List[1]

	local model = Instance.new("Model")
	model.Name = def.id

	local p = def.primaryColor
	local s = def.secondaryColor
	local a = def.accentColor
	local isBig = def.shape == "hulk" or def.shape == "thanos" or def.shape == "venom"

	local bodyW = if isBig then 1.8 else 1.38
	local bodyH = if isBig then 1.48 else 1.25
	local headSize = if isBig then Vector3.new(1.58, 1.38, 1.48) else Vector3.new(1.52, 1.36, 1.44)

	-- Chunky comic-style legs
	for _, sx in ipairs({ -0.38, 0.38 }) do
		makePart(
			model,
			"Leg",
			Vector3.new(0.46, 0.72, 0.52),
			CFrame.new(sx * (if isBig then 1.25 else 1.0), 0.36, 0),
			if def.shape == "captain"
					or def.shape == "iron"
					or def.shape == "thor"
					or def.shape == "spider"
				then s
				else p
		)
	end

	-- Chunky torso
	local torso = makePart(model, "Torso", Vector3.new(bodyW, bodyH, 0.92), CFrame.new(0, 0.72 + bodyH * 0.5, 0), p)
	model.PrimaryPart = torso

	-- Arms
	for _, sx in ipairs({ -1, 1 }) do
		makePart(
			model,
			if sx == -1 then "ArmL" else "ArmR",
			Vector3.new(if isBig then 0.62 else 0.44, if isBig then 1.2 else 0.98, 0.5),
			CFrame.new(sx * (bodyW * 0.5 + (if isBig then 0.32 else 0.24)), 0.72 + bodyH * 0.5, 0)
				* CFrame.Angles(0, 0, sx * -0.14),
			if def.shape == "iron" or def.shape == "thanos" or def.shape == "captain" then s else p
		)
	end

	-- Chunky Bobblehead!
	local headY = 0.72 + bodyH + headSize.Y * 0.48
	makePart(model, "Head", headSize, CFrame.new(0, headY, 0), p)
	local frontZ = -headSize.Z * 0.5

	-- Belt / chest trim
	makePart(model, "Belt", Vector3.new(bodyW + 0.06, 0.2, 0.98), CFrame.new(0, 0.88, 0), s)

	-- Iconic per-hero costume silhouette & gear!
	if def.shape == "spider" then
		makePart(model, "ChestStripe", Vector3.new(0.92, 0.78, 0.96), CFrame.new(0, torso.Position.Y + 0.1, -0.02), s)
		makePart(
			model,
			"SpiderEmblem",
			Vector3.new(0.32, 0.32, 0.12),
			CFrame.new(0, torso.Position.Y + 0.18, -0.5),
			OUTLINE
		)
		addHeroEyes(model, frontZ, headY + 0.05, Color3.fromRGB(255, 255, 255), OUTLINE, true)
	elseif def.shape == "iron" then
		makePart(model, "Faceplate", Vector3.new(1.14, 1.04, 0.18), CFrame.new(0, headY - 0.04, frontZ - 0.02), s)
		makePart(
			model,
			"ArcReactor",
			Vector3.new(0.42, 0.42, 0.16),
			CFrame.new(0, torso.Position.Y + 0.16, -0.46),
			a,
			Enum.Material.Neon
		)
		addHeroEyes(model, frontZ - 0.06, headY + 0.1, a, OUTLINE, false)
	elseif def.shape == "captain" then
		makePart(
			model,
			"FaceLower",
			Vector3.new(1.1, 0.52, 0.16),
			CFrame.new(0, headY - 0.36, frontZ - 0.02),
			Color3.fromRGB(255, 212, 178)
		)
		makePart(model, "CapA", Vector3.new(0.3, 0.34, 0.14), CFrame.new(0, headY + 0.42, frontZ - 0.04), a)
		-- Iconic round star shield on left arm!
		local shield = makePart(
			model,
			"Shield",
			Vector3.new(0.2, 1.48, 1.48),
			CFrame.new(-bodyW * 0.5 - 0.52, torso.Position.Y, -0.18) * CFrame.Angles(0, math.rad(15), 0),
			s,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		makePart(
			model,
			"ShieldWhite",
			Vector3.new(0.22, 1.05, 1.05),
			shield.CFrame,
			a,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		makePart(
			model,
			"ShieldCore",
			Vector3.new(0.24, 0.55, 0.55),
			shield.CFrame,
			p,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		addHeroEyes(model, frontZ, headY + 0.06, Color3.fromRGB(255, 255, 255), OUTLINE, false)
	elseif def.shape == "hulk" then
		makePart(model, "Hair", Vector3.new(1.64, 0.48, 1.54), CFrame.new(0, headY + 0.58, 0.04), OUTLINE)
		makePart(model, "Shorts", Vector3.new(bodyW + 0.08, 0.48, 0.98), CFrame.new(0, 0.88, 0), s)
		addHeroEyes(model, frontZ, headY + 0.02, a, OUTLINE, true)
	elseif def.shape == "thor" then
		makePart(
			model,
			"Skin",
			Vector3.new(1.18, 0.96, 0.16),
			CFrame.new(0, headY - 0.08, frontZ - 0.02),
			Color3.fromRGB(255, 214, 178)
		)
		makePart(
			model,
			"Hair",
			Vector3.new(1.6, 0.56, 1.54),
			CFrame.new(0, headY + 0.52, 0.08),
			Color3.fromRGB(255, 206, 62)
		)
		makePart(
			model,
			"Cape",
			Vector3.new(1.42, 1.72, 0.18),
			CFrame.new(0, torso.Position.Y - 0.1, 0.56) * CFrame.Angles(0.16, 0, 0),
			s
		)
		-- Mjolnir hammer in right hand!
		makePart(
			model,
			"HammerShaft",
			Vector3.new(0.18, 0.85, 0.18),
			CFrame.new(bodyW * 0.5 + 0.36, torso.Position.Y - 0.1, -0.36) * CFrame.Angles(-0.5, 0, 0),
			Color3.fromRGB(118, 82, 52)
		)
		makePart(
			model,
			"HammerHead",
			Vector3.new(0.56, 0.52, 0.86),
			CFrame.new(bodyW * 0.5 + 0.36, torso.Position.Y + 0.25, -0.68),
			Color3.fromRGB(172, 184, 204),
			Enum.Material.Metal
		)
		addHeroEyes(model, frontZ - 0.05, headY + 0.08, a, OUTLINE, false)
	elseif def.shape == "panther" then
		for _, sx in ipairs({ -0.52, 0.52 }) do
			makeWedge(
				model,
				"Ear",
				Vector3.new(0.32, 0.52, 0.32),
				CFrame.new(sx, headY + 0.88, 0) * CFrame.Angles(0, if sx < 0 then math.pi else 0, 0),
				p
			)
		end
		makePart(
			model,
			"Necklace",
			Vector3.new(1.24, 0.22, 0.98),
			CFrame.new(0, torso.Position.Y + 0.42, -0.02),
			s,
			Enum.Material.Neon
		)
		addHeroEyes(model, frontZ, headY + 0.06, a, nil, true)
	elseif def.shape == "wolverine" then
		makePart(
			model,
			"MaskFinsL",
			Vector3.new(0.28, 0.92, 0.55),
			CFrame.new(-0.88, headY + 0.42, 0.04) * CFrame.Angles(0, 0, 0.38),
			OUTLINE
		)
		makePart(
			model,
			"MaskFinsR",
			Vector3.new(0.28, 0.92, 0.55),
			CFrame.new(0.88, headY + 0.42, 0.04) * CFrame.Angles(0, 0, -0.38),
			OUTLINE
		)
		for _, sx in ipairs({ -1, 1 }) do
			for _, oz in ipairs({ -0.14, 0, 0.14 }) do
				makePart(
					model,
					"Claw",
					Vector3.new(0.08, 0.72, 0.08),
					CFrame.new(sx * (bodyW * 0.5 + 0.3), torso.Position.Y - 0.65, oz - 0.18),
					a,
					Enum.Material.Metal
				)
			end
		end
		addHeroEyes(model, frontZ, headY + 0.08, Color3.fromRGB(255, 255, 255), OUTLINE, true)
	elseif def.shape == "deadpool" then
		for _, sx in ipairs({ -1, 1 }) do
			makePart(
				model,
				"Katana",
				Vector3.new(0.14, 1.85, 0.14),
				CFrame.new(sx * 0.25, torso.Position.Y + 0.45, 0.56) * CFrame.Angles(0, 0, sx * 0.58),
				a,
				Enum.Material.Metal
			)
		end
		addHeroEyes(model, frontZ, headY + 0.08, a, s, true)
	elseif def.shape == "strange" then
		makePart(model, "Hair", Vector3.new(1.58, 0.48, 1.5), CFrame.new(0, headY + 0.56, 0.04), OUTLINE)
		makePart(
			model,
			"FaceSkin",
			Vector3.new(1.18, 0.96, 0.14),
			CFrame.new(0, headY - 0.06, frontZ - 0.02),
			Color3.fromRGB(255, 212, 178)
		)
		makePart(
			model,
			"Cloak",
			Vector3.new(1.56, 1.85, 0.2),
			CFrame.new(0, torso.Position.Y - 0.05, 0.54) * CFrame.Angles(0.16, 0, 0),
			s
		)
		makePart(
			model,
			"EyeAmulet",
			Vector3.new(0.36, 0.36, 0.16),
			CFrame.new(0, torso.Position.Y + 0.2, -0.46),
			a,
			Enum.Material.Neon
		)
		-- Spinning mystic portal disc!
		makePart(
			model,
			"MysticRing",
			Vector3.new(0.14, 1.28, 1.28),
			CFrame.new(bodyW * 0.5 + 0.42, torso.Position.Y, -0.42),
			a,
			Enum.Material.Neon,
			Enum.PartType.Cylinder
		)
		addHeroEyes(model, frontZ - 0.04, headY + 0.06, Color3.fromRGB(255, 255, 255), OUTLINE, false)
	elseif def.shape == "witch" then
		makePart(
			model,
			"FaceSkin",
			Vector3.new(1.18, 0.96, 0.14),
			CFrame.new(0, headY - 0.06, frontZ - 0.02),
			Color3.fromRGB(255, 214, 182)
		)
		makePart(
			model,
			"Crown",
			Vector3.new(1.24, 0.48, 0.22),
			CFrame.new(0, headY + 0.52, frontZ - 0.08),
			a,
			Enum.Material.Neon
		)
		makePart(
			model,
			"Cape",
			Vector3.new(1.46, 1.72, 0.16),
			CFrame.new(0, torso.Position.Y - 0.1, 0.52) * CFrame.Angles(0.18, 0, 0),
			s
		)
		for _, sx in ipairs({ -1, 1 }) do
			makeSphere(
				model,
				"HexOrb",
				Vector3.new(0.54, 0.54, 0.54),
				CFrame.new(sx * 1.12, torso.Position.Y, -0.35),
				a,
				Enum.Material.Neon
			)
		end
		addHeroEyes(model, frontZ - 0.04, headY + 0.08, a, OUTLINE, true)
	elseif def.shape == "groot" then
		for i = -2, 2 do
			makePart(
				model,
				"CrownTwig",
				Vector3.new(0.24, 0.42 + (2 - math.abs(i)) * 0.16, 0.24),
				CFrame.new(i * 0.28, headY + 0.85, 0),
				p
			)
		end
		makeSphere(
			model,
			"Sprout",
			Vector3.new(0.5, 0.24, 0.3),
			CFrame.new(0.56, headY + 0.95, -0.1) * CFrame.Angles(0, 0, 0.45),
			s
		)
		addHeroEyes(model, frontZ, headY + 0.06, a, OUTLINE, false)
	elseif def.shape == "rocket" then
		for _, sx in ipairs({ -0.52, 0.52 }) do
			makeWedge(model, "Ear", Vector3.new(0.36, 0.54, 0.32), CFrame.new(sx, headY + 0.86, 0), p)
		end
		makePart(
			model,
			"Blaster",
			Vector3.new(0.34, 0.42, 1.2),
			CFrame.new(bodyW * 0.5 + 0.34, torso.Position.Y, -0.45),
			a,
			Enum.Material.Neon
		)
		makeSphere(
			model,
			"Tail",
			Vector3.new(0.56, 0.56, 1.15),
			CFrame.new(0, 0.85, 0.72) * CFrame.Angles(0.3, 0, 0),
			p
		)
		addHeroEyes(model, frontZ, headY + 0.06, Color3.fromRGB(255, 255, 255), OUTLINE, true)
	elseif def.shape == "thanos" then
		makePart(
			model,
			"ArmorChest",
			Vector3.new(bodyW + 0.14, bodyH * 0.72, 1.02),
			CFrame.new(0, torso.Position.Y + 0.15, 0),
			s
		)
		makePart(model, "Helmet", Vector3.new(1.66, 0.52, 1.56), CFrame.new(0, headY + 0.54, 0), s)
		-- Iconic Infinity Gauntlet with 6 glowing Infinity Stones!
		local gaunt = makePart(
			model,
			"Gauntlet",
			Vector3.new(0.76, 0.85, 0.76),
			CFrame.new(-bodyW * 0.5 - 0.38, torso.Position.Y - 0.15, -0.25),
			s
		)
		local stoneCols = {
			Color3.fromRGB(255, 72, 72),
			Color3.fromRGB(255, 168, 42),
			Color3.fromRGB(255, 232, 62),
			Color3.fromRGB(72, 238, 108),
			Color3.fromRGB(72, 186, 255),
			Color3.fromRGB(198, 92, 255),
		}
		for i, col in ipairs(stoneCols) do
			makeSphere(
				model,
				"Stone" .. tostring(i),
				Vector3.new(0.22, 0.22, 0.22),
				gaunt.CFrame * CFrame.new((i - 3.5) * 0.12, 0.16, -0.38),
				col,
				Enum.Material.Neon
			)
		end
		addHeroEyes(model, frontZ, headY + 0.06, Color3.fromRGB(255, 232, 102), OUTLINE, true)
	elseif def.shape == "venom" then
		-- Sleek SECRET symbiote: white spider chest emblem, jagged white eyes, purple tendrils!
		makePart(model, "SpiderBody", Vector3.new(0.86, 0.56, 0.16), CFrame.new(0, torso.Position.Y + 0.18, -0.48), s)
		makePart(
			model,
			"Mouth",
			Vector3.new(0.88, 0.28, 0.14),
			CFrame.new(0, headY - 0.34, frontZ - 0.04),
			Color3.fromRGB(255, 68, 92)
		)
		for _, sx in ipairs({ -1, 1 }) do
			makePart(
				model,
				"Tendril",
				Vector3.new(0.2, 1.35, 0.2),
				CFrame.new(sx * 0.92, torso.Position.Y + 0.65, 0.52) * CFrame.Angles(-0.35, 0, sx * 0.45),
				a,
				Enum.Material.Neon
			)
		end
		addHeroEyes(model, frontZ, headY + 0.08, s, OUTLINE, true)
	elseif def.shape == "phoenix" then
		-- SECRET blazing cosmic wings, golden crown, fiery halo!
		makePart(
			model,
			"FaceSkin",
			Vector3.new(1.18, 0.96, 0.14),
			CFrame.new(0, headY - 0.06, frontZ - 0.02),
			Color3.fromRGB(255, 214, 182)
		)
		makePart(model, "Hair", Vector3.new(1.66, 0.58, 1.56), CFrame.new(0, headY + 0.52, 0.08), p, Enum.Material.Neon)
		for _, sx in ipairs({ -1, 1 }) do
			makeWedge(
				model,
				"FlameWing",
				Vector3.new(1.4, 2.3, 0.22),
				CFrame.new(sx * 1.45, torso.Position.Y + 0.42, 0.48) * CFrame.Angles(0.1, 0, sx * -0.52),
				s,
				Enum.Material.Neon
			)
			makeSphere(
				model,
				"FireOrb",
				Vector3.new(0.56, 0.56, 0.56),
				CFrame.new(sx * 1.25, torso.Position.Y - 0.1, -0.45),
				a,
				Enum.Material.Neon
			)
		end
		addHeroEyes(model, frontZ - 0.04, headY + 0.08, a, OUTLINE, true)
	else
		-- Hawkeye / Black Widow crisp superhero goggles/hair
		makePart(
			model,
			"Visor",
			Vector3.new(1.2, 0.34, 0.16),
			CFrame.new(0, headY + 0.12, frontZ - 0.02),
			a,
			Enum.Material.Neon
		)
		makePart(model, "Hair", Vector3.new(1.58, 0.44, 1.5), CFrame.new(0, headY + 0.58, 0.05), s)
		addHeroEyes(model, frontZ - 0.03, headY + 0.08, Color3.fromRGB(255, 255, 255), OUTLINE, true)
	end

	applyVariantStyling(model, variant, def.rarity)
	addHighlightOutline(model, OUTLINE)
	if sc ~= 1.0 then
		model:ScaleTo(model:GetScale() * sc)
	end
	return model
end

function ModelBuilder.BuildEgg(eggId: string): Model
	local m = Instance.new("Model")
	m.Name = eggId
	local c1 = Color3.fromRGB(232, 46, 54)
	local c2 = Color3.fromRGB(255, 255, 255)
	if eggId == "ShieldEgg" or eggId == "CrystalEgg" then
		c1 = Color3.fromRGB(46, 118, 242)
		c2 = Color3.fromRGB(242, 58, 66)
	elseif eggId == "StarkEgg" then
		c1 = Color3.fromRGB(218, 38, 46)
		c2 = Color3.fromRGB(92, 242, 255)
	elseif eggId == "GammaEgg" then
		c1 = Color3.fromRGB(72, 214, 76)
		c2 = Color3.fromRGB(168, 86, 255)
	elseif eggId == "VibraniumEgg" then
		c1 = Color3.fromRGB(44, 38, 64)
		c2 = Color3.fromRGB(192, 108, 255)
	elseif eggId == "AsgardEgg" or eggId == "CloudEgg" then
		c1 = Color3.fromRGB(68, 168, 255)
		c2 = Color3.fromRGB(255, 224, 62)
	elseif eggId == "MysticEgg" then
		c1 = Color3.fromRGB(255, 132, 42)
		c2 = Color3.fromRGB(255, 232, 92)
	elseif eggId == "InfinityEgg" then
		c1 = Color3.fromRGB(255, 198, 48)
		c2 = Color3.fromRGB(255, 86, 218)
	end

	-- Bold dark pedestal base
	makePart(
		m,
		"Pedestal",
		Vector3.new(0.9, 5.0, 5.0),
		CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		OUTLINE,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Cylinder
	)
	local shell = makeSphere(m, "Shell", Vector3.new(4.0, 5.1, 4.0), CFrame.new(0, 3.2, 0), c1)
	m.PrimaryPart = shell
	makePart(
		m,
		"Band",
		Vector3.new(0.55, 4.25, 4.25),
		CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		c2,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	makeSphere(m, "Crest", Vector3.new(1.15, 1.15, 0.65), CFrame.new(0, 3.1, -1.9), c2, Enum.Material.Neon)
	addHighlightOutline(m, OUTLINE)
	return m
end

function ModelBuilder.BuildBreakable(kind: string, accentColor: Color3?): Model
	local m = Instance.new("Model")
	m.Name = kind
	if kind == "CoinPile" then
		local base = makePart(
			m,
			"Base",
			Vector3.new(0.5, 4.0, 4.0),
			CFrame.new(0, 0.25, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
			Color3.fromRGB(255, 206, 48),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		m.PrimaryPart = base
		makePart(
			m,
			"Rim",
			Vector3.new(0.38, 4.4, 4.4),
			CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
			OUTLINE,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		makePart(
			m,
			"HeroCoin",
			Vector3.new(0.46, 2.25, 2.25),
			CFrame.new(0, 1.9, 0) * CFrame.Angles(0, math.pi * 0.5, 0),
			Color3.fromRGB(255, 232, 82),
			Enum.Material.Neon,
			Enum.PartType.Cylinder
		)
	elseif kind == "GemCluster" then
		local base = makePart(
			m,
			"Base",
			Vector3.new(4.2, 0.85, 4.2),
			CFrame.new(0, 0.42, 0),
			OUTLINE,
			Enum.Material.SmoothPlastic
		)
		m.PrimaryPart = base
		local gemCol = accentColor or Color3.fromRGB(192, 108, 255)
		makeWedge(m, "Crystal1", Vector3.new(1.55, 4.2, 1.55), CFrame.new(0, 2.4, 0), gemCol, Enum.Material.Neon)
		makeWedge(
			m,
			"Crystal2",
			Vector3.new(1.15, 2.8, 1.15),
			CFrame.new(1.0, 1.7, 0.3) * CFrame.Angles(0.18, 0, -0.45),
			Color3.fromRGB(88, 242, 255),
			Enum.Material.Neon
		)
	else
		local base = makePart(
			m,
			"ChestBox",
			Vector3.new(4.4, 2.3, 3.1),
			CFrame.new(0, 1.15, 0),
			Color3.fromRGB(218, 42, 48),
			Enum.Material.SmoothPlastic
		)
		m.PrimaryPart = base
		makePart(
			m,
			"Lid",
			Vector3.new(4.6, 1.25, 3.3),
			CFrame.new(0, 2.8, 0),
			Color3.fromRGB(255, 206, 48),
			Enum.Material.SmoothPlastic
		)
		makePart(
			m,
			"Lock",
			Vector3.new(0.95, 0.95, 0.5),
			CFrame.new(0, 2.25, -1.65),
			Color3.fromRGB(92, 242, 255),
			Enum.Material.Neon
		)
	end
	addHighlightOutline(m, OUTLINE)
	return m
end

function ModelBuilder.BuildLure(lureId: string, color: Color3?, accent: Color3?): Model
	-- Now builds a sleek, chunky, black-outlined THROWABLE HERO EGG!
	local m = Instance.new("Model")
	m.Name = lureId
	local c1 = color or Color3.fromRGB(232, 46, 54)
	local c2 = accent or Color3.fromRGB(255, 255, 255)

	local shell = makeSphere(m, "EggShell", Vector3.new(2.2, 2.9, 2.2), CFrame.new(0, 0, 0), c1)
	m.PrimaryPart = shell
	makePart(
		m,
		"EggBand",
		Vector3.new(0.36, 2.42, 2.42),
		CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		c2,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	makeSphere(m, "EggDot", Vector3.new(0.66, 0.66, 0.42), CFrame.new(0, 0, -1.04), c2, Enum.Material.Neon)
	makePart(
		m,
		"EggRing",
		Vector3.new(0.16, 3.1, 3.1),
		CFrame.new(0, 0, 0) * CFrame.Angles(0.55, 0, math.pi * 0.5),
		c2,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	addHighlightOutline(m, OUTLINE)
	return m
end

return ModelBuilder
