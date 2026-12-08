local pairs = pairs
local floor = math.floor

local GetSpellInfo = GetSpellInfo
local RAID_CLASS_COLORS = RAID_CLASS_COLORS
local GetTime = GetTime
local GetRealNumPartyMembers = GetRealNumPartyMembers
local GetRealNumRaidMembers = GetRealNumRaidMembers
local GetNumPartyMembers = GetNumPartyMembers
local GetNumRaidMembers = GetNumRaidMembers
local IsInInstance = IsInInstance
local SendChatMessage = SendChatMessage
local RaidNotice_AddMessage = RaidNotice_AddMessage
local RaidBossEmoteFrame = RaidBossEmoteFrame
local IsAddOnLoaded = IsAddOnLoaded

local Gladdy = LibStub("Gladdy")
local L = Gladdy.L
local Announcements = Gladdy:NewModule("Announcements", nil, {
    announcements = {
        drinks = true,
        resurrections = true,
        enemy = false,
        spec = true,
        setup = true,
        health = false,
        healthThreshold = 20,
        trinketUsed = true,
        trinketReady = false,
        dest = "self",
    },
})

function Announcements:Initialise()
    self.enemy = {}
    self.throttled = {}

    self.DRINK_AURA = GetSpellInfo(46755)
    self.RES_SPELLS = {
        [GetSpellInfo(20770)] = true,
        [GetSpellInfo(20773)] = true,
        [GetSpellInfo(20777)] = true,
    }

    self:RegisterMessage("CAST_START")
    self:RegisterMessage("ENEMY_SPOTTED")
    self:RegisterMessage("UNIT_SPEC")
    self:RegisterMessage("UNIT_HEALTH")
    self:RegisterMessage("TRINKET_USED")
    self:RegisterMessage("TRINKET_READY")
    self:RegisterMessage("ARENA_GATES_OPEN")
end

function Announcements:Reset()
    self.enemy = {}
    self.throttled = {}
    self.hidden = 0
    self.setupPending = nil
    self.round = (self.round or 0) + 1 -- a timer of the previous arena must not announce in this one
end

local function specText(button)
    if (button.spec and button.spec ~= "") then
        return button.spec
    elseif (button.specGuess and button.specGuess ~= "") then
        return button.specGuess .. "?"
    end
end

local function enemyText(button)
    local spec = specText(button)
    return spec and ("%s (%s)"):format(button.classLoc, spec) or button.classLoc
end

-- The server repeats every enemy in sight right at the gates: give it a moment to arrive
function Announcements:ARENA_GATES_OPEN()
    if (not Gladdy.db.announcements.setup or self.setupPending) then
        return
    end
    self.setupPending = true
    local round = self.round
    Gladdy:ScheduleTimer(function()
        if (Announcements.round == round) then
            Announcements:AnnounceSetup()
        end
    end, 2)
end

local function className(class)
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or L[class:sub(1, 1) .. class:sub(2):lower()]
end

-- Who the empty frames are. A class buff on a visible enemy that none of the visible enemies can
-- give names the hidden one (a priest under Mark of the Wild = a druid in Prowl, a Night Elf in
-- Shadowmeld...). Once the buffs of the visible enemies were seen and no druid buff is among them,
-- the stealth is a rogue's; with nothing seen it stays "rogue or druid"
function Announcements:HiddenEnemies(bracket, hidden)
    local result = {}
    if (hidden <= 0) then
        return result
    end

    local visibleClass, buffers, scanned = {}, {}, false
    for i = 1, bracket do
        local button = Gladdy.buttons["arena" .. i]
        if (button and button.name and button.name ~= "") then
            visibleClass[button.class] = true
            scanned = scanned or button.auraScanned
        end
    end
    for i = 1, bracket do
        local button = Gladdy.buttons["arena" .. i]
        if (button and button.name and button.name ~= "" and button.buffs) then
            for aura in pairs(button.buffs) do
                local class = Gladdy.classBuffs[aura]
                if (class and not visibleClass[class] and not buffers[class]) then
                    buffers[class] = true
                    if (#result < hidden) then
                        local stealth = (class == "ROGUE" or class == "DRUID") and L["in stealth"] or L["not seen"]
                        tinsert(result, ("%s (%s)"):format(className(class), stealth))
                    end
                end
            end
        end
    end

    local rest = hidden - #result
    if (rest > 0) then
        local who
        if (scanned and not buffers.DRUID and not visibleClass.DRUID) then
            who = className("ROGUE")
        else
            who = ("%s/%s"):format(className("ROGUE"), className("DRUID"))
        end
        local text = ("%s (%s)"):format(who, L["in stealth"])
        tinsert(result, rest > 1 and (rest .. " x " .. text) or text)
    end
    return result
end

function Announcements:AnnounceSetup()
    self.setupPending = nil
    local bracket = Gladdy.curBracket
    if (not bracket) then
        return
    end

    local parts = {}
    for i = 1, bracket do
        local button = Gladdy.buttons["arena" .. i]
        if (button and button.name and button.name ~= "") then
            tinsert(parts, enemyText(button))
        end
    end

    local hidden = bracket - #parts
    self.hidden = hidden
    for _, text in ipairs(self:HiddenEnemies(bracket, hidden)) do
        tinsert(parts, text)
    end

    self:Send(L["SETUP: %s"]:format(table.concat(parts, " + ")))
end

function Announcements:Test(unit)
    local button = Gladdy.buttons[unit]
    if (not button) then
        return
    end

    if (unit == "arena1") then
        self:UNIT_SPEC(unit, button.spec)
    elseif (unit == "arena2") then
        self:CheckDrink(unit, self.DRINK_AURA)
    elseif (unit == "arena3") then
        self:UNIT_HEALTH(unit, button.health, button.healthMax)
    elseif (unit == "arena4") then
        self:ENEMY_SPOTTED(unit)
    elseif (unit == "arena5") then
        self:CAST_START(unit, GetSpellInfo(20773))
    end
end

function Announcements:CAST_START(unit, spell)
    local button = Gladdy.buttons[unit]
    if (not button or not Gladdy.db.announcements.resurrections) then
        return
    end

    if (self.RES_SPELLS[spell]) then
        self:Send(L["RESURRECTING: %s (%s)"]:format(button.name, button.classLoc), 3, RAID_CLASS_COLORS[button.class])
    end
end

function Announcements:ENEMY_SPOTTED(unit)
    local button = Gladdy.buttons[unit]
    if (not button) then
        return
    end

    -- an enemy the setup counted as hidden has just shown up
    if (Gladdy.db.announcements.setup and (self.hidden or 0) > 0 and not self.enemy[unit]) then
        self.hidden = self.hidden - 1
        self.enemy[unit] = true
        self:Send(L["OUT OF STEALTH: %s - %s"]:format(button.name, enemyText(button)), 0, RAID_CLASS_COLORS[button.class])
        return
    end

    if (not Gladdy.db.announcements.enemy) then
        return
    end

    if (not self.enemy[unit]) then
        self:Send(("%s (%s)"):format(button.name, button.classLoc), 3, RAID_CLASS_COLORS[button.class])
        self.enemy[unit] = true
    end
end

function Announcements:UNIT_SPEC(unit, spec)
    local button = Gladdy.buttons[unit]
    if (not button or not Gladdy.db.announcements.spec) then
        return
    end

    self:Send(L["SPEC DETECTED: %s - %s (%s)"]:format(button.name, spec, button.classLoc), 3, RAID_CLASS_COLORS[button.class])
end

function Announcements:UNIT_HEALTH(unit, health, healthMax)
    local button = Gladdy.buttons[unit]
    if (not button or not Gladdy.db.announcements.health) then
        return
    end

    local healthPercent = floor(health * 100 / healthMax)
    if (healthPercent < Gladdy.db.announcements.healthThreshold) then
        self:Send(L["LOW HEALTH: %s (%s)"]:format(button.name, button.classLoc), 10, RAID_CLASS_COLORS[button.class])
    end
end

function Announcements:TRINKET_USED(unit)
    local button = Gladdy.buttons[unit]
    if (not button or not Gladdy.db.announcements.trinketUsed) then
        return
    end

    self:Send(L["TRINKET USED: %s (%s)"]:format(button.name, button.classLoc), 3, RAID_CLASS_COLORS[button.class])
end

function Announcements:TRINKET_READY(unit)
    local button = Gladdy.buttons[unit]
    if (not button or not Gladdy.db.announcements.trinketReady) then
        return
    end

    self:Send(L["TRINKET READY: %s (%s)"]:format(button.name, button.classLoc), 3, RAID_CLASS_COLORS[button.class])
end

function Announcements:CheckDrink(unit, aura)
    local button = Gladdy.buttons[unit]
    if (not button or not Gladdy.db.announcements.drinks) then
        return
    end

    if (aura == self.DRINK_AURA) then
        self:Send(L["DRINKING: %s (%s)"]:format(button.name, button.classLoc), 3, RAID_CLASS_COLORS[button.class])
    end
end

-- Someone to tell. In an arena the team counts too: a solo-queued team has no normal group, yet the
-- Moonwell server carries its party chat to the teammate. With nobody to tell, the message is shown
-- to the player alone instead of being dropped
local function HasPartyToTell()
    local _, instanceType = IsInInstance()
    if (instanceType == "arena" and (GetNumPartyMembers() > 0 or GetNumRaidMembers() > 1)) then
        return true
    end
    return GetRealNumPartyMembers() > 0 or GetRealNumRaidMembers() > 0
end

function Announcements:Send(msg, throttle, color)
    if (throttle and throttle > 0) then
        if (not self.throttled[msg]) then
            self.throttled[msg] = GetTime() + throttle
        elseif (self.throttled[msg] < GetTime()) then
            self.throttled[msg] = nil
        else
            return
        end
    end

    local dest = Gladdy.db.announcements.dest
    color = color or { r = 0, g = 1, b = 0 }

    if (dest == "self") then
        Gladdy:Print(msg)
    elseif (dest == "party") then
        if (HasPartyToTell()) then
            SendChatMessage(msg, "PARTY")
        else
            Gladdy:Print(msg)
        end
    elseif (dest == "rw") then
        RaidNotice_AddMessage(RaidBossEmoteFrame, msg, color)
    elseif (dest == "fct" and IsAddOnLoaded("Blizzard_CombatText")) then
        CombatText_AddMessage(msg, COMBAT_TEXT_SCROLL_FUNCTION, color.r, color.g, color.b, "crit")
    elseif (dest == "msbt" and IsAddOnLoaded("MikScrollingBattleText")) then
        MikSBT.DisplayMessage(msg, MikSBT.DISPLAYTYPE_NOTIFICATION, true, color.r * 255, color.g * 255, color.b * 255)
    elseif (dest == "sct" and IsAddOnLoaded("sct")) then
        SCT:DisplayText(msg, color, true, "event", 1)
    elseif (dest == "parrot" and IsAddOnLoaded("parrot")) then
        Parrot:ShowMessage(msg, "Notification", true, color.r, color.g, color.b)
    end
end

local function option(params)
    local defaults = {
        get = function(info)
            local key = info.arg or info[#info]
            return Gladdy.dbi.profile.announcements[key]
        end,
        set = function(info, value)
            local key = info.arg or info[#info]
            Gladdy.dbi.profile.announcements[key] = value
        end,
    }

    for k, v in pairs(params) do
        defaults[k] = v
    end

    return defaults
end

function Announcements:GetOptions()
    local destValues = {
        ["self"] = L["Self"],
        ["party"] = L["Party"],
        ["rw"] = L["Raid Warning"],
        ["fct"] = L["Blizzard's Floating Combat Text"],
        ["msbt"] = L["MikScrollingBattleText"],
        ["sct"] = L["Scrolling Combat Text"],
        ["parrot"] = L["Parrot"],
    }

    return {
        headerAnnouncements = {
            type = "header",
            name = L["Announcements"],
            order = 2,
        },
        trinketUsed = option({
            type = "toggle",
            name = L["Trinket used"],
            desc = L["Announce when an enemy's trinket is used"],
            order = 3,
        }),
        trinketReady = option({
            type = "toggle",
            name = L["Trinket ready"],
            desc = L["Announce when an enemy's trinket is ready again"],
            order = 4,
        }),
        drinks = option({
            type = "toggle",
            name = L["Drinking"],
            desc = L["Announces when enemies sit down to drink"],
            order = 5,
        }),
        resurrections = option({
            type = "toggle",
            name = L["Resurrection"],
            desc = L["Announces when an enemy tries to resurrect a teammate"],
            order = 6,
        }),
        enemy = option({
            type = "toggle",
            name = L["New enemies"],
            desc = L["Announces when new enemies are discovered"],
            order = 7,
        }),
        spec = option({
            type = "toggle",
            name = L["Spec Detection"],
            desc = L["Announces when the spec of an enemy was detected"],
            order = 8,
        }),
        setup = option({
            type = "toggle",
            name = L["Enemy setup"],
            desc = L["When the gates open, announces the enemy setup: the specs of the enemies in sight, the rest in stealth"],
            order = 8.5,
        }),
        health = option({
            type = "toggle",
            name = L["Low health"],
            desc = L["Announces when an enemy drops below a certain health threshold"],
            order = 9,
        }),
        healthThreshold = option({
            type = "range",
            name = L["Low health threshold"],
            desc = L["Choose how low an enemy must be before low health is announced"],
            order = 10,
            min = 1,
            max = 100,
            step = 1,
            disabled = function()
                return not Gladdy.dbi.profile.announcements.health
            end,
        }),
        dest = option({
            type = "select",
            name = L["Destination"],
            desc = L["Choose how your announcements are displayed"],
            order = 11,
            values = destValues,
        }),
    }
end