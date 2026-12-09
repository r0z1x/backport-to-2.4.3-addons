-- 2.4.3 backport: files receive no (addonName, addonTable) varargs before 3.3,
-- so the shared table is a global the Debuffs module picks up.
local addonName = "LoCA"
local addon = {}
_G.LoCA = addon

local debuffs
local units

-- one scale for control effects (1-4) and the immunities/buffs shown on unit frames (5 above all)
addon.WEIGHT_NAMES = {
  [1] = "1 - Movement/Root",
  [2] = "2 - Disarm/Silence",
  [3] = "3 - Stun",
  [4] = "4 - Full",
  [5] = "5 - Immunity",
}

addon.addonTitle = GetAddOnMetadata(addonName, "Title")

-- 2.4.3 has no C_LossOfControl, so the "retail" mode of the original addon is
-- gone: alerts always come from the tracked debuff list below. Any rank of a
-- spell works - debuffs are matched by the localized name.
addon.defaultSettings = {
  profile = {
    setting = true,
    debuffs = {
      mode = "custom",
      scale = 1,
      alpha = 1,
      types = {
        { name = "Movement/Root", active = true, },
        { name = "Silence/Disarm", active = true, },
        { name = "Stun", active = true, },
        { name = "Full", active = true, }
      },
      showRedLines = true,
      showBackground = true,
      showSecondsLabel = true,
      playSound = true,
      debuffsTable = {
        { spellId = 122, category = "Rooted", weight = 1, active = true, type = 1 },     --[[ Frost Nova --]]
        { spellId = 12494, category = "Rooted", weight = 1, active = true, type = 1 },   --[[ Frostbite --]]
        { spellId = 19675, category = "Rooted", weight = 1, active = true, type = 1 },   --[[ Feral Charge Effect --]]
        { spellId = 23694, category = "Rooted", weight = 1, active = true, type = 1 },   --[[ Improved Hamstring --]]
        { spellId = 44047, category = "Rooted", weight = 1, active = true, type = 1 },   --[[ Chastise --]]
        { spellId = 339, category = "Rooted", weight = 1, active = true, type = 1 },     --[[ Entangling Roots --]]
        { spellId = 19185, category = "Rooted", weight = 1, active = true, type = 1 },   --[[ Entrapment --]]
        { spellId = 19229, category = "Rooted", weight = 1, active = true, type = 1 },   --[[ Improved Wing Clip --]]

        { spellId = 18469, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Counterspell - Silenced --]]
        { spellId = 15487, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Silence --]]
        { spellId = 34490, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Silencing Shot --]]
        { spellId = 1330, category = "Silenced", weight = 2, active = true, type = 2 },  --[[ Garrote - Silence --]]
        { spellId = 19647, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Spell Lock --]]
        { spellId = 18425, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Kick - Silenced --]]
        { spellId = 18498, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Shield Bash - Silenced --]]
        { spellId = 28730, category = "Silenced", weight = 2, active = true, type = 2 }, --[[ Arcane Torrent --]]
        { spellId = 676, category = "Disarmed", weight = 2, active = true, type = 2 },   --[[ Disarm --]]

        { spellId = 408, category = "Stunned", weight = 3, active = true, type = 3 },   --[[ Kidney Shot --]]
        { spellId = 1833, category = "Stunned", weight = 3, active = true, type = 3 },  --[[ Cheap Shot --]]
        { spellId = 8983, category = "Stunned", weight = 3, active = true, type = 3 },  --[[ Bash --]]
        { spellId = 20615, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Intercept Stun --]]
        { spellId = 7922, category = "Stunned", weight = 3, active = true, type = 3 },  --[[ Charge Stun --]]
        { spellId = 9005, category = "Stunned", weight = 3, active = true, type = 3 },  --[[ Pounce --]]
        { spellId = 10308, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Hammer of Justice --]]
        { spellId = 24394, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Intimidation --]]
        { spellId = 15269, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Blackout --]]
        { spellId = 12809, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Concussion Blow --]]
        { spellId = 30283, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Shadowfury --]]
        { spellId = 20549, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ War Stomp --]]
        { spellId = 12355, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Impact --]]
        { spellId = 5530, category = "Stunned", weight = 3, active = true, type = 3 },  --[[ Mace Stun Effect --]]
        { spellId = 12798, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Revenge Stun --]]
        { spellId = 20170, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Seal of Justice stun --]]
        { spellId = 19410, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Improved Concussive Shot --]]
        { spellId = 16922, category = "Stunned", weight = 3, active = true, type = 3 }, --[[ Starfire Stun --]]

        { spellId = 22570, category = "Incapacitated", weight = 4, active = true, type = 4 }, --[[ Maim --]]
        { spellId = 20066, category = "Incapacitated", weight = 4, active = true, type = 4 }, --[[ Repentance --]]
        { spellId = 38764, category = "Incapacitated", weight = 4, active = true, type = 4 }, --[[ Gouge --]]
        { spellId = 19503, category = "Disoriented", weight = 4, active = true, type = 4 },   --[[ Scatter Shot --]]
        { spellId = 2094, category = "Disoriented", weight = 4, active = true, type = 4 },    --[[ Blind --]]
        { spellId = 12825, category = "Polymorphed", weight = 4, active = true, type = 4 },   --[[ Polymorph --]]
        { spellId = 28272, category = "Polymorphed", weight = 4, active = true, type = 4 },   --[[ Polymorph: Pig --]]
        { spellId = 28271, category = "Polymorphed", weight = 4, active = true, type = 4 },   --[[ Polymorph: Turtle --]]
        { spellId = 6213, category = "Feared", weight = 4, active = true, type = 4 },         --[[ Fear --]]
        { spellId = 8122, category = "Feared", weight = 4, active = true, type = 4 },         --[[ Psychic Scream --]]
        { spellId = 5246, category = "Feared", weight = 4, active = true, type = 4 },         --[[ Intimidating Shout --]]
        { spellId = 5484, category = "Feared", weight = 4, active = true, type = 4 },         --[[ Howl of Terror --]]
        { spellId = 27223, category = "Horrified", weight = 4, active = true, type = 4 },     --[[ Death Coil --]]
        { spellId = 6358, category = "Seduced", weight = 4, active = true, type = 4 },        --[[ Seduction --]]
        { spellId = 33786, category = "Cycloned", weight = 4, active = true, type = 4 },      --[[ Cyclone --]]
        { spellId = 18658, category = "Asleep", weight = 4, active = true, type = 4 },        --[[ Hibernate --]]
        { spellId = 19386, category = "Asleep", weight = 4, active = true, type = 4 },        --[[ Wyvern Sting --]]
        { spellId = 11297, category = "Sapped", weight = 4, active = true, type = 4 },        --[[ Sap --]]
        { spellId = 14309, category = "Frozen", weight = 4, active = true, type = 4 },        --[[ Freezing Trap Effect --]]
        { spellId = 18647, category = "Banished", weight = 4, active = true, type = 4 },      --[[ Banish --]]
        { spellId = 605, category = "Charmed", weight = 4, active = true, type = 4 },         --[[ Mind Control --]]
      }
    },
    -- the icons on the target, focus and party frames (Modules\Units.lua); type 1 = immunity, 2 = buff
    units = {
      frames = {
        target = { enabled = true },
        focus = { enabled = true },
        party = { enabled = true },
      },
      positions = {},
      size = 36,
      alpha = 1,
      showTimer = true,
      showImmunities = true,
      showBuffs = true,
      buffsTable = {
        { spellId = 642, weight = 5, active = true, type = 1 },    --[[ Divine Shield --]]
        { spellId = 498, weight = 5, active = true, type = 1 },    --[[ Divine Protection --]]
        { spellId = 1022, weight = 5, active = true, type = 1 },   --[[ Blessing of Protection --]]
        { spellId = 45438, weight = 5, active = true, type = 1 },  --[[ Ice Block --]]
        { spellId = 31224, weight = 5, active = true, type = 1 },  --[[ Cloak of Shadows --]]
        { spellId = 19263, weight = 5, active = true, type = 1 },  --[[ Deterrence --]]

        { spellId = 1044, weight = 1, active = true, type = 2 },   --[[ Blessing of Freedom --]]
        { spellId = 23920, weight = 1, active = true, type = 2 },  --[[ Spell Reflection --]]
        { spellId = 33206, weight = 1, active = true, type = 2 },  --[[ Pain Suppression --]]
        { spellId = 5277, weight = 1, active = true, type = 2 },   --[[ Evasion --]]
        { spellId = 34471, weight = 1, active = true, type = 2 },  --[[ The Beast Within --]]
        { spellId = 18499, weight = 1, active = true, type = 2 },  --[[ Berserker Rage --]]
        { spellId = 6346, weight = 1, active = true, type = 2 },   --[[ Fear Ward --]]
      }
    }
  }
}

addon.options = {
  name = addon.addonTitle,
  handler = addon,
  type = 'group',
  args = {
    title = {
      order = 1,
      type = 'description',
      name = "Shows an alert while one of the tracked loss of control debuffs is on you, and an icon with control effects and immunities on the target, focus and party frames. Configure which debuffs are tracked and their priority under Debuffs, the unit frame icons under Unit Frames. Slash command: /loca",
    },
  },
}

function addon:OnUpdateSettings()
  addon:OnAuraEvent("player")

  debuffs:OnUpdateSettings()
  units:OnUpdateSettings()
end

function addon:OnInitialize()
  addon.eventHandler:RegisterEvent("PLAYER_ENTERING_WORLD")
  addon.eventHandler:RegisterEvent("UNIT_AURA")
  addon.eventHandler:RegisterEvent("PLAYER_AURAS_CHANGED")

  addon.db = LibStub("AceDB-3.0"):New(addonName .. "DB", addon.defaultSettings, true)
  addon.options.args.profile = LibStub("AceDBOptions-3.0"):GetOptionsTable(addon.db)

  debuffs:OnInitialize(addon.db.profile["debuffs"])
  units:OnInitialize(addon.db.profile["units"])

  addon.options.args["debuffs"] = debuffs.options
  addon.options.args["units"] = units.options

  LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, addon.options)
  LibStub("AceConfigDialog-3.0"):AddToBlizOptions(addonName, addon.addonTitle)

  addon:OnUpdateSettings()

  local function UpdateProfileRefs()
    debuffs.db = addon.db.profile["debuffs"]
    units.db = addon.db.profile["units"]

    addon:OnUpdateSettings()
  end

  addon.db.RegisterCallback(addon, "OnProfileChanged", UpdateProfileRefs)
  addon.db.RegisterCallback(addon, "OnProfileCopied", UpdateProfileRefs)
  addon.db.RegisterCallback(addon, "OnProfileReset", UpdateProfileRefs)
end

function addon:OnEvent(event, ...)
  if event == "ADDON_LOADED" and ... == addonName then
    addon:OnInitialize()
  elseif event == "UNIT_AURA" then
    addon:OnAuraEvent(...)
  elseif event == "PLAYER_AURAS_CHANGED" then
    addon:OnAuraEvent("player")
  elseif event == "PLAYER_ENTERING_WORLD" then
    addon:OnUpdateSettings()
  end
end

function addon:OnAuraEvent(unitId)
  if unitId == "player" then
    debuffs:OnDebuffsChanged()
  end

  -- the player may be the target, the focus too
  if units.db then
    units:UpdateUnit("target")
    units:UpdateUnit("focus")
    if unitId ~= "player" and unitId ~= "target" and unitId ~= "focus" then
      units:UpdateUnit(unitId)
    end
  end
end

addon.eventHandler = CreateFrame("Frame")
addon.eventHandler:SetScript("OnEvent", addon.OnEvent)
addon.eventHandler:RegisterEvent("ADDON_LOADED")

function addon:CreateDebuffs()
  debuffs = {
    NotifyUpdate = function()
      addon:OnUpdateSettings()
    end
  }

  return debuffs
end

function addon:CreateUnits()
  units = {}
  return units
end

SLASH_LOCA1 = "/loca"
SlashCmdList["LOCA"] = function()
  LibStub("AceConfigDialog-3.0"):Open(addonName)
end
