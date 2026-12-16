-- InspectEngine: talent inspection.
-- 2.4.3 backport: LibClassicInspector is Classic-only and doesn't load on 8606,
-- so this does native inspection directly — a one-at-a-time NotifyInspect queue
-- resolved on INSPECT_TALENT_READY (which carries no guid, so we track the unit
-- currently being inspected). Talent tab points are read with GetTalentTabInfo.

local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Inspect = {}
NS.Inspect = Inspect

local tinsert, tremove = table.insert, table.remove

-- GetTalentTabInfo(tab[, inspect]) on 2.4.3 returns name, icon, pointsSpent. The
-- extra (isPet, group) args used by the Classic version are simply ignored here.
local function tabPoints(tab, isInspect, group)
	if not group then
		local ok, g = pcall(GetActiveTalentGroup, isInspect, false)
		if ok and g then group = g end
	end
	local ok, a, b, c, d, e = pcall(GetTalentTabInfo, tab, isInspect, false, group)
	if not ok then return 0 end
	if type(c) == "number" then return c end
	if type(e) == "number" then return e end
	return 0
end
Inspect.TabPoints = tabPoints

--------------------------------------------------------------------------------
-- native inspect queue
--------------------------------------------------------------------------------
local queue = {}                 -- guids pending inspection
local pendingUnit, pendingGuid   -- unit currently being inspected
local pendingSince = 0
local lastInspect = 0
local INSPECT_THROTTLE = 1.5     -- seconds between NotifyInspect calls
local INSPECT_TIMEOUT = 5        -- give up on a pending inspect after this
local REINSPECT_INTERVAL = 600   -- re-queue the whole group every 10 min

local function guidToUnit(guid)
	for _, unit in ipairs(NS.Heuristics:GroupUnits()) do
		if UnitExists(unit) and UnitGUID(unit) == guid then
			return unit
		end
	end
	return nil
end

local function enqueue(guid)
	if guid == pendingGuid then return end
	for _, g in ipairs(queue) do
		if g == guid then return end
	end
	tinsert(queue, guid)
end

function Inspect:Init()
	C_Timer.NewTicker(0.5, function() self:ProcessQueue() end)
	C_Timer.NewTicker(REINSPECT_INTERVAL, function() self:RefreshQueue() end)
end

function Inspect:RefreshQueue()
	if not NS.opts.useInspect then return end
	for _, unit in ipairs(NS.Heuristics:GroupUnits()) do
		if UnitExists(unit) and UnitIsPlayer(unit) and not UnitIsUnit(unit, "player") then
			local guid = UnitGUID(unit)
			if guid then enqueue(guid) end
		end
	end
end

function Inspect:ProcessQueue()
	if not NS.opts.useInspect then return end
	-- clear a stuck pending inspect
	if pendingUnit and (GetTime() - pendingSince) > INSPECT_TIMEOUT then
		pendingUnit, pendingGuid = nil, nil
	end
	if pendingUnit then return end
	if (GetTime() - lastInspect) < INSPECT_THROTTLE then return end
	-- the open inspect frame shows the talents of the last inspect answer: do not overwrite it
	if InspectFrame and InspectFrame:IsShown() then return end

	local guid = tremove(queue, 1)
	if not guid then return end
	local unit = guidToUnit(guid)
	if not unit or not UnitExists(unit) or UnitIsUnit(unit, "player") then return end
	if not CanInspect(unit, false) or not CheckInteractDistance(unit, 1) then
		enqueue(guid) -- out of range / can't inspect right now; try later
		return
	end
	pendingUnit, pendingGuid, pendingSince, lastInspect = unit, guid, GetTime(), GetTime()
	NotifyInspect(unit)
end

-- Core wires INSPECT_TALENT_READY here. On 2.4.3 the event has no guid; we read
-- the unit we most recently called NotifyInspect on.
function Inspect:OnInspectReady(guid)
	local unit = pendingUnit
	pendingUnit, pendingGuid = nil, nil
	if not unit or not UnitExists(unit) then return end

	local class = select(2, UnitClass(unit))
	local name = GetUnitName(unit, true)
	local t1 = tabPoints(1, true)
	local t2 = tabPoints(2, true)
	local t3 = tabPoints(3, true)
	if ClearInspectPlayer then pcall(ClearInspectPlayer) end

	if class and t1 and (t1 + t2 + t3) > 0 then
		local spec = NS.Rules:SpecFromTabs(class, t1, t2, t3)
		if spec then
			NS.Registry:SetSpec(UnitGUID(unit) or guid, name, class, spec, "inspect")
			if NS.Broadcast and NS.Broadcast.ShareSpec then
				NS.Broadcast:ShareSpec(name, class, t1, t2, t3)
			end
		end
	end
end
