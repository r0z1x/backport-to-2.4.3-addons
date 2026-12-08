--[[
	Aura timers on the stock unit frames (party, party pets, pet, target of target, raid pullouts).

	The 2.4.3 client knows how long an aura lasts only when the player cast it (or carries it), so
	the stock frames have no timer on the debuffs of an ally. The Moonwell core sends the real
	duration of every aura around to the addons that asked (addon prefix MWNPC):
		addon  -> server   MWNPC <tab> 1   (a whisper to the player's own name)   subscribe
		server -> addon    A/<0|1>                                  the answer
		                   B/guid/spellId/remainingMs/totalMs       an aura started or was refreshed
	The module keeps these durations and draws them - a cooldown sweep and the seconds left - on the
	small aura icons of the stock frames, and adds the time left to their tooltips.

	A raid pullout in the debuff mode shows only the debuffs the player can dispel; the module fills
	its four icons with all the debuffs of the unit (the dispellable ones first).

	/auratimers [on|off]    the whole module
	/auratimers all         all debuffs on the raid pullouts / only the dispellable ones, as in stock
]]

-- the shim ships both as !Compatibility and inside MoonwellTools: one copy is enough
if CompatAuraTimersLoaded then return end
CompatAuraTimersLoaded = true

--Cache global variables
local _G = _G
local ceil = math.ceil
local floor = math.floor
local format = string.format
local pairs = pairs
local strlower = strlower
local strsplit = strsplit
local strsub = strsub
local tonumber = tonumber
--WoW API
local CreateFrame = CreateFrame
local GetSpellInfo = GetSpellInfo
local GetTime = GetTime
local SendAddonMessage = SendAddonMessage
local UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff
local UnitGUID = UnitGUID
local UnitName = UnitName

local PREFIX = "MWNPC"
local UPDATE_INTERVAL = 0.1
local PURGE_INTERVAL = 30
local RESUBSCRIBE_DELAY = 10 -- seconds between two answers to "A/0"
local RESUBSCRIBE_LIMIT = 3 -- per loading screen: the feed may be switched off on the server

local feed = {} -- [guid][aura name] = {expire, total}
local owners = {} -- [frame given to RefreshBuffs] = {showBuffs, unit}
local active = {} -- [aura button] = true while its timer runs
local dirty = {} -- [guid] = true: a duration came, the frames of the unit are to be redrawn
local hasDirty

local resubscribeLeft = RESUBSCRIBE_LIMIT
local lastResubscribe = 0

local function IsEnabled()
	return not (CompatAuraTimersDB and CompatAuraTimersDB.off)
end

local function Subscribe()
	local name = UnitName("player")
	if name then
		SendAddonMessage(PREFIX, "1", "WHISPER", name)
	end
end

-- Drawing

local function GetOverlay(button)
	local overlay = button.compatAuraTimer
	if overlay then return overlay end

	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints(button)
	if cooldown.SetReverse then
		cooldown:SetReverse(true)
	end
	cooldown.noCooldownCount = true -- our own text, not the one of a cooldown count addon

	overlay = CreateFrame("Frame", nil, button)
	overlay:SetAllPoints(button)
	overlay:SetFrameLevel(cooldown:GetFrameLevel() + 1)
	overlay.cooldown = cooldown

	local text = overlay:CreateFontString(nil, "OVERLAY")
	text:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
	text:SetPoint("CENTER", overlay, "CENTER", 1, 0)
	overlay.text = text

	button.compatAuraTimer = overlay
	return overlay
end

local function UpdateText(button, now)
	local overlay = button.compatAuraTimer
	local left = button.compatAuraExpire - now
	if left <= 0 then
		overlay.text:SetText("")
		return false
	end

	if left >= 60 then
		overlay.text:SetText(ceil(left / 60).."m")
		overlay.text:SetTextColor(1, 1, 1)
	else
		overlay.text:SetText(floor(left + 0.5))
		if left < 5 then
			overlay.text:SetTextColor(1, 0.2, 0.2)
		else
			overlay.text:SetTextColor(1, 0.9, 0.3)
		end
	end
	return true
end

local function ClearTimer(button)
	if not active[button] then return end
	active[button] = nil
	button.compatAuraExpire = nil

	local overlay = button.compatAuraTimer
	overlay.text:SetText("")
	overlay.cooldown:Hide()
	overlay:Hide()
end

local function SetTimer(button, expire, total, now)
	local overlay = GetOverlay(button)
	local old = button.compatAuraExpire

	-- timeLeft of the client is recounted on every refresh: a small drift is not a new timer
	if not old or expire - old > 0.5 or old - expire > 0.5 then
		button.compatAuraExpire = expire
		if total and total > 0 and total >= expire - now then
			overlay.cooldown:SetCooldown(expire - total, total)
			overlay.cooldown:Show()
		else
			overlay.cooldown:Hide()
		end
	end

	active[button] = true
	overlay:Show()
	UpdateText(button, now)
end

-- The time an aura of the unit ends: the client knows it for the player's own casts, the feed for the rest
local function GetAuraTimer(unit, index, showBuffs, auras, now)
	local name, duration, timeLeft, _
	if showBuffs == 1 then
		name, _, _, _, duration, timeLeft = UnitBuff(unit, index, SHOW_CASTABLE_BUFFS)
	elseif showBuffs == 0 then
		name, _, _, _, _, duration, timeLeft = UnitDebuff(unit, index)
	else
		name, _, _, _, _, duration, timeLeft = UnitDebuff(unit, index, SHOW_DISPELLABLE_DEBUFFS)
	end
	if not name then return end

	if timeLeft and timeLeft > 0 and duration and duration > 0 then
		return now + timeLeft, duration, true
	end

	local record = auras and auras[name]
	if record and record[1] > now then
		return record[1], record[2]
	end
end

local function GetUnitAuras(unit)
	local guid = UnitGUID(unit)
	return guid and feed[strlower(guid)]
end

local function ShowsAllDebuffs()
	return not (CompatAuraTimersDB and CompatAuraTimersDB.dispellableOnly)
end

-- the stock tooltip of the icon asks for the dispellable debuff number <slot>: ask for the one shown
local function DebuffButton_OnEnter(self)
	local index = self.compatDebuffIndex
	local unit = self.compatDebuffUnit
	if index and unit and GameTooltip:IsOwned(self) then
		GameTooltip:SetUnitDebuff(unit, index)
	end
end

local order = {}
local MAX_UNIT_DEBUFFS = 40

-- Fills the icons with all the debuffs of the unit: the dispellable ones first, as the stock frame has them
local function FillAllDebuffs(frameName, unit)
	local count = 0

	-- the dispellable debuffs, by their place in the full list
	local wanted, taken = 1, 0
	local wantedName, _, wantedIcon = UnitDebuff(unit, 1, SHOW_DISPELLABLE_DEBUFFS)
	for i = 1, MAX_UNIT_DEBUFFS do
		local name, _, icon = UnitDebuff(unit, i)
		if not name then break end
		taken = i

		if wantedName and name == wantedName and icon == wantedIcon then
			if count < MAX_PARTY_DEBUFFS then
				count = count + 1
				order[count] = i
			end
			wanted = wanted + 1
			wantedName, _, wantedIcon = UnitDebuff(unit, wanted, SHOW_DISPELLABLE_DEBUFFS)
		end
	end

	-- then the others, in their own order
	for i = 1, taken do
		if count >= MAX_PARTY_DEBUFFS then break end

		local listed
		for k = 1, count do
			if order[k] == i then
				listed = true
				break
			end
		end
		if not listed then
			count = count + 1
			order[count] = i
		end
	end

	for slot = 1, MAX_PARTY_DEBUFFS do
		local button = _G[frameName.."Debuff"..slot]
		if button then
			local index = slot <= count and order[slot]
			local name, _, icon, _, debuffType
			if index then
				name, _, icon, _, debuffType = UnitDebuff(unit, index)
			end

			if icon then
				_G[frameName.."Debuff"..slot.."Icon"]:SetTexture(icon)
				local color = DebuffTypeColor[debuffType or "none"] or DebuffTypeColor["none"]
				local border = _G[frameName.."Debuff"..slot.."Border"]
				border:SetVertexColor(color.r, color.g, color.b)
				border:Show()

				button.compatDebuffIndex = index
				button.compatDebuffUnit = unit
				if not button.compatDebuffHooked then
					button.compatDebuffHooked = true
					button:HookScript("OnEnter", DebuffButton_OnEnter)
				end
				button:Show()
			else
				button.compatDebuffIndex = nil
				button:Hide()
			end
		end
	end
end

-- FrameXML fills the four small aura icons of every stock frame with this one function
local function OnRefreshBuffs(frame, showBuffs, unit)
	if not frame or not unit or not frame.GetName then return end

	local frameName = frame:GetName()
	if not frameName then return end

	local owner = owners[frame]
	if not owner then
		owner = {}
		owners[frame] = owner
	end
	owner[1], owner[2] = showBuffs, unit

	local enabled = IsEnabled()
	local auras = enabled and GetUnitAuras(unit)
	local now = GetTime()

	-- a raid pullout in the debuff mode shows only what the player can dispel: show the rest too
	local showAll = enabled and showBuffs ~= 1 and showBuffs ~= 0 and ShowsAllDebuffs()
	if showAll then
		-- the pullout hides its icons for the time of a ready check
		local readyCheck = _G[frameName.."ReadyCheck"]
		if readyCheck and readyCheck:IsShown() then
			showAll = false
		end
	end
	if showAll then
		FillAllDebuffs(frameName, unit)
	end

	for i = 1, MAX_PARTY_DEBUFFS do
		local button = _G[frameName.."Debuff"..i]
		if button then
			if not showAll then
				button.compatDebuffIndex = nil
			end

			local expire, total
			if enabled and button:IsShown() then
				if showAll then
					if button.compatDebuffIndex then
						expire, total = GetAuraTimer(unit, button.compatDebuffIndex, 0, auras, now)
					end
				else
					expire, total = GetAuraTimer(unit, i, showBuffs, auras, now)
				end
			end

			if expire then
				SetTimer(button, expire, total, now)
			else
				ClearTimer(button)
			end
		end
	end
end

local function RefreshAll(guid)
	for frame, owner in pairs(owners) do
		if frame:IsVisible() then
			local unit = owner[2]
			local unitGUID = UnitGUID(unit)
			if not guid and owner[1] ~= 1 and owner[1] ~= 0 then
				RefreshBuffs(frame, owner[1], unit) -- the stock fill first: a switched option leaves no icon of ours
			elseif not guid then
				OnRefreshBuffs(frame, owner[1], unit)
			elseif unitGUID and dirty[strlower(unitGUID)] then
				OnRefreshBuffs(frame, owner[1], unit)
			end
		elseif not guid then
			OnRefreshBuffs(frame, owner[1], owner[2]) -- hidden icons drop their timers
		end
	end
end

-- Tooltip: the client writes the time left only when it knows it

local function AddTooltipTime(tooltip, unit, index, filter, isBuff)
	if not unit or not index or not IsEnabled() then return end

	local name, timeLeft, _
	if isBuff then
		name, _, _, _, _, timeLeft = UnitBuff(unit, index, filter)
	else
		name, _, _, _, _, _, timeLeft = UnitDebuff(unit, index, filter)
	end
	if not name or (timeLeft and timeLeft > 0) then return end

	local auras = GetUnitAuras(unit)
	local record = auras and auras[name]
	if not record then return end

	local left = record[1] - GetTime()
	if left <= 0 then return end

	local text
	if left >= 60 then
		local minutes = ceil(left / 60)
		text = SPELL_TIME_REMAINING_MIN and format(SPELL_TIME_REMAINING_MIN, minutes) or (minutes.." min")
	else
		local seconds = ceil(left)
		text = SPELL_TIME_REMAINING_SEC and format(SPELL_TIME_REMAINING_SEC, seconds) or (seconds.." sec")
	end

	tooltip:AddLine(text, 1, 0.82, 0)
	tooltip:Show()
end

-- Feed

local function HandleFeed(message)
	local kind, guid, spellId, remaining, total = strsplit("/", message)

	if kind == "A" then
		-- another addon of the same feed has switched it off for the whole session
		if guid == "0" and IsEnabled() and resubscribeLeft > 0 and GetTime() - lastResubscribe > RESUBSCRIBE_DELAY then
			resubscribeLeft = resubscribeLeft - 1
			lastResubscribe = GetTime()
			Subscribe()
		end
		return
	end

	if kind ~= "B" or not guid then return end

	remaining, total = tonumber(remaining), tonumber(total)
	local name = GetSpellInfo(tonumber(spellId) or 0)
	if not name or not remaining or remaining <= 0 then return end

	guid = strlower(guid)
	local auras = feed[guid]
	if not auras then
		auras = {}
		feed[guid] = auras
	end

	local record = auras[name]
	if not record then
		record = {}
		auras[name] = record
	end
	record[1] = GetTime() + remaining / 1000
	record[2] = (total or remaining) / 1000

	dirty[guid] = true
	hasDirty = true
end

local function Purge(now)
	for guid, auras in pairs(feed) do
		local any
		for name, record in pairs(auras) do
			if record[1] <= now then
				auras[name] = nil
			else
				any = true
			end
		end
		if not any then
			feed[guid] = nil
		end
	end
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("CHAT_MSG_ADDON")
watcher:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(_, event, ...)
	if event == "CHAT_MSG_ADDON" then
		local prefix, message = ...
		if prefix == PREFIX and message and strsub(message, 2, 2) == "/" then
			HandleFeed(message)
		end
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		-- 2.4.3: timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, spellId, spellName
		local _, subEvent, _, _, _, dstGUID, _, _, _, spellName = ...
		if subEvent == "SPELL_AURA_REMOVED" and dstGUID and spellName then
			local auras = feed[strlower(dstGUID)]
			if auras then
				auras[spellName] = nil
			end
		end
	else
		for guid in pairs(feed) do
			feed[guid] = nil
		end
		resubscribeLeft = RESUBSCRIBE_LIMIT
		if IsEnabled() then
			Subscribe()
		end
	end
end)

local sinceUpdate, sincePurge = 0, 0
watcher:SetScript("OnUpdate", function(_, elapsed)
	sinceUpdate = sinceUpdate + elapsed
	if sinceUpdate < UPDATE_INTERVAL then return end

	local now = GetTime()
	sincePurge = sincePurge + sinceUpdate
	sinceUpdate = 0

	if hasDirty then
		RefreshAll(true)
		for guid in pairs(dirty) do
			dirty[guid] = nil
		end
		hasDirty = nil
	end

	for button in pairs(active) do
		if not UpdateText(button, now) then
			ClearTimer(button)
		end
	end

	if sincePurge >= PURGE_INTERVAL then
		sincePurge = 0
		Purge(now)
	end
end)

hooksecurefunc("RefreshBuffs", OnRefreshBuffs)

hooksecurefunc(GameTooltip, "SetUnitDebuff", function(self, unit, index, filter)
	AddTooltipTime(self, unit, index, filter)
end)
hooksecurefunc(GameTooltip, "SetUnitBuff", function(self, unit, index, filter)
	AddTooltipTime(self, unit, index, filter, true)
end)

SLASH_COMPATAURATIMERS1 = "/auratimers"
SlashCmdList["COMPATAURATIMERS"] = function(msg)
	msg = strlower(msg or "")

	if msg == "all" then
		CompatAuraTimersDB = CompatAuraTimersDB or {}
		CompatAuraTimersDB.dispellableOnly = (not CompatAuraTimersDB.dispellableOnly) or nil
		if CompatAuraTimersDB.dispellableOnly then
			DEFAULT_CHAT_FRAME:AddMessage("Raid pullouts: |cffffd040only the debuffs you can dispel|r")
		else
			DEFAULT_CHAT_FRAME:AddMessage("Raid pullouts: |cff40ff40all debuffs|r")
		end
		RefreshAll()
		return
	end

	local off
	if msg == "on" or msg == "1" then
		off = false
	elseif msg == "off" or msg == "0" then
		off = true
	else
		off = IsEnabled() -- no argument: toggle
	end

	CompatAuraTimersDB = CompatAuraTimersDB or {}
	CompatAuraTimersDB.off = off or nil

	if off then
		DEFAULT_CHAT_FRAME:AddMessage("Aura timers on the unit frames: |cffff4040off|r")
	else
		resubscribeLeft = RESUBSCRIBE_LIMIT
		Subscribe()
		DEFAULT_CHAT_FRAME:AddMessage("Aura timers on the unit frames: |cff40ff40on|r")
	end
	RefreshAll()
end
