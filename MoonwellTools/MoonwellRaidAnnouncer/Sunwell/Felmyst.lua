-- Server-driven boss registration. spellIds from boss_felmyst.cpp.

local mod = MoonwellRaidAnnouncer:RegisterServerCasts("Felmyst", "Sunwell Plateau", {
	sections = {
		{ casts = {
			45855,                 -- Gas Nova
			45866,                 -- Corrosion
			45661,                 -- Encapsulate
			45714,                 -- Fog of Corruption
			46587,                 -- Berserk
			45392,                 -- Demonic Vapor: skull on the beam target (client-side, below)
			{ 19983, off = true }, -- Cleave: filler
		}},
	},
})

------------------------------------------------------------------------
-- Gas Nova / Encapsulate: 5-4-3-2-1 countdown in raid warning, plus skull and a
-- "Encapsulate -> <name>" raid warning on the Encapsulate target.
--
-- The server (mwcore boss_felmyst.cpp) sends SMSG_ENC_TIMER with the seconds left
-- to the next Gas Nova / Encapsulate every time it re-arms them, and re-sends them
-- on landing. We keep the predicted time per spell and count the last COUNT_FROM
-- seconds down in raid warning, one line per second. A phase change (take-off)
-- drops the pending countdowns: the ground timers are frozen in the air and
-- re-sent on landing.
--
-- Encapsulate target: taken from SMSG_ENC_CAST (target name field), with the
-- combat log aura as a fallback; that player gets the skull at once and is named
-- in a raid warning.
--
-- Demonic Vapor (flight phase beam): Felmyst makes a random player cast 45392
-- (summon vapor) on themselves; the vapor spawns on them, follows them and Felmyst
-- channels the green beam into it. The cast is the player's, so the server does
-- not mirror it -- we take the caster from the combat log, name them in a raid
-- warning and put the skull on them.
--
-- Only a raid leader/assistant can post a raid warning or set a raid icon; outside
-- a raid (solo test) the lines go to the own chat frame. Each part is gated by the
-- spell's box in the boss panel.
------------------------------------------------------------------------

local GAS_NOVA = 45855
local ENCAPSULATE = 45661
local ENCAPSULATE_EFFECT = 45665
local VAPOR_SUMMON = 45392
local COUNT_FROM = 5
local SKULL = 8

local ENCAPSULATE_NAME = GetSpellInfo(ENCAPSULATE) or "Encapsulate"
local IN = GetLocale() == "ruRU" and " через %d" or " in %d"
local TEXT = {
	[GAS_NOVA]    = (GetSpellInfo(GAS_NOVA) or "Gas Nova") .. IN,
	[ENCAPSULATE] = ENCAPSULATE_NAME .. IN,
}
local TARGET_TEXT = ENCAPSULATE_NAME .. " -> %s"
local VAPOR_TEXT = "Demonic Vapor -> %s"

local nextAt = {}   -- spellId -> GetTime() of the predicted cast
local lastSaid = {} -- spellId -> last countdown number posted for the current cycle
local lastTarget = 0
local lastVapor, lastVaporName = 0, nil

local function enabled(spellId)
	return not (mod.db and mod.db.profile[tostring(spellId)] == false)
end

local function inRaid()
	return GetNumRaidMembers() > 0
end

local function canLead()
	return IsRaidLeader() or IsRaidOfficer()
end

local function say(text)
	if inRaid() then
		if canLead() then SendChatMessage(text, "RAID_WARNING") end
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff4040" .. text .. "|r")
	end
end

local function unitByName(name)
	if UnitName("player") == name then return "player" end
	for i = 1, GetNumRaidMembers() do
		if UnitName("raid" .. i) == name then return "raid" .. i end
	end
	for i = 1, GetNumPartyMembers() do
		if UnitName("party" .. i) == name then return "party" .. i end
	end
end

local function skull(name)
	if inRaid() and not canLead() then return end
	local unit = unitByName(name)
	if unit and GetRaidTargetIndex(unit) ~= SKULL then SetRaidTarget(unit, SKULL) end
end

-- Raid warning + skull on the Demonic Vapor target. The cast shows up as both CAST_SUCCESS and
-- SUMMON, so the same name within a few seconds is one event; the second vapor
-- (11s later) moves the skull to its own target.
local function onVapor(name)
	if not name or name == "" or not enabled(VAPOR_SUMMON) then return end
	local now = GetTime()
	if name == lastVaporName and now - lastVapor < 5 then return end
	lastVapor, lastVaporName = now, name
	say(VAPOR_TEXT:format(name))
	skull(name)
end

-- Skull + raid warning on the Encapsulate target. Once per cast: the server cast
-- and the combat log aura both land here.
local function onEncapsulate(name)
	if not name or name == "" or GetTime() - lastTarget < 3 then return end
	if not enabled(ENCAPSULATE) then return end
	lastTarget = GetTime()
	say(TARGET_TEXT:format(name))
	skull(name)
end

local function stop()
	for k in pairs(nextAt) do nextAt[k] = nil end
	for k in pairs(lastSaid) do lastSaid[k] = nil end
end

local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_ADDON")
f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function()
	if event == "CHAT_MSG_ADDON" then
		local prefix, msg = arg1, arg2
		if prefix == "SMSG_ENC_TIMER" and msg then
			-- srcGuid/srcName/spellId/seconds[/label]
			local spellId, seconds = msg:match("^[^/]*/[^/]*/(%d+)/(%d+)")
			spellId, seconds = tonumber(spellId), tonumber(seconds)
			if spellId and TEXT[spellId] and seconds and seconds > 0 then
				nextAt[spellId] = GetTime() + seconds
				lastSaid[spellId] = nil
			end
		elseif prefix == "SMSG_ENC_CAST" and msg then
			-- srcGuid/srcName/spellId/castMs/targetGuid/targetName
			local spellId, target = msg:match("^[^/]*/[^/]*/(%d+)/[^/]*/[^/]*/([^/]*)")
			if tonumber(spellId) == ENCAPSULATE then onEncapsulate(target) end
		elseif prefix == "SMSG_ENC_PHASE" or prefix == "SMSG_ENC_END" then
			stop()
		end
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		-- 2.4.3 layout: timestamp, event, srcGUID, srcName, srcFlags,
		-- dstGUID, dstName, dstFlags, spellId, ...
		local ev, sName, dName, spellId = arg2, arg4, arg7, arg9
		if spellId == VAPOR_SUMMON and (ev == "SPELL_CAST_SUCCESS" or ev == "SPELL_SUMMON") then
			onVapor(sName)
		elseif ev == "SPELL_AURA_APPLIED" and (spellId == ENCAPSULATE_EFFECT or spellId == ENCAPSULATE) then
			onEncapsulate(dName)
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		-- Out of combat and alive = fight over.
		if not UnitIsDeadOrGhost("player") then stop() end
	end
end)

f:SetScript("OnUpdate", function()
	local now = GetTime()
	for spellId, at in pairs(nextAt) do
		local left = at - now
		local n = math.ceil(left)
		if left <= 0 then
			nextAt[spellId], lastSaid[spellId] = nil, nil
		elseif n <= COUNT_FROM and n ~= lastSaid[spellId] then
			lastSaid[spellId] = n
			if enabled(spellId) then say(TEXT[spellId]:format(n)) end
		end
	end
end)
