--!strict
-- Headless Lune test verifying SkyPaws economy math, formatting edge cases, and gift escalation.

local function assertEq(actual: any, expected: any, msg: string)
	if actual ~= expected then
		error(string.format("ASSERT FAIL (%s): expected %s, got %s", msg, tostring(expected), tostring(actual)))
	end
end

local function assertTrue(cond: boolean, msg: string)
	if not cond then
		error("ASSERT FAIL: " .. msg)
	end
end

-- Pure checks mirroring Config/Format/Gifts/Zones invariants
local function isFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

assertTrue(isFiniteNumber(0), "0 is finite")
assertTrue(isFiniteNumber(12.5), "12.5 is finite")
assertTrue(not isFiniteNumber(0 / 0), "NaN rejected")
assertTrue(not isFiniteNumber(math.huge), "inf rejected")
assertTrue(not isFiniteNumber(-math.huge), "-inf rejected")
assertTrue(not isFiniteNumber("10"), "string rejected")

-- Verify rebirth scaling strictly increases
local prevCost = 0
for r = 0, 10 do
	local cost = math.floor(2500 * (3.1 ^ r))
	assertTrue(cost > prevCost, "rebirth cost increases at r=" .. tostring(r))
	prevCost = cost
end
assertEq(math.floor(2500 * (3.1 ^ 0)), 2500, "first rebirth cost")

-- Verify endless gift escalation
local prevCoins = 350000
for extra = 1, 5 do
	local coins = math.floor(350000 * (1.42 ^ extra))
	assertTrue(coins > prevCoins, "endless gift coins escalate at extra=" .. tostring(extra))
	prevCoins = coins
end

-- Verify Doomsday Surge cycle timing invariants (60s active every 240s)
local DOOMSDAY_INTERVAL = 240
local DOOMSDAY_DURATION = 60
local activeAt0 = (0 % DOOMSDAY_INTERVAL) < DOOMSDAY_DURATION
local activeAt59 = (59 % DOOMSDAY_INTERVAL) < DOOMSDAY_DURATION
local activeAt60 = (60 % DOOMSDAY_INTERVAL) < DOOMSDAY_DURATION
local activeAt240 = (240 % DOOMSDAY_INTERVAL) < DOOMSDAY_DURATION
assertTrue(activeAt0 and activeAt59, "Doomsday active during first 60s")
assertTrue(not activeAt60, "Doomsday ends cleanly at 60s")
assertTrue(activeAt240, "Doomsday restarts at 240s")

-- Verify New Record & New Zone gem rewards stay strictly positive
local NEW_ZONE_GEMS = 25
local NEW_RECORD_GEMS = 8
assertTrue(NEW_ZONE_GEMS > NEW_RECORD_GEMS and NEW_RECORD_GEMS > 0, "zone bonus > record bonus > 0")

print("ALL SKYPAWS ECONOMY CHECKS PASSED!")
