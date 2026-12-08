-- Server-driven boss registration. spellIds from boss_brutallus.cpp.

local mod = MoonwellRaidAnnouncer:RegisterServerCasts("Brutallus", "Sunwell Plateau", {
	sections = {
		{ casts = {
			45150, -- Meteor Slash
			45141, -- Burn
			45185, -- Stomp
			26662, -- Berserk
		}},
	},
})

------------------------------------------------------------------------
-- Stomp countdown in raid warning.
--
-- boss_brutallus.cpp: first Stomp 30s after engage, then every 30s after each
-- successful cast. The server sends no "next Stomp" timer, so we run it here:
-- the engage (first hit between Brutallus and a player) arms a 30s timer and
-- every seen Stomp cast (combat log or SMSG_ENC_CAST) re-syncs it. The last
-- COUNT_FROM seconds are counted down in /rw, one line per second. Only a raid
-- leader/assistant can post a raid warning; outside a raid (solo test) the
-- countdown goes to the own chat frame. Gated by the boss panel's Stomp box.
------------------------------------------------------------------------

local STOMP = 45185
local BOSS_ENTRY = 24882
local STOMP_CD = 30
local COUNT_FROM = 7
-- No Stomp this long past the predicted time -> the fight is over (wipe/leash).
local GIVE_UP = 10

local band = bit.band
local PLAYER_FLAG = 0x400 -- COMBATLOG_OBJECT_TYPE_PLAYER

local STOMP_NAME = GetSpellInfo(STOMP) or "Stomp"
local TEXT = GetLocale() == "ruRU" and (STOMP_NAME .. " через %d") or (STOMP_NAME .. " in %d")

local nextStomp   -- GetTime() of the predicted Stomp, nil when idle
local lastSaid    -- last countdown number posted for the current cycle
local lastStomp = 0

local function isBrutallus(guid, name)
	if name == "Brutallus" or name == "Бруталл" then return true end
	if type(guid) == "string" and #guid >= 12 then
		return tonumber(guid:sub(7, 12), 16) == BOSS_ENTRY
	end
	return false
end

local function enabled()
	return not (mod.db and mod.db.profile[tostring(STOMP)] == false)
end

local function say(text)
	if GetNumRaidMembers() > 0 then
		if IsRaidLeader() or IsRaidOfficer() then
			SendChatMessage(text, "RAID_WARNING")
		end
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff4040" .. text .. "|r")
	end
end

local function arm(seconds)
	nextStomp = GetTime() + seconds
	lastSaid = nil
end

local function stop()
	nextStomp, lastSaid = nil, nil
end

local function onStomp()
	local now = GetTime()
	if now - lastStomp < 5 then return end -- same cast seen twice (log + server)
	lastStomp = now
	arm(STOMP_CD)
end

local f = CreateFrame("Frame")
f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
f:RegisterEvent("CHAT_MSG_ADDON")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function()
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		-- 2.4.3 layout: timestamp, event, srcGUID, srcName, srcFlags,
		-- dstGUID, dstName, dstFlags, spellId, ...
		local ev, sGUID, sName, sFlags, dGUID, dName, dFlags, spellId = arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9
		if spellId == STOMP and (ev == "SPELL_CAST_SUCCESS" or ev == "SPELL_CAST_START") then
			onStomp()
		elseif ev == "UNIT_DIED" and isBrutallus(dGUID, dName) then
			stop()
		elseif not nextStomp then
			-- Engage: first exchange between Brutallus and a player. Ignores the
			-- Madrigosa intro, where Stomp is disabled anyway.
			if (isBrutallus(sGUID, sName) and dFlags and band(dFlags, PLAYER_FLAG) ~= 0)
				or (isBrutallus(dGUID, dName) and sFlags and band(sFlags, PLAYER_FLAG) ~= 0) then
				if ev:find("_DAMAGE$") or ev:find("_MISSED$") then
					arm(STOMP_CD)
				end
			end
		end
	elseif event == "CHAT_MSG_ADDON" then
		if arg1 == "SMSG_ENC_CAST" and arg2 then
			local _, spellId = arg2:match("^([^/]*)/[^/]*/(%d+)")
			if tonumber(spellId) == STOMP then onStomp() end
		elseif arg1 == "SMSG_ENC_END" then
			stop()
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		-- Out of combat and alive = fight over. A dead leader keeps counting until
		-- the GIVE_UP timeout, so the raid still gets the call.
		if not UnitIsDeadOrGhost("player") then stop() end
	end
end)

f:SetScript("OnUpdate", function()
	if not nextStomp then return end
	local left = nextStomp - GetTime()
	if left < -GIVE_UP then stop() return end
	local n = math.ceil(left)
	if n >= 1 and n <= COUNT_FROM and n ~= lastSaid then
		lastSaid = n
		if enabled() then say(TEXT:format(n)) end
	end
end)
