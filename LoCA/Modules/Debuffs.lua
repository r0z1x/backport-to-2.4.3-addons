local addon = LoCA
local locaDebuffs = addon.CreateDebuffs()

local container
local isLocked = true

locaDebuffs.options = {
  type = "group",
  name = "Debuffs",
  args = {
    lock = {
      order = 1,
      name = function() if isLocked then return "Unlock" else return "Lock" end end,
      type = "execute",
      desc = "Unlock/Lock the alerts for movement",
      func = function()
        if isLocked then
          locaDebuffs:Unlock()
        else
          locaDebuffs:Lock()
        end
      end,
      width = "half"
    },
    test = {
      order = 2,
      name = "Test",
      type = "execute",
      desc = "Shows a fake alert for testing the look",
      func = function()
        locaDebuffs:RunTest()
      end,
      width = "half"
    },
    break1 = {
      order = 3,
      type = "header",
      name = "Visuals"
    },
    scale = {
      order = 4,
      name = "Scale",
      type = "range",
      min = 0.1,
      max = 3,
      step = 0.1,
      bigStep = 0.1,
      get = function(info) return locaDebuffs:GetScale(info) end,
      set = function(info, val) locaDebuffs:SetScale(info, val) end
    },
    alpha = {
      order = 5,
      name = "Alpha",
      type = "range",
      min = 0.1,
      max = 1,
      step = 0.1,
      bigStep = 0.1,
      get = function(info) return locaDebuffs:GetAlpha(info) end,
      set = function(info, val) locaDebuffs:SetAlpha(info, val) end
    },
    break2 = {
      order = 6,
      type = "header",
      name = ""
    },
    showRedLines = {
      order = 7,
      type = "toggle",
      name = "Show Red Lines",
      width = "full",
      get = function(info) return locaDebuffs.db.showRedLines end,
      set = function(info, val) locaDebuffs:SetShowRedLines(val) end,
    },
    showBackground = {
      order = 8,
      type = "toggle",
      name = "Show Background",
      width = "full",
      get = function(info) return locaDebuffs.db.showBackground end,
      set = function(info, val) locaDebuffs:SetShowBackground(val) end,
    },
    showSecondsLabel = {
      order = 9,
      type = "toggle",
      name = "Show Seconds Label",
      width = "full",
      get = function(info) return locaDebuffs.db.showSecondsLabel end,
      set = function(info, val) locaDebuffs:SetShowSecondsLabel(val) end,
    },
    playSound = {
      order = 9.5,
      type = "toggle",
      name = "Voice Announce",
      desc = "Say the name of the control effect when it lands on you (GladiatorlosSA voice pack). Can be switched off per debuff under Tracked Debuffs.",
      width = "full",
      get = function(info) return locaDebuffs.db.playSound end,
      set = function(info, val) locaDebuffs.db.playSound = val end,
    },
    debuffCategories = {
      order = 10,
      type = "group",
      name = "Tracked Categories",
      childGroups = "select",
      args = {
        header = {
          order = 1,
          type = "header",
          name = "Tracked Categories"
        },
        description = {
          order = 2,
          type = "description",
          name = "Enable/disable whole categories from being showed"
        },
        break1 = {
          order = 3,
          type = "header",
          name = ""
        },
        root = {
          order = 4,
          type = "toggle",
          name = "Movement/Root",
          get = function(info) return locaDebuffs.db.types[1].active end,
          set = function(info, val) locaDebuffs.db.types[1].active = val; locaDebuffs:NotifyUpdate() end
        },
        silence = {
          order = 5,
          type = "toggle",
          name = "Silence/Disarm",
          get = function(info) return locaDebuffs.db.types[2].active end,
          set = function(info, val) locaDebuffs.db.types[2].active = val; locaDebuffs:NotifyUpdate() end
        },
        stun = {
          order = 6,
          type = "toggle",
          name = "Stun",
          get = function(info) return locaDebuffs.db.types[3].active end,
          set = function(info, val) locaDebuffs.db.types[3].active = val; locaDebuffs:NotifyUpdate() end
        },
        full = {
          order = 7,
          type = "toggle",
          name = "Full",
          get = function(info) return locaDebuffs.db.types[4].active end,
          set = function(info, val) locaDebuffs.db.types[4].active = val; locaDebuffs:NotifyUpdate() end
        }
      }
    },
    debuffList = {
      order = 11,
      type = "group",
      name = "Tracked Debuffs",
      childGroups = "select",
      args = {},
    }
  }
}

local initializedDebuffs = {}
local iconFrame

local TIME_COMPARISON_THRESHOLD = 0.1
local QUESTION_MARK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Voice announces from the GladiatorlosSA TBC voice pack (.ogg - 2.4.3 plays
-- ogg, Omen ships one), files picked by its own TBC spell list. Keyed by the
-- spellId of the tracked entry, so the saved profile carries no file names;
-- a spellId missing here stays silent.
local SOUND_PATH = "Interface\\AddOns\\LoCA\\Sounds\\"
local SOUND_BY_SPELL_ID = {
  [122] = "FrostNova.ogg",
  [339] = "entanglingRoots.ogg",
  [44047] = "chastise.ogg",
  [18469] = "Counterspell.ogg",
  [15487] = "silence.ogg",
  [34490] = "silencingShot.ogg",
  [1330] = "garrote.ogg",
  [19647] = "SpellLock.ogg",
  [18425] = "Kick.ogg",
  [18498] = "shieldBash.ogg",
  [28730] = "arcaneTorrent.ogg",
  [676] = "disarm.ogg",
  [408] = "kidney.ogg",
  [1833] = "cheapShot.ogg",
  [8983] = "Bash.ogg",
  [20615] = "intercept.ogg",
  [7922] = "charge.ogg",
  [9005] = "pounce.ogg",
  [10308] = "hammerofjustice.ogg",
  [24394] = "intimidation.ogg",
  [12809] = "concussionBlow.ogg",
  [30283] = "shadowFury.ogg",
  [20549] = "warStomp.ogg",
  [12355] = "impact.ogg",
  [5530] = "maceStun.ogg",
  [20170] = "justiceStun.ogg",
  [19410] = "concussiveShot.ogg",
  [22570] = "maim.ogg",
  [20066] = "Repentance.ogg",
  [38764] = "gouge.ogg",
  [19503] = "scatterShot.ogg",
  [2094] = "Blind.ogg",
  [12825] = "Polymorph.ogg",
  [28272] = "Polymorph.ogg",
  [28271] = "Polymorph.ogg",
  [6213] = "Fear.ogg",
  [8122] = "Fear4.ogg",
  [5246] = "Fear3.ogg",
  [5484] = "terrorHowl.ogg",
  [27223] = "mortalCoil.ogg",
  [6358] = "seduction.ogg",
  [33786] = "Cyclone.ogg",
  [18658] = "Hibernate.ogg",
  [19386] = "WyvernSting.ogg",
  [11297] = "sap.ogg",
  [14309] = "FreezingTrap.ogg",
  [18647] = "Banish.ogg",
  [605] = "MindControl.ogg",

  -- no voice in the pack: generic phrases from the Windows speech synthesizer
  [12494] = "Rooted.wav",   -- Frostbite
  [19675] = "Rooted.wav",   -- Feral Charge Effect
  [23694] = "Rooted.wav",   -- Improved Hamstring
  [19185] = "Rooted.wav",   -- Entrapment
  [19229] = "Rooted.wav",   -- Improved Wing Clip
  [15269] = "Stunned.wav",  -- Blackout
  [12798] = "Stunned.wav",  -- Revenge Stun
  [16922] = "Stunned.wav",  -- Starfire Stun
}

local function PlayDebuffSound(spellId)
  local file = SOUND_BY_SPELL_ID[spellId]
  if file then
    PlaySoundFile(SOUND_PATH .. file)
  end
end

-- expected end time of the last announce per debuff name: the alert is
-- re-activated when a higher-weight debuff ends and a lower one is shown
-- again, which must not repeat the announce of an effect already called out
local announcedUntil = {}
local ANNOUNCE_TIME_THRESHOLD = 0.5

local function AnnounceDebuff(debuff, durationLeft)
  if not locaDebuffs.db.playSound or debuff.sound == false then return end
  if not SOUND_BY_SPELL_ID[debuff.spellId] then return end

  local now = GetTime()
  local endTime = durationLeft and (now + durationLeft)
  local previous = announcedUntil[debuff.name]
  if previous and endTime and math.abs(previous - endTime) < ANNOUNCE_TIME_THRESHOLD then
    return
  end

  announcedUntil[debuff.name] = endTime or now
  PlayDebuffSound(debuff.spellId)
end

-- 2.4.3: the player's own debuffs are read through the GetPlayerBuff API,
-- which reports the remaining time of every debuff on the player (UnitDebuff
-- only knows durations of auras the player applied itself).
function locaDebuffs:OnDebuffsChanged()
  if not iconFrame then return end

  local candidatesForActivation = {}
  local candidateDurations = {}

  for i = 1, 40 do
    local buffIndex, untilCancelled = GetPlayerBuff(i, "HARMFUL")
    if not buffIndex or buffIndex == 0 then break end

    local name = GetPlayerBuffName(buffIndex)
    local debuffIcon = name and initializedDebuffs[name]

    -- check if the debuff is being monitored for alerts
    if debuffIcon and debuffIcon.active then
      local durationLeft
      if untilCancelled ~= 1 then
        durationLeft = GetPlayerBuffTimeLeft(buffIndex)
        if durationLeft and durationLeft <= 0 then durationLeft = nil end
      end

      table.insert(candidatesForActivation, debuffIcon)
      table.insert(candidateDurations, durationLeft or 0)
    end
  end

  local maxDuration = -1
  local targetIndex = 0
  local maxWeight = 1

  for idx, candidateDuration in ipairs(candidateDurations) do
    local candidateWeight = candidatesForActivation[idx].weight

    if candidateWeight > maxWeight then
      maxDuration = candidateDuration
      targetIndex = idx
      maxWeight = candidateWeight
    elseif candidateWeight == maxWeight then
      if candidateDuration > maxDuration then
        maxDuration = candidateDuration
        targetIndex = idx
        maxWeight = candidateWeight
      end
    end
  end

  local durationLeft = candidateDurations[targetIndex]
  if durationLeft == 0 then durationLeft = nil end

  locaDebuffs:ActivateNewDebuff(candidatesForActivation[targetIndex], durationLeft)
end

-- the tracked entry of a debuff name for the unit frame icons, nil when it or its category is off
function addon:GetTrackedDebuff(name)
  local debuff = initializedDebuffs[name]
  if debuff and debuff.active and locaDebuffs.db.types[debuff.type].active then
    return debuff
  end
end

function locaDebuffs:LoadPosition()
  container:ClearAllPoints()
  if locaDebuffs.db.position then
    container:SetPoint(locaDebuffs.db.position.point, UIParent, locaDebuffs.db.position.relativePoint, locaDebuffs.db.position.xOfs, locaDebuffs.db.position.yOfs)
  else
    container:SetPoint("CENTER", UIParent, "CENTER")
  end
end

function locaDebuffs:SavePosition()
  local point, _, relativePoint, xOfs, yOfs = container:GetPoint()

  if not locaDebuffs.db.position then
    locaDebuffs.db.position = {}
  end

  locaDebuffs.db.position.point = point
  locaDebuffs.db.position.relativePoint = relativePoint
  locaDebuffs.db.position.xOfs = xOfs
  locaDebuffs.db.position.yOfs = yOfs
end

function locaDebuffs:CreateContainerFrame()
  container = CreateFrame("Frame", nil, UIParent)
  container:SetMovable(false)
  container:SetWidth(160)
  container:SetBackdrop({
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  container:SetBackdropBorderColor(0.4, 1, 0.4, 0)
  container:SetHeight(50)
  container:SetClampedToScreen(true)
  container:SetScript("OnMouseDown", function(self, button) if button == "LeftButton" then self:StartMoving() end end)
  container:SetScript("OnMouseUp", function(self, button) if button == "LeftButton" then self:StopMovingOrSizing() locaDebuffs:SavePosition() end end)
  container:EnableMouse(false)
  container:Show()
  container:SetPoint("CENTER", UIParent, "CENTER")
end

-- 2.4.3 ships neither LoC-ShadowBG nor Loc-RedLine, so both are drawn as a
-- solid colour fading out towards the sides: two halves with mirrored
-- horizontal alpha gradients.
local function CreateFadedBar(parent, r, g, b, a, width, height)
  local bar = {}

  bar.left = parent:CreateTexture(nil, "BACKGROUND")
  bar.left:SetTexture(r, g, b, 1)
  bar.left:SetWidth(width / 2)
  bar.left:SetHeight(height)
  bar.left:SetGradientAlpha("HORIZONTAL", r, g, b, 0, r, g, b, a)

  bar.right = parent:CreateTexture(nil, "BACKGROUND")
  bar.right:SetTexture(r, g, b, 1)
  bar.right:SetWidth(width / 2)
  bar.right:SetHeight(height)
  bar.right:SetGradientAlpha("HORIZONTAL", r, g, b, a, r, g, b, 0)
  bar.right:SetPoint("LEFT", bar.left, "RIGHT", 0, 0)

  function bar:SetPoint(point, relativeTo, relativePoint, x, y)
    -- anchor the bar by its centre line
    local offset = { TOP = "TOPRIGHT", BOTTOM = "BOTTOMRIGHT", CENTER = "RIGHT" }
    self.left:SetPoint(offset[point], relativeTo, relativePoint, x or 0, y or 0)
  end

  function bar:Show() self.left:Show() self.right:Show() end
  function bar:Hide() self.left:Hide() self.right:Hide() end

  return bar
end

function locaDebuffs:UpdateContainer()
  container:SetScale(locaDebuffs.db.scale)
  container:SetAlpha(locaDebuffs.db.alpha)

  if locaDebuffs.db.showSecondsLabel and iconFrame.timeLeft and iconFrame.text:IsShown() then
    iconFrame.secondsText:Show()
  else
    iconFrame.secondsText:Hide()
  end

  if locaDebuffs.db.showRedLines then
    iconFrame.redLineTop:Show()
    iconFrame.redLineBottom:Show()
  else
    iconFrame.redLineTop:Hide()
    iconFrame.redLineBottom:Hide()
  end

  if locaDebuffs.db.showBackground then
    iconFrame.backgroundTexture:Show()
  else
    iconFrame.backgroundTexture:Hide()
  end
end

local function GetDebuffSpellInfo(spellId)
  local name, _, icon = GetSpellInfo(spellId)
  return name, icon or QUESTION_MARK_ICON
end

function locaDebuffs:OnInitialize(db)

  locaDebuffs.db = db

  locaDebuffs:CreateContainerFrame()

  -- remove any old debuff configuration that is unusable (walk backwards so
  -- table.remove keeps the array dense for ipairs)
  for index = #locaDebuffs.db.debuffsTable, 1, -1 do
    local debuff = locaDebuffs.db.debuffsTable[index]
    local name, spellicon = GetDebuffSpellInfo(debuff.spellId)
    debuff.name = name
    debuff.icon = spellicon

    if not name then
      table.remove(locaDebuffs.db.debuffsTable, index)
    end
  end

  locaDebuffs:RebuildDebuffIndex()

  iconFrame = locaDebuffs:CreateIcon()

  locaDebuffs.options.args.debuffList.args = locaDebuffs:CreateDebuffUIList()

  locaDebuffs:OnUpdateSettings()
end

function locaDebuffs:RebuildDebuffIndex()
  for k in pairs(initializedDebuffs) do
    initializedDebuffs[k] = nil
  end

  for _, debuff in ipairs(locaDebuffs.db.debuffsTable) do
    if not debuff.name then
      debuff.name, debuff.icon = GetDebuffSpellInfo(debuff.spellId)
    end
    if debuff.name then
      initializedDebuffs[debuff.name] = debuff
    end
  end
end

function locaDebuffs:CreateIcon()
  local btn = CreateFrame("Frame", nil, container)
  btn:SetWidth(40)
  btn:SetHeight(40)
  btn:SetFrameStrata("LOW")

  local texture = btn:CreateTexture(nil, "ARTWORK")
  texture:SetAllPoints(btn)

  -- no circular edge / swipe colour on 2.4.3: plain cooldown sweep
  local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
  cd.noomnicc = true
  cd.noCooldownCount = true
  cd.noOCC = true
  cd:SetAllPoints(btn)
  cd:SetFrameStrata("LOW")

  local backgroundTexture = CreateFadedBar(btn, 0, 0, 0, 0.6, 160, 50)
  backgroundTexture:SetPoint("CENTER", container, "CENTER", 0, 0)

  local redLineTop = CreateFadedBar(btn, 1, 0, 0, 0.9, 160, 2)
  redLineTop:SetPoint("BOTTOM", container, "TOP", 0, 0)

  local redLineBottom = CreateFadedBar(btn, 1, 0, 0, 0.9, 160, 2)
  redLineBottom:SetPoint("TOP", container, "BOTTOM", 0, 0)

  local debuffTitle = btn:CreateFontString(nil, "OVERLAY")
  debuffTitle:SetFont(STANDARD_TEXT_FONT, 18, "OUTLINE")
  debuffTitle:SetTextColor(1, 1, 0, 1)
  debuffTitle:SetPoint("LEFT", btn, "RIGHT", 6, 8)

  local text = btn:CreateFontString(nil, "OVERLAY")
  text:SetFont(STANDARD_TEXT_FONT, 16, "OUTLINE")
  text:SetTextColor(1, 1, 1, 1)
  text:SetPoint("LEFT", btn, "RIGHT", 6, -10)

  local secondsText = btn:CreateFontString(nil, "OVERLAY")
  secondsText:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
  secondsText:SetTextColor(1, 1, 1, 1)
  secondsText:SetPoint("LEFT", btn, "RIGHT", 36, -10)
  secondsText:SetText("seconds")

  btn.text = text
  btn.secondsText = secondsText
  btn.textureIcon = texture
  btn.cd = cd
  btn.redLineBottom = redLineBottom
  btn.redLineTop = redLineTop
  btn.debuffTitle = debuffTitle
  btn.backgroundTexture = backgroundTexture

  btn.spellId = 0
  btn.name = ""
  btn.weight = 0
  btn.duration = 0

  btn.activate = function(debuff, timeLeft)
    if btn.active then return end

    btn.spellId = debuff.spellId
    btn.name = debuff.name
    btn.weight = debuff.weight
    btn.active = true

    btn.textureIcon:SetTexture(debuff.icon)
    btn.debuffTitle:SetText(debuff.category)

    btn:Show()
    if timeLeft then
      btn.cd:Show()
      btn.cd:SetCooldown(GetTime(), timeLeft)
      btn.text:Show()
      btn.start = GetTime()
      btn.duration = timeLeft
      btn.settimeleft(timeLeft)
      btn:SetScript("OnUpdate", function(self) locaDebuffs:OnUpdateTimer(self) end)

      btn.secondsText:SetPoint("LEFT", btn, "RIGHT", 6 + btn.text:GetStringWidth(), -10)
      if locaDebuffs.db.showSecondsLabel then
        btn.secondsText:Show()
      else
        btn.secondsText:Hide()
      end
    else
      btn.timeLeft = nil
      btn.cd:Hide()
      btn.text:Hide()
      btn.secondsText:Hide()
    end
  end

  -- called to hide stop the frame
  btn.deactivate = function()
    if not btn.active then return end
    btn:Hide()
    btn.text:SetText("")
    btn.cd:Hide()
    btn:SetScript("OnUpdate", nil)
    btn.timeLeft = nil
    btn.active = false
  end

  btn.settimeleft = function(timeleft)
    btn.timeLeft = timeleft
    btn.text:Show()
    btn.text:SetText(string.format("%.1f", timeleft))

    -- set smaller font if the time left is too big, so it can fit in the icon
    if timeleft > 60 then
      btn.text:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
    else
      btn.text:SetFont(STANDARD_TEXT_FONT, 16, "OUTLINE")
    end
  end

  btn:Hide()

  btn:SetPoint("LEFT", container, "LEFT", 8, 0)

  return btn
end

function locaDebuffs:ActivateNewDebuff(newDebuff, durationLeft)
  if not newDebuff then
    locaDebuffs:DeactivateDebuff()
    return
  end

  if not locaDebuffs.db.types[newDebuff.type].active then
    locaDebuffs:DeactivateDebuff()
    return
  end

  if iconFrame.active then
    -- if the spell has the same time remaining or no duration, there's no need to update it
    if iconFrame.name == newDebuff.name and (not iconFrame.timeLeft or not durationLeft or math.abs(iconFrame.timeLeft - durationLeft) < TIME_COMPARISON_THRESHOLD) then
      return
    end
    locaDebuffs:DeactivateDebuff()
  end

  iconFrame.activate(newDebuff, durationLeft)
  AnnounceDebuff(newDebuff, durationLeft)
end

function locaDebuffs:DeactivateDebuff()
  if iconFrame.active then
    iconFrame.deactivate()
  end
end

function locaDebuffs:OnUpdateTimer(self)
  local cooldown = self.start + self.duration - GetTime()
  if cooldown <= 0 then
    locaDebuffs:DeactivateDebuff()
  else
    self.settimeleft(cooldown)
  end
end

function locaDebuffs:RunTest()
  local name, spellicon = GetDebuffSpellInfo(10308)

  local testDebuff = {
    spellId = 10308,
    name = name or "Hammer of Justice",
    icon = spellicon,
    weight = 3,
    category = "Stunned",
    type = 3
  }

  -- the test alert must show even when the Stun category is switched off
  locaDebuffs:DeactivateDebuff()
  iconFrame.activate(testDebuff, 5.9)
  if locaDebuffs.db.playSound then
    PlayDebuffSound(testDebuff.spellId)
  end
end

function locaDebuffs:Unlock()
  isLocked = false
  container:SetBackdropBorderColor(0.4, 1, 0.4, 0.7)
  container:SetMovable(true)
  container:EnableMouse(true)
end

function locaDebuffs:Lock()
  isLocked = true
  container:SetBackdropBorderColor(0.4, 1, 0.4, 0)
  container:EnableMouse(false)
  container:SetMovable(false)
end

function locaDebuffs:GetScale(info)
  return locaDebuffs.db.scale
end

function locaDebuffs:SetScale(info, val)
  locaDebuffs.db.scale = val
  locaDebuffs:UpdateContainer()
end

function locaDebuffs:GetAlpha(info)
  return locaDebuffs.db.alpha
end

function locaDebuffs:SetAlpha(info, val)
  locaDebuffs.db.alpha = val
  locaDebuffs:UpdateContainer()
end

function locaDebuffs:OnUpdateSettings()
  locaDebuffs:RebuildDebuffIndex()
  -- a profile switch brings its own debuff list
  locaDebuffs.options.args.debuffList.args = locaDebuffs:CreateDebuffUIList()

  locaDebuffs:LoadPosition()

  locaDebuffs:UpdateContainer()
end

function locaDebuffs:SetShowRedLines(val)
  locaDebuffs.db.showRedLines = val

  locaDebuffs:UpdateContainer()
end

function locaDebuffs:SetShowSecondsLabel(val)
  locaDebuffs.db.showSecondsLabel = val

  locaDebuffs:UpdateContainer()
end

function locaDebuffs:SetShowBackground(val)
  locaDebuffs.db.showBackground = val

  locaDebuffs:UpdateContainer()
end

function locaDebuffs:CreateDebuffUIList()
  local debuffListArgs = { }

  -- build the list from whatever profile is current when the dialog asks
  for orderNumber, debuff in ipairs(locaDebuffs.db.debuffsTable) do
    local index = orderNumber
    local function entry() return locaDebuffs.db.debuffsTable[index] end

    debuffListArgs["debuff" .. index] = {
      order = orderNumber,
      type = "group",
      name = function() local d = entry() return d and d.name or "" end,
      hidden = function() local d = entry() return not (d and d.name) end,
      inline = true,
      args = {
        icon = {
          order = 1,
          type = "description",
          name = function() local d = entry() return d and d.category or "" end,
          image = function() local d = entry() return d and d.icon or QUESTION_MARK_ICON, 24, 24 end,
        },
        enable = {
          order = 2,
          type = "toggle",
          name = "Enabled",
          get = function(info) local d = entry() return d and d.active end,
          set = function(info, val) local d = entry() if d then d.active = val end locaDebuffs:NotifyUpdate() end,
        },
        weight = {
          order = 3,
          type = "select",
          name = "Weight",
          desc = "Higher weighted alerts overwrite lower ones",
          values = addon.WEIGHT_NAMES,
          get = function(info) local d = entry() return d and d.weight end,
          set = function(info, val) local d = entry() if d then d.weight = val end locaDebuffs:NotifyUpdate() end
        },
        sound = {
          order = 4,
          type = "toggle",
          name = "Voice",
          desc = "Voice announce for this debuff (plays a preview when switched on)",
          hidden = function() local d = entry() return not (d and SOUND_BY_SPELL_ID[d.spellId]) end,
          disabled = function() return not locaDebuffs.db.playSound end,
          get = function(info) local d = entry() return d and d.sound ~= false end,
          set = function(info, val)
            local d = entry()
            if not d then return end
            d.sound = val
            if val then PlayDebuffSound(d.spellId) end
          end,
        }
      }
    }
  end

  return debuffListArgs
end
