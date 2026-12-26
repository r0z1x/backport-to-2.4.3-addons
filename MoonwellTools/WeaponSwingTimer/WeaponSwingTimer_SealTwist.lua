---@diagnostic disable: undefined-global, undefined-field
--[[-----------------------------------------------------------------------------
WeaponSwingTimer_SealTwist.lua

The seal twisting bar for retribution paladins. With "Seal Twist" ticked in the
player options, the plain player bar is replaced by this one:

  * the bar takes the colour of the seal that is up; with Seal of Command or
    Righteousness alone it turns red once a new seal could no longer be followed
    by the twist, and yellow when the running global cooldown (plus lag) ends
    after the swing;
  * a white line where the twist window opens (0.4s before the swing), a red
    line one seal global cooldown earlier, a yellow line where Judgement comes
    off cooldown, a grey underlay up to the end of the running global cooldown
    and a red "dead zone" at the end of the bar as wide as the latency;
  * the active seals with their time left, to the right of the bar;
  * the twist rotation for the current weapon speed and haste, above the bar;
  * the next action guide: Seal of Command, Seal of Blood, twist, Crusader
    Strike, with HOLD / RIDE, Judgement and filler cues.

The bar logic, the rotation table and the next action engine follow SwedgeTimer
(Swedge, updated by Folktale; GPL v3), whose guide is in turn a port of the
"Ret Next Action Guide" WeakAura by Fonsas & Surveillant. Rewritten for the
2.4.3 client: no UnitAura spell ids, no cooldown by spell id, no cooldown
frames with a reversed swipe, no LibCustomGlow. The swing itself is not
tracked here, it comes from the player module (fed by the server).

Loaded LAST, after WeaponSwingTimer_MoonwellServer.lua.
-------------------------------------------------------------------------------]]

local addon_name, addon_data = ...
addon_name = addon_name or "WeaponSwingTimer"
addon_data = addon_data or _G.WeaponSwingTimer_NS or {}
_G.WeaponSwingTimer_NS = addon_data

local player = addon_data.player
if not player then return end

local tw = {}
addon_data.sealtwist = tw

local GetTime, UnitBuff, math_max, math_min, math_abs, format = GetTime, UnitBuff, math.max, math.min, math.abs, string.format

local IMAGES = "Interface\\AddOns\\MoonwellTools\\WeaponSwingTimer\\Images\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = "Fonts\\FRIZQT__.TTF"

--[[============================================================================================]]--
--[[========================================= SETTINGS =========================================]]--
--[[============================================================================================]]--

local defaults = {
    twist_width = 345,
    twist_height = 32,
    twist_icons = true,         -- active seals to the right of the bar
    twist_rotation = true,      -- rotation icons above the bar
    twist_guide = true,         -- next action guide
    twist_guide_size = 45,
    twist_guide_x = -14,        -- offset of the guide's right edge from the bar's left edge
    twist_guide_y = 0,
}
for k, v in pairs(defaults) do
    if player.default_settings[k] == nil then
        player.default_settings[k] = v
    end
end

local function S(key)
    local settings = character_player_settings
    local v = settings and settings[key]
    if v == nil then
        v = defaults[key]
    end
    return v
end

-- fixed values, the defaults of the original bar
local OUTLINE = 2
local MARKER_WIDTH = 3
local BACKPLANE_ALPHA = 0.85
local LAG_MULTIPLIER, LAG_OFFSET = 1.4, 15
local TWIST_WINDOW = 0.4
local REACTION = 0.1            -- guide: reaction time, seconds
local CS_MAX_DELAY = 1.7        -- guide: how long Crusader Strike may be delayed
local FILLER_MANA_CONSECRATION, FILLER_MANA_EXORCISM = 35, 30
local FADE_DURATION = 0.2
local CS_COOLDOWN, JUDGEMENT_COOLDOWN = 6, 8

local COLOR = {
    command = {0.14, 0.66, 0.14, 1.0},
    righteousness = {0.14, 0.66, 0.14, 1.0},
    blood = {0.86, 0.38, 0.11, 1.0},
    vengeance = {0.8, 0.5, 0.4, 1.0},
    wisdom = {0.0, 0.4, 0.7, 1.0},
    light = {0.67, 0.92, 0.859, 1.0},
    justice = {0.77, 0.31, 0.48, 1.0},
    crusader = {0.9, 0.75, 0.42, 1.0},
    cant_twist = {0.83, 0.83, 0.01, 1.0},
    warning = {1.0, 0.0, 0.0, 1.0},
    default = {0.53, 0.43, 0.53, 1.0},
    gcd = {0.48, 0.48, 0.48, 1.0},
    deadzone = {0.72, 0.05, 0.05, 0.72},
    gcd_marker = {1.0, 0.0, 0.0, 1.0},
    twist_marker = {0.9, 0.9, 0.9, 1.0},
    judgement_marker = {0.9, 0.9, 0.01, 1.0},
}
-- the order the bar colour is picked in when more than one seal is up
local COLOR_ORDER = { "command", "righteousness", "blood", "vengeance", "wisdom", "light", "justice", "crusader" }

--[[============================================================================================]]--
--[[======================================= SPELLS, 2.4.3 ======================================]]--
--[[============================================================================================]]--

local function SpellName(id, fallback)
    local name = GetSpellInfo and GetSpellInfo(id)
    if type(name) ~= "string" or name == "" then
        name = fallback
    end
    return name
end

-- rank 1 spell id of every seal: all ranks share the (localized) name
local SEALS = {
    { "command", 20375, "Seal of Command", "Interface\\Icons\\Ability_Warrior_InnerRage" },
    { "blood", 31892, "Seal of Blood", "Interface\\Icons\\Spell_Holy_SealOfBlood" },
    { "righteousness", 21084, "Seal of Righteousness", "Interface\\Icons\\Ability_ThunderBolt" },
    { "crusader", 21082, "Seal of the Crusader", "Interface\\Icons\\Spell_Holy_HolySmite" },
    { "justice", 20164, "Seal of Justice", "Interface\\Icons\\Spell_Holy_SealOfWrath" },
    { "light", 20165, "Seal of Light", "Interface\\Icons\\Spell_Holy_HealingAura" },
    { "wisdom", 20166, "Seal of Wisdom", "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
    { "vengeance", 31801, "Seal of Vengeance", "Interface\\Icons\\Spell_Holy_SealOfVengeance" },
}
local ICON = {
    cs = "Interface\\Icons\\Spell_Holy_CrusaderStrike",
    judgement = "Interface\\Icons\\Spell_Holy_RighteousFury",
    consecration = "Interface\\Icons\\Spell_Holy_InnerFire",
    exorcism = "Interface\\Icons\\Spell_Holy_Excorcism_02",
}

local names_ready = false
local seal_by_name = {}     -- localized name -> label
local seal_name = {}        -- label -> localized name
local NAME = {}             -- cs / judgement / consecration / exorcism / bloodlust / heroism

local function ResolveNames()
    if names_ready then return end
    names_ready = true
    for _, seal in ipairs(SEALS) do
        local name = SpellName(seal[2], seal[3])
        seal_by_name[name] = seal[1]
        seal_name[seal[1]] = name
        ICON[seal[1]] = seal[4]
    end
    NAME.cs = SpellName(35395, "Crusader Strike")
    NAME.judgement = SpellName(20271, "Judgement")
    NAME.consecration = SpellName(26573, "Consecration")
    NAME.exorcism = SpellName(879, "Exorcism")
    NAME.bloodlust = SpellName(2825, "Bloodlust")
    NAME.heroism = SpellName(32182, "Heroism")
end

-- The 2.4.3 cooldown call takes a spellbook slot. Slots are cached; a spell that
-- is not in the book is looked for again only every few seconds.
local book_slot, book_missing = {}, {}
local function BookSlot(name)
    if not name then return nil end
    local slot = book_slot[name]
    if slot and GetSpellName(slot, BOOKTYPE_SPELL) == name then
        return slot
    end
    book_slot[name] = nil
    local now = GetTime()
    if book_missing[name] and now - book_missing[name] < 5 then
        return nil
    end
    local i = 1
    while true do
        local n = GetSpellName(i, BOOKTYPE_SPELL)
        if not n then break end
        if n == name then
            book_slot[name] = i -- the last one is the highest rank
        end
        i = i + 1
    end
    if not book_slot[name] then
        book_missing[name] = now
    else
        book_missing[name] = nil
    end
    return book_slot[name]
end

-- start, duration of a spell's cooldown; nil if the spell is not known
local function Cooldown(name)
    local slot = BookSlot(name)
    if not slot then return nil end
    local start, duration = GetSpellCooldown(slot, BOOKTYPE_SPELL)
    return start or 0, duration or 0
end

--[[============================================================================================]]--
--[[=========================================== STATE ==========================================]]--
--[[============================================================================================]]--

tw.active_seals = {}        -- label -> true
tw.seals = {}               -- ordered: { label, icon, expires, duration, start }
tw.n_seals = 0
tw.has_bloodlust = false
tw.seen = {}                -- label -> { start, expires, duration } for seals whose time the client does not give
tw.gcd_remaining = 0
tw.gcd_duration = 0
tw.gcd_locked = false
tw.spell_gcd = 1.5
tw.gcd_unhasted = false     -- the server does not shorten the seal cooldown with haste
tw.lag_world_ms = 0
tw.lag_calibrated_ms = 0
tw.twist_impossible = false
tw.judge_remaining = 0
tw.prev_timer = 0
tw.melee_count = 0
tw.latch = {}

local function Speed()
    local speed = player.main_weapon_speed
    if not speed or speed <= 0 then
        speed = 2
    end
    return speed
end

local function Timer()
    local timer = player.main_swing_timer or 0
    if timer < 0.0001 then
        timer = 0
    end
    return timer
end

local function UpdateLag()
    local _, _, lag = GetNetStats()
    lag = lag or 0
    tw.lag_world_ms = lag
    tw.lag_calibrated_ms = lag * LAG_MULTIPLIER + LAG_OFFSET
end

local function ParseAuras()
    ResolveNames()
    local now = GetTime()
    local active, list = {}, {}
    tw.has_bloodlust = false
    for i = 1, 40 do
        local name, _, icon, _, duration, time_left = UnitBuff("player", i)
        if not name then break end
        local label = seal_by_name[name]
        if label and not active[label] then
            active[label] = true
            local entry = { label = label, icon = icon or ICON[label] }
            if type(duration) == "number" and type(time_left) == "number" and duration > 0 then
                entry.duration = duration
                entry.expires = now + time_left
                tw.seen[label] = nil
            else
                -- no times from the client: 30 seconds from the moment it was first seen
                local seen = tw.seen[label]
                if not seen then
                    seen = { start = now }
                    tw.seen[label] = seen
                end
                entry.duration = 30
                entry.expires = seen.start + 30
            end
            list[#list + 1] = entry
        elseif name == NAME.bloodlust or name == NAME.heroism then
            tw.has_bloodlust = true
        end
    end
    for label in pairs(tw.seen) do
        if not active[label] then
            tw.seen[label] = nil
        end
    end
    -- the seal one twists out of goes first
    table.sort(list, function(a, b)
        local pa = (a.label == "command" and 1) or (a.label == "righteousness" and 2) or 3
        local pb = (b.label == "command" and 1) or (b.label == "righteousness" and 2) or 3
        if pa ~= pb then return pa < pb end
        return a.label < b.label
    end)
    tw.active_seals = active
    tw.seals = list
    tw.n_seals = #list
end

local function IsTwistSealActive()
    return tw.active_seals.command or tw.active_seals.righteousness
end

local function HasJudgementSeal()
    local a = tw.active_seals
    return a.blood or a.righteousness or a.vengeance or a.justice
end

-- The seal global cooldown: 1.5s shortened by spell haste, never under 1s. While
-- one is running its real length is known; if that came out as a full 1.5s where
-- the haste says less, the server does not shorten it and 1.5s is kept.
local function CalculateSpellGCD()
    local rating = (GetCombatRatingBonus and GetCombatRatingBonus(20)) or 0
    local gcd = 1.5 * (100 / (100 + rating))
    if tw.has_bloodlust then
        gcd = gcd / 1.3
    end
    if gcd < 1 then gcd = 1 end
    if tw.gcd_locked and tw.gcd_duration >= 0.99 and tw.gcd_duration <= 1.51 then
        tw.gcd_unhasted = (tw.gcd_duration > 1.49 and gcd < 1.45)
        gcd = tw.gcd_duration
    elseif tw.gcd_unhasted then
        gcd = 1.5
    end
    tw.spell_gcd = gcd
    return gcd
end

-- Any seal in the spellbook tells the global cooldown: seals have none of their own.
local function UpdateGCD()
    ResolveNames()
    local start, duration
    for _, seal in ipairs(SEALS) do
        start, duration = Cooldown(seal_name[seal[1]])
        if start then break end
    end
    local was_locked = tw.gcd_locked
    if start and start > 0 and duration and duration > 0 and duration <= 1.51 then
        local remaining = start + duration - GetTime()
        if remaining > 0 then
            tw.gcd_locked = true
            tw.gcd_remaining = remaining
            tw.gcd_duration = duration
            if not was_locked then
                UpdateLag()
            end
            return
        end
    end
    tw.gcd_locked = false
    tw.gcd_remaining = 0
end

local function TwistWindowTime()
    return TWIST_WINDOW
end

-- how long before the swing the red line stands: one seal cooldown plus lag padding
local function GCDTimeBeforeSwing()
    return tw.spell_gcd + tw.lag_calibrated_ms * 0.65 * 0.001
end

-- The running global cooldown, lag included, ends after the swing: the twist for
-- this swing cannot be made.
local function CheckImpossibleTwist()
    local speed, timer = Speed(), Timer()
    local gcd_with_lag = tw.gcd_remaining + tw.lag_calibrated_ms * 0.001
    local gcd_ends = (speed - timer) + gcd_with_lag
    if tw.gcd_locked and gcd_ends > speed and timer > TwistWindowTime() then
        tw.twist_impossible = true
    else
        tw.twist_impossible = false
    end
end

-- Remaining cooldown of an ability. While the global cooldown runs the client
-- reports that one instead of a shorter own cooldown, so the end of the last real
-- cooldown is remembered under latch_key.
local function AbilityRemaining(name, latch_key)
    local now = GetTime()
    local start, duration = Cooldown(name)
    if not start then
        return nil
    end
    if start == 0 or duration == 0 then
        return 0
    end
    if duration > 1.51 then
        if latch_key then
            tw.latch[latch_key] = start + duration
        end
        return math_max(start + duration - now, 0)
    end
    if not latch_key then
        return 0
    end
    local remaining = (tw.latch[latch_key] or 0) - now
    if remaining <= 0 then
        return 0
    end
    return math_min(remaining, start + duration - now)
end

--[[============================================================================================]]--
--[[========================================= ROTATION =========================================]]--
--[[============================================================================================]]--

local SEQUENCES = {
    ["1/2"] = {"cs", "twist"},
    ["2/3"] = {"cs", "twist", "twist"},
    ["2/2/5"] = {"cs", "twist", "cs_late", "blood_auto", "twist"},
    ["2/4"] = {"cs", "twist", "blood_auto", "twist"},
    ["1/3"] = {"cs", "blood_auto", "twist"},
    ["2/5_blood"] = {"cs", "blood_auto", "twist", "blood_auto", "twist"},
    ["2/5_command"] = {"cs", "cmd_auto", "twist", "cmd_auto", "twist"},
    ["2007"] = {"blood_auto", "cs"},
}
local ROTATION_NAMES = {
    ["2/5_blood"] = "2/5 Blood",
    ["2/5_command"] = "2/5 Command",
}

tw.rotation = nil
tw.rotation_step = 1
tw.cs_prev_remaining = 0

local function CalculateRotation()
    local speed = UnitAttackSpeed("player") or 3.0
    local gcd = tw.spell_gcd
    if gcd > 1.5 then gcd = 1.5 elseif gcd < 1.0 then gcd = 1.0 end
    local haste = 1.5 - gcd
    if speed > 2.6 then
        return "1/2"
    elseif speed >= math_max(1.9, 2 * gcd - 0.35) and haste > 0.1 then
        return "2/3"
    elseif speed >= 2.4 or (speed >= 2.3 and haste > 0.05) then
        return "2/2/5"
    elseif speed >= math_max(1.5, 1.5 * gcd + 0.05) and haste > 0.1 then
        return "2/4"
    elseif speed >= 1.9 then
        return "1/3"
    elseif speed >= (gcd + 0.07) then
        return "2/5_blood"
    elseif speed > 1.0 then
        return "2/5_command"
    elseif speed >= 0.01 then
        return "2007"
    end
    return nil
end

local function CurrentAction()
    local sequence = SEQUENCES[tw.rotation]
    if not sequence then return nil end
    if tw.rotation_step < 1 or tw.rotation_step > #sequence then
        tw.rotation_step = 1
    end
    return sequence[tw.rotation_step]
end

local function AdvanceStep()
    local sequence = SEQUENCES[tw.rotation]
    if not sequence then return end
    tw.rotation_step = tw.rotation_step + 1
    if tw.rotation_step > #sequence then
        tw.rotation_step = 1
    end
end

-- The steps move on what actually happened: Crusader Strike cast, a swing with
-- two seals up (a twist), a swing with one seal up (an auto attack).
local function OnCrusaderStrike()
    local action = CurrentAction()
    if action == "cs" or action == "cs_late" then
        AdvanceStep()
    else
        local sequence = SEQUENCES[tw.rotation]
        tw.rotation_step = (sequence and #sequence >= 2) and 2 or 1
    end
end

local function OnSwing(twisted)
    local action = CurrentAction()
    if twisted then
        if action == "twist" then
            AdvanceStep()
        end
    elseif action == "blood_auto" or action == "cmd_auto" then
        AdvanceStep()
    end
end

local function UpdateRotation()
    local rotation = CalculateRotation()
    if rotation ~= tw.rotation then
        tw.rotation = rotation
        tw.rotation_step = 1
    end
end

--[[============================================================================================]]--
--[[==================================== NEXT ACTION ENGINE ====================================]]--
--[[============================================================================================]]--

local EXORCISM_TARGET_TYPES = {
    ["Undead"] = true, ["Demon"] = true,
    ["Untoter"] = true, ["Dämon"] = true,
    ["Mort-vivant"] = true, ["Démon"] = true,
    ["No-muerto"] = true, ["Demonio"] = true,
    ["Нежить"] = true, ["Демон"] = true,
    ["언데드"] = true, ["악마"] = true,
    ["亡灵"] = true, ["恶魔"] = true,
    ["不死族"] = true, ["惡魔"] = true,
}

local guide = {
    action = "sob",     -- "soc" | "sob" | "twist" | "cs"
    hold = false,
    riding = false,
    judge_call = false,
    filler_kind = nil,
    idle = true,
    waiting_judgement = false,
    cs_remaining = 0,
    judge_remaining = 0,
}
tw.guide = guide

local function SealRemaining(label)
    local now = GetTime()
    for _, seal in ipairs(tw.seals) do
        if seal.label == label then
            return seal.expires - now
        end
    end
    return nil
end

-- Blood wins while both seals are up: after the twist the next step is Command
-- again. Command counts only with more than a second left.
local function GuideSeal()
    if tw.active_seals.blood then
        return "sob"
    end
    if tw.active_seals.command then
        local remaining = SealRemaining("command")
        if remaining == nil or remaining > 1 then
            return "soc"
        end
    end
    return "none"
end

local function ComputeGuide()
    local speed = Speed()
    local swing_remaining = Timer()
    local G = tw.spell_gcd
    local gcd_remaining = tw.gcd_locked and tw.gcd_remaining or 0
    local twist_window = TwistWindowTime()
    local reaction = REACTION

    -- seconds from now to each landmark; "div" is the last moment a seal cooldown
    -- can start and still be over before the twist window opens
    local rel_swing = swing_remaining - reaction / 2
    local rel_div = swing_remaining - twist_window - G - reaction / 2
    local rel_gap = swing_remaining - twist_window - reaction / 4
    local rel_div2 = swing_remaining + speed - twist_window - G
    local rel_gap2 = swing_remaining + speed - twist_window
    local prediction_land = gcd_remaining + G

    local cs_remaining = AbilityRemaining(NAME.cs, "cs")
    if cs_remaining == nil then
        cs_remaining = 999 -- no Crusader Strike talent: never recommend it
    end
    local judge_remaining = AbilityRemaining(NAME.judgement) or 0
    local seal = GuideSeal()

    local action = guide.action
    local hold, filler, riding = false, false, false
    local prediction_hold = 10

    local function where_is_swing_at()
        if rel_div < 0 and rel_gap < 0 and rel_swing < 0 then
            return "swing ready"
        elseif rel_div > 0 then
            return "before div"
        elseif rel_gap < 0 then
            return "in twist"
        elseif rel_swing > 0 then
            return "after div"
        else
            return "swing ready"
        end
    end

    if seal == "sob" then
        -- Blood is up: either a twist for THIS swing still fits (reseal Command)
        -- or the swing lands as a blood auto attack (ride it)
        action = "soc"
        local reseal_deadline = GCDTimeBeforeSwing() + reaction
        if (swing_remaining - gcd_remaining) > reseal_deadline then
            prediction_hold = reaction + math_max(rel_gap, 0)
        elseif rel_gap > 0 then
            hold = true
            riding = true
            filler = true
            prediction_hold = reaction + math_max(prediction_land, rel_gap2)
        else
            prediction_hold = reaction + rel_gap2
        end
    elseif gcd_remaining > 0 then
        -- global cooldown busy: when does it free, relative to the swing landmarks
        local check = gcd_remaining
        if rel_div >= check then
            if seal ~= "soc" then
                action = "soc"
                prediction_hold = reaction + rel_gap
            else
                action = "twist"
                hold = true
                filler = true
                prediction_hold = reaction + rel_gap
            end
        elseif check > rel_gap and check < rel_swing then
            if seal == "soc" then
                action = "twist"
                prediction_hold = -1
            else
                if cs_remaining <= check + G then action = "soc" else action = "sob" end
                prediction_hold = reaction + gcd_remaining
            end
        elseif check < rel_gap then
            if seal == "soc" then
                action = "twist"
                hold = true
                prediction_hold = reaction + rel_gap
            else
                if cs_remaining <= check + G then action = "soc" else action = "sob" end
                prediction_hold = reaction + gcd_remaining
            end
        elseif rel_div2 >= check then
            if seal ~= "soc" then
                action = "soc"
                prediction_hold = reaction + math_max(prediction_land, rel_gap2)
            else
                action = "twist"
                hold = true
                filler = true
                prediction_hold = reaction + math_max(prediction_land, rel_gap2)
            end
        else
            if seal == "soc" then
                action = "twist"
                hold = true
                prediction_hold = reaction + math_max(prediction_land, rel_gap2)
            else
                action = "soc"
                prediction_hold = reaction + gcd_remaining
            end
        end
    else
        -- global cooldown ready: where is the swing right now
        local at = where_is_swing_at()
        if at == "before div" or at == "swing ready" then
            if seal ~= "soc" then
                action = "soc"
                prediction_hold = reaction + rel_gap
            else
                action = "twist"
                hold = true
                filler = true
                prediction_hold = reaction + rel_gap
            end
        elseif at == "in twist" then
            if seal == "soc" then
                action = "twist"
                prediction_hold = -1
            else
                if cs_remaining <= G then action = "soc" else action = "sob" end
                prediction_hold = 0
            end
        elseif at == "after div" then
            if seal == "soc" then
                action = "twist"
                hold = true
                prediction_hold = reaction + rel_gap
            else
                if cs_remaining <= G then action = "soc" else action = "sob" end
                prediction_hold = 0
            end
        end
    end

    if prediction_hold < 0 then
        prediction_hold = 0
    end

    -- no filler if Crusader Strike is back before the current cooldown would end
    if filler and (cs_remaining + 0.05) < G then
        filler = false
    end

    -- Crusader Strike override: delaying it any longer would go over the budget
    local cs_delay_max = CS_MAX_DELAY
    if action == "twist" then
        cs_delay_max = cs_delay_max + 0.1
    end
    local cs_when = prediction_hold + G + reaction
    local cs_delay = cs_remaining - cs_when + cs_delay_max
    if cs_delay <= 0 then
        action = "cs"
        hold = false
        riding = false
        if gcd_remaining <= 0 then
            if cs_remaining > 0.1 then hold = true end
        else
            if cs_remaining + 0.1 > gcd_remaining then hold = true end
        end
    end

    -- filler (Consecration / Exorcism) when the rotation has room for one
    local filler_kind = nil
    if filler and speed > 2.2 and tw.melee_count > 2 then
        local candidate = nil
        local mana_max = UnitManaMax("player")
        local mana_pct = 0
        if mana_max and mana_max > 0 then
            mana_pct = UnitMana("player") / mana_max * 100
        end
        local creature_type = UnitExists("target") and UnitCreatureType("target") or nil
        if creature_type and EXORCISM_TARGET_TYPES[creature_type] then
            if mana_pct > FILLER_MANA_EXORCISM then candidate = "exorcism" end
        else
            if mana_pct > FILLER_MANA_CONSECRATION then candidate = "consecration" end
        end
        if candidate then
            local remaining = AbilityRemaining(NAME[candidate])
            if remaining and remaining <= gcd_remaining then
                filler_kind = candidate
            end
        end
    end

    -- Judgement cue: judge the Seal of Blood before going back to Command. Not
    -- while riding: judging would eat the seal and the blood auto attack with it.
    local judge_call = false
    if action == "soc" and seal == "sob" and not riding then
        local a_rel
        if where_is_swing_at() == "before div" then
            a_rel = rel_div
        else
            a_rel = rel_div2
        end
        if judge_remaining < a_rel then
            judge_call = true
            if judge_remaining > 0 and speed > 2.3 then
                if not hold then
                    hold = true
                    guide.waiting_judgement = true
                end
            elseif guide.waiting_judgement then
                hold = false
                guide.waiting_judgement = false
            end
        end
    else
        guide.waiting_judgement = false
    end

    guide.action = action
    guide.hold = hold
    guide.riding = riding
    guide.judge_call = judge_call
    guide.filler_kind = filler_kind
    guide.cs_remaining = cs_remaining
    guide.judge_remaining = judge_remaining
end

--[[============================================================================================]]--
--[[========================================== FRAMES ==========================================]]--
--[[============================================================================================]]--

local function SolidTexture(parent, layer, color)
    local t = parent:CreateTexture(nil, layer)
    t:SetTexture(WHITE)
    if color then
        t:SetVertexColor(color[1], color[2], color[3], color[4])
    end
    return t
end

local function NewText(parent, size, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, flags or "OUTLINE")
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    fs:SetTextColor(1, 1, 1, 1)
    return fs
end

-- An icon with a black edge, an optional dark cover that shows a cooldown and an
-- optional additive glow. Used by the seal icons, the rotation and the guide.
local function NewIcon(parent, name, texture)
    local icon = CreateFrame("Frame", name, parent)
    icon.edge = SolidTexture(icon, "BACKGROUND", {0, 0, 0, 1})
    icon.edge:SetPoint("TOPLEFT", -1, 1)
    icon.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints(icon)
    icon.texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    if texture then
        icon.texture:SetTexture(texture)
    end
    icon.cover = SolidTexture(icon, "OVERLAY", {0, 0, 0, 0.6})
    icon.cover:SetPoint("TOPLEFT", 0, 0)
    icon.cover:SetPoint("TOPRIGHT", 0, 0)
    icon.cover:Hide()
    return icon
end

-- fraction 0..1 of the icon covered, from the top down
local function SetCover(icon, fraction)
    if fraction and fraction > 0.001 then
        if fraction > 1 then fraction = 1 end
        icon.cover:SetHeight(math_max(icon:GetHeight() * fraction, 0.001))
        icon.cover:Show()
    else
        icon.cover:Hide()
    end
end

local function AddGlow(icon)
    icon.glow = icon:CreateTexture(nil, "OVERLAY")
    icon.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    icon.glow:SetBlendMode("ADD")
    icon.glow:SetPoint("CENTER", 0, 0)
    icon.glow:SetVertexColor(1, 1, 0, 0.8)
    icon.glow:Hide()
end

local fades = {}
local function RegisterFade(frame, instant)
    local el = { frame = frame, current = 0, target = 0, instant = instant }
    fades[#fades + 1] = el
    frame:SetAlpha(0)
    return el
end

local function SetFade(el, target)
    el.target = target
    if el.instant and el.current ~= target then
        el.current = target
        el.frame:SetAlpha(target)
    end
end

local function AnimateFades(elapsed)
    local step = elapsed / FADE_DURATION
    for i = 1, #fades do
        local el = fades[i]
        if el.current ~= el.target then
            if el.current < el.target then
                el.current = math_min(el.target, el.current + step)
            else
                el.current = math_max(el.target, el.current - step)
            end
            el.frame:SetAlpha(el.current)
        end
    end
end

local function OnBarDragStart()
    if not character_player_settings.is_locked then
        tw.frame:StartMoving()
    end
end

-- the bar shares its place with the plain player bar
local function OnBarDragStop()
    local frame = tw.frame
    local settings = character_player_settings
    frame:StopMovingOrSizing()
    local point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset and y_offset then
        if x_offset < 20 and x_offset > -20 then
            x_offset = 0
        end
        settings.point = point
        settings.rel_point = rel_point
        settings.x_offset = addon_data.utils.SimpleRound(x_offset, 1)
        settings.y_offset = addon_data.utils.SimpleRound(y_offset, 1)
    end
    player.UpdateVisualsOnSettingsChange()
    if player.UpdateConfigPanelValues and player.config_frame then
        player.UpdateConfigPanelValues()
    end
end

local function OnGuideDragStart()
    if not character_player_settings.is_locked then
        tw.guide_frame:StartMoving()
    end
end

-- the guide is kept as an offset from the left end of the bar
local function OnGuideDragStop()
    local gf, frame = tw.guide_frame, tw.frame
    local settings = character_player_settings
    gf:StopMovingOrSizing()
    local right = gf:GetRight()
    local _, cy = gf:GetCenter()
    local _, fy = frame:GetCenter()
    if right and frame:GetLeft() and cy and fy then
        settings.twist_guide_x = addon_data.utils.SimpleRound(right - frame:GetLeft(), 1)
        settings.twist_guide_y = addon_data.utils.SimpleRound(cy - fy, 1)
    end
    player.UpdateVisualsOnSettingsChange()
end

local function CreateFrames()
    if tw.frame then return end
    ResolveNames()

    local frame = CreateFrame("Frame", addon_name .. "SealTwistFrame", UIParent)
    tw.frame = frame
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", OnBarDragStart)
    frame:SetScript("OnDragStop", OnBarDragStop)

    -- dark backplane with a 2 pixel outline
    frame.backplane = CreateFrame("Frame", addon_name .. "SealTwistBackdrop", frame)
    frame.backplane:SetPoint("TOPLEFT", -OUTLINE, OUTLINE)
    frame.backplane:SetPoint("BOTTOMRIGHT", OUTLINE, -OUTLINE)
    frame.backplane:SetFrameStrata("BACKGROUND")
    frame.backplane.bg = SolidTexture(frame.backplane, "BACKGROUND", {0, 0, 0, BACKPLANE_ALPHA})
    frame.backplane.bg:SetAllPoints(frame.backplane)

    -- from the bottom up: global cooldown underlay, dead zone, the swing bar, the lines
    frame.gcd_bar = SolidTexture(frame, "BACKGROUND", COLOR.gcd)
    frame.gcd_bar:SetPoint("TOPLEFT", 0, 0)
    frame.gcd_bar:Hide()
    frame.deadzone = SolidTexture(frame, "BORDER", COLOR.deadzone)
    frame.deadzone:SetPoint("TOPRIGHT", 0, 0)
    frame.bar = SolidTexture(frame, "ARTWORK", COLOR.default)
    frame.bar:SetPoint("TOPLEFT", 0, 0)
    frame.twist_line = SolidTexture(frame, "OVERLAY", COLOR.twist_marker)
    frame.twist_line:SetWidth(MARKER_WIDTH)
    frame.gcd1_line = SolidTexture(frame, "OVERLAY", COLOR.gcd_marker)
    frame.gcd1_line:SetWidth(MARKER_WIDTH)
    frame.judgement_line = SolidTexture(frame, "OVERLAY", COLOR.judgement_marker)
    frame.judgement_line:SetWidth(MARKER_WIDTH)
    frame.twist_line:Hide()
    frame.gcd1_line:Hide()
    frame.judgement_line:Hide()

    -- texts on a frame of their own, above the lines
    frame.text_holder = CreateFrame("Frame", nil, frame)
    frame.text_holder:SetAllPoints(frame)
    frame.left_text = NewText(frame.text_holder, 16)
    frame.left_text:SetPoint("LEFT", 4, 0)
    frame.left_text:SetJustifyH("LEFT")
    frame.right_text = NewText(frame.text_holder, 16)
    frame.right_text:SetPoint("RIGHT", -4, 0)
    frame.right_text:SetJustifyH("RIGHT")

    -- active seals, to the right of the bar
    local icons = CreateFrame("Frame", addon_name .. "SealTwistIcons", frame)
    tw.icon_frame = icons
    icons.slot = {}
    for i = 1, 2 do
        local icon = NewIcon(icons, addon_name .. "SealTwistSeal" .. i)
        icon.text_holder = CreateFrame("Frame", nil, icon)
        icon.text_holder:SetAllPoints(icon)
        icon.text = NewText(icon.text_holder, 16, "THICKOUTLINE")
        icon.text:SetPoint("CENTER", 0, 0)
        icon:Hide()
        icons.slot[i] = icon
    end

    -- rotation, above the bar
    local rot = CreateFrame("Frame", addon_name .. "SealTwistRotation", frame)
    tw.rotation_frame = rot
    rot.text = NewText(rot, 12)
    rot.text:SetTextColor(1, 0.82, 0)
    rot.text:SetPoint("BOTTOM", rot, "TOP", 0, 2)
    rot.icons = {}
    for i = 1, 5 do
        local icon = NewIcon(rot, addon_name .. "SealTwistRotation" .. i)
        -- a twist is drawn as two halves: Command on the left, Blood on the right
        icon.twist_left = icon:CreateTexture(nil, "ARTWORK")
        icon.twist_left:SetPoint("TOPLEFT", 0, 0)
        icon.twist_left:SetPoint("BOTTOMLEFT", 0, 0)
        icon.twist_left:SetTexCoord(0.07, 0.5, 0.07, 0.93)
        icon.twist_left:SetTexture(ICON.command)
        icon.twist_right = icon:CreateTexture(nil, "ARTWORK")
        icon.twist_right:SetPoint("TOPRIGHT", 0, 0)
        icon.twist_right:SetPoint("BOTTOMRIGHT", 0, 0)
        icon.twist_right:SetTexCoord(0.5, 0.93, 0.07, 0.93)
        icon.twist_right:SetTexture(ICON.blood)
        AddGlow(icon)
        icon:Hide()
        rot.icons[i] = icon
    end

    -- next action guide: everything stacked on one spot and cross-faded
    local gf = CreateFrame("Frame", addon_name .. "SealTwistGuide", frame)
    tw.guide_frame = gf
    gf:SetMovable(true)
    gf:RegisterForDrag("LeftButton")
    gf:SetScript("OnDragStart", OnGuideDragStart)
    gf:SetScript("OnDragStop", OnGuideDragStop)
    local level = gf:GetFrameLevel()
    local function GuideIcon(key, texture, lvl)
        local icon = NewIcon(gf, addon_name .. "SealTwistGuide" .. key, texture)
        icon:SetAllPoints(gf)
        icon:SetFrameLevel(level + lvl)
        icon.fade = RegisterFade(icon)
        gf[key] = icon
        return icon
    end
    GuideIcon("icon_cs", ICON.cs, 1)
    GuideIcon("icon_command", ICON.command, 2)
    GuideIcon("icon_blood", ICON.blood, 3)
    local twist = GuideIcon("icon_twist", ICON.command, 4)
    twist.right = twist:CreateTexture(nil, "OVERLAY")
    twist.right:SetPoint("TOPRIGHT", 0, 0)
    twist.right:SetPoint("BOTTOMRIGHT", 0, 0)
    twist.right:SetTexCoord(0.5, 0.93, 0.07, 0.93)
    twist.right:SetTexture(ICON.blood)
    -- the Judgement cue: a small glowing icon in the lower left corner
    local judge = NewIcon(gf, addon_name .. "SealTwistGuideJudge", ICON.judgement)
    judge:SetFrameLevel(level + 5)
    judge:SetPoint("CENTER", gf, "CENTER", -9, -10)
    AddGlow(judge)
    judge.glow:Show()
    judge.fade = RegisterFade(judge)
    gf.icon_judge = judge
    -- HOLD / RIDE: a translucent dark circle over the recommended action
    local hold = CreateFrame("Frame", nil, gf)
    hold:SetFrameLevel(level + 6)
    hold:SetPoint("CENTER", gf, "CENTER", 0, 0)
    hold.circle = hold:CreateTexture(nil, "ARTWORK")
    hold.circle:SetAllPoints(hold)
    hold.circle:SetTexture(IMAGES .. "circle_smooth")
    hold.circle:SetVertexColor(0.090, 0.067, 0.039, 0.45)
    hold.text = NewText(hold, 12)
    hold.text:SetPoint("CENTER", 0, 0)
    hold.text:SetText("HOLD")
    hold.fade = RegisterFade(hold, true)
    gf.hold = hold
    for i, key in ipairs({ "filler_consec", "filler_exo" }) do
        local icon = GuideIcon(key, i == 1 and ICON.consecration or ICON.exorcism, 6 + i)
        icon.label = NewText(icon, 10)
        icon.label:SetPoint("CENTER", 0, 0)
        icon.label:SetText("FILLER")
    end
    gf.label = NewText(gf, 8)
    gf.label:SetPoint("BOTTOM", gf, "TOP", 0, 3)
    gf.label:SetText("Next action:")
    gf.rotation_text = NewText(gf, 12)
    gf.rotation_text:SetPoint("TOP", gf, "BOTTOM", 0, -3)
    gf:Hide()

    frame:Hide()
end

--[[============================================================================================]]--
--[[========================================== LAYOUT ==========================================]]--
--[[============================================================================================]]--

tw.IsActive = function()
    local settings = character_player_settings
    return settings and settings.enabled and settings.seal_twist and player.class == "PALADIN" and true or false
end

local function ApplyLayout()
    local settings = character_player_settings
    local frame = tw.frame
    local W, H = S("twist_width"), S("twist_height")
    frame:ClearAllPoints()
    frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)
    frame:SetWidth(W)
    frame:SetHeight(H)
    frame:EnableMouse(not settings.is_locked)
    frame.bar:SetHeight(H)
    frame.gcd_bar:SetHeight(H)
    frame.deadzone:SetHeight(H)
    frame.twist_line:SetHeight(H)
    frame.gcd1_line:SetHeight(H)
    frame.judgement_line:SetHeight(H)
    local font_size = math_max(math_min(math.floor(H / 2), 16), 8)
    frame.left_text:SetFont(FONT, font_size, "OUTLINE")
    frame.right_text:SetFont(FONT, font_size, "OUTLINE")

    -- seal icons: as tall as the bar with its outline
    local size = H + 2 * OUTLINE
    local icons = tw.icon_frame
    icons:ClearAllPoints()
    icons:SetPoint("LEFT", frame, "RIGHT", 5 + OUTLINE, 0)
    icons:SetWidth(size * 2 + 2)
    icons:SetHeight(size)
    for i = 1, 2 do
        local icon = icons.slot[i]
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", icons, "TOPLEFT", (i - 1) * (size + 2), 0)
        icon:SetWidth(size)
        icon:SetHeight(size)
        icon.text:SetFont(FONT, math_max(math.floor(size / 2.2), 8), "THICKOUTLINE")
    end

    local rot = tw.rotation_frame
    local rsize, rspacing = 32, 4
    rot:ClearAllPoints()
    rot:SetPoint("BOTTOM", frame, "TOP", 0, 8 + OUTLINE)
    rot:SetWidth(rsize * 5 + rspacing * 4)
    rot:SetHeight(rsize)
    for _, icon in ipairs(rot.icons) do
        icon:SetWidth(rsize)
        icon:SetHeight(rsize)
        icon.twist_left:SetWidth(rsize / 2)
        icon.twist_right:SetWidth(rsize / 2)
        icon.glow:SetWidth(rsize * 1.7)
        icon.glow:SetHeight(rsize * 1.7)
    end

    local gf = tw.guide_frame
    local gsize = S("twist_guide_size")
    gf:ClearAllPoints()
    gf:SetPoint("RIGHT", frame, "LEFT", S("twist_guide_x"), S("twist_guide_y"))
    gf:SetWidth(gsize)
    gf:SetHeight(gsize)
    gf:EnableMouse(not settings.is_locked)
    gf.icon_twist.right:SetWidth(gsize / 2)
    gf.icon_judge:SetWidth(gsize / 2)
    gf.icon_judge:SetHeight(gsize / 2)
    gf.icon_judge.glow:SetWidth(gsize * 0.85)
    gf.icon_judge.glow:SetHeight(gsize * 0.85)
    gf.hold:SetWidth(gsize * 0.9)
    gf.hold:SetHeight(gsize * 0.9)
end

tw.Apply = function()
    if not player.frame then return end
    local active = tw.IsActive()
    if not active then
        if tw.frame then
            tw.frame:Hide()
        end
        return
    end
    CreateFrames()
    ApplyLayout()
    player.frame:Hide()
    tw.frame:Show()
end

--[[============================================================================================]]--
--[[========================================== DRAWING =========================================]]--
--[[============================================================================================]]--

local function SetBarColor(color)
    tw.frame.bar:SetVertexColor(color[1], color[2], color[3], color[4])
end

local function DrawBar()
    local frame = tw.frame
    local W = S("twist_width")
    local speed, timer = Speed(), Timer()
    local progress = math_max(0, math_min(1, 1 - (timer / speed)))

    frame.bar:SetWidth(math_max(W * progress, 0.001))
    frame.deadzone:SetWidth(math_max(math_min((tw.lag_world_ms / 1000) / speed, 1) * W, 0.001))
    frame.left_text:SetText(format("%.1f", speed))
    frame.right_text:SetText(format("%.1f", timer))

    -- global cooldown underlay: up to where on this swing the cooldown ends
    if tw.gcd_locked then
        local ends = math_min((speed - timer) + tw.gcd_remaining, speed)
        frame.gcd_bar:SetWidth(math_max(ends / speed * W, 0.001))
        frame.gcd_bar:Show()
    else
        frame.gcd_bar:Hide()
    end

    -- the lines; none of them on a finished swing
    local twist_time = TwistWindowTime()
    local gcd_time = GCDTimeBeforeSwing()
    if timer == 0 then
        frame.twist_line:Hide()
        frame.gcd1_line:Hide()
    else
        if IsTwistSealActive() then
            frame.twist_line:ClearAllPoints()
            frame.twist_line:SetPoint("TOPLEFT", (1 - twist_time / speed) * W, 0)
            frame.twist_line:Show()
        else
            frame.twist_line:Hide()
        end
        local offset = (1 - gcd_time / speed) * W
        if offset >= 0 and offset <= W then
            frame.gcd1_line:ClearAllPoints()
            frame.gcd1_line:SetPoint("TOPLEFT", offset, 0)
            frame.gcd1_line:Show()
        else
            frame.gcd1_line:Hide()
        end
    end

    -- Judgement comes off cooldown during this swing
    local judge = tw.judge_remaining
    if judge > 0 and timer > 0 and judge < timer and HasJudgementSeal() then
        frame.judgement_line:ClearAllPoints()
        frame.judgement_line:SetPoint("TOPLEFT", ((judge + (speed - timer)) / speed) * W, 0)
        frame.judgement_line:Show()
    else
        frame.judgement_line:Hide()
    end

    -- colour: by seal, and by the moment while a seal to twist out of is up alone
    local color = COLOR.default
    for _, label in ipairs(COLOR_ORDER) do
        if tw.active_seals[label] then
            color = COLOR[label]
            break
        end
    end
    if IsTwistSealActive() and tw.n_seals == 1 then
        if tw.twist_impossible then
            color = COLOR.cant_twist
        elseif timer >= twist_time and timer <= gcd_time then
            -- a new seal now could not be followed by the twist on this swing
            color = COLOR.warning
        end
    end
    SetBarColor(color)
end

local function DrawSealIcons()
    local icons = tw.icon_frame
    if not S("twist_icons") then
        icons:Hide()
        return
    end
    icons:Show()
    local now = GetTime()
    for i = 1, 2 do
        local icon, seal = icons.slot[i], tw.seals[i]
        if seal then
            icon.texture:SetTexture(seal.icon)
            local remaining = seal.expires - now
            if remaining > 0 then
                icon.text:SetText(format("%d", math.floor(remaining)))
                -- darkens from the top down as the seal runs out
                SetCover(icon, 1 - remaining / seal.duration)
            else
                icon.text:SetText("")
                SetCover(icon, 0)
            end
            icon:Show()
        else
            icon:Hide()
        end
    end
end

local function DrawRotation()
    local rot = tw.rotation_frame
    local sequence = SEQUENCES[tw.rotation]
    if not S("twist_rotation") or not sequence then
        rot:Hide()
        return
    end
    rot:Show()
    rot.text:SetText(ROTATION_NAMES[tw.rotation] or tw.rotation)
    local size, spacing = 32, 4
    local n = #sequence
    local start_x = -((size * n) + spacing * (n - 1)) / 2 + size / 2
    local cs_ready = (guide.cs_remaining or 0) <= 0
    for i, icon in ipairs(rot.icons) do
        local action = sequence[i]
        if action then
            icon:ClearAllPoints()
            icon:SetPoint("CENTER", rot, "CENTER", start_x + (i - 1) * (size + spacing), 0)
            if action == "twist" then
                icon.texture:Hide()
                icon.twist_left:Show()
                icon.twist_right:Show()
            else
                icon.twist_left:Hide()
                icon.twist_right:Hide()
                if action == "cs" or action == "cs_late" then
                    icon.texture:SetTexture(ICON.cs)
                elseif action == "blood_auto" then
                    icon.texture:SetTexture(ICON.blood)
                else
                    icon.texture:SetTexture(ICON.command)
                end
                icon.texture:Show()
            end
            local current = (i == tw.rotation_step)
            local shade = current and 1 or 0.6
            icon.texture:SetVertexColor(shade, shade, shade, 1)
            icon.twist_left:SetVertexColor(shade, shade, shade, 1)
            icon.twist_right:SetVertexColor(shade, shade, shade, 1)
            if current then
                if (action == "cs" or action == "cs_late") and cs_ready then
                    icon.glow:SetVertexColor(0, 1, 0, 0.9)
                else
                    icon.glow:SetVertexColor(1, 1, 0, 0.8)
                end
                icon.glow:Show()
            else
                icon.glow:Hide()
            end
            icon:Show()
        else
            icon:Hide()
        end
    end
end

local function DrawGuide()
    local gf = tw.guide_frame
    -- shown in combat; out of combat only while the bars are unlocked, to place it
    local show = S("twist_guide") and (addon_data.core.in_combat or not character_player_settings.is_locked)
    if not show then
        gf:Hide()
        return
    end
    gf:Show()
    local cs, command, blood, twist, judge, hold, consec, exo = 0, 0, 0, 0, 0, 0, 0, 0
    if guide.idle then
        blood = 0.5
    else
        local action = guide.action
        if guide.riding then
            blood = 1
        elseif action == "cs" then
            cs = 1
        elseif action == "soc" then
            command = 1
        elseif action == "twist" then
            twist = 1
        else
            blood = 1
        end
        if guide.hold then
            hold = 1
            gf.hold.text:SetText(guide.riding and "RIDE" or "HOLD")
        end
        if guide.filler_kind == "exorcism" then
            exo = 1
        elseif guide.filler_kind then
            consec = 1
        end
        if guide.judge_call and consec == 0 and exo == 0 then
            judge = 1
        end
    end
    SetFade(gf.icon_cs.fade, cs)
    SetFade(gf.icon_command.fade, command)
    SetFade(gf.icon_blood.fade, blood)
    SetFade(gf.icon_twist.fade, twist)
    SetFade(gf.icon_judge.fade, judge)
    SetFade(gf.hold.fade, hold)
    SetFade(gf.filler_consec.fade, consec)
    SetFade(gf.filler_exo.fade, exo)
    -- how much of the cooldown is still to run
    SetCover(gf.icon_cs, cs > 0 and (guide.cs_remaining or 0) < 900 and (guide.cs_remaining or 0) / CS_COOLDOWN or 0)
    SetCover(gf.icon_judge, judge > 0 and (guide.judge_remaining or 0) / JUDGEMENT_COOLDOWN or 0)
    if tw.rotation then
        gf.rotation_text:SetText(ROTATION_NAMES[tw.rotation] or tw.rotation)
    else
        gf.rotation_text:SetText("")
    end
end

--[[============================================================================================]]--
--[[========================================== UPDATE ==========================================]]--
--[[============================================================================================]]--

local last_update, aura_counter, engine_counter = nil, 1, 1

tw.OnUpdate = function()
    local now = GetTime()
    local elapsed = last_update and (now - last_update) or 0
    last_update = now
    if elapsed > 0.5 then elapsed = 0.5 end

    aura_counter = aura_counter + elapsed
    if aura_counter > 0.05 then
        aura_counter = 0
        ParseAuras()
    end
    UpdateGCD()
    CalculateSpellGCD()
    CheckImpossibleTwist()
    tw.judge_remaining = AbilityRemaining(NAME.judgement) or 0

    -- a swing landed: the timer jumped back up
    local timer = Timer()
    if timer > tw.prev_timer + 0.2 then
        ParseAuras()
        tw.twist_impossible = false
        if addon_data.core.in_combat then
            tw.melee_count = tw.melee_count + 1
        end
        OnSwing(tw.n_seals == 2)
    end
    tw.prev_timer = timer

    -- Crusader Strike was cast: its cooldown jumped up
    local cs_remaining = AbilityRemaining(NAME.cs, "cs") or 0
    if cs_remaining > tw.cs_prev_remaining + 1 then
        OnCrusaderStrike()
    end
    tw.cs_prev_remaining = cs_remaining

    UpdateRotation()

    engine_counter = engine_counter + elapsed
    if engine_counter > 0.05 then
        engine_counter = 0
        if addon_data.core.in_combat then
            guide.idle = false
            ComputeGuide()
        else
            guide.idle = true
            tw.melee_count = 0
            guide.action = "sob"
            guide.hold = false
            guide.riding = false
            guide.judge_call = false
            guide.filler_kind = nil
            guide.waiting_judgement = false
            guide.cs_remaining = cs_remaining
        end
    end

    tw.frame:SetAlpha(addon_data.core.in_combat and character_player_settings.in_combat_alpha or character_player_settings.ooc_alpha or 1)
    DrawBar()
    DrawSealIcons()
    DrawRotation()
    DrawGuide()
    AnimateFades(elapsed)
end

--[[============================================================================================]]--
--[[=========================================== HOOKS ==========================================]]--
--[[============================================================================================]]--

local orig_settings_change = player.UpdateVisualsOnSettingsChange
player.UpdateVisualsOnSettingsChange = function(...)
    orig_settings_change(...)
    tw.Apply()
end

local orig_on_update = player.UpdateVisualsOnUpdate
player.UpdateVisualsOnUpdate = function(...)
    orig_on_update(...)
    if tw.frame and tw.frame:IsShown() then
        if player.frame:IsShown() then
            -- something showed the plain bar again
            tw.Apply()
        end
        tw.OnUpdate()
    elseif tw.IsActive() and player.frame then
        tw.Apply()
    end
end
