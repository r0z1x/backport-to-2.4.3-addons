local GetSpellInfo = GetSpellInfo

local Gladdy = LibStub("Gladdy")
local L = Gladdy.L

-- Specs a class can have: a buff or spell of the lists below counts only for its own class
-- (party auras like Ferocious Inspiration or Leader of the Pack also sit on the teammate)
function Gladdy:GetClassSpecs()
    local function set(...)
        local t = {}
        for i = 1, select("#", ...) do
            t[select(i, ...)] = true
        end
        return t
    end
    return {
        DRUID = set(L["Balance"], L["Feral"], L["Restoration"]),
        HUNTER = set(L["Beast Mastery"], L["Marksmanship"], L["Survival"]),
        MAGE = set(L["Arcane"], L["Fire"], L["Frost"]),
        PALADIN = set(L["Holy"], L["Protection"], L["Retribution"]),
        PRIEST = set(L["Discipline"], L["Holy"], L["Shadow"]),
        ROGUE = set(L["Assassination"], L["Combat"], L["Subtlety"]),
        SHAMAN = set(L["Elemental"], L["Enhancement"], L["Restoration"]),
        WARLOCK = set(L["Affliction"], L["Demonology"], L["Destruction"]),
        WARRIOR = set(L["Arms"], L["Fury"], L["Protection"]),
    }
end

-- The arena spec of a class while nothing has shown the real one yet: shown with a "?" on the
-- frame until a buff or a cast replaces it. A priest without Shadowform is a healer, a druid
-- seen out of Prowl is a healer, and so on
function Gladdy:GetSpecGuesses()
    return {
        DRUID = L["Restoration"],
        HUNTER = L["Beast Mastery"],
        MAGE = L["Frost"],
        PALADIN = L["Holy"],
        PRIEST = L["Discipline"],
        ROGUE = L["Subtlety"],
        SHAMAN = L["Restoration"],
        WARLOCK = L["Affliction"],
        WARRIOR = L["Arms"],
    }
end

-- Buffs only one class gives. Such a buff on an enemy whose team shows no player of that class
-- means that player is the one in stealth (a druid always puts Mark of the Wild on his partner)
function Gladdy:GetClassBuffs()
    local t = {}
    local function add(class, ...)
        for i = 1, select("#", ...) do
            local name = GetSpellInfo((select(i, ...)))
            if (name) then
                t[name] = class
            end
        end
    end
    add("DRUID", 1126, 21849, 467) -- Mark of the Wild, Gift of the Wild, Thorns
    add("PRIEST", 1243, 21562, 14752, 27681, 976, 27683) -- Fortitude, Divine Spirit, Shadow Protection (+ Prayers)
    add("MAGE", 1459, 23028) -- Arcane Intellect, Arcane Brilliance
    add("PALADIN", 19740, 19742, 20217, 1038, 20911, 25782, 25894, 25898, 25895, 25899) -- Blessings (+ Greater)
    add("WARRIOR", 6673, 469) -- Battle Shout, Commanding Shout
    add("WARLOCK", 5697, 132, 6307) -- Unending Breath, Detect Invisibility, Blood Pact
    return t
end

-- Talent buffs a player puts on his teammates too (party auras, buffs cast on others, totems):
-- Divine Spirit on a warrior still names the enemy priest discipline. Each buff names the class
-- that gives it and that player's spec. Only deep talents: Blessing of Kings or Sanctuary,
-- Inspiration and Ancestral Fortitude also come from hybrid builds and stay out
function Gladdy:GetTeamSpecBuffs()
    local t = {}
    local function add(class, spec, ...)
        for i = 1, select("#", ...) do
            local name = GetSpellInfo((select(i, ...)))
            if (name) then
                t[name] = { class = class, spec = spec }
            end
        end
    end
    add("DRUID", L["Feral"], 24932) -- Leader of the Pack
    add("DRUID", L["Restoration"], 34123) -- Tree of Life (the party aura shares the form's name)
    add("DRUID", L["Restoration"], 24907) -- Moonkin Aura; Dreamstate spec in TBC equals Restoration
    add("HUNTER", L["Marksmanship"], 27066) -- Trueshot Aura
    add("HUNTER", L["Beast Mastery"], 34456) -- Ferocious Inspiration
    add("PALADIN", L["Retribution"], 20218) -- Sanctity Aura
    add("PRIEST", L["Discipline"], 14752, 27681, 10060, 33206) -- Divine Spirit, Prayer of Spirit, Power Infusion, Pain Suppression
    add("SHAMAN", L["Elemental"], 30708) -- Totem of Wrath
    add("SHAMAN", L["Restoration"], 32594, 16191) -- Earth Shield, Mana Tide
    return t
end

function Gladdy:GetSpecBuffs()
    return {
        -- DRUID
        [GetSpellInfo(24932)] = L["Feral"], -- Leader of the Pack
        [GetSpellInfo(33891)] = L["Restoration"], -- Tree of Life

        -- HUNTER (Trueshot Aura)
        [GetSpellInfo(27066)] = L["Marksmanship"],

        -- PALADIN (Sanctity Aura)
        [GetSpellInfo(20218)] = L["Retribution"],

        [GetSpellInfo(33881)] = L["Restoration"], -- Natural Perfection
        [GetSpellInfo(16880)] = L["Restoration"], -- Nature's Grace; Dreamstate spec in TBC equals Restoration
        [GetSpellInfo(24858)] = L["Restoration"], -- Moonkin Form; Dreamstate spec in TBC equals Restoration

        -- HUNTER
        [GetSpellInfo(34692)] = L["Beast Mastery"], -- The Beast Within
        [GetSpellInfo(20895)] = L["Beast Mastery"], -- Spirit Bond
        [GetSpellInfo(34455)] = L["Beast Mastery"], -- Ferocious Inspiration

        -- MAGE
        [GetSpellInfo(33405)] = L["Frost"], -- Ice Barrier

        -- PALADIN
        [GetSpellInfo(31836)] = L["Holy"], -- Light's Grace
        [GetSpellInfo(20375)] = L["Retribution"], -- Seal of Command
        [GetSpellInfo(20049)] = L["Retribution"], -- Vengeance

        -- PRIEST
        [GetSpellInfo(15473)] = L["Shadow"], -- Shadowform
        [GetSpellInfo(45234)] = L["Discipline"], -- Focused Will
        [GetSpellInfo(27811)] = L["Discipline"], -- Blessed Recovery
        [GetSpellInfo(33142)] = L["Holy"], -- Blessed Resilience

        -- ROGUE
        [GetSpellInfo(36554)] = L["Subtlety"], -- Shadowstep
        [GetSpellInfo(31233)] = L["Assassination"], -- Find Weakness

        -- WARLOCK
        [GetSpellInfo(19028)] = L["Demonology"], -- Soul Link
        [GetSpellInfo(23759)] = L["Demonology"], -- Master Demonologist
        [GetSpellInfo(30302)] = L["Destruction"], -- Nether Protection
        [GetSpellInfo(34935)] = L["Destruction"], -- Backlash

        -- WARRIOR
        [GetSpellInfo(29838)] = L["Arms"], -- Second Wind
        [GetSpellInfo(12292)] = L["Arms"], -- Death Wish

    }
end

function Gladdy:GetSpecSpells()
    return {
        -- DRUID
        [GetSpellInfo(33831)] = L["Balance"], -- Force of Nature
        [GetSpellInfo(33983)] = L["Feral"], -- Mangle (Cat)
        [GetSpellInfo(33987)] = L["Feral"], -- Mangle (Bear)
        [GetSpellInfo(17007)] = L["Feral"], -- Leader of the Pack
        [GetSpellInfo(18562)] = L["Restoration"], -- Swiftmend

        -- HUNTER
        [GetSpellInfo(19577)] = L["Beast Mastery"], -- Intimidation
        [GetSpellInfo(34490)] = L["Marksmanship"], -- Silencing Shot
        [GetSpellInfo(27066)] = L["Marksmanship"], -- Trueshot Aura
        [GetSpellInfo(27068)] = L["Survival"], -- Wyvern Sting
        [GetSpellInfo(19306)] = L["Survival"], -- Counterattack

        -- MAGE
        [GetSpellInfo(12042)] = L["Arcane"], -- Arcane Power
        [GetSpellInfo(33043)] = L["Fire"], -- Dragon's Breath
        [GetSpellInfo(33933)] = L["Fire"], -- Blast Wave
        [GetSpellInfo(33405)] = L["Frost"], -- Ice Barrier
        [GetSpellInfo(31687)] = L["Frost"], -- Summon Water Elemental
        [GetSpellInfo(12472)] = L["Frost"], -- Icy Veins
        [GetSpellInfo(11958)] = L["Frost"], -- Cold Snap

        -- PALADIN
        [GetSpellInfo(33072)] = L["Holy"], -- Holy Shock
        [GetSpellInfo(20216)] = L["Holy"], -- Divine Favor
        [GetSpellInfo(31842)] = L["Holy"], -- Divine Illumination
        [GetSpellInfo(32700)] = L["Protection"], -- Avenger's Shield
        [GetSpellInfo(27170)] = L["Retribution"], -- Seal of Command
        [GetSpellInfo(35395)] = L["Retribution"], -- Crusader Strike
        [GetSpellInfo(20066)] = L["Retribution"], -- Repentance
        [GetSpellInfo(20218)] = L["Retribution"], -- Sanctity Aura

        -- PRIEST
        [GetSpellInfo(10060)] = L["Discipline"], -- Power Infusion
        [GetSpellInfo(33206)] = L["Discipline"], -- Pain Suppression
        [GetSpellInfo(14752)] = L["Discipline"], -- Divine Spirit
        [GetSpellInfo(27681)] = L["Discipline"], -- Prayer of Spirit
        [GetSpellInfo(33143)] = L["Holy"], -- Blessed Resilience
        [GetSpellInfo(34861)] = L["Holy"], -- Circle of Healing
        [GetSpellInfo(15473)] = L["Shadow"], -- Shadowform
        [GetSpellInfo(34917)] = L["Shadow"], -- Vampiric Touch

        -- ROGUE
        [GetSpellInfo(34413)] = L["Assassination"], -- Mutilate
        [GetSpellInfo(13750)] = L["Combat"], -- Adrenaline Rush
        [GetSpellInfo(14185)] = L["Subtlety"], -- Preparation
        [GetSpellInfo(16511)] = L["Subtlety"], -- Hemorrhage
        [GetSpellInfo(36554)] = L["Subtlety"], -- Shadowstep

        -- SHAMAN
        [GetSpellInfo(16166)] = L["Elemental"], -- Elemental Mastery
        [GetSpellInfo(30823)] = L["Enhancement"], -- Shamanistic Rage
        [GetSpellInfo(17364)] = L["Enhancement"], -- Stormstrike
        [GetSpellInfo(16190)] = L["Restoration"], -- Mana Tide Totem
        [GetSpellInfo(32594)] = L["Restoration"], -- Earth Shield

        -- WARLOCK
        [GetSpellInfo(30405)] = L["Affliction"], -- Unstable Affliction
        [GetSpellInfo(30911)] = L["Affliction"], -- Siphon Life
        [GetSpellInfo(30414)] = L["Destruction"], -- Shadowfury

        -- WARRIOR
        [GetSpellInfo(30330)] = L["Arms"], -- Mortal Strike
        [GetSpellInfo(12292)] = L["Arms"], -- Death Wish
        [GetSpellInfo(30335)] = L["Fury"], -- Bloodthirst
        [GetSpellInfo(12809)] = L["Protection"], -- Concussion Blow
        [GetSpellInfo(30022)] = L["Protection"], -- Devastation
    }
end