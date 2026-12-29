--!strict
-- Layered pitch-escalating simulator SFX routed through SoundService.SFX
-- so MainHUD's Settings volume slider controls gameplay audio seamlessly.

local SoundService = game:GetService("SoundService")

local SoundController = {}

local comboPitch = 0
local lastComboTime = 0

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

local function play(soundId: string, volume: number, speed: number?)
	task.spawn(function()
		pcall(function()
			local s = Instance.new("Sound")
			s.SoundId = soundId
			s.Volume = volume
			s.PlaybackSpeed = speed or 1
			s.SoundGroup = getSfxGroup()
			s.Parent = SoundService
			s:Play()
			s.Ended:Connect(function()
				s:Destroy()
			end)
			task.delay(4, function()
				if s.Parent then
					s:Destroy()
				end
			end)
		end)
	end)
end

function SoundController.Click()
	play("rbxasset://sounds/switch.wav", 0.16, 1.35)
end

function SoundController.Train()
	local now = os.clock()
	if now - lastComboTime < 1.2 then
		comboPitch = math.min(0.65, comboPitch + 0.05)
	else
		comboPitch = 0
	end
	lastComboTime = now
	play("rbxasset://sounds/electronicpingshort.wav", 0.16, 1.15 + comboPitch)
end

function SoundController.Launch(perfect: boolean)
	play("rbxasset://sounds/swoosh.wav", if perfect then 0.36 else 0.24, if perfect then 1.35 else 1.0)
	if perfect then
		play("rbxasset://sounds/victory.wav", 0.22, 1.48)
	end
end

function SoundController.Land()
	play("rbxasset://sounds/bass.wav", 0.24, 1.08)
end

function SoundController.Catch(rarity: string?)
	local pitch = 1.0
	if rarity == "Rare" then
		pitch = 1.15
	elseif rarity == "Epic" then
		pitch = 1.28
	elseif rarity == "Legendary" then
		pitch = 1.44
	elseif rarity == "Mythic" then
		pitch = 1.68
	end
	play("rbxasset://sounds/victory.wav", 0.26, pitch)
end

function SoundController.Upgrade()
	play("rbxasset://sounds/victory.wav", 0.24, 1.38)
end

function SoundController.Coin()
	play("rbxasset://sounds/electronicpingshort.wav", 0.08, 1.8)
end

function SoundController.Tick()
	play("rbxasset://sounds/switch.wav", 0.14, 1.9)
end

function SoundController.Error()
	play("rbxasset://sounds/bass.wav", 0.2, 0.72)
end

return SoundController
