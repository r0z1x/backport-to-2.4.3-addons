-- Broadcast: anyone running SmartAssign tells the group their own talents.
-- Own talents are free to read, so this is perfect data for zero effort -
-- it just needs the addon installed.

local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Broadcast = {}
NS.Broadcast = Broadcast

local PREFIX = "PPSmart1"
local lastSend = 0

function Broadcast:Init()
	NS.Addon:RegisterComm(PREFIX, function(prefix, msg, dist, sender)
		Broadcast:OnComm(msg, sender)
	end)
end

local function channel()
	-- 2.4.3 (8606) has no "INSTANCE_CHAT" addon distribution (added in Cataclysm),
	-- and LE_PARTY_CATEGORY_INSTANCE is nil here so IsInGroup(nil) wrongly reports an
	-- instance group. Use only the distributions that exist on this client, else
	-- SendAddonMessage errors with "Unknown addon chat type".
	if IsInRaid() then return "RAID" end
	if IsInGroup() then return "PARTY" end
	return nil
end

function Broadcast:SendSelf()
	if not NS.opts.broadcast then return end
	local chan = channel()
	if not chan then return end
	local now = GetTime()
	if (now - lastSend) < 5 then return end
	lastSend = now

	local class = select(2, UnitClass("player"))
	local t1 = NS.Inspect.TabPoints(1, false)
	local t2 = NS.Inspect.TabPoints(2, false)
	local t3 = NS.Inspect.TabPoints(3, false)
	NS.Addon:SendCommMessage(PREFIX, ("T:%s:%d/%d/%d"):format(class or "?", t1, t2, t3), chan)
end

function Broadcast:RequestAll()
	local chan = channel()
	if chan then
		NS.Addon:SendCommMessage(PREFIX, "R", chan)
	end
end

function Broadcast:OnGroupChanged()
	C_Timer.After(math.random() * 3, function() Broadcast:SendSelf() end)
end

-- share an inspected player's talents with other SmartAssign users
function Broadcast:ShareSpec(playerName, class, t1, t2, t3)
	if not NS.opts.broadcast then return end
	local chan = channel()
	if not chan then return end
	NS.Addon:SendCommMessage(PREFIX, ("I:%s:%s:%d/%d/%d"):format(playerName or "?", class or "?", t1 or 0, t2 or 0, t3 or 0), chan)
end

-- share a resolved spec (from heuristic, CLEU, etc. - no talent points needed)
function Broadcast:ShareDetected(playerName, class, spec)
	if not NS.opts.broadcast then return end
	local chan = channel()
	if not chan then return end
	NS.Addon:SendCommMessage(PREFIX, ("S:%s:%s:%s"):format(playerName or "?", class or "?", spec or "?"), chan)
end

-- share all known specs from the registry (in response to a request)
function Broadcast:ShareAllKnown()
	if not NS.opts.broadcast then return end
	local chan = channel()
	if not chan then return end
	local i = 0
	for _, entry in pairs(NS.db.specs) do
		if entry.name and entry.class and entry.spec and entry.src ~= "default" then
			i = i + 1
			C_Timer.After(i * 0.1, function()
				local ch = channel()
				if ch then
					NS.Addon:SendCommMessage(PREFIX, ("S:%s:%s:%s"):format(entry.name, entry.class, entry.spec), ch)
				end
			end)
		end
	end
end

function Broadcast:OnComm(msg, sender)
	if msg == "R" then
		C_Timer.After(math.random() * 2, function() Broadcast:SendSelf() end)
		C_Timer.After(math.random() * 2 + 1, function() Broadcast:ShareAllKnown() end)
		return
	end
	-- S: = shared resolved spec (no talent points, just the spec key).
	-- [%u_] not %u: FERAL_TANK carries an underscore — plain %u+ silently
	-- dropped every bear-tank spec share.
	local sName, sClass, sSpec = msg:match("^S:([^:]+):(%u+):([%u_]+)$")
	if sName and sClass and sSpec then
		local nameShort = Ambiguate and Ambiguate(sName, "short") or sName:match("^([^%-]+)") or sName
		for _, unit in ipairs(NS.Heuristics:GroupUnits()) do
			if UnitExists(unit) and (GetUnitName(unit, true) == sName or UnitName(unit) == nameShort) then
				local guid = UnitGUID(unit)
				if guid then
					NS.Registry:SetSpec(guid, sName, sClass, sSpec, "broadcast")
				end
				break
			end
		end
		return
	end
	-- I: = shared inspect data about a third party
	local iName, iClass, i1, i2, i3 = msg:match("^I:([^:]+):(%u+):(%d+)/(%d+)/(%d+)$")
	if iName and iClass then
		local nameShort = Ambiguate and Ambiguate(iName, "short") or iName:match("^([^%-]+)") or iName
		for _, unit in ipairs(NS.Heuristics:GroupUnits()) do
			if UnitExists(unit) and (GetUnitName(unit, true) == iName or UnitName(unit) == nameShort) then
				local guid = UnitGUID(unit)
				local spec = NS.Rules:SpecFromTabs(iClass, tonumber(i1), tonumber(i2), tonumber(i3))
				if guid and spec then
					NS.Registry:SetSpec(guid, iName, iClass, spec, "broadcast")
				end
				break
			end
		end
		return
	end

	local class, p1, p2, p3 = msg:match("^T:(%u+):(%d+)/(%d+)/(%d+)$")
	if not class then return end
	-- map sender to a group unit to get their GUID (sender may or may not carry a realm suffix)
	local senderShort = Ambiguate and Ambiguate(sender, "short") or sender:match("^([^%-]+)") or sender
	for _, unit in ipairs(NS.Heuristics:GroupUnits()) do
		if UnitExists(unit) and (GetUnitName(unit, true) == sender or UnitName(unit) == senderShort) then
			local guid = UnitGUID(unit)
			local spec = NS.Rules:SpecFromTabs(class, tonumber(p1), tonumber(p2), tonumber(p3))
			if guid and spec then
				NS.Registry:SetSpec(guid, sender, class, spec, "broadcast")
			end
			return
		end
	end
end
