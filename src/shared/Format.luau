--!strict
-- Safe number formatting, durations, rarity colors, and variant lookups.

local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }

function Format.IsFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

function Format.Number(n: number): string
	if not Format.IsFiniteNumber(n) then
		return "0"
	end
	if n < 0 then
		return "-" .. Format.Number(-n)
	end
	if n < 1000 then
		if math.abs(n - math.floor(n)) < 0.01 then
			return tostring(math.floor(n + 0.5))
		end
		return string.format("%.1f", n)
	end
	local idx = 1
	local value = n
	while value >= 1000 and idx < #SUFFIXES do
		value /= 1000
		idx += 1
	end
	if value >= 100 then
		return string.format("%.0f%s", value, SUFFIXES[idx])
	elseif value >= 10 then
		return string.format("%.1f%s", value, SUFFIXES[idx])
	else
		return string.format("%.2f%s", value, SUFFIXES[idx])
	end
end

function Format.Duration(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	local m = math.floor(s / 60)
	local rem = s % 60
	return string.format("%d:%02d", m, rem)
end

function Format.Percent(fraction: number): string
	local pct = fraction * 100
	if pct >= 10 then
		return string.format("%.0f%%", pct)
	elseif pct >= 1 then
		return string.format("%.1f%%", pct)
	else
		return string.format("%.2f%%", pct)
	end
end

function Format.Multiplier(m: number): string
	if m >= 10 then
		return string.format("x%.1f", m)
	end
	return string.format("x%.2f", m)
end

function Format.RarityColor(rarity: string): Color3
	return Config.RarityColors[rarity] or Color3.fromRGB(200, 200, 200)
end

function Format.VariantInfo(variantId: string): Types.VariantDef
	return Config.Variants[variantId] or Config.Variants.Normal
end

function Format.IndexKey(petId: string, variantId: string): string
	return petId .. ":" .. variantId
end

return Format
