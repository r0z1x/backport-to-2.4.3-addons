--[[
	Loss of control, immunities and key buffs on the target, the focus and the party.

	Each watched unit gets one icon: over the stock portrait (target, party), beside an ElvUI unit frame,
	or - with no frame to sit on (the 2.4.3 UI has no focus frame) - a free icon the player places.

	2.4.3 tells the remaining time of an aura only to the player who cast it. The Moonwell core sends the
	real duration of every aura around to the addons that asked (addon prefix MWNPC):
		addon  -> server   MWNPC <tab> 1   (a whisper to the player's own name)   subscribe
		server -> addon    A/<0|1>                                  the answer
		                   B/guid/spellId/remainingMs/totalMs       an aura started or was refreshed
	An aura that started before the unit came into sight has no known end: its icon shows without a timer.
]]

local addon = LoCA
local units = addon.CreateUnits()

--Cache global variables
local _G = _G
local floor = math.floor
local format = string.format
local pairs = pairs
local ipairs = ipairs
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
local UnitExists = UnitExists
local UnitGUID = UnitGUID
local UnitName = UnitName

local QUESTION_MARK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local UNIT_LIST = { "target", "focus", "party1", "party2", "party3", "party4" }
local SETTING_BY_UNIT = { target = "target", focus = "focus", party1 = "party", party2 = "party", party3 = "party", party4 = "party" }
local MAX_DEBUFFS = 40
local MAX_BUFFS = 32
local TIME_COMPARISON_THRESHOLD = 0.2

local PREFIX = "MWNPC"
local PURGE_INTERVAL = 30
local RESUBSCRIBE_DELAY = 10 -- seconds between two answers to "A/0"
local RESUBSCRIBE_LIMIT = 3 -- per loading screen: the feed may be switched off on the server

local BUFF_TYPE_IMMUNE = 1
local BUFF_TYPE_BUFF = 2

local icons = {} -- [unit] = icon frame
local trackedBuffs = {} -- [localized name] = entry of db.buffsTable
local feed = {} -- [guid][aura name] = {expire, total}
local testMode = false
local isLocked = true
local resubscribeLeft = RESUBSCRIBE_LIMIT
local lastResubscribe = 0

units.options = {
  type = "group",
  name = "Unit Frames",
  order = 20,
  args = {
    description = {
      order = 1,
      type = "description",
      name = "An icon with the strongest control effect, immunity or key buff on the target, the focus and the party members. It sits on the stock portrait or beside the ElvUI unit frame; with no such frame (2.4.3 has no focus frame) it is a free icon - unlock to move it. Timers of auras cast by others come from the Moonwell server.",
    },
    lock = {
      order = 2,
      name = function() if isLocked then return "Unlock" else return "Lock" end end,
      type = "execute",
      desc = "Shows every icon with a test spell; drag one to place it freely",
      func = function() if isLocked then units:Unlock() else units:Lock() end end,
      width = "half",
    },
    reset = {
      order = 3,
      name = "Reset",
      type = "execute",
      desc = "Puts every icon back on its unit frame",
      func = function() units:ResetPositions() end,
      width = "half",
    },
    break1 = { order = 4, type = "header", name = "Units" },
    target = {
      order = 5,
      type = "toggle",
      name = "Target",
      get = function() return units.db.frames.target.enabled end,
      set = function(_, val) units.db.frames.target.enabled = val; units:UpdateAll() end,
    },
    focus = {
      order = 6,
      type = "toggle",
      name = "Focus",
      get = function() return units.db.frames.focus.enabled end,
      set = function(_, val) units.db.frames.focus.enabled = val; units:UpdateAll() end,
    },
    party = {
      order = 7,
      type = "toggle",
      name = "Party",
      get = function() return units.db.frames.party.enabled end,
      set = function(_, val) units.db.frames.party.enabled = val; units:UpdateAll() end,
    },
    break2 = { order = 8, type = "header", name = "Look" },
    size = {
      order = 9,
      name = "Free icon size",
      desc = "Size of an icon that does not sit on a unit frame",
      type = "range",
      min = 16,
      max = 80,
      step = 1,
      get = function() return units.db.size end,
      set = function(_, val) units.db.size = val; units:UpdateAll() end,
    },
    alpha = {
      order = 10,
      name = "Alpha",
      type = "range",
      min = 0.1,
      max = 1,
      step = 0.1,
      get = function() return units.db.alpha end,
      set = function(_, val) units.db.alpha = val; units:UpdateAll() end,
    },
    showTimer = {
      order = 11,
      type = "toggle",
      name = "Show seconds",
      get = function() return units.db.showTimer end,
      set = function(_, val) units.db.showTimer = val; units:UpdateAll() end,
    },
    break3 = { order = 12, type = "header", name = "Tracked" },
    debuffsNote = {
      order = 13,
      type = "description",
      name = "Control effects use the list and categories of the Debuffs tab.",
    },
    showImmunities = {
      order = 14,
      type = "toggle",
      name = "Immunities",
      desc = "Divine Shield, Blessing of Protection, Ice Block, Cloak of Shadows...",
      get = function() return units.db.showImmunities end,
      set = function(_, val) units.db.showImmunities = val; units:UpdateAll() end,
    },
    showBuffs = {
      order = 15,
      type = "toggle",
      name = "Key buffs",
      desc = "Blessing of Freedom, Spell Reflection, Pain Suppression, Evasion...",
      get = function() return units.db.showBuffs end,
      set = function(_, val) units.db.showBuffs = val; units:UpdateAll() end,
    },
    buffList = {
      order = 16,
      type = "group",
      name = "Tracked Immunities and Buffs",
      childGroups = "select",
      args = {},
    },
  },
}

-- Feed

local function Subscribe()
  local name = UnitName("player")
  if name then
    SendAddonMessage(PREFIX, "1", "WHISPER", name)
  end
end

local function GuidKey(unit)
  local guid = UnitGUID(unit)
  return guid and strlower(guid)
end

local function HandleFeed(message)
  local kind, guid, spellId, remaining, total = strsplit("/", message)

  if kind == "A" then
    -- another addon of the same feed has switched it off for the whole session
    if guid == "0" and resubscribeLeft > 0 and GetTime() - lastResubscribe > RESUBSCRIBE_DELAY then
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

  -- the duration may come after the UNIT_AURA of the aura
  for _, unit in ipairs(UNIT_LIST) do
    if GuidKey(unit) == guid then
      units:UpdateUnit(unit)
    end
  end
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

-- Anchors

local function ShownFrame(name)
  local frame = _G[name]
  if frame and frame:IsShown() then
    return frame
  end
end

local function FindElvUIPartyButton(unit)
  for i = 1, 5 do
    local button = _G["ElvUF_PartyGroup1UnitButton" .. i]
    if button and button.unit == unit and button:IsShown() then
      return button
    end
  end
end

-- the frame the icon of the unit sits on and how: "portrait" covers it, "side" stands left of it
local function FindAnchor(unit)
  if unit == "target" then
    local elv = ShownFrame("ElvUF_Target")
    if elv then return elv, "side" end
    -- the 2.4.3 FrameXML names the target portrait TargetPortrait, not TargetFramePortrait
    if ShownFrame("TargetFrame") and _G.TargetPortrait then return _G.TargetPortrait, "portrait" end
  elseif unit == "focus" then
    local elv = ShownFrame("ElvUF_Focus")
    if elv then return elv, "side" end
    -- 2.4.3 has no stock focus frame; the FocusFrame addon brings FocusFrame + FocusPortrait
    if ShownFrame("FocusFrame") and _G.FocusPortrait then return _G.FocusPortrait, "portrait" end
  else
    local elv = FindElvUIPartyButton(unit)
    if elv then return elv, "side" end
    local index = strsub(unit, 6)
    if ShownFrame("PartyMemberFrame" .. index) then return _G["PartyMemberFrame" .. index .. "Portrait"], "portrait" end
  end
end

local function SaveFreePosition(icon)
  local point, _, relativePoint, x, y = icon:GetPoint()
  units.db.positions[icon.unit] = { point = point, relativePoint = relativePoint, x = x, y = y }
end

local function FreePosition(unit)
  local saved = units.db.positions[unit]
  if saved then
    return saved.point, saved.relativePoint, saved.x, saved.y
  end
  -- out of the way of each other until the player places them
  if unit == "target" then return "CENTER", "CENTER", 120, -60 end
  if unit == "focus" then return "CENTER", "CENTER", -120, -60 end
  return "LEFT", "LEFT", 220, 200 - 60 * (tonumber(strsub(unit, 6)) or 1)
end

local function PlaceIcon(icon)
  local unit = icon.unit
  local anchor, mode
  if not units.db.positions[unit] then
    anchor, mode = FindAnchor(unit)
  end
  if not anchor then
    anchor, mode = UIParent, "free"
  end

  if icon.anchor == anchor and icon.mode == mode then return end
  icon.anchor, icon.mode = anchor, mode

  icon:ClearAllPoints()
  if mode == "portrait" then
    icon:SetParent(anchor:GetParent())
    icon:SetFrameStrata(anchor:GetParent():GetFrameStrata())
    icon:SetFrameLevel(anchor:GetParent():GetFrameLevel() + 5)
    icon:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
    icon:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
  elseif mode == "side" then
    icon:SetParent(anchor)
    icon:SetFrameStrata(anchor:GetFrameStrata())
    icon:SetFrameLevel(anchor:GetFrameLevel() + 5)
    local size = anchor:GetHeight()
    icon:SetWidth(size)
    icon:SetHeight(size)
    icon:SetPoint("RIGHT", anchor, "LEFT", -2, 0)
  else
    icon:SetParent(UIParent)
    icon:SetFrameStrata("MEDIUM")
    icon:SetWidth(units.db.size)
    icon:SetHeight(units.db.size)
    local point, relativePoint, x, y = FreePosition(unit)
    icon:SetPoint(point, UIParent, relativePoint, x, y)
  end
  icon.round = mode == "portrait"
  if icon.round then
    icon.border:Hide()
    icon.texture:SetTexCoord(0, 1, 0, 1)
  else
    icon.border:Show()
    icon.texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  end
  icon.shownTexture = nil -- round and square textures differ: draw again
end

-- Icons

local function SetIconTexture(icon, texture)
  if icon.round and SetPortraitToTexture then
    SetPortraitToTexture(icon.texture, texture)
  else
    icon.texture:SetTexture(texture)
  end
end

local function UpdateTimerText(icon, now)
  if not icon.expire then
    icon.text:SetText("")
    return
  end
  local left = icon.expire - now
  if left <= 0 then
    icon.text:SetText("")
    -- the aura should be gone: look again, the UNIT_AURA of its end may have been missed
    units:UpdateUnit(icon.unit)
    return
  end
  if not units.db.showTimer then
    icon.text:SetText("")
  elseif left < 10 then
    icon.text:SetText(format("%.1f", left))
  else
    icon.text:SetText(floor(left + 0.5))
  end
end

local function Icon_OnUpdate(icon, elapsed)
  icon.sinceUpdate = (icon.sinceUpdate or 0) + elapsed
  if icon.sinceUpdate < 0.1 then return end
  icon.sinceUpdate = 0
  UpdateTimerText(icon, GetTime())
end

local function CreateIcon(unit)
  local icon = CreateFrame("Frame", nil, UIParent)
  icon.unit = unit
  icon:SetWidth(40)
  icon:SetHeight(40)
  icon:SetMovable(true)
  icon:SetClampedToScreen(true)

  icon.texture = icon:CreateTexture(nil, "ARTWORK")
  icon.texture:SetAllPoints(icon)

  icon.border = icon:CreateTexture(nil, "BACKGROUND")
  icon.border:SetTexture(0, 0, 0, 1)
  icon.border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
  icon.border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)

  local cd = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
  cd.noomnicc = true
  cd.noCooldownCount = true
  cd.noOCC = true
  cd:SetAllPoints(icon)
  icon.cd = cd

  -- the text above the sweep
  local overlay = CreateFrame("Frame", nil, icon)
  overlay:SetAllPoints(icon)
  overlay:SetFrameLevel(cd:GetFrameLevel() + 1)
  icon.text = overlay:CreateFontString(nil, "OVERLAY")
  icon.text:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
  icon.text:SetPoint("CENTER", overlay, "CENTER", 0, 0)
  icon.text:SetTextColor(1, 1, 0.3, 1)

  icon.label = overlay:CreateFontString(nil, "OVERLAY")
  icon.label:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
  icon.label:SetPoint("TOP", icon, "BOTTOM", 0, -1)
  icon.label:Hide()

  icon:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and not isLocked then
      if self.mode ~= "free" then
        -- leaves its unit frame: keep the spot on the screen
        local x, y = self:GetCenter()
        local scale = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
        units.db.positions[self.unit] = { point = "CENTER", relativePoint = "BOTTOMLEFT", x = x * scale, y = y * scale }
        self.anchor, self.mode = nil, nil
        PlaceIcon(self)
      end
      self:StartMoving()
    end
  end)
  icon:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" and not isLocked then
      self:StopMovingOrSizing()
      SaveFreePosition(self)
    end
  end)
  icon:EnableMouse(false)
  icon:Hide()
  return icon
end

local function ShowAura(icon, texture, expire, total)
  local now = GetTime()
  local changed = icon.shownTexture ~= texture
    or (expire and not icon.expire) or (icon.expire and not expire)
    or (expire and icon.expire and math.abs(expire - icon.expire) > TIME_COMPARISON_THRESHOLD)
  if icon.shownTexture ~= texture then
    SetIconTexture(icon, texture)
  end
  icon.shownTexture = texture

  if changed then
    icon.expire = expire
    if expire and total and total > 0 and total >= expire - now - TIME_COMPARISON_THRESHOLD then
      icon.cd:SetCooldown(expire - total, total)
      icon.cd:Show()
    else
      icon.cd:Hide()
    end
  end
  icon:SetAlpha(units.db.alpha)
  icon:SetScript("OnUpdate", Icon_OnUpdate)
  icon:Show()
  UpdateTimerText(icon, now)
end

local function HideAura(icon)
  icon.shownTexture = nil
  icon.expire = nil
  icon.cd:Hide()
  icon.text:SetText("")
  icon:SetScript("OnUpdate", nil)
  icon:Hide()
end

-- Aura choice

-- the end of an aura: the client knows it for the player's own casts and for the player, the feed for the rest
local function AuraEnd(auras, name, duration, timeLeft, now)
  if timeLeft and timeLeft > 0 then
    return now + timeLeft, duration
  end
  local record = auras and auras[name]
  if record and record[1] > now then
    return record[1], record[2]
  end
end

local function BuffAllowed(entry)
  if not entry or not entry.active then return false end
  if entry.type == BUFF_TYPE_IMMUNE then return units.db.showImmunities end
  return units.db.showBuffs
end

function units:UpdateUnit(unit)
  local icon = icons[unit]
  if not icon then return end

  local settings = units.db and units.db.frames[SETTING_BY_UNIT[unit]]
  if not (settings and settings.enabled) then
    HideAura(icon)
    return
  end

  if testMode then
    PlaceIcon(icon)
    local _, _, texture = GetSpellInfo(642)
    icon.label:SetText(unit)
    icon.label:Show()
    ShowAura(icon, texture or QUESTION_MARK_ICON, nil, nil)
    return
  end
  icon.label:Hide()

  if not UnitExists(unit) then
    HideAura(icon)
    return
  end

  local now = GetTime()
  local auras = feed[GuidKey(unit) or ""]
  local bestWeight, bestLeft, bestTexture, bestExpire, bestTotal = 0, -1

  local function Consider(weight, texture, expire, total)
    local left = expire and expire - now or 0
    if weight > bestWeight or (weight == bestWeight and left > bestLeft) then
      bestWeight, bestLeft, bestTexture, bestExpire, bestTotal = weight, left, texture, expire, total
    end
  end

  for i = 1, MAX_DEBUFFS do
    local name, _, texture, _, _, duration, timeLeft = UnitDebuff(unit, i)
    if not name then break end
    local entry = addon:GetTrackedDebuff(name)
    if entry then
      local expire, total = AuraEnd(auras, name, duration, timeLeft, now)
      Consider(entry.weight, texture, expire, total)
    end
  end

  if units.db.showImmunities or units.db.showBuffs then
    for i = 1, MAX_BUFFS do
      local name, _, texture, _, duration, timeLeft = UnitBuff(unit, i)
      if not name then break end
      local entry = trackedBuffs[name]
      if BuffAllowed(entry) then
        local expire, total = AuraEnd(auras, name, duration, timeLeft, now)
        Consider(entry.weight, texture, expire, total)
      end
    end
  end

  if not bestTexture then
    HideAura(icon)
    return
  end

  PlaceIcon(icon)
  ShowAura(icon, bestTexture, bestExpire, bestTotal)
end

function units:UpdateAll()
  if not units.db then return end
  for _, unit in ipairs(UNIT_LIST) do
    local icon = icons[unit]
    -- size and frames may have changed: anchor again
    icon.anchor, icon.mode = nil, nil
    units:UpdateUnit(unit)
  end
end

-- Settings

function units:RebuildBuffIndex()
  for k in pairs(trackedBuffs) do
    trackedBuffs[k] = nil
  end
  for _, entry in ipairs(units.db.buffsTable) do
    local name, _, texture = GetSpellInfo(entry.spellId)
    entry.name, entry.icon = name, texture or QUESTION_MARK_ICON
    if name then
      trackedBuffs[name] = entry
    end
  end
end

function units:CreateBuffUIList()
  local args = {}
  for orderNumber in ipairs(units.db.buffsTable) do
    local index = orderNumber
    local function entry() return units.db.buffsTable[index] end

    args["buff" .. index] = {
      order = orderNumber,
      type = "group",
      name = function() local e = entry() return e and e.name or "" end,
      hidden = function() local e = entry() return not (e and e.name) end,
      inline = true,
      args = {
        icon = {
          order = 1,
          type = "description",
          name = function() local e = entry() return e and (e.type == BUFF_TYPE_IMMUNE and "Immunity" or "Buff") or "" end,
          image = function() local e = entry() return e and e.icon or QUESTION_MARK_ICON, 24, 24 end,
        },
        enable = {
          order = 2,
          type = "toggle",
          name = "Enabled",
          get = function() local e = entry() return e and e.active end,
          set = function(_, val) local e = entry() if e then e.active = val end units:UpdateAll() end,
        },
        weight = {
          order = 3,
          type = "select",
          name = "Weight",
          desc = "Higher weighted auras overwrite lower ones (control effects weigh 1-4)",
          values = addon.WEIGHT_NAMES,
          get = function() local e = entry() return e and e.weight end,
          set = function(_, val) local e = entry() if e then e.weight = val end units:UpdateAll() end,
        },
      },
    }
  end
  return args
end

function units:OnUpdateSettings()
  units:RebuildBuffIndex()
  units.options.args.buffList.args = units:CreateBuffUIList()
  units:UpdateAll()
end

function units:OnInitialize(db)
  units.db = db
  for _, unit in ipairs(UNIT_LIST) do
    icons[unit] = CreateIcon(unit)
  end
  units:OnUpdateSettings()
end

function units:Unlock()
  isLocked = false
  testMode = true
  for _, icon in pairs(icons) do
    icon:EnableMouse(true)
  end
  units:UpdateAll()
end

function units:Lock()
  isLocked = true
  testMode = false
  for _, icon in pairs(icons) do
    icon:EnableMouse(false)
  end
  units:UpdateAll()
end

function units:ResetPositions()
  for unit in pairs(units.db.positions) do
    units.db.positions[unit] = nil
  end
  units:UpdateAll()
end

-- Events

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("CHAT_MSG_ADDON")
watcher:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:RegisterEvent("PLAYER_TARGET_CHANGED")
watcher:RegisterEvent("PLAYER_FOCUS_CHANGED")
watcher:RegisterEvent("PARTY_MEMBERS_CHANGED")
watcher:SetScript("OnEvent", function(_, event, ...)
  if not units.db then return end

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
  elseif event == "PLAYER_TARGET_CHANGED" then
    units:UpdateUnit("target")
  elseif event == "PLAYER_FOCUS_CHANGED" then
    units:UpdateUnit("focus")
  elseif event == "PARTY_MEMBERS_CHANGED" then
    -- ElvUI and the stock party frames move their buttons on this event too: anchor after them
    units.pendingAnchor = 0.2
  else
    for guid in pairs(feed) do
      feed[guid] = nil
    end
    resubscribeLeft = RESUBSCRIBE_LIMIT
    Subscribe()
    units.pendingAnchor = 0.5
  end
end)

local sincePurge = 0
watcher:SetScript("OnUpdate", function(_, elapsed)
  if units.pendingAnchor then
    units.pendingAnchor = units.pendingAnchor - elapsed
    if units.pendingAnchor <= 0 then
      units.pendingAnchor = nil
      units:UpdateAll()
    end
  end
  sincePurge = sincePurge + elapsed
  if sincePurge >= PURGE_INTERVAL then
    sincePurge = 0
    Purge(GetTime())
  end
end)
