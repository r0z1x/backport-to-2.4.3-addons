local E, L, V, P, G = unpack(ElvUI)
local mod = E:GetModule("NamePlates")

--[[
	Cast bars on the nameplates of units that are neither the target nor under the cursor.

	The 2.4.3 client answers UnitCastingInfo only for a unit token, so the stock cast bar lives
	on two plates at most. Here the casts come from outside:

	* the server feed (Moonwell core, addon prefix MWNPC): every cast and channel around the
	  player with its real time, pushback and interrupt, keyed by the caster's GUID;
	* the combat log, when the server does not answer the subscription: SPELL_CAST_START only,
	  the cast time is the one seen for this spell before (the client has no cast time data).

	A nameplate has no GUID in this client. A plate gets one for sure when it is the target,
	is under the cursor, or carries a raid icon that a unit we can ask about carries too; the
	GUID then stays on the plate until it hides. A player is found by name. A creature also
	gets its GUID from a hit: the combat log names the GUID that took damage, and when exactly
	one plate with its name lost health in that moment, the plate is that creature. For a
	creature without a known GUID the cast goes to every plate with its name, level and health;
	casts that run at once on such plates share them, one plate each.
]]

local pairs, select, tonumber, type = pairs, select, tonumber, type
local ceil, max = math.ceil, math.max
local strlower, strsub, strsplit = string.lower, string.sub, strsplit

local CreateFrame = CreateFrame
local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local GetRaidTargetIndex = GetRaidTargetIndex
local GetNumRaidMembers = GetNumRaidMembers
local GetNumPartyMembers = GetNumPartyMembers
local SendAddonMessage = SendAddonMessage
local UnitExists = UnitExists
local UnitGUID = UnitGUID
local UnitName = UnitName

local PREFIX = "MWNPC"
local HEALTH_TOLERANCE = 3		-- percent: the plate may be a tick behind the server
local DEFAULT_CAST_TIME = 2		-- combat log only, a spell never seen to finish
local QUESTION_MARK = [[Interface\Icons\INV_Misc_QuestionMark]]
local RAID_ICON_NAMES = {"STAR", "CIRCLE", "DIAMOND", "TRIANGLE", "MOON", "SQUARE", "CROSS", "SKULL"}

local casts = {}			-- [guid] = cast, guid in lower case
local castCount = 0
local learnedCastTime = {}	-- [spellId] = seconds, combat log mode
local candidates = {}
local sharing = {}
local npcPlates = {}		-- [name] = number of visible plates of creatures without a GUID
local hits = {}				-- [name] = {[guid] = time}: creatures of this name the combat log saw damaged
local drops = {}			-- [name] = {[frame] = time}: plates of this name that lost health
local hitTime = {}			-- [name] = time of the first unjudged hit
local HIT_WINDOW = 0.3		-- the health of a plate follows the combat log line within this
local serverFeed = false	-- the server answered the subscription
local dirty = false			-- a plate appeared or lost its unit token: place the running casts again
local playerGUID

local function NormalizeGUID(guid)
	return guid and strlower(guid)
end

-- "0x0000000000ABCDEF" is a player, a creature or a pet starts with 0xF1
local function IsPlayerGUID(guid)
	return strsub(guid, 3, 6) == "0000"
end

local function IsEnabled()
	return mod.db and mod.db.castFeed
end

local function PlateHealthPercent(frame)
	local bar = frame.oldHealthBar
	if not bar then return end

	local _, maxValue = bar:GetMinMaxValues()
	if not maxValue or maxValue <= 0 then return end

	return ceil(bar:GetValue() / maxValue * 100)
end

local function RemoveCast(guid)
	if casts[guid] then
		casts[guid] = nil
		castCount = castCount - 1
	end
end

local function HideBars(guid)
	for frame in pairs(mod.VisiblePlates) do
		local bar = frame.CastBar
		if bar.feedGuid == guid then
			bar.feedGuid = nil
			if not frame.unit then
				bar.casting = nil
				bar.channeling = nil
				bar:Hide()
			end
		end
	end
end

local function ShowCast(frame, cast)
	if frame.unit then return end -- the client knows this cast itself
	if not frame.UnitType then return end

	local db = mod.db.units[frame.UnitType]
	if not db or db.castbar.enable ~= true or db.healthbar.enable ~= true then return end

	local now = GetTime()
	if cast.endTime <= now then return end

	local bar = frame.CastBar
	bar.feedGuid = cast.guid
	bar.maxValue = cast.endTime - cast.startTime
	bar:SetMinMaxValues(0, bar.maxValue)

	if cast.channel then
		bar.value = cast.endTime - now
		bar.casting = nil
		bar.channeling = true
		if bar.Spark then bar.Spark:Hide() end
	else
		bar.value = max(now - cast.startTime, 0)
		bar.casting = true
		bar.channeling = nil
		if bar.Spark then bar.Spark:Show() end
	end

	bar:SetValue(bar.value)
	bar.Name:SetText(cast.spellName)
	if bar.Icon then
		bar.Icon.texture:SetTexture(cast.icon or QUESTION_MARK)
	end
	bar:Show()

	mod:UpdateElement_Filters(frame, "UpdateElement_Cast")
end

local PlaceCast

local function ForgetPlateName(frame)
	local name = frame.feedName
	if name then
		frame.feedName = nil
		local left = (npcPlates[name] or 1) - 1
		npcPlates[name] = left > 0 and left or nil
		if drops[name] then drops[name][frame] = nil end
	end
end

-- The plate is this GUID for sure: it shows the cast of nobody else and nobody else shows its cast.
local function BindPlate(frame, guid)
	if frame.feedGuid == guid then return end
	frame.feedGuid = guid
	ForgetPlateName(frame)

	local bar = frame.CastBar
	if bar.feedGuid and bar.feedGuid ~= guid then
		bar.feedGuid = nil
		if not frame.unit then
			bar.casting = nil
			bar.channeling = nil
			bar:Hide()
		end
	end

	local cast = casts[guid]
	if cast then
		HideBars(guid)
		PlaceCast(cast)
	end
	dirty = true
end

-- Finds the plates of a cast. The plate that holds the GUID wins; a player is the plate with his
-- name; for a creature every plate with the name that fits the level and the health sent with it.
function PlaceCast(cast)
	local plates = mod.VisiblePlates

	for frame in pairs(plates) do
		if frame.feedGuid == cast.guid then
			ShowCast(frame, cast)
			return
		end
	end

	if not cast.casterName then return end

	local count = 0
	for frame in pairs(plates) do
		if not frame.feedGuid and frame.UnitName == cast.casterName then
			count = count + 1
			candidates[count] = frame
		end
	end
	for i = count + 1, #candidates do
		candidates[i] = nil
	end
	if count == 0 then return end

	if cast.isPlayer then
		if count == 1 then
			BindPlate(candidates[1], cast.guid)
			return
		end
	elseif count > 1 then
		-- the level never changes, the health sent with the cast is trusted only while it is fresh
		local fresh = cast.health and (GetTime() - cast.received) < 0.5
		for pass = 1, 2 do
			local kept = 0
			for i = 1, count do
				local frame = candidates[i]
				local fits
				if pass == 1 then
					local level = cast.level and tonumber((mod:UnitLevel(frame))) -- "??" on a boss plate: no number, no filter
					fits = not level or level == cast.level
				else
					local health = fresh and PlateHealthPercent(frame)
					local diff = health and (health - cast.health)
					fits = not diff or (diff <= HEALTH_TOLERANCE and diff >= -HEALTH_TOLERANCE)
				end
				if fits then
					kept = kept + 1
					candidates[kept] = frame
				end
			end
			if kept > 0 then -- a filter that leaves nobody was wrong, not the plates
				for i = kept + 1, count do
					candidates[i] = nil
				end
				count = kept
			end
		end

		-- Nothing tells the plates left apart. The casts already running on them and the new one
		-- share them, one plate each in turn, so the number of bars is the number of casts.
		if count > 1 then
			local now = GetTime()
			local running = 1
			sharing[1] = cast
			for i = 1, count do
				local bar = candidates[i].CastBar
				local other = bar.feedGuid and bar.feedGuid ~= cast.guid and bar:IsShown() and casts[bar.feedGuid]
				if other and other.endTime > now then
					local known
					for j = 1, running do
						if sharing[j] == other then known = true break end
					end
					if not known then
						running = running + 1
						sharing[running] = other
					end
				end
			end
			for i = 1, count do
				ShowCast(candidates[i], sharing[(i - 1) % running + 1])
			end
			for i = 1, running do
				sharing[i] = nil
			end
			return
		end
	end

	for i = 1, count do
		ShowCast(candidates[i], cast)
	end
end

-- Places the running casts on the plates that are free: after a plate appeared or gave its unit
-- token back. A creature cast already narrowed down stays on the plates chosen at its start.
local function PlaceAll()
	local now = GetTime()
	for guid, cast in pairs(casts) do
		if cast.endTime <= now then
			RemoveCast(guid)
		else
			local shown
			for frame in pairs(mod.VisiblePlates) do
				if frame.CastBar.feedGuid == guid then
					shown = true
					if not frame.CastBar:IsShown() then
						ShowCast(frame, cast)
					end
				end
			end
			if not shown then
				PlaceCast(cast)
			end
		end
	end
end

local function StartCast(guid, casterName, spellId, startTime, endTime, channel, level, health)
	if guid == playerGUID or endTime <= startTime then return end

	local spellName, _, icon = GetSpellInfo(spellId)
	if not spellName then return end
	if type(icon) ~= "string" then icon = nil end

	if casts[guid] then
		HideBars(guid)
	else
		castCount = castCount + 1
	end

	local cast = {
		guid = guid,
		casterName = casterName,
		isPlayer = IsPlayerGUID(guid),
		spellId = spellId,
		spellName = spellName,
		icon = icon,
		startTime = startTime,
		endTime = endTime,
		channel = channel,
		level = level,
		health = health,
		received = GetTime()
	}
	casts[guid] = cast

	PlaceCast(cast)
end

local function StopCast(guid, spellId)
	local cast = casts[guid]
	if not cast or (spellId and cast.spellId ~= spellId) then return end

	RemoveCast(guid)
	HideBars(guid)
end

local function ForEachBar(guid, func, arg)
	for frame in pairs(mod.VisiblePlates) do
		if frame.CastBar.feedGuid == guid and not frame.unit then
			func(frame.CastBar, arg)
		end
	end
end

local function PushBack(bar, seconds)
	bar.value = max(bar.value - seconds, 0)
end

local function SetRemaining(bar, seconds)
	bar.value = seconds
	if seconds > bar.maxValue then
		bar.maxValue = seconds
		bar:SetMinMaxValues(0, seconds)
	end
end

local function HandleServerMessage(message)
	local kind, guid, a, b, c, d, e, f = strsplit("/", message, 8)

	if kind == "A" then
		serverFeed = guid == "1"
		return
	end

	guid = NormalizeGUID(guid)
	if not guid or not IsEnabled() then return end

	if kind == "B" then
		-- B/guid/spell/remainingMs/totalMs: the real duration of an aura on the unit (elements/auras.lua)
		local spellId, remaining, total = tonumber(a), tonumber(b), tonumber(c)
		if spellId and remaining and total then
			mod:AuraFeed(guid, spellId, remaining / 1000, total / 1000)
		end
		return
	end

	local now = GetTime()
	if kind == "S" then
		-- S/guid/spell/remainingMs/totalMs/level/hp/name
		local spellId, remaining, total, level, health = tonumber(a), tonumber(b), tonumber(c), tonumber(d), tonumber(e)
		if not (spellId and remaining and total) then return end
		StartCast(guid, f, spellId, now - (total - remaining) / 1000, now + remaining / 1000, nil, level, health)
	elseif kind == "C" then
		-- C/guid/spell/durationMs/level/hp/name ("name" may hold a slash: join the tail back)
		local spellId, duration, level, health = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
		if not (spellId and duration) then return end
		local name = f and (e.."/"..f) or e
		StartCast(guid, name, spellId, now, now + duration / 1000, true, level, health)
	elseif kind == "D" then
		local cast, delay = casts[guid], tonumber(a)
		if not cast or not delay or cast.channel then return end
		delay = delay / 1000
		cast.startTime = cast.startTime + delay
		cast.endTime = cast.endTime + delay
		ForEachBar(guid, PushBack, delay)
	elseif kind == "U" then
		local cast, remaining = casts[guid], tonumber(a)
		if not cast or not remaining or not cast.channel then return end
		if remaining == 0 then
			StopCast(guid)
		else
			remaining = remaining / 1000
			cast.endTime = now + remaining
			ForEachBar(guid, SetRemaining, remaining)
		end
	elseif kind == "X" then
		StopCast(guid, tonumber(a))
	end
end

-- 2.4.3: timestamp, event, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellId, spellName
local function HandleCombatLog(_, event, sourceGUID, sourceName, _, destGUID, destName, _, spellId)
	-- a hit on a creature whose name is on a plate without a GUID: see JudgeHits
	if destName and npcPlates[destName] and strsub(event, -7) == "_DAMAGE" then
		local guid = NormalizeGUID(destGUID)
		if guid and not IsPlayerGUID(guid) then
			local list = hits[destName]
			if not list then
				list = {}
				hits[destName] = list
			end
			list[guid] = GetTime()
			if not hitTime[destName] then
				hitTime[destName] = list[guid]
			end
		end
		return
	end

	if serverFeed then return end -- the server tells the casts better

	if event == "SPELL_CAST_START" then
		local guid = NormalizeGUID(sourceGUID)
		if not guid or not spellId then return end

		local now = GetTime()
		StartCast(guid, sourceName, spellId, now, now + (learnedCastTime[spellId] or DEFAULT_CAST_TIME))
	elseif event == "SPELL_CAST_SUCCESS" or event == "SPELL_CAST_FAILED" then
		local guid = NormalizeGUID(sourceGUID)
		local cast = guid and casts[guid]
		if cast and cast.spellId == spellId then
			if event == "SPELL_CAST_SUCCESS" then
				learnedCastTime[spellId] = GetTime() - cast.startTime
			end
			StopCast(guid)
		end
	elseif event == "SPELL_INTERRUPT" or event == "UNIT_DIED" or event == "PARTY_KILL" then
		local guid = NormalizeGUID(destGUID)
		if guid then StopCast(guid) end
	end
end

-- A creature took damage and, within the window, exactly one creature of that name did and exactly
-- one plate of that name without a GUID lost health: the plate is that creature. Two hits or two
-- plates in the window prove nothing (the other creature may stand off screen), so nothing is bound.
local function JudgeHits()
	local now = GetTime()
	for name, first in pairs(hitTime) do
		if now - first >= HIT_WINDOW then
			hitTime[name] = nil

			local guid, guids = nil, 0
			local list = hits[name]
			if list then
				for hitGuid, when in pairs(list) do
					if when >= first then
						guids = guids + 1
						guid = hitGuid
					end
					list[hitGuid] = nil
				end
			end

			local plate, plates = nil, 0
			list = drops[name]
			if list then
				for frame, when in pairs(list) do
					if when >= first - 0.1 and not frame.feedGuid and mod.VisiblePlates[frame] then
						plates = plates + 1
						plate = frame
					end
					list[frame] = nil
				end
			end

			if guids == 1 and plates == 1 then
				local taken
				for frame in pairs(mod.VisiblePlates) do
					if frame.feedGuid == guid then taken = true break end
				end
				if not taken then
					BindPlate(plate, guid)
				end
			end
		end
	end
end

local UpdateElement_HealthOnValueChanged = mod.UpdateElement_HealthOnValueChanged
function mod.UpdateElement_HealthOnValueChanged(self, ...)
	local frame = self:GetParent().UnitFrame
	if frame and frame.feedName then
		local value = self:GetValue()
		if frame.feedHealth and value < frame.feedHealth then
			local list = drops[frame.feedName]
			if not list then
				list = {}
				drops[frame.feedName] = list
			end
			list[frame] = GetTime()
		end
		frame.feedHealth = value
	end

	return UpdateElement_HealthOnValueChanged(self, ...)
end

-- A raid icon is one of a kind: a unit we can ask about gives its GUID to the plate with its icon.
local scanUnits = {"focus", "targettarget", "focustarget", "pettarget"}

local function BindByIcon(unit)
	if not UnitExists(unit) then return end

	local index = GetRaidTargetIndex(unit)
	local icon = index and RAID_ICON_NAMES[index]
	if not icon then return end

	local guid = NormalizeGUID(UnitGUID(unit))
	local name = UnitName(unit)
	for frame in pairs(mod.VisiblePlates) do
		if not frame.feedGuid and frame.UnitName == name and frame.RaidIcon:IsShown() then
			mod:CheckRaidIcon(frame)
			if frame.RaidIconType == icon then
				BindPlate(frame, guid)
				return
			end
		end
	end
end

local function ScanRaidIcons()
	local unbound
	for frame in pairs(mod.VisiblePlates) do
		if not frame.feedGuid and frame.RaidIcon and frame.RaidIcon:IsShown() then
			unbound = true
			break
		end
	end
	if not unbound then return end

	for i = 1, #scanUnits do
		BindByIcon(scanUnits[i])
	end

	local raid = GetNumRaidMembers()
	if raid > 0 then
		for i = 1, raid do
			BindByIcon("raid"..i.."target")
		end
	else
		for i = 1, GetNumPartyMembers() do
			BindByIcon("party"..i.."target")
		end
	end
end

local function Subscribe()
	serverFeed = false
	playerGUID = NormalizeGUID(UnitGUID("player"))

	local name = UnitName("player")
	if name then
		SendAddonMessage(PREFIX, IsEnabled() and "1" or "0", "WHISPER", name)
	end
end

function mod:UpdateCastFeed()
	if not IsEnabled() then
		for guid in pairs(casts) do
			HideBars(guid)
			RemoveCast(guid)
		end
	end
	Subscribe()
end

-- The plate keeps the GUID it showed as the target or under the cursor until it hides.
local SetTargetFrame = mod.SetTargetFrame
function mod:SetTargetFrame(frame)
	local hadUnit = frame.unit
	SetTargetFrame(self, frame)

	if frame.guid then
		BindPlate(frame, NormalizeGUID(frame.guid))
	end

	if hadUnit and not frame.unit and castCount > 0 then
		dirty = true -- the stock bar is gone with the unit token: ours may go on
	end
end

local OnShow = mod.OnShow
function mod.OnShow(self)
	local frame = self.UnitFrame
	ForgetPlateName(frame)
	frame.feedGuid = nil
	frame.CastBar.feedGuid = nil
	OnShow(self)

	-- a creature plate waits for a hit to tell which creature it is; a player is known by name
	if frame.UnitName and (frame.UnitType == "ENEMY_NPC" or frame.UnitType == "FRIENDLY_NPC") then
		frame.feedName = frame.UnitName
		frame.feedHealth = frame.oldHealthBar and frame.oldHealthBar:GetValue()
		npcPlates[frame.feedName] = (npcPlates[frame.feedName] or 0) + 1
	end

	if castCount > 0 then
		dirty = true
	end
end

local OnHide = mod.OnHide
function mod.OnHide(self)
	ForgetPlateName(self.UnitFrame)
	self.UnitFrame.feedGuid = nil
	self.UnitFrame.CastBar.feedGuid = nil
	OnHide(self)
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("CHAT_MSG_ADDON")
watcher:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(_, event, ...)
	if not mod.db then return end -- the module is off or not ready yet

	if event == "CHAT_MSG_ADDON" then
		local prefix, message = ...
		if prefix == PREFIX and message and strsub(message, 2, 2) == "/" then
			HandleServerMessage(message)
		end
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		if IsEnabled() then
			HandleCombatLog(...)
		end
	else
		for guid in pairs(casts) do
			RemoveCast(guid)
		end
		Subscribe()
	end
end)

local sinceScan, sincePlace = 0, 0
watcher:SetScript("OnUpdate", function(_, elapsed)
	if not mod.db or not mod.db.castFeed then return end

	sincePlace = sincePlace + elapsed
	if sincePlace >= 0.05 then
		sincePlace = 0
		JudgeHits()
		if dirty then
			dirty = false
			if castCount > 0 then
				PlaceAll()
			end
		end
	end

	sinceScan = sinceScan + elapsed
	if sinceScan >= 0.5 then
		sinceScan = 0
		ScanRaidIcons()

		-- a cast that ran to its end is over without a message
		if castCount > 0 then
			local now = GetTime()
			for guid, cast in pairs(casts) do
				if cast.endTime + 0.5 < now then
					RemoveCast(guid)
				end
			end
		end
	end
end)
