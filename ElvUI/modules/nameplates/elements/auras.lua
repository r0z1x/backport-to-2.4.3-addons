local E, L, V, P, G = unpack(ElvUI)
local mod = E:GetModule("NamePlates")
local LSM = E.LSM

local select, unpack, pairs = select, unpack, pairs
local tonumber = tonumber
local band = bit.band
local tinsert, tremove, wipe, sort = table.insert, table.remove, table.wipe, table.sort
local strlower, strsplit = string.lower, strsplit

local CreateFrame = CreateFrame
local UnitBuff, UnitDebuff = UnitBuff, UnitDebuff
local UnitName = UnitName
local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local UnitGUID = UnitGUID
local RAID_CLASS_COLORS = RAID_CLASS_COLORS

local RaidIconBit = {
	["STAR"] = 0x00100000,
	["CIRCLE"] = 0x00200000,
	["DIAMOND"] = 0x00400000,
	["TRIANGLE"] = 0x00800000,
	["MOON"] = 0x01000000,
	["SQUARE"] = 0x02000000,
	["CROSS"] = 0x04000000,
	["SKULL"] = 0x08000000
}

local RaidIconIndex = {
	"STAR",
	"CIRCLE",
	"DIAMOND",
	"TRIANGLE",
	"MOON",
	"SQUARE",
	"CROSS",
	"SKULL"
}

local ByRaidIcon = {}
local ByName = {}

local auraCache = {}
local buffCache = {}
local debuffCache = {}

local auraList = {}
local auraSpellID = {}
local auraName = {}
local auraExpiration = {}
local auraStacks = {}
local auraCaster = {}
local auraDuration = {}
local auraTexture = {}
local auraType = {}
local cachedAuraDurations = {}

local knownSpellID = {} -- spell name -> ID, as the combat log named it
local fedAuras = {} -- [lower case guid][spellID] = {expiration, duration}: what the server said, see mod:AuraFeed
local presentAuras = {}

local AURA_UPDATE_INTERVAL = 0.1
local NO_TIMER_LIFETIME = 3600 -- an aura without a known duration stays until it is seen gone
local NO_GUID = "0x0000000000000000"

local function GetSpellIcon(spellID)
	local _, _, texture = GetSpellInfo(spellID)
	return texture
end

local PolledHideIn
do
	local Framelist = {}
	local Watcherframe = CreateFrame("Frame")
	local WatcherframeActive = false
	local timeToUpdate = 0

	local function CheckFramelist()
		local curTime = GetTime()
		if curTime < timeToUpdate then return end
		local framecount = 0
		timeToUpdate = curTime + AURA_UPDATE_INTERVAL

		for frame, expiration in pairs(Framelist) do
			if expiration < curTime then
				frame:Hide()
				Framelist[frame] = nil
			else
				if frame.Poll then frame:Poll(expiration) end
				framecount = framecount + 1
			end
		end
		if framecount == 0 then Watcherframe:SetScript("OnUpdate", nil); WatcherframeActive = false end
	end

	function PolledHideIn(frame, expiration)
		if expiration == 0 then
			frame:Hide()
			Framelist[frame] = nil
		else
			Framelist[frame] = expiration
			frame:Show()

			if not WatcherframeActive then
				Watcherframe:SetScript("OnUpdate", CheckFramelist)
				WatcherframeActive = true
			end
		end
	end
end

-- A duration seen on the player's own aura wins over the built-in tables. On a player the arena
-- list (Settings/Filters/ArenaPlates.lua, PvP values) goes before the spell data
-- (Settings/Filters/AuraDurations.lua), on a creature the other way round.
local function GetSpellDuration(spellID, name, onPlayer)
	local duration = spellID and cachedAuraDurations[spellID]
	if duration then return duration end

	local byName, byID = name and E.NamePlateAuraDurations[name], spellID and E.NamePlateSpellDurations[spellID]
	if onPlayer then
		return byName or byID
	end
	return byID or byName
end

local function SetSpellDuration(spellID, duration)
	if spellID then cachedAuraDurations[spellID] = duration end
end

local function UpdateAuraTime(frame, expiration)
	if frame.noTimer then
		frame.timeLeft:SetText("")
		return
	end

	local timeleft = expiration - GetTime()

	if E.db.cooldown.enable and mod.db.cooldown.reverse or not E.db.cooldown.enable and not mod.db.cooldown.reverse then
		timeleft = nil
		frame.timeLeft:SetText("")
	else
		local timeColors, timeThreshold = E.TimeColors, E.db.cooldown.threshold
		if mod.db.cooldown.override and E.TimeColors["nameplates"] then
			timeColors, timeThreshold = E.TimeColors["nameplates"], mod.db.cooldown.threshold
		end
		if not timeThreshold then
			timeThreshold = E.TimeThreshold
		end

		local hhmmThreshold, mmssThreshold
		if mod.db.cooldown.checkSeconds then
			hhmmThreshold, mmssThreshold = mod.db.cooldown.hhmmThreshold, mod.db.cooldown.mmssThreshold
		else
			hhmmThreshold, mmssThreshold = E.db.cooldown.checkSeconds and E.db.cooldown.hhmmThreshold or nil, E.db.cooldown.checkSeconds and E.db.cooldown.mmssThreshold or nil
		end

		local value1, formatID, nextUpdate, value2 = E:GetTimeInfo(timeleft, timeThreshold, hhmmThreshold, mmssThreshold)

		frame.timeLeft:SetFormattedText(format("%s%s|r", timeColors[formatID], E.TimeFormats[formatID][2]), value1, value2)
	end
end

local function RemoveAuraInstance(guid, spellID, caster)
	if guid and spellID and auraList[guid] then
		local instanceID = tostring(guid)..tostring(spellID)..(tostring(caster or "UNKNOWN_CASTER"))
		local auraID = spellID..(tostring(caster or "UNKNOWN_CASTER"))
		if auraList[guid][auraID] then
			auraSpellID[instanceID] = nil
			auraName[instanceID] = nil
			auraExpiration[instanceID] = nil
			auraStacks[instanceID] = nil
			auraCaster[instanceID] = nil
			auraDuration[instanceID] = nil
			auraTexture[instanceID] = nil
			auraType[instanceID] = nil
			auraList[guid][auraID] = nil
		end
	end
end

local function GetAuraList(guid)
	if guid and auraList[guid] then return auraList[guid] end
end

local function GetAuraInstance(guid, auraID)
	if guid and auraID then
		local instanceID = guid..auraID
		local spellID, name, expiration, stacks, caster, duration, texture, type
		spellID = auraSpellID[instanceID]
		name = auraName[instanceID]
		expiration = auraExpiration[instanceID]
		stacks = auraStacks[instanceID]
		caster = auraCaster[instanceID]
		duration = auraDuration[instanceID]
		texture = auraTexture[instanceID]
		type = auraType[instanceID]
		return spellID, name, expiration, stacks, caster, duration, texture, type
	end
end

local function SetAuraInstance(guid, name, spellID, expiration, stacks, caster, duration, texture, type)
	if guid and spellID and texture then
		local auraID = spellID..(tostring(caster or "UNKNOWN_CASTER"))
		local instanceID = guid..auraID
		auraList[guid] = auraList[guid] or {}
		auraList[guid][auraID] = instanceID
		auraSpellID[instanceID] = spellID
		auraName[instanceID] = name
		auraExpiration[instanceID] = expiration
		auraStacks[instanceID] = stacks
		auraCaster[instanceID] = caster
		auraDuration[instanceID] = duration
		auraTexture[instanceID] = texture
		auraType[instanceID] = type
	end
end

local function WipeAuraList(guid)
	if guid and auraList[guid] then
		local unitAuraList = auraList[guid]
		for auraID, instanceID in pairs(unitAuraList) do
			auraSpellID[instanceID] = nil
			auraName[instanceID] = nil
			auraExpiration[instanceID] = nil
			auraStacks[instanceID] = nil
			auraCaster[instanceID] = nil
			auraDuration[instanceID] = nil
			auraTexture[instanceID] = nil
			auraType[instanceID] = nil
			unitAuraList[auraID] = nil
		end
	end
end

function mod:CleanAuraLists()
	local currentTime = GetTime()
	for guid, spells in pairs(fedAuras) do
		for spellID, fed in pairs(spells) do
			if fed.expiration < currentTime then
				spells[spellID] = nil
			end
		end
		if not next(spells) then
			fedAuras[guid] = nil
		end
	end

	for guid, instanceList in pairs(auraList) do
		local auraCount = 0
		for auraID, instanceID in pairs(instanceList) do
			local expiration = auraExpiration[instanceID]
			if expiration and expiration < currentTime then
				auraList[guid][auraID] = nil
				auraSpellID[instanceID] = nil
				auraName[instanceID] = nil
				auraExpiration[instanceID] = nil
				auraStacks[instanceID] = nil
				auraCaster[instanceID] = nil
				auraDuration[instanceID] = nil
				auraTexture[instanceID] = nil
				auraType[instanceID] = nil
			else
				auraCount = auraCount + 1
			end
		end
		if auraCount == 0 then
			auraList[guid] = nil
		end
	end
end

function mod:SetAura(aura, index, name, icon, count, expirationTime, spellID, duration)
	aura.icon:SetTexture(icon)
	aura.noTimer = not duration or duration == 0
	aura.name = name
	aura.spellID = spellID
	aura.expirationTime = expirationTime
	if count and count > 1 then
		aura.count:SetText(count)
	else
		aura.count:SetText("")
	end
	aura:SetID(index)
	aura:Show()
	PolledHideIn(aura, expirationTime)
end

function mod:HideAuraIcons(auras)
	for i = 1, #auras.icons do
		PolledHideIn(auras.icons[i], 0)
	end
end

function mod:CheckFilter(name, spellID, isPlayer, allowDuration, noDuration, ...)
	local filterName, filter, filterType, spellList, spell = false, false
	for i = 1, select("#", ...) do
		filterName = select(i, ...)
		if G.nameplates.specialFilters[filterName] or E.global.unitframe.aurafilters[filterName] then
			filter = E.global.unitframe.aurafilters[filterName]
			if filter then
				filterType = filter.type
				spellList = filter.spells
				spell = spellList and (spellList[spellID] or spellList[name])

				if filterType and (filterType == "Whitelist") and (spell and spell.enable) and allowDuration then
					return true
				elseif filterType and (filterType == "Blacklist") and (spell and spell.enable) then
					return false
				end
			elseif filterName == "Personal" and isPlayer and allowDuration then
				return true
			elseif filterName == "nonPersonal" and (not isPlayer) and allowDuration then
				return true
			elseif filterName == "blockNoDuration" and noDuration then
				return false
			elseif filterName == "blockNonPersonal" and (not isPlayer) then
				return false
			end
		end
	end
end

function mod:AuraFilter(frame, frameNum, index, buffType, minDuration, maxDuration, priority, name, texture, count, duration, expiration, caster, spellID)
	if not name then return nil end -- checking for an aura that is not there, pass nil to break while loop
	local filterCheck, isPlayer, allowDuration, noDuration = false, false, false, false

	noDuration = (not duration or duration == 0)
	allowDuration = noDuration or (duration and (duration > 0) and (maxDuration == 0 or duration <= maxDuration) and (minDuration == 0 or duration >= minDuration))

	if priority ~= "" then
		isPlayer = (caster == UnitGUID("player"))
		filterCheck = mod:CheckFilter(name, spellID, isPlayer, allowDuration, noDuration, strsplit(",", priority))
	else
		filterCheck = allowDuration and true -- Allow all auras to be shown when the filter list is empty, while obeying duration sliders
	end

	if filterCheck == true then
		mod:SetAura(frame[buffType].icons[frameNum], index, name, texture, count, expiration, spellID, duration)
		return true
	end

	return false
end

-- The few aura slots of a nameplate go to the higher priority first (Settings/Filters/ArenaPlates.lua),
-- then to the aura that ends sooner.
local function SortAuras(a, b)
	local priorityA, priorityB = E.NamePlateAuraPriority[a.name] or 0, E.NamePlateAuraPriority[b.name] or 0
	if priorityA ~= priorityB then
		return priorityA > priorityB
	end
	return a.expirationTime < b.expirationTime
end

local currentAura = {}
function mod:UpdateElement_Auras(frame)
	if not frame.HealthBar:IsShown() then return end

	local guid = frame.guid

	if not guid then
		if RAID_CLASS_COLORS[frame.UnitClass] then
			local name = frame.UnitName
			guid = ByName[name]
		elseif frame.RaidIcon:IsShown() then
			guid = ByRaidIcon[frame.RaidIconType]
		end

		if guid then
			frame.guid = guid
		else
			return
		end
	end

	local numDebuff = 0
	local numBuff = 0

	local aurasOnUnit = GetAuraList(guid)

	debuffCache = wipe(debuffCache)
	buffCache = wipe(buffCache)

	local hasBuffs, hasDebuffs, showAura = false, false
	local filterType, buffType, buffTypeLower, index, frameNum, maxAuras, minDuration, maxDuration, priority

	if aurasOnUnit then
		local numAuras = 0
		local aura

		for instanceid in pairs(aurasOnUnit) do
			numAuras = (numDebuff + numBuff) + 1
			aura = wipe(currentAura[numAuras] or {})

			aura.spellID, aura.name, aura.expirationTime, aura.count, aura.caster, aura.duration, aura.icon, aura.type = GetAuraInstance(guid, instanceid)

			if tonumber(aura.spellID) then
				aura.unit = frame.unit
				if aura.expirationTime > GetTime() then
					if aura.type == "BUFF" then
						numBuff = numBuff + 1
						buffCache[numBuff] = aura
					else
						numDebuff = numDebuff + 1
						debuffCache[numDebuff] = aura
					end
				end
			end
		end

		wipe(currentAura)

		if numBuff > 1 then sort(buffCache, SortAuras) end
		if numDebuff > 1 then sort(debuffCache, SortAuras) end
	end

	for i = 1, 2 do
		filterType = (i == 1 and buffCache or debuffCache)
		buffType = (i == 1 and "Buffs" or "Debuffs")
		buffTypeLower = strlower(buffType)
		index = 1
		frameNum = 1
		maxAuras = #frame[buffType].icons
		minDuration = self.db.units[frame.UnitType][buffTypeLower].filters.minDuration
		maxDuration = self.db.units[frame.UnitType][buffTypeLower].filters.maxDuration
		priority = self.db.units[frame.UnitType][buffTypeLower].filters.priority

		self:HideAuraIcons(frame[buffType])
		if self.db.units[frame.UnitType][buffTypeLower].enable then
			while frameNum <= maxAuras do
				local aura = filterType[index]
				if not aura then break end
				showAura = mod:AuraFilter(frame, frameNum, index, buffType, minDuration, maxDuration, priority, aura.name, aura.icon, aura.count, aura.duration, aura.expirationTime, aura.caster, tonumber(aura.spellID))
				if showAura == nil then
					break -- used to break the while loop when index is over the limit of auras we have (unitaura name will pass nil)
				elseif showAura == false then
					RemoveAuraInstance(guid, aura.spellID, aura.caster)
				elseif showAura == true then -- has aura and passes checks
					if i == 1 then hasBuffs = true else hasDebuffs = true end
					frameNum = frameNum + 1
				end
				index = index + 1
			end
		end
	end

	debuffCache = wipe(debuffCache)
	buffCache = wipe(buffCache)

	local TopLevel = frame.HealthBar
	local TopOffset = ((self.db.units[frame.UnitType].showName and select(2, frame.Name:GetFont()) + 5) or 0)
	if hasDebuffs then
		TopOffset = TopOffset + 3
		frame.Debuffs:SetPoint("BOTTOMLEFT", TopLevel, "TOPLEFT", 0, TopOffset)
		frame.Debuffs:SetPoint("BOTTOMRIGHT", TopLevel, "TOPRIGHT", 0, TopOffset)
		TopLevel = frame.Debuffs
		TopOffset = 3
	end

	if hasBuffs then
		if not hasDebuffs then
			TopOffset = TopOffset + 3
		end
		frame.Buffs:SetPoint("BOTTOMLEFT", TopLevel, "TOPLEFT", 0, TopOffset)
		frame.Buffs:SetPoint("BOTTOMRIGHT", TopLevel, "TOPRIGHT", 0, TopOffset)
		TopLevel = frame.Buffs
		TopOffset = 3
	end

	if frame.TopLevelFrame ~= TopLevel then
		frame.TopLevelFrame = TopLevel
		frame.TopOffset = TopOffset
	end

	mod:UpdateElement_Filters(frame, "UNIT_AURA")
end

-- The 2.4.3 client gives no spell ID for an aura read from a unit and no time left unless the
-- player cast it, so the combat log is the main source for every unit. Reading the unit itself
-- (target, mouseover, focus) corrects that picture: it gives the exact time of the player's own
-- auras, adds the auras applied out of combat log range (without a timer) and drops the ones
-- that are gone.
local function FindAuraByName(guid, name, type)
	local list = auraList[guid]
	if not list then return end

	for _, instanceID in pairs(list) do
		if auraName[instanceID] == name and auraType[instanceID] == type then
			return instanceID
		end
	end
end

local function RemoveAuraBySpell(guid, spellID)
	local list = guid and auraList[guid]
	if not list then return end

	for _, instanceID in pairs(list) do
		if auraSpellID[instanceID] == spellID then
			RemoveAuraInstance(guid, spellID, auraCaster[instanceID])
		end
	end
end

local function ScanUnitAuras(guid, unit, type)
	local index = 1
	local name, texture, count, duration, timeLeft, instanceID, spellID, _

	while true do
		if type == "DEBUFF" then
			name, _, texture, count, _, duration, timeLeft = UnitDebuff(unit, index)
		else
			name, _, texture, count, duration, timeLeft = UnitBuff(unit, index)
		end
		if not name then break end

		presentAuras[name] = true
		instanceID = FindAuraByName(guid, name, type)
		spellID = instanceID and auraSpellID[instanceID] or knownSpellID[name] or E.NamePlateAuraIDs[name]

		if spellID then
			if timeLeft and timeLeft > 0 then
				if duration and duration > 0 then
					SetSpellDuration(spellID, duration)
				end
				if instanceID then
					RemoveAuraInstance(guid, spellID, auraCaster[instanceID])
				end
				SetAuraInstance(guid, name, spellID, GetTime() + timeLeft, count or 1, UnitGUID("player"), duration, texture, type)
			elseif not instanceID then
				SetAuraInstance(guid, name, spellID, GetTime() + NO_TIMER_LIFETIME, count or 1, nil, nil, texture, type)
			else
				auraStacks[instanceID] = count or 1
			end
		end

		index = index + 1
	end

	return index - 1
end

function mod:UpdateElement_AurasByUnitID(unit)
	local guid = UnitGUID(unit)
	if not guid then return end

	wipe(presentAuras)
	ScanUnitAuras(guid, unit, "DEBUFF")
	local numBuffs = ScanUnitAuras(guid, unit, "BUFF")

	-- Buffs are dropped only when the unit shows at least one: an empty list may also mean that
	-- the client does not show the buffs of this unit at all.
	local list = auraList[guid]
	if list then
		local type
		for _, instanceID in pairs(list) do
			type = auraType[instanceID]
			if (type == "DEBUFF" or (type == "BUFF" and numBuffs > 0)) and not presentAuras[auraName[instanceID]] then
				RemoveAuraInstance(guid, auraSpellID[instanceID], auraCaster[instanceID])
			end
		end
	end

	local raidIcon, unitName
	if UnitPlayerControlled(unit) then unitName = UnitName(unit) end
	raidIcon = RaidIconIndex[GetRaidTargetIndex(unit) or ""]
	if raidIcon then ByRaidIcon[raidIcon] = guid end

	local frame = self:SearchForFrame(guid, raidIcon, unitName)
	if frame then
		self:UpdateElement_Auras(frame)
	end
end

-- The Moonwell server tells the real duration of every aura around - with the talents of the
-- caster, the diminishing returns and the PvP cap (the "B" line of the nameplate feed, received in
-- castFeed.lua). The line comes ahead of the combat log event of the same aura, so it is kept and
-- wins over the built-in tables when the event arrives; an aura already shown is corrected at once.
-- The feed names a unit in lower case, the combat log as the client prints it.
function mod:AuraFeed(guid, spellID, remaining, duration)
	guid = strlower(guid)
	local spells = fedAuras[guid]
	if not spells then
		spells = {}
		fedAuras[guid] = spells
	end

	local fed = spells[spellID]
	if not fed then
		fed = {}
		spells[spellID] = fed
	end
	fed.expiration = GetTime() + remaining
	fed.duration = duration

	for unitGUID, list in pairs(auraList) do
		if strlower(unitGUID) == guid then
			for _, instanceID in pairs(list) do
				if auraSpellID[instanceID] == spellID then
					auraExpiration[instanceID] = fed.expiration
					auraDuration[instanceID] = duration

					local frame = self:SearchForFrame(unitGUID)
					if frame then
						self:UpdateElement_Auras(frame)
					end
					return
				end
			end
			return
		end
	end
end

local function GetFedAura(guid, spellID)
	guid = strlower(guid)
	local fed = fedAuras[guid] and fedAuras[guid][spellID]
	if fed and fed.expiration > GetTime() then
		return fed
	end
end

local function ForgetFedAura(guid, spellID)
	guid = strlower(guid)
	if fedAuras[guid] then
		fedAuras[guid][spellID] = nil
	end
end

local AuraEvents = {
	["SPELL_AURA_APPLIED"] = "apply",
	["SPELL_AURA_REFRESH"] = "apply",
	["SPELL_AURA_APPLIED_DOSE"] = "apply",
	["SPELL_AURA_REMOVED_DOSE"] = "dose",
	["SPELL_AURA_BROKEN"] = "remove",
	["SPELL_AURA_BROKEN_SPELL"] = "remove",
	["SPELL_AURA_REMOVED"] = "remove",
	["SPELL_AURA_DISPELLED"] = "dispel",
	["SPELL_AURA_STOLEN"] = "dispel",
	["SPELL_INTERRUPT"] = "interrupt",
	["UNIT_DIED"] = "death",
	["UNIT_DESTROYED"] = "death"
}

function mod:COMBAT_LOG_EVENT_UNFILTERED(_, _, event, sourceGUID, _, _, destGUID, destName, destFlags, ...)
	local action = AuraEvents[event]
	if not action or not destGUID then return end

	if action == "apply" or action == "dose" then
		local spellID, spellName, _, auraType, stackCount = ...
		knownSpellID[spellName] = spellID

		local fed = GetFedAura(destGUID, spellID)
		local duration = fed and fed.duration or GetSpellDuration(spellID, spellName, band(destFlags, COMBATLOG_OBJECT_CONTROL_PLAYER) > 0)
		if duration then
			local oldInstance = FindAuraByName(destGUID, spellName, auraType)
			local caster, expiration = sourceGUID, fed and fed.expiration
			if oldInstance then
				if not caster or caster == NO_GUID then
					caster = auraCaster[oldInstance]
				end
				if action == "dose" and not expiration then
					expiration = auraExpiration[oldInstance]
				end
			end
			if duration == 0 then -- an aura without a timer
				duration = nil
			end

			RemoveAuraBySpell(destGUID, spellID)
			SetAuraInstance(destGUID, spellName, spellID, expiration or (GetTime() + (duration or NO_TIMER_LIFETIME)), (event == "SPELL_AURA_APPLIED_DOSE" or action == "dose") and stackCount or 1, caster, duration, GetSpellIcon(spellID), auraType)
		end
	elseif action == "remove" then
		local spellID = ...
		ForgetFedAura(destGUID, spellID)
		RemoveAuraBySpell(destGUID, spellID)
	elseif action == "dispel" then
		local _, _, _, extraSpellID = ...
		ForgetFedAura(destGUID, extraSpellID)
		RemoveAuraBySpell(destGUID, extraSpellID)
	elseif action == "interrupt" then
		local spellID, spellName, _, _, extraSpellName = ...
		local duration = E.NamePlateInterrupts[spellName]
		if not duration then return end
		if extraSpellName and E.NamePlateShortInterrupts[extraSpellName] then
			duration = duration * 0.7
		end

		RemoveAuraBySpell(destGUID, spellID)
		SetAuraInstance(destGUID, spellName, spellID, GetTime() + duration, 1, sourceGUID, duration, GetSpellIcon(spellID), "LOCKOUT")
	elseif action == "death" then
		fedAuras[strlower(destGUID)] = nil
		WipeAuraList(destGUID)
	end

	local name, raidIcon
	if destName and band(destFlags, COMBATLOG_OBJECT_CONTROL_PLAYER) > 0 then
		local rawName = strsplit("-", destName)
		ByName[rawName] = destGUID
		name = rawName
	end

	for iconName, bitmask in pairs(RaidIconBit) do
		if band(destFlags, bitmask) > 0 then
			ByRaidIcon[iconName] = destGUID
			raidIcon = iconName
			break
		end
	end

	local frame = self:SearchForFrame(destGUID, raidIcon, name)
	if frame then
		self:UpdateElement_Auras(frame)
	end
end

function mod:CreateAuraIcon(parent)
	local aura = CreateFrame("Frame", nil, parent)
	self:StyleFrame(aura, true)

	aura.icon = aura:CreateTexture(nil, "OVERLAY")
	aura.icon:SetAllPoints()
	aura.icon:SetTexCoord(unpack(E.TexCoords))

	aura.timeLeft = aura:CreateFontString(nil, "OVERLAY")
	aura.timeLeft:SetFont(LSM:Fetch("font", mod.db.durationFont), mod.db.durationFontSize, mod.db.durationFontOutline)
	aura.timeLeft:ClearAllPoints()
	if mod.db.durationPosition == "TOPLEFT" then
		aura.timeLeft:Point("TOPLEFT", 1, 1)
	elseif mod.db.durationPosition == "BOTTOMLEFT" then
		aura.timeLeft:Point("BOTTOMLEFT", 1, 1)
	elseif mod.db.durationPosition == "TOPRIGHT" then
		aura.timeLeft:Point("TOPRIGHT", 1, 1)
	else
		aura.timeLeft:Point("CENTER", 0, 0)
	end

	aura.count = aura:CreateFontString(nil, "OVERLAY")
	aura.count:SetFont(LSM:Fetch("font", self.db.stackFont), self.db.stackFontSize, self.db.stackFontOutline)
	aura.count:Point("BOTTOMRIGHT", 1, 1)

	aura.Poll = parent.PollFunction

	return aura
end

-- The icons are squares with the side of "Icon Base Height": stock ElvUI stretched them over the
-- width of the health bar, which made rectangles.
function mod:Auras_SizeChanged(width)
	local size = (self.db.baseHeight or 18) * (self:GetParent().HealthBar.currentScale or 1)
	for i = 1, #self.icons do
		self.icons[i]:SetWidth(size)
		self.icons[i]:SetHeight(size)
	end
	self:SetHeight(size)
end

function mod:UpdateAuraIcons(auras)
	local maxAuras = auras.db.numAuras
	local numCurrentAuras = #auras.icons
	if(numCurrentAuras > maxAuras) then
		for i = maxAuras, numCurrentAuras do
			tinsert(auraCache, auras.icons[i])
			auras.icons[i]:Hide()
			auras.icons[i] = nil
		end
	end

	if(numCurrentAuras ~= maxAuras) then
		self.Auras_SizeChanged(auras, auras:GetWidth(), auras:GetHeight())
	end

	for i = 1, maxAuras do
		auras.icons[i] = auras.icons[i] or tremove(auraCache) or mod:CreateAuraIcon(auras)
		auras.icons[i]:SetParent(auras)
		auras.icons[i]:ClearAllPoints()
		auras.icons[i]:Hide()
		auras.icons[i]:SetWidth(auras.db.baseHeight or 18)
		auras.icons[i]:SetHeight(auras.db.baseHeight or 18)

		if auras.icons[i].count then
			auras.icons[i].count:SetFont(LSM:Fetch("font", self.db.stackFont), self.db.stackFontSize, self.db.stackFontOutline)
		end

		if auras.icons[i].timeLeft then
			auras.icons[i].timeLeft:SetFont(LSM:Fetch("font", mod.db.durationFont), mod.db.durationFontSize, mod.db.durationFontOutline)

			auras.icons[i].timeLeft:ClearAllPoints()
			if mod.db.durationPosition == "TOPLEFT" then
				auras.icons[i].timeLeft:Point("TOPLEFT", 1, 1)
			elseif mod.db.durationPosition == "BOTTOMLEFT" then
				auras.icons[i].timeLeft:Point("BOTTOMLEFT", 1, 1)
			elseif mod.db.durationPosition == "TOPRIGHT" then
				auras.icons[i].timeLeft:Point("TOPRIGHT", 1, 1)
			else
				auras.icons[i].timeLeft:Point("CENTER", 0, 0)
			end
		end

		if(auras.side == "LEFT") then
			if(i == 1) then
				auras.icons[i]:SetPoint("BOTTOMLEFT", auras, "BOTTOMLEFT")
			else
				auras.icons[i]:SetPoint("LEFT", auras.icons[i-1], "RIGHT", E.Border + E.Spacing*3, 0)
			end
		else
			if(i == 1) then
				auras.icons[i]:SetPoint("BOTTOMRIGHT", auras, "BOTTOMRIGHT")
			else
				auras.icons[i]:SetPoint("RIGHT", auras.icons[i-1], "LEFT", -(E.Border + E.Spacing*3), 0)
			end
		end
	end
end

function mod:ConstructElement_Auras(frame, side)
	local auras = CreateFrame("Frame", nil, frame)

	auras:SetScript("OnSizeChanged", mod.Auras_SizeChanged)
	auras:SetHeight(18)
	auras.side = side
	auras.PollFunction = UpdateAuraTime
	auras.icons = {}

	return auras
end