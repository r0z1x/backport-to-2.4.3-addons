---@diagnostic disable: undefined-global, undefined-field
--[[-----------------------------------------------------------------------------
MoonwellServerThreat.lua

Feeds Omen's Threat-2.0 with the REAL threat values sent by the Moonwell server
instead of the client-side combat-log estimation that Threat-2.0 normally does.

The Moonwell server broadcasts the authoritative threat list for every NPC once
per second through CHAT_MSG_ADDON:

    SMSG_THREAT_UPDATE          -> threat list for an NPC (any change, 1s limited)
    SMSG_HIGHEST_THREAT_UPDATE  -> threat list for an NPC (current victim changed)
    SMSG_THREAT_REMOVE          -> a unit left an NPC's threat list
    SMSG_THREAT_CLEAR           -> an NPC's threat list was wiped

Message layout (delimiters '/', '~', ';'):
    npcGUID / npcName / unit1GUID / unit1Name / unit1Threat / unit2GUID / ...
The current victim's unit name is suffixed with '*'.

Server GUIDs are lowercase; the WoW client's UnitGUID() is uppercase. Omen keys
everything off raw UnitGUID(), so we normalise the server GUIDs to the client
form before storing them.

This file is loaded after ThreatBoot.lua, so LibStub("Threat-2.0") is fully
booted and all of its methods/tables (_setThreat, threatTargets, callbacks,
GUIDNameLookup, UpdateTPS) are available.
-------------------------------------------------------------------------------]]

local ThreatLib = LibStub and LibStub("Threat-2.0", true)
if not ThreatLib then return end

local string_sub, string_match, string_upper = string.sub, string.match, string.upper
local tonumber, tinsert, pairs, wipe = tonumber, table.insert, pairs, wipe
local GetTime = GetTime

local guidLookup = ThreatLib.GUIDNameLookup
local callbacks  = ThreatLib.callbacks

-- Units we last reported as being on a given mob, so we can zero out anyone who
-- silently dropped off the list between two full updates.
local mobUnits = {}
local seenScratch = {}

------------------------------------------------------------------------
-- Make the server the single source of truth.
--
-- Threat-2.0 normally funnels its own combat-log estimates *and* the
-- addon-to-addon THREAT_UPDATE comm through ThreatUpdatedForUnit(), which is
-- what writes into threatTargets and fires the "ThreatUpdated" callback. We
-- neutralise it so none of that estimated/foreign data ever reaches Omen, and
-- silence the threat broadcasts so we don't spam the group with garbage.
------------------------------------------------------------------------
function ThreatLib:ThreatUpdatedForUnit() end
ThreatLib.dontPublishThreat = true

------------------------------------------------------------------------
-- GUID normalisation: keep the "0x" prefix, uppercase the hex body so it
-- matches what UnitGUID() returns on the client.
------------------------------------------------------------------------
local function normGUID(g)
	if not g then return nil end
	local hex = string_match(g, "^0[xX](.+)$")
	if hex then return "0x" .. string_upper(hex) end
	return g
end

------------------------------------------------------------------------
-- Split a server message on the '/', '~' and ';' delimiters.
-- Ported verbatim from MoonwellThreatLib.
------------------------------------------------------------------------
local function split(str)
	local list = {}
	local prior = 0
	local c
	for i = 1, #str do
		c = string_sub(str, i, i)
		if c == "/" or c == "~" or c == ";" then
			tinsert(list, string_sub(str, prior + 1, i - 1))
			prior = i
		elseif i == #str then
			tinsert(list, string_sub(str, prior + 1, i))
		end
	end
	return list
end

------------------------------------------------------------------------
-- Push a single (unit on mob) threat value into Threat-2.0 and notify Omen.
------------------------------------------------------------------------
local function setThreat(unitGUID, mobGUID, threat)
	ThreatLib:_setThreat(unitGUID, mobGUID, threat)
	ThreatLib:UpdateTPS(unitGUID, mobGUID, threat)
	callbacks:Fire("ThreatUpdated", unitGUID, mobGUID, threat)
end

------------------------------------------------------------------------
-- SMSG_THREAT_UPDATE / SMSG_HIGHEST_THREAT_UPDATE
------------------------------------------------------------------------
local function handleThreatUpdate(msg)
	local data = split(msg)
	local mobGUID = normGUID(data[1])
	if not mobGUID then return end
	if data[2] then guidLookup[mobGUID] = data[2] end

	local seen = wipe(seenScratch)
	for i = 3, #data, 3 do
		local unitGUID = normGUID(data[i])
		local rawName = data[i + 1]
		local threat = tonumber(data[i + 2])
		if unitGUID and rawName and threat then
			-- the unit currently holding aggro has its name suffixed with '*'
			if string_sub(rawName, -1) == "*" then
				rawName = string_sub(rawName, 1, -2)
			end
			guidLookup[unitGUID] = rawName
			seen[unitGUID] = true
			setThreat(unitGUID, mobGUID, threat)
		end
	end

	-- zero out units that were on this mob before but vanished from the list
	local prev = mobUnits[mobGUID]
	if prev then
		for unitGUID in pairs(prev) do
			if not seen[unitGUID] then
				setThreat(unitGUID, mobGUID, 0)
			end
		end
		wipe(prev)
	else
		prev = {}
		mobUnits[mobGUID] = prev
	end
	for unitGUID in pairs(seen) do prev[unitGUID] = true end
end

------------------------------------------------------------------------
-- SMSG_THREAT_REMOVE: {npcGUID, unitGUID}
------------------------------------------------------------------------
local function handleThreatRemove(msg)
	local data = split(msg)
	local mobGUID = normGUID(data[1])
	local unitGUID = normGUID(data[2])
	if not mobGUID or not unitGUID then return end
	setThreat(unitGUID, mobGUID, 0)
	local prev = mobUnits[mobGUID]
	if prev then prev[unitGUID] = nil end
end

------------------------------------------------------------------------
-- SMSG_THREAT_CLEAR: {npcGUID}
------------------------------------------------------------------------
local function handleThreatClear(msg)
	local mobGUID = normGUID(split(msg)[1])
	if not mobGUID then return end
	local prev = mobUnits[mobGUID]
	if prev then
		for unitGUID in pairs(prev) do
			setThreat(unitGUID, mobGUID, 0)
		end
		mobUnits[mobGUID] = nil
	end
end

------------------------------------------------------------------------
-- Event plumbing. CHAT_MSG_ADDON still populates the legacy arg1/arg2 globals
-- on this client (2.4.3), which is what MoonwellThreatLib relied on.
------------------------------------------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:SetScript("OnEvent", function(self, event, prefix, message)
	-- prefer the varargs, fall back to the legacy globals
	prefix = prefix or arg1
	message = message or arg2
	if not prefix or not message then return end

	if prefix == "SMSG_THREAT_UPDATE" or prefix == "SMSG_HIGHEST_THREAT_UPDATE" then
		handleThreatUpdate(message)
	elseif prefix == "SMSG_THREAT_REMOVE" then
		handleThreatRemove(message)
	elseif prefix == "SMSG_THREAT_CLEAR" then
		handleThreatClear(message)
	end
end)
