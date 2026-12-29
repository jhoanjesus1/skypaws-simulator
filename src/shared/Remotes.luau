--!strict
-- Centralized RemoteEvent / RemoteFunction registry for Hero Eggs: Toss & Assemble.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(script.Parent.Types)

local Remotes = {}

local FOLDER_NAME = "Remotes"

local EVENT_NAMES = {
	"StateUpdated",
	"PlotsUpdated",
	"Notify",
	"LaunchFX",
	"TrainFX",
	"PenIncomeFX",
}

local FUNCTION_NAMES = {
	"GetState",
	"GetPlots",
	"TeleportToPad",
	"TeleportToLaunch",
	"TrainPower",
	"UpgradePad",
	"LaunchToy",
	"BuyLure",
	"EquipLure",
	"BuyTrail",
	"EquipTrail",
	"PlacePet",
	"RemovePetFromPen",
	"PlaceBestPets",
	"ToggleLock",
	"DeletePet",
	"FusePets",
	"BuyPenSlot",
	"BuySpeedBoost",
	"Rebirth",
	"ClaimGift",
	"ClaimDaily",
	"RedeemCode",
	"ClaimIndexMilestone",
	"CompleteTutorial",
}

function Remotes.Create(): Types.RemoteMap
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = ReplicatedStorage

	local result: { [string]: any } = { Folder = folder }
	for _, name in ipairs(EVENT_NAMES) do
		local ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = folder
		result[name] = ev
	end
	for _, name in ipairs(FUNCTION_NAMES) do
		local fn = Instance.new("RemoteFunction")
		fn.Name = name
		fn.Parent = folder
		result[name] = fn
	end
	return (result :: any) :: Types.RemoteMap
end

function Remotes.Get(): Types.RemoteMap
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	local result: { [string]: any } = { Folder = folder }
	for _, name in ipairs(EVENT_NAMES) do
		result[name] = folder:WaitForChild(name)
	end
	for _, name in ipairs(FUNCTION_NAMES) do
		result[name] = folder:WaitForChild(name)
	end
	return (result :: any) :: Types.RemoteMap
end

return Remotes
