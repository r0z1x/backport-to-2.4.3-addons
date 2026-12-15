local setmetatable = setmetatable
local type = type
local tostring = tostring
local select = select
local pairs = pairs
local tinsert = table.insert
local tsort = table.sort
local strsplit = string.split

local CreateFrame = CreateFrame
local DEFAULT_CHAT_FRAME = DEFAULT_CHAT_FRAME
local IsAddOnLoaded = IsAddOnLoaded
local IsInInstance = IsInInstance
local MAX_BATTLEFIELD_QUEUES = MAX_BATTLEFIELD_QUEUES
local GetBattlefieldStatus = GetBattlefieldStatus
local GetSpellInfo = GetSpellInfo
local UnitGUID = UnitGUID
local UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitMana = UnitMana
local UnitManaMax = UnitManaMax
local UnitPowerType = UnitPowerType
local UnitCastingInfo = UnitCastingInfo
local GetTime = GetTime
local UnitChannelInfo = UnitChannelInfo
local UnitIsPartyLeader = UnitIsPartyLeader
local UnitName = UnitName
local UnitExists = UnitExists
local UnitIsPlayer = UnitIsPlayer
local UnitCanAttack = UnitCanAttack
local UnitIsCharmed = UnitIsCharmed
local UnitRace = UnitRace
local UnitClass = UnitClass
local tonumber = tonumber
local CombatLogClearEntries = CombatLogClearEntries
local CombatLog_Object_IsA = CombatLog_Object_IsA
local COMBATLOG_OBJECT_TARGET = COMBATLOG_OBJECT_TARGET
local COMBATLOG_OBJECT_FOCUS = COMBATLOG_OBJECT_FOCUS
local AURA_TYPE_DEBUFF, AURA_TYPE_BUFF = AURA_TYPE_BUFF, AURA_TYPE_DEBUFF
local GetNumPartyMembers, GetNumRaidMembers = GetNumPartyMembers, GetNumRaidMembers

local channelSpells = {
    [GetSpellInfo(15407)] = true,
    [GetSpellInfo(10)] = true,
    [GetSpellInfo(5740)] = true,
    [GetSpellInfo(1949)] = true,
    [GetSpellInfo(740)] = true,
    [GetSpellInfo(689)] = true,
    [GetSpellInfo(5138)] = true,
    [GetSpellInfo(12051)] = true,
    [GetSpellInfo(5143)] = true,
}

local unitsToCheck = {
    ["mouseover"] = true,
    ["mouseovertarget"] = true,
    ["mouseovertargettarget"] = true,
    ["targettarget"] = true,
    ["targettargettarget"] = true,
    ["focustargettarget"] = true,
    ["focustarget"] = true,
    ["pettarget"] = true,
    ["pettargettarget"] = true,
    ["party1target"] = true,
    ["party2target"] = true,
    ["party3target"] = true,
    ["party4target"] = true,
    ["partypet1target"] = true,
    ["partypet2target"] = true,
    ["partypet3target"] = true,
    ["partypet4target"] = true,
    ["party1targettarget"] = true,
    ["party2targettarget"] = true,
    ["party3targettarget"] = true,
    ["party4targettarget"] = true,
    ["raid1target"] = true,
    ["raid2target"] = true,
    ["raid3target"] = true,
    ["raid4target"] = true,
    ["raidpet1target"] = true,
    ["raidpet2target"] = true,
    ["raidpet3target"] = true,
    ["raidpet4target"] = true,
    ["raid1targettarget"] = true,
    ["raid2targettarget"] = true,
    ["raid3targettarget"] = true,
    ["raid4targettarget"] = true,
}

local MAJOR, MINOR = "Gladdy", 4
local Gladdy = LibStub:NewLibrary(MAJOR, MINOR)
local L

LibStub("AceTimer-3.0"):Embed(Gladdy)
LibStub("AceComm-3.0"):Embed(Gladdy)
local DRData = LibStub("DRData-1.0")
Gladdy.modules = {}
setmetatable(Gladdy, {
    __tostring = function()
        return MAJOR
    end
})

function Gladdy:Print(...)
    local text = "|cff33ff99Gladdy|r:"
    local val
    for i = 1, select("#", ...) do
        val = select(i, ...)
        if (type(val) == 'boolean') then val = val and "true" or false end
        text = text .. " " .. tostring(val)
    end
    DEFAULT_CHAT_FRAME:AddMessage(text)
end

function Gladdy:GetIconStyles()
    return
    {
        ["Interface\\AddOns\\Gladdy\\Images\\Border_rounded_blp"] = L["Gladdy Tooltip round"],
        ["Interface\\AddOns\\Gladdy\\Images\\Border_squared_blp"] = L["Gladdy Tooltip squared"],
        ["Interface\\AddOns\\Gladdy\\Images\\Border_Gloss"] = L["Gloss (black border)"],
    }
end

Gladdy.events = CreateFrame("Frame")
Gladdy.events.registered = {}
Gladdy.events:RegisterEvent("PLAYER_LOGIN")
Gladdy.events:SetScript("OnEvent", function(self, event, ...)
    if (event == "PLAYER_LOGIN") then
        Gladdy:OnInitialise()
        Gladdy:OnEnable()
    else
        local func = self.registered[event]

        if (type(Gladdy[func]) == "function") then
            Gladdy[func](Gladdy, event, ...)
        end
    end
end)

function Gladdy:RegisterEvent(event, func)
    self.events.registered[event] = func or event
    self.events:RegisterEvent(event)
end
function Gladdy:UnregisterEvent(event)
    self.events.registered[event] = nil
    self.events:UnregisterEvent(event)
end
function Gladdy:UnregisterAllEvents()
    self.events.registered = {}
    self.events:UnregisterAllEvents()
end

local function pairsByPrio(t)
    local a = {}
    for k, v in pairs(t) do
        tinsert(a, { k, v.priority })
    end
    tsort(a, function(x, y)
        return x[2] > y[2]
    end)

    local i = 0
    return function()
        i = i + 1

        if (a[i] ~= nil) then
            return a[i][1], t[a[i][1]]
        else
            return nil
        end
    end
end
function Gladdy:IterModules()
    return pairsByPrio(self.modules)
end

function Gladdy:Call(module, func, ...)
    if (type(module) == "string") then
        module = self.modules[module]
    end

    if (type(module[func]) == "function") then
        module[func](module, ...)
    end
end
function Gladdy:SendMessage(message, ...)
    for k, v in self:IterModules() do
        self:Call(v, v.messages[message], ...)
    end
end

function Gladdy:NewModule(name, priority, defaults)
    local module = CreateFrame("Frame")
    module.name = name
    module.priority = priority or 0
    module.defaults = defaults or {}
    module.messages = {}

    module.RegisterMessage = function(self, message, func)
        self.messages[message] = func or message
    end

    module.GetOptions = function()
        return nil
    end

    for k, v in pairs(module.defaults) do
        self.defaults.profile[k] = v
    end

    self.modules[name] = module

    return module
end

function Gladdy:OnInitialise()
    self.dbi = LibStub("AceDB-3.0"):New("GladdyXZ", self.defaults)
    self.dbi.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
    self.dbi.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
    self.dbi.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
    self.db = self.dbi.profile

    self.LSM = LibStub("LibSharedMedia-3.0")
    self.LSM:Register("statusbar", "Gloss", "Interface\\AddOns\\Gladdy\\Images\\Gloss")
    self.LSM:Register("statusbar", "Smooth", "Interface\\AddOns\\Gladdy\\Images\\Smooth")
    self.LSM:Register("statusbar", "Minimalist", "Interface\\AddOns\\Gladdy\\Images\\Minimalist")
    self.LSM:Register("statusbar", "LiteStep", "Interface\\AddOns\\Gladdy\\Images\\LiteStep.tga")
    self.LSM:Register("border", "Gladdy Tooltip round", "Interface\\AddOns\\Gladdy\\Images\\UI-Tooltip-Border_round_selfmade")
    self.LSM:Register("border", "Gladdy Tooltip squared", "Interface\\AddOns\\Gladdy\\Images\\UI-Tooltip-Border_square_selfmade")
    self.LSM:Register("font", "DorisPP", "Interface\\AddOns\\Gladdy\\Images\\DorisPP.TTF")

    L = self.L

    self.testData = {
        ["arena1"] = { name = "Swift", raceLoc = L["Undead"], classLoc = L["Warrior"], class = "WARRIOR", health = 9635, healthMax = 14207, power = 76, powerMax = 100, powerType = 1, testSpec = L["Arms"], race = "Scourge" },
        ["arena2"] = { name = "Vilden", raceLoc = L["Undead"], classLoc = L["Mage"], class = "MAGE", health = 10969, healthMax = 11023, power = 7833, powerMax = 10460, powerType = 0, testSpec = L["Frost"], race = "Scourge" },
        ["arena3"] = { name = "Krymu", raceLoc = L["Night Elf"], classLoc = L["Rogue"], class = "ROGUE", health = 1592, healthMax = 11740, power = 45, powerMax = 110, powerType = 3, testSpec = L["Subtlety"], race = "Human" },
        ["arena4"] = { name = "Talmon", raceLoc = L["Human"], classLoc = L["Warlock"], class = "WARLOCK", health = 10221, healthMax = 14960, power = 9855, powerMax = 9855, powerType = 0, testSpec = L["Demonology"], race = "Human" },
        ["arena5"] = { name = "Hydra", raceLoc = L["Undead"], classLoc = L["Priest"], class = "PRIEST", health = 11960, healthMax = 11960, power = 2515, powerMax = 10240, powerType = 0, testSpec = L["Discipline"], race = "Human" },
    }
    self.specBuffs = self:GetSpecBuffs()
    self.specSpells = self:GetSpecSpells()
    self.classSpecs = self:GetClassSpecs()
    self.specGuesses = self:GetSpecGuesses()
    self.classBuffs = self:GetClassBuffs()
    self.teamSpecBuffs = self:GetTeamSpecBuffs()

    -- Get Cooldown Spells
    self.cooldownSpells = self:GetCooldownList()
    self.cooldownSpellIds = {}
    self.spellTextures = {}
    for class, t in pairs(self.cooldownSpells) do
        for k, v in pairs(t) do
            local spellName, _, texture = GetSpellInfo(k)
            if spellName then
                self.cooldownSpellIds[spellName] = k
                self.spellTextures[k] = texture
            else
                self:Print("spellid does not exist  " .. k)
            end
        end
    end

    self.classBySpell = self:GetClassSpells()

    self.NS = GetSpellInfo(16188)
    self.POM = GetSpellInfo(12043)
    self.NF = GetSpellInfo(18095)
    self.SHADOWBOLT = GetSpellInfo(27209)
    self.INSTANT = {
        [GetSpellInfo(172)] = true, -- Corruption
        [GetSpellInfo(2645)] = true, -- Ghost Wolf
    }
    self.CAST_TIMES = {
        [GetSpellInfo(26985)] = 1.5, -- Wrath
    }
    self.FD = GetSpellInfo(18708)
    self.SUMMON = {
        [GetSpellInfo(688)] = true,
        [GetSpellInfo(697)] = true,
        [GetSpellInfo(712)] = true,
        [GetSpellInfo(691)] = true,
        [GetSpellInfo(30146)] = true,
    }

    self.buttons = {}
    self.guids = {}
    self.curBracket = nil
    self.curUnit = 1
    self.lastInstance = nil

    self:SetupOptions()

    for k, v in self:IterModules() do
        self:Call(v, "Initialise") -- B.E > A.E :D
    end
end

function Gladdy:OnProfileChanged()
    self.db = self.dbi.profile

    self:HideFrame()
    self:ToggleFrame(3)
end

function Gladdy:OnEnable()
    self:RegisterEvent("PLAYER_ENTERING_WORLD")

    if IsAddOnLoaded("BuffLib") then
        self.bufflibEnabled = true
    end

    if (IsAddOnLoaded("Clique")) then
        for i = 1, 5 do
            self:CreateButton(i)
        end

        ClickCastFrames = ClickCastFrames or {}
        ClickCastFrames[self.buttons.arena1.secure] = true
        ClickCastFrames[self.buttons.arena2.secure] = true
        ClickCastFrames[self.buttons.arena3.secure] = true
        ClickCastFrames[self.buttons.arena4.secure] = true
        ClickCastFrames[self.buttons.arena5.secure] = true
    end

    if (not self.db.locked and self.db.x == 0 and self.db.y == 0) then
        self:Print(L["Welcome to Gladdy!"])
        self:Print(L["First run has been detected, displaying test frame."])
        self:Print(L["Valid slash commands are:"])
        self:Print(L["/gladdy ui"])
        self:Print(L["/gladdy test2-5"])
        self:Print(L["/gladdy hide"])
        self:Print(L["/gladdy reset"])
        self:Print(L["If this is not your first run please lock or move the frame to prevent this from happening."])

        self:HideFrame()
        self:ToggleFrame(3)
    end
end

function Gladdy:Test()
    for i = 1, self.curBracket do
        local unit = "arena" .. i
        if (not self.buttons[unit]) then
            self:CreateButton(i)
        end
        local button = self.buttons[unit]

        for k, v in pairs(self.testData[unit]) do
            button[k] = v
        end

        for k, v in self:IterModules() do
            self:Call(v, "Test", unit)
        end

        button:SetAlpha(1)
    end
end

function Gladdy:PLAYER_ENTERING_WORLD()
    self:Reset()

    local instance = select(2, IsInInstance())
    if (instance == "arena") then
        self:JoinedArena()
    elseif (instance ~= "arena" and self.lastInstance == "arena") then
        self:HideFrame()
    end
    self.lastInstance = instance
end

function Gladdy:Reset()
    if type(self.guids) == "table" then
        for k, v in pairs(self.guids) do
            self.guids[k] = nil
        end
    end
    self.guids = {}
    self.curBracket = nil
    self.curUnit = 1

    for k1, v1 in self:IterModules() do
        self:Call(v1, "Reset")
    end

    for k2 in pairs(self.buttons) do
        self:ResetUnit(k2)
    end

end

function Gladdy:ResetUnit(unit)
    local button = self.buttons[unit]
    if (not button) then
        return
    end

    button:SetAlpha(0)

    button._health = nil
    button._power = nil

    button.name = nil
    button.health = nil
    button.healthMax = nil
    button.power = nil
    button.powerMax = nil
    button.powerType = nil
    button.guid = nil
    button.class = nil
    button.classLoc = nil
    button.raceLoc = nil
    button.spec = nil
    button.testSpec = nil
    button.buffs = nil
    button.auraScanned = nil

    for k1, v1 in pairs(self.BUTTON_DEFAULTS) do
        button[k1] = v1
    end

    for k2, v2 in self:IterModules() do
        self:Call(v2, "ResetUnit", unit)
    end
end

function Gladdy:JoinedArena()
    self:RegisterEvent("UNIT_AURA")
    self:RegisterEvent("UNIT_HEALTH")
    self:RegisterEvent("UNIT_MANA", "UNIT_POWER")
    self:RegisterEvent("UNIT_ENERGY", "UNIT_POWER")
    self:RegisterEvent("UNIT_RAGE", "UNIT_POWER")
    self:RegisterEvent("UNIT_DISPLAYPOWER", "UNIT_POWER")
    self:RegisterEvent("UNIT_SPELLCAST_START")
    self:RegisterEvent("UNIT_SPELLCAST_STOP")
    self:RegisterEvent("UNIT_SPELLCAST_DELAYED")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    self:RegisterEvent("UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_STOP")
    self:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_STOP")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_DELAYED")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_STOP")
    self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    self:RegisterEvent("PLAYER_TARGET_CHANGED")
    self:RegisterEvent("PLAYER_FOCUS_CHANGED")
    self:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    self:RegisterEvent("UNIT_TARGET")
    self:RegisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")

    self:ScheduleRepeatingTimer("UpdateUnits", 0.25, self)
    self:ScheduleRepeatingTimer("UpdateCastBars", 0.05, self)
    self:RegisterComm("Gladdy")
    self:RegisterComm("GladdyHidden")

    for i = 1, MAX_BATTLEFIELD_QUEUES do
        local status, _, _, _, _, teamSize = GetBattlefieldStatus(i)
        if teamSize > 5 then
            teamSize = 3
        end
        if (status == "active" and teamSize > 0) then
            self.curBracket = teamSize
            break
        end
    end

    if not self.curBracket then
        self.curBracket = 2
    end

    for i = 1, self.curBracket do
        if (not self.buttons["arena" .. i]) then
            self:CreateButton(i)
        end
    end

    self:SendMessage("JOINED_ARENA")
    self:UpdateFrame()
    self.frame:Show()

    CombatLogClearEntries()
end

-- The gates open: the Moonwell server has just told every enemy in sight again, so the frames
-- still empty are enemies in stealth
function Gladdy:CHAT_MSG_BG_SYSTEM_NEUTRAL(event, msg)
    if (msg and (msg:find("The Arena battle has begun!", 1, true) or msg:find("Бой на арене начинается!", 1, true))) then
        self:SendMessage("ARENA_GATES_OPEN")
    end
end

function Gladdy:UNIT_AURA(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end
    -- a full look at the enemy's auras: the setup announcement reads the class buffs from it
    button.buffs = {}
    button.auraScanned = true

    local Auras = Gladdy.modules.Auras
    local auraName, auraIcon, auraExpTime
    local priority = 0

    local index = 1
    while (true) do
        local name, _, icon, _, _, expTime = UnitBuff(uid, index)
        if (not name) then
            break
        end

        self:AuraGain(button.unit, name)

        if (Auras.auras[name] and Auras.auras[name].priority >= (Auras.frames[button.unit].priority or 0)) then
            auraName = name
            auraIcon = icon
            auraExpTime = expTime or nil
            priority = Auras.auras[name].priority
        end

        index = index + 1
    end

    index = 1
    while (true) do
        local name, rank, icon, _, _, _, expTime = UnitDebuff(uid, index)
        if (not name) then
            break
        end
        if name == GetSpellInfo(30405) then
            name = "Unstable Affliction Silence"
        end

        self:AuraGain(button.unit, name)

        if (Auras.auras[name] and Auras.auras[name].priority >= (Auras.frames[button.unit].priority or 0)) then
            auraName = name
            auraIcon = icon
            auraExpTime = expTime or nil
            priority = Auras.auras[name].priority
        end

        index = index + 1
    end

    if (auraName) then
        if auraName == "Unstable Affliction Silence" then
            return -- we trust the CLOG here
        end
        if (not auraExpTime) then
            if (auraName == Auras.frames[button.unit].name) then
                auraExpTime = Auras.frames[button.unit].timeLeft
            else
                auraExpTime = Auras.auras[auraName].duration
                if button[DRData:GetSpellCategory(Auras.auras[auraName].spellID)] then
                    auraExpTime = Auras.auras[auraName].duration * button[DRData:GetSpellCategory(Auras.auras[auraName].spellID)].diminished
                end
            end
        end

        self:SendMessage("AURA_GAIN", button.unit, auraName, auraIcon, auraExpTime, priority)
    else
        self:SendMessage("AURA_FADE", button.unit)
    end
end

function Gladdy:UNIT_HEALTH(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end

    if (not UnitIsDeadOrGhost(uid)) then
        button.health = UnitHealth(uid)
        button.healthMax = UnitHealthMax(uid)

        self:SendMessage("UNIT_HEALTH", button.unit, button.health, button.healthMax)
    else
        self:SendMessage("UNIT_DEATH", button.unit)
    end
end

function Gladdy:UNIT_POWER(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end

    if (not UnitIsDeadOrGhost(uid)) then
        button.power = UnitMana(uid)
        button.powerMax = UnitManaMax(uid)
        button.powerType = UnitPowerType(uid)

        self:SendMessage("UNIT_POWER", button.unit, button.power, button.powerMax, button.powerType)
    else
        self:SendMessage("UNIT_DEATH", button.unit)
    end
end

function Gladdy:UNIT_SPELLCAST_START(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end

    local spell, rank, displayName, icon, startTime, endTime = UnitCastingInfo(uid)
    if not endTime then
        return
    end
    local value = (startTime / 1000) - GetTime()
    local maxValue = (endTime - startTime) / 1000
    self:CastStart(button.unit, spell, icon, value, maxValue, "cast")
end

function Gladdy:UNIT_SPELLCAST_CHANNEL_START(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end

    local spell, rank, displayName, icon, startTime, endTime = UnitChannelInfo(uid)
    if not endTime then
        return
    end
    local value = (endTime / 1000) - GetTime()
    local maxValue = (endTime - startTime) / 1000

    self:CastStart(button.unit, spell, icon, value, maxValue, "channel")
end

function Gladdy:UNIT_SPELLCAST_SUCCEEDED(event, uid, spell)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end
    self:CastSuccess(button.unit, spell)
end

function Gladdy:UNIT_SPELLCAST_DELAYED(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end

    local spell, rank, displayName, icon, startTime, endTime
    local value
    if (event == "UNIT_SPELLCAST_DELAYED") then
        spell, rank, displayName, icon, startTime, endTime = UnitCastingInfo(uid)
    else
        spell, rank, displayName, icon, startTime, endTime = UnitChannelInfo(uid)
    end
    -- the cast can be over by the time the pushback of it arrives
    if (not startTime or not endTime) then
        return
    end
    if (event == "UNIT_SPELLCAST_DELAYED") then
        value = GetTime() - (startTime / 1000)
    else
        value = (endTime / 1000) - GetTime()
    end

    local castBar = Gladdy.modules.Castbar.frames[button.unit]
    castBar.value = value
    castBar.maxValue = (endTime - startTime) / 1000
    castBar.bar:SetMinMaxValues(0, castBar.maxValue)
end

function Gladdy:UNIT_SPELLCAST_STOP(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end
    self:SendMessage("CAST_STOP", button.unit)
end

function Gladdy:UNIT_SPELLCAST_FAILED(event, uid)
    local button = self:GetButton(uid)
    if (not button) then
        return
    end
    self:SendMessage("CAST_STOP", button.unit)
end

Gladdy.eventGrps = {
    ["PARTY_KILL"] = "DEATH",
    ["UNIT_DIED"] = "DEATH",
    ["UNIT_DESTROYED"] = "DEATH",
    ["SWING_DAMAGE"] = "DAMAGE",
    ["RANGE_DAMAGE"] = "DAMAGE",
    ["SPELL_DAMAGE"] = "DAMAGE",
    ["SPELL_PERIODIC_DAMAGE"] = "DAMAGE",
    ["ENVIRONMENTAL_DAMAGE"] = "DAMAGE",
    ["DAMAGE_SHIELD"] = "DAMAGE",
    ["DAMAGE_SPLIT"] = "DAMAGE",
    ["SPELL_AURA_APPLIED"] = "BUFF",
    ["SPELL_PERIODIC_AURA_APPLIED"] = "BUFF",
    ["SPELL_AURA_APPLIED_DOSE"] = "BUFF",
    ["SPELL_PERIODIC_AURA_APPLIED_DOSE"] = "BUFF",
    ["SPELL_AURA_REFRESH"] = "REFRESH",
    ["SPELL_AURA_REMOVED"] = "FADE",
    ["SPELL_PERIODIC_AURA_REMOVED"] = "FADE",
    ["SPELL_AURA_REMOVED_DOSE"] = "FADE",
    ["SPELL_PERIODIC_AURA_REMOVED_DOSE"] = "FADE",
    ["SPELL_CAST_START"] = "CASTSTART",
    ["SPELL_SUMMON"] = "CASTSTART",
    ["SPELL_CREATE"] = "CASTSTART",
    ["SPELL_CAST_SUCCESS"] = "CASTSUCCESS",
    ["SPELL_CAST_FAILED"] = "CASTEND",
    ["SPELL_INTERRUPT"] = "INTERRUPT",
}

function Gladdy.DEATH(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if destUnit then
        self:SendMessage("UNIT_DEATH", destUnit)
    end
end

function Gladdy.DAMAGE(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if destUnit then
        local button = self.buttons[destUnit]
        if (not button) then
            return
        end

        button.damaged = t
    end
end

function Gladdy.BUFF(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if destUnit then
        local button = self.buttons[destUnit]
        if (not button) then
            return
        end
        spellName = (spellID == 31117 or spellID == 43523) and "Unstable Affliction Silence" or spellName

        self:AuraGain(destUnit, spellName, spellID, auraType)

        local Auras = Gladdy.modules.Auras
        local aura = Auras.auras[spellName]

        if (aura and aura.priority >= (Auras.frames[destUnit].priority or 0)) then
            local auraIcon = select(3, GetSpellInfo(spellID))
            local auraExpTime = aura.duration
            if button[DRData:GetSpellCategory(spellID)] then
                auraExpTime = aura.duration * button[DRData:GetSpellCategory(spellID)].diminished
            end

            self:SendMessage("AURA_GAIN", destUnit, spellName, auraIcon, auraExpTime, aura.priority)
            button.spells[spellName] = t
        end
    end
end

function Gladdy.REFRESH(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if destUnit then
        local button = self.buttons[destUnit]
        if (not button) then
            return
        end
        if auraType == AURA_TYPE_DEBUFF then
            local drCat = DRData:GetSpellCategory(spellID)
            if drCat then
                if( not button[drCat] ) then
                    button[drCat] = { reset = 0, diminished = 1.0 }
                end

                local time = GetTime()
                local tracked = button[drCat]

                tracked.reset = time + DRData:GetResetTime()
                tracked.diminished = DRData:NextDR(tracked.diminished)
            end
        end

        if (button.spells[spellName] and t > button.spells[spellName]) then
            self:AuraGain(destUnit, spellName, spellID, auraType)

            local Auras = Gladdy.modules.Auras
            local aura = Auras.auras[spellName]

            if (aura and aura.priority >= (Auras.frames[destUnit].priority or 0)) then
                local auraIcon = select(3, GetSpellInfo(spellID))
                local auraExpTime = aura.duration
                if button[DRData:GetSpellCategory(spellID)] then
                    auraExpTime = aura.duration * button[DRData:GetSpellCategory(spellID)].diminished
                end

                self:SendMessage("AURA_GAIN", destUnit, spellName, auraIcon, auraExpTime, aura.priority)
                button.spells[spellName] = t
            end
        end
    end
end

function Gladdy.FADE(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if destUnit then
        local button = self.buttons[destUnit]
        if (not button) then
            return
        end
        spellName = (spellID == 31117 or spellID == 43523) and "Unstable Affliction Silence" or spellName

        self:AuraFade(destUnit, spellName, spellID, auraType)

        local Auras = Gladdy.modules.Auras
        if (spellName == Auras.frames[destUnit].name) then
            self:SendMessage("AURA_FADE", destUnit)
            button.spells[spellName] = nil
        end
    end
end

function Gladdy.CASTSTART(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if srcUnit then
        local fromTarget = CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_TARGET)
        local fromFocus = CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_FOCUS)

        if (not fromTarget and not fromFocus) then
            local icon = select(3, GetSpellInfo(spellID))
            local castTime = self.CAST_TIMES[spellName] or select(7, GetSpellInfo(spellID)) / 1000
            self:CastStart(srcUnit, spellName, icon, 0, castTime, "cast")
        end
    end
end

function Gladdy.CASTSUCCESS(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if srcUnit then
        self:CastSuccess(srcUnit, spellName)
        self:SendMessage("CAST_STOP", srcUnit)
    end
end

function Gladdy.CASTEND(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if srcUnit then
        local fromTarget = CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_TARGET)
        local fromFocus = CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_FOCUS)

        if (not fromTarget and not fromFocus) then
            self:SendMessage("CAST_STOP", srcUnit)
        end
    end
end

function Gladdy.INTERRUPT(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    if srcUnit then
        self:SendMessage("CAST_STOP", srcUnit)
    end
end

Gladdy.EventParse = {
    ["PARTY_KILL"] = Gladdy.DEATH,
    ["UNIT_DIED"] = Gladdy.DEATH,
    ["UNIT_DESTROYED"] = Gladdy.DEATH,
    ["SWING_DAMAGE"] = Gladdy.DAMAGE,
    ["RANGE_DAMAGE"] = Gladdy.DAMAGE,
    ["SPELL_DAMAGE"] = Gladdy.DAMAGE,
    ["SPELL_PERIODIC_DAMAGE"] = Gladdy.DAMAGE,
    ["ENVIRONMENTAL_DAMAGE"] = Gladdy.DAMAGE,
    ["DAMAGE_SHIELD"] = Gladdy.DAMAGE,
    ["DAMAGE_SPLIT"] = Gladdy.DAMAGE,
    ["SPELL_AURA_APPLIED"] = Gladdy.BUFF,
    ["SPELL_PERIODIC_AURA_APPLIED"] = Gladdy.BUFF,
    ["SPELL_AURA_APPLIED_DOSE"] = Gladdy.BUFF,
    ["SPELL_PERIODIC_AURA_APPLIED_DOSE"] = Gladdy.BUFF,
    ["SPELL_AURA_REFRESH"] = Gladdy.REFRESH,
    ["SPELL_AURA_REMOVED"] = Gladdy.FADE,
    ["SPELL_PERIODIC_AURA_REMOVED"] = Gladdy.FADE,
    ["SPELL_AURA_REMOVED_DOSE"] = Gladdy.FADE,
    ["SPELL_PERIODIC_AURA_REMOVED_DOSE"] = Gladdy.FADE,
    ["SPELL_CAST_START"] = Gladdy.CASTSTART,
    ["SPELL_SUMMON"] = Gladdy.CASTSTART,
    ["SPELL_CREATE"] = Gladdy.CASTSTART,
    ["SPELL_CAST_SUCCESS"] = Gladdy.CASTSUCCESS,
    ["SPELL_CAST_FAILED"] = Gladdy.CASTEND,
    ["SPELL_INTERRUPT"] = Gladdy.INTERRUPT,
}

function Gladdy:COMBAT_LOG_EVENT_UNFILTERED(event, timestamp, eventType, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellID, spellName, spellSchool, auraType, amount, ...)
    -- enemies nobody has targeted or moused over yet have no unit id: pick them up here
    if (sourceGUID and not self.guids[sourceGUID]) then
        self:SpotFromCombatLog(sourceGUID, sourceName, sourceFlags, spellName)
    end
    if (destGUID and not self.guids[destGUID]) then
        self:SpotFromCombatLog(destGUID, destName, destFlags)
    end

    if (not self.eventGrps[eventType]) then
        return
    end

    local srcUnit = self.guids[sourceGUID]
    local destUnit = self.guids[destGUID]

    local t = ("%.1f"):format(GetTime())

    local parsefunc = Gladdy.EventParse[eventType]
    if parsefunc then
        parsefunc(self, sourceFlags, spellID, spellName, spellSchool, auraType, destUnit, srcUnit, t)
    end

    -- cooldown tracker
    if self.cooldownSpellIds[spellName] and srcUnit then
        local unit = srcUnit
        if self.buttons[unit] then
            local unitClass
            local spellId = self.cooldownSpellIds[spellName] -- don't use spellId from combatlog, in case of different spellrank
            if (self.cooldownSpells[self.buttons[unit].class][spellId]) then
                unitClass = self.buttons[unit].class
            else
                unitClass = self.buttons[unit].race
            end
            self:CooldownUsed(unit, unitClass, spellId, spellName)
        end
    end
end

-- A teammate can be taken for an enemy before the client has the arena group (ArenaIdentify base,
-- scoreboard, combat log in the first moments after the load): drop him once the group shows him.
function Gladdy:DropTeammates()
    local playerGuid = UnitGUID("player")
    for guid, unit in pairs(self.guids) do
        if (guid == playerGuid or self:IsInParty(guid)) then
            self.guids[guid] = nil
            self:ResetUnit(unit)
        end
    end
end

function Gladdy:UpdateUnits()
    self:DropTeammates()
    for unit, v in pairs(unitsToCheck) do
        self:UpdateUnit(unit);
    end
end

function Gladdy:UpdateCastBars()

    --[[
        above can randomly start casts, but we also need to stop the casts, if we lose all information
        information can either be lost by losing the unit (e.g. your pet doesn't target the player anymore)
        or they stop the actual cast. therefore sometimes the castbar may disappear, even though the player hasn't stopped the cast
     ]]
    for i = 1, 5 do
        local button = self.buttons["arena" .. i]
        if button and button.guid ~= UnitGUID("target") and button.guid ~= UnitGUID("focus") then
            local spell, rank, displayName, icon, startTime, endTime, event
            local value
            -- check if any relevant unit that isn't target or focus, but still equal to arena1-5 is casting
            for uid, v in pairs(unitsToCheck) do
                if button.guid == UnitGUID(uid) then
                    spell, rank, displayName, icon, startTime, endTime = UnitCastingInfo(uid)
                    event = "cast"
                    if startTime then
                        value = GetTime() - (startTime / 1000)
                    end
                    -- try to have a backup in case server returns UnitCastingInfo data when it should be UnitChannelInfo
                    if not spell or channelSpells[spell] then
                        spell, rank, displayName, icon, startTime, endTime = UnitChannelInfo(uid)
                        if endTime then
                            value = (endTime / 1000) - GetTime()
                        end
                        event = "channel"
                    end
                end
            end

            if spell then
                self:SendMessage("CAST_START", button.unit, spell, icon, value, (endTime - startTime) / 1000, event)
            elseif not spell and not self.db.castBarGuesses then
                self:SendMessage("CAST_STOP", button.unit)
            end
        end
    end
end

function Gladdy:UpdateUnit(unit)
    local guid = UnitGUID(unit)
    if (guid and self:IsValid(unit)) then
        self:UpdateGUID(guid, unit)
    end
end

function Gladdy:PLAYER_TARGET_CHANGED()
    local guid = UnitGUID("target")
    if (guid and self:IsValid("target")) then
        self:UpdateGUID(guid, "target")
    end

    for k, v in pairs(self.buttons) do
        self:Call("Highlight", "Toggle", k, "target", guid and guid == v.guid)
    end
end

function Gladdy:PLAYER_FOCUS_CHANGED()
    local guid = UnitGUID("focus")
    if (guid and self:IsValid("focus")) then
        self:UpdateGUID(guid, "focus")
    end

    for k, v in pairs(self.buttons) do
        self:Call("Highlight", "Toggle", k, "focus", guid and guid == v.guid)
    end
end

function Gladdy:UPDATE_MOUSEOVER_UNIT()
    local guid = UnitGUID("mouseover")
    if (guid and self:IsValid("mouseover")) then
        self:UpdateGUID(guid, "mouseover")
    end
end

function Gladdy:UNIT_TARGET(event, uid)
    if (UnitIsPartyLeader(uid) and UnitName(uid) ~= UnitName("player")) then
        local unit = uid .. "target"
        local guid = UnitGUID(unit)
        if (guid and self:IsValid(unit)) then
            self:UpdateGUID(guid, unit)
        end

        for k, v in pairs(self.buttons) do
            self:Call("Highlight", "Toggle", k, "leader", guid and guid == v.guid)
        end
    end
end

function Gladdy:OnCommReceived(prefix, message, dest, sender)
    -- hack, to avoid faulty messages from ArenaIdentify (not server sent)
    if dest ~= "WHISPER" then
        return
    end
    ----
    -- Moonwell server, at the gates: an enemy out of sight (stealth), name and guid only. His frame is
    -- kept empty, but its click macro is set now, out of combat (a secure button cannot be changed in
    -- combat), so a click targets him the moment he comes out (Clicks:CheckAttributes)
    if (prefix == "GladdyHidden") then
        local name, guid = strsplit(',', message)
        if (not name or name == "" or not guid or self.guids[guid] or self:IsInParty(guid) or not self.curBracket) then
            return
        end
        for i = 1, self.curBracket do
            local b = self.buttons["arena" .. i]
            if (b and b.reservedGuid == guid) then
                return
            end
        end
        for i = 1, self.curBracket do
            local b = self.buttons["arena" .. i]
            if (b and (not b.name or b.name == "") and b.reservedGuid == "") then
                b.reservedGuid = guid
                b.reservedName = name
                return
            end
        end
        return
    end
    if (prefix == "Gladdy" and sender ~= UnitName("player")) then
        -- race (token) is the 12th field of the Moonwell server notice: sent when an enemy comes into sight
        -- buffs (13th): the spell IDs of the enemy's buffs, ':'-separated, empty = none; missing from an older server
        local name, guid, class, classLoc, raceLoc, spec, health, healthMax, power, powerMax, powerType, race, buffs = strsplit(',', message)
        health, healthMax = tonumber(health), tonumber(healthMax)
        power, powerMax, powerType = tonumber(power), tonumber(powerMax), tonumber(powerType)
        if (not guid or not class or not RAID_CLASS_COLORS[class] or not health or not healthMax or healthMax == 0
                or not power or not powerMax or powerMax == 0 or self:IsInParty(guid)) then
            return
        end
        if (race and not self.cooldownSpells[race]) then
            race = nil
        end
        local unit = self.guids[guid]
        if (not unit) then
            unit = self:EnemySpotted(name, guid, class, classLoc, raceLoc, race)
            local spotted = unit and self.buttons[unit]
            if (spotted and spotted.guid == guid) then
                spotted.lastCooldownSpell = 1
                self:UpdateCooldowns(spotted)
            end
        end

        local button = self.buttons[unit]
        if (not button) then
            return
        end

        button.health = health
        button.healthMax = healthMax
        self:SendMessage("UNIT_HEALTH", unit, health, healthMax)

        button.power = power
        button.powerMax = powerMax
        button.powerType = powerType
        self:SendMessage("UNIT_POWER", unit, power, powerMax, powerType)

        if (spec ~= "") then
            self:DetectSpec(unit, spec)
        end

        -- the same look at the enemy's buffs as targeting him gives: the setup announcement reads
        -- the class buffs from it, and "no buffs" now counts as seen too
        if (buffs) then
            button.buffs = {}
            button.auraScanned = true
            for id in buffs:gmatch("%d+") do
                local aura = GetSpellInfo(tonumber(id))
                if (aura) then
                    button.buffs[aura] = true
                    self:DetectSpecFromBuff(unit, aura)
                end
            end
        end
    end
end

function Gladdy:GetButton(uid)
    local guid = UnitGUID(uid)
    local unit = self.guids[guid]

    return self.buttons[unit]
end

function Gladdy:AuraGain(unit, aura, spellID, auraType)
    local button = self.buttons[unit]
    if (not button) then
        return
    end
    if (aura) then
        button.buffs = button.buffs or {}
        button.buffs[aura] = true
    end

    if auraType == AURA_TYPE_DEBUFF then
        local drCat = DRData:GetSpellCategory(spellID)
        if drCat then
            -- See if we should reset it back to undiminished
            local tracked = button[drCat]
            if( tracked and tracked.reset <= GetTime() ) then
                tracked.diminished = 1.0
            end
        end
    end
    if (aura == self.NS) then
        button.ns = true
    elseif (aura == self.NF) then
        button.nf = true
    elseif (aura == self.POM) then
        button.pom = true
    elseif (aura == self.FD) then
        button.fd = true
    end

    self:Call("Announcements", "CheckDrink", unit, aura)
    self:DetectSpecFromBuff(unit, aura)
end

function Gladdy:AuraFade(unit, aura, spellID, auraType)
    local button = self.buttons[unit]
    if (not button) then
        return
    end

    if auraType == AURA_TYPE_DEBUFF then
        local drCat = DRData:GetSpellCategory(spellID)
        if drCat then
            if( not button[drCat] ) then
                button[drCat] = { reset = 0, diminished = 1.0 }
            end

            local time = GetTime()
            local tracked = button[drCat]

            tracked.reset = time + DRData:GetResetTime()
            tracked.diminished = DRData:NextDR(tracked.diminished)
        end
    end

    if (aura == self.NS) then
        button.ns = false
    elseif (aura == self.NF) then
        button.nf = false
    elseif (aura == self.POM) then
        button.pom = false
    elseif (aura == self.FD) then
        button.fd = false
    end
end

function Gladdy:CastStart(unit, spell, icon, value, maxValue, event)
    local button = self.buttons[unit]
    if (not button) then
        return
    end

    if (button.ns or button.pom or (button.nf and spell == self.SHADOWBOLT) or self.INSTANT[spell]) then
        self:CastSuccess(unit, spell)
        return
    elseif (button.fd and self.SUMMON[spell]) then
        maxValue = 0.5
    end
    self:SendMessage("CAST_START", unit, spell, icon, value, maxValue, event)
    self:DetectSpec(unit, self.specSpells[spell])
end

function Gladdy:CastSuccess(unit, spell)
    self:DetectSpec(unit, self.specSpells[spell])
end

-- A spec buff on an enemy. One given by a teammate (Divine Spirit from a discipline priest on
-- the warrior) names the spec of the only enemy of the giving class; with two of that class
-- nobody can tell whose buff it is
function Gladdy:DetectSpecFromBuff(unit, aura)
    local button = self.buttons[unit]
    if (not aura or not button) then
        return
    end
    local team = self.teamSpecBuffs[aura]
    if (not team) then
        self:DetectSpec(unit, self.specBuffs[aura])
        return
    end
    local giver, spec = team.class, team.spec
    if (button.class == giver) then
        self:DetectSpec(unit, spec)
        return
    end
    local found
    for k, b in pairs(self.buttons) do
        if (b.class == giver) then
            if (found) then
                return
            end
            found = k
        end
    end
    if (found) then
        self:DetectSpec(found, spec)
    end
end

function Gladdy:DetectSpec(unit, spec)
    local button = self.buttons[unit]
    if (not button or not spec or button.spec ~= "") then
        return
    end
    local classSpecs = self.classSpecs[button.class]
    if (classSpecs and not classSpecs[spec]) then
        return -- a party aura of a teammate, not this enemy's own talent
    end

    button.spec = spec
    button.specGuess = ""
    self:SendMessage("UNIT_SPEC", unit, spec)

    -- update cooldown tracker
    --[[
        All of this could possibly be handled in a "once they're used, they show up"-manner
        but I PERSONALLY prefer it this way. It also meant less work and makes spec-specific cooldowns easier
    ]]
    if (self.db.cooldown) then
        local class = self.buttons[unit].class
        local race = self.buttons[unit].race
        for k, v in pairs(self.cooldownSpells[class]) do
            --if (self.db.cooldownList[k] ~= false and self.db.cooldownList[class] ~= false) then
            if (type(v) == "table" and ((v.spec ~= nil and v.spec == spec) or (v.notSpec ~= nil and v.notSpec ~= spec))) then
                local button = self.buttons[unit]

                local sharedCD = false
                if (type(v) == "table" and v.sharedCD ~= nil and v.sharedCD.cd == nil) then
                    for spellId, _ in pairs(v.sharedCD) do
                        for i = 1, button.lastCooldownSpell do
                            local icon = button.spellCooldownFrame["icon" .. i]
                            if (icon.spellId == spellId) then
                                sharedCD = true
                            end
                        end
                    end
                end
                if sharedCD then
                    return
                end

                local icon = button.spellCooldownFrame["icon" .. button.lastCooldownSpell]
                icon:Show()
                icon.texture:SetTexture(self.spellTextures[k])
                icon.spellId = k
                button.spellCooldownFrame["icon" .. button.lastCooldownSpell] = icon
                button.lastCooldownSpell = button.lastCooldownSpell + 1
            end
        end
        --end
    end
    ----------------------
    --- RACE FUNCTIONALITY
    ----------------------
    local race = self.buttons[unit].race
    if self.cooldownSpells[race] then
        for k, v in pairs(self.cooldownSpells[race]) do
            --if (self.db.cooldownList[k] ~= false and self.db.cooldownList[class] ~= false) then
            if (type(v) == "table" and ((v.spec ~= nil and v.spec == spec) or (v.notSpec ~= nil and v.notSpec ~= spec))) then
                local button = self.buttons[unit]
                local sharedCD = false
                if (type(v) == "table" and v.sharedCD ~= nil and v.sharedCD.cd == nil) then
                    for spellId, _ in pairs(v.sharedCD) do
                        for i = 1, button.lastCooldownSpell do
                            local icon = button.spellCooldownFrame["icon" .. i]
                            if (icon.spellId == spellId) then
                                sharedCD = true
                            end
                        end
                    end
                end
                if sharedCD then
                    return
                end

                local icon = button.spellCooldownFrame["icon" .. button.lastCooldownSpell]
                icon:Show()
                icon.texture:SetTexture(self.spellTextures[k])
                icon.spellId = k
                button.spellCooldownFrame["icon" .. button.lastCooldownSpell] = icon
                button.lastCooldownSpell = button.lastCooldownSpell + 1
            end
        end
    end
end

function Gladdy:IsValid(uid)
    if (UnitExists(uid) and UnitName(uid) and UnitIsPlayer(uid) and UnitCanAttack("player", uid) and not UnitIsCharmed(uid) and not UnitIsCharmed("player")) then
        return true
    end
end

function Gladdy:UpdateCooldowns(button)
    local class = button.class
    local race = button.race

    if (self.db.cooldown) then
        for k, v in pairs(self.cooldownSpells[class] or {}) do
            if (type(v) ~= "table" or (type(v) == "table" and v.spec == nil and v.notSpec == nil)) then
                -- see if we have shared cooldowns without a cooldown defined
                -- e.g. hunter traps have shared cooldowns, so only display one trap instead all of them
                local sharedCD = false
                if (type(v) == "table" and v.sharedCD ~= nil and v.sharedCD.cd == nil) then
                    for spellId, _ in pairs(v.sharedCD) do
                        for i = 1, button.lastCooldownSpell do
                            local icon = button.spellCooldownFrame["icon" .. i]
                            if (icon.spellId == spellId) then
                                sharedCD = true
                            end
                        end
                    end
                end

                if (not sharedCD) then
                    local icon = button.spellCooldownFrame["icon" .. button.lastCooldownSpell]
                    icon:Show()
                    icon.spellId = k
                    icon.texture:SetTexture(self.spellTextures[k])
                    button.spellCooldownFrame["icon" .. button.lastCooldownSpell] = icon
                    button.lastCooldownSpell = button.lastCooldownSpell + 1
                end
            end
        end
        ----
        -- RACE FUNCTIONALITY
        ----

        for k, v in pairs(race and self.cooldownSpells[race] or {}) do
            if (type(v) ~= "table" or (type(v) == "table" and v.spec == nil and v.notSpec == nil)) then
                local icon = button.spellCooldownFrame["icon" .. button.lastCooldownSpell]
                icon:Show()
                icon.spellId = k
                icon.texture:SetTexture(self.spellTextures[k])
                button.spellCooldownFrame["icon" .. button.lastCooldownSpell] = icon
                button.lastCooldownSpell = button.lastCooldownSpell + 1
            end
        end
    end
end

function Gladdy:UpdateGUID(guid, uid)
    local unit = self.guids[guid]
    if (not unit) then
        local name = UnitName(uid)
        local classLoc, class = UnitClass(uid)
        local raceLoc, race = UnitRace(uid)
        unit = self:EnemySpotted(name, guid, class, classLoc, raceLoc, race)
        if (unit and self.db.arenaIdentifyEnabled) then
            self:Call("ArenaIdentify", "ScanUnit", uid)
        end
    end
    if unit then
        local button = self.buttons[unit]
        local classLoc, class = UnitClass(uid)
        local raceLoc, race = UnitRace(uid)
        -- update cooldown tracker
        if button then
            button.race = race
            button.lastCooldownSpell = 1
            self:UpdateCooldowns(button)
        end
    end
    self:UNIT_AURA(nil, uid)
    self:UNIT_HEALTH(nil, uid)
    self:UNIT_POWER(nil, uid)

end

function Gladdy:EnemySpotted(name, guid, class, classLoc, raceLoc, race)
    if name == "Unknown" or self:IsInParty(guid) then
        return
    end

    local units = {[1] = 0,[2] = 0, [3] = 0}
    local reserved
    for i=1, self.curBracket do
        local b = self.buttons["arena" .. i]
        if b and (b.name ~= "" and b.name) then
            units[i] = 1
        elseif b and b.reservedGuid ~= "" then
            -- kept at the gates for an enemy in stealth (GladdyHidden): his frame already has the click macro
            units[i] = 1
            if (b.reservedGuid == guid) then
                reserved = i
            end
        end
    end
    local free
    for i = 1, self.curBracket do
        if units[i] == 0 then
            free = i
            break
        end
    end
    if (reserved) then
        free = reserved
    end
    if (not free) then
        return -- every frame is taken: never overwrite a known enemy
    end
    self.curUnit = free
    if (not reserved and (class == "ROGUE" or class == "WARRIOR" or class == "HUNTER") and units[self.curBracket] == 0) then
        self.curUnit = self.curBracket
    end
    local unit = "arena" .. self.curUnit
    self.guids[guid] = unit

    local button = self.buttons[unit]
    if (not button) then
        return
    end

    button.name = name
    button.guid = guid
    button.class = class
    button.classLoc = classLoc
    button.raceLoc = raceLoc
    button.race = race or button.race
    if (button.spec == "") then
        button.specGuess = self.specGuesses[class] or ""
    end

    self:SendMessage("ENEMY_SPOTTED", unit)

    button:SetAlpha(1)

    return unit
end

local POWER_BY_CLASS = { WARRIOR = 1, ROGUE = 3 }

-- Combat-log discovery. The log gives guid + name but no class, so the class comes from the
-- ArenaIdentify base (enemies met before) or from a class-only spell the enemy has just cast.
function Gladdy:SpotFromCombatLog(guid, name, flags, spellName)
    -- 0x400 = player, 0x040 = hostile
    if (not self.curBracket or type(flags) ~= "number" or bit.band(flags, 0x440) ~= 0x440) then
        return
    end
    if (not name or name == "" or name == "Unknown" or name == UNKNOWN or guid == UnitGUID("player")) then
        return
    end

    local class, classLoc, raceLoc, race, _
    local realm = self.db.scanTable and self.db.scanTable[GetRealmName()]
    local saved = realm and realm[guid]
    if (saved) then
        _, _, class, classLoc, raceLoc, race = strsplit(",", saved)
    end
    if (not class or not RAID_CLASS_COLORS[class]) then
        class = type(spellName) == "string" and self.classBySpell[spellName] or nil
        classLoc, raceLoc, race = nil, nil, nil
    end
    if (not class) then
        return
    end
    if (not classLoc) then
        classLoc = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or (class:sub(1, 1) .. class:sub(2):lower())
    end
    if (race and not self.cooldownSpells[race]) then
        race = nil
    end

    local unit = self:EnemySpotted(name, guid, class, classLoc, raceLoc or "", race)
    local button = unit and self.buttons[unit]
    if (not button or button.guid ~= guid) then
        return
    end

    button.lastCooldownSpell = 1
    self:UpdateCooldowns(button)

    -- real numbers arrive with the first unit id (target, mouseover, a teammate's target)
    button.health, button.healthMax = 100, 100
    self:SendMessage("UNIT_HEALTH", unit, 100, 100)
    button.power, button.powerMax, button.powerType = 100, 100, POWER_BY_CLASS[class] or 0
    self:SendMessage("UNIT_POWER", unit, 100, 100, button.powerType)
end

function Gladdy:IsInParty(guid)
    for i = 1, GetNumPartyMembers() do
        if guid == UnitGUID("party" .. i) then
            return true
        end
    end
    for i = 1, GetNumRaidMembers() do
        if guid == UnitGUID("raid" .. i) then
            return true
        end
    end
    return false
end

function Gladdy:CooldownUsed(unit, unitClass, spellId, spellName)
    local button = self.buttons[unit]
    if not button then
        return
    end
    -- if (self.db.cooldownList[spellId] == false) then return end

    local cooldown = self.cooldownSpells[unitClass][spellId]
    local cd = cooldown
    if (type(cooldown) == "table") then
        -- return if the spec doesn't have a cooldown for this spell
        --if (arenaSpecs[unit] ~= nil and cooldown.notSpec ~= nil and arenaSpecs[unit] == cooldown.notSpec) then return end
        if (button.spec ~= nil and cooldown.notSpec ~= nil and button.spec == cooldown.notSpec) then
            return
        end

        -- check if we need to reset other cooldowns because of this spell
        if (cooldown.resetCD ~= nil) then
            for k, v in pairs(cooldown.resetCD) do
                self:CooldownReady(button, k, false)
            end
        end

        -- check if there is a special cooldown for the units spec
        --if (arenaSpecs[unit] ~= nil and cooldown[arenaSpecs[unit]] ~= nil) then
        if (button.spec ~= nil and cooldown[button.spec] ~= nil) then
            cd = cooldown[button.spec]
        else
            cd = cooldown.cd
        end

        -- check if there is a shared cooldown with an other spell
        if (cooldown.sharedCD ~= nil) then
            local sharedCD = cooldown.sharedCD.cd and cooldown.sharedCD.cd or cd

            for k, v in pairs(cooldown.sharedCD) do
                if (k ~= "cd") then
                    self:CooldownStart(button, k, sharedCD)
                end
            end
        end
    end

    if (self.db.cooldown) then
        -- start cooldown
        self:CooldownStart(button, spellId, cd)
    end

    --[[ announcement
    if (self.db.cooldownAnnounce or self.db.cooldownAnnounceList[spellId] or self.db.cooldownAnnounceList[unitClass]) then
       self:SendAnnouncement(string.format(L["COOLDOWN USED: %s (%s) used %s - %s sec. cooldown"], UnitName(unit), UnitClass(unit), spellName, cd), RAID_CLASS_COLORS[UnitClass(unit)], self.db.cooldownAnnounceList[spellId] and self.db.cooldownAnnounceList[spellId] or self.db.announceType)
    end]]

    --[[ sound file
    if (db.cooldownSoundList[spellId] ~= nil and db.cooldownSoundList[spellId] ~= "disabled") then
       PlaySoundFile(LSM:Fetch(LSM.MediaType.SOUND, db.cooldownSoundList[spellId]))
    end  ]]
end

function Gladdy:CooldownStart(button, spellId, duration)
    -- starts timer frame
    if not duration or duration == nil or type(duration) ~= "number" then
        return
    end
    for i = 1, button.lastCooldownSpell + 1 do
        if (button.spellCooldownFrame["icon" .. i].spellId == spellId) then
            local frame = button.spellCooldownFrame["icon" .. i]
            frame.active = true
            frame.timeLeft = duration
            if (not Gladdy.db.cooldownDisableCircle) then frame.cooldown:SetCooldown(GetTime(), duration) end
            frame:SetScript("OnUpdate", function(self, elapsed)
                self.timeLeft = self.timeLeft - elapsed
                local timeLeft = ceil(self.timeLeft)
                if timeLeft >= 540 then
                    self.cooldownFont:SetText(ceil(timeLeft / 60) .. "m")
                    self.cooldownFont:SetFont(Gladdy.LSM:Fetch("font", Gladdy.db.cooldownFont), Gladdy.db.cooldownSize / 3.1 * Gladdy.db.cooldownFontScale, "OUTLINE")
                elseif timeLeft < 540 and timeLeft >= 60 then
                    -- more than 1 minute
                    self.cooldownFont:SetText(ceil(timeLeft / 60) .. "m")
                    self.cooldownFont:SetFont(Gladdy.LSM:Fetch("font", Gladdy.db.cooldownFont), Gladdy.db.cooldownSize / 2.15 * Gladdy.db.cooldownFontScale, "OUTLINE")
                elseif timeLeft < 60 and timeLeft > 0 then
                    -- between 60s and 21s (green)
                    self.cooldownFont:SetFont(Gladdy.LSM:Fetch("font", Gladdy.db.cooldownFont), Gladdy.db.cooldownSize / 2.15 * Gladdy.db.cooldownFontScale, "OUTLINE")
                    self.cooldownFont:SetText(timeLeft)
                else
                    self.cooldownFont:SetText("")
                end
                if (self.timeLeft <= 0) then
                    Gladdy:CooldownReady(button, spellId, frame)
                end
                if (self.timeLeft <= 0) then
                    Gladdy:CooldownReady(button, spellId, frame)
                end
            end)
        end
    end
end

function Gladdy:CooldownReady(button, spellId, frame)
    if (frame == false) then
        for i = 1, button.lastCooldownSpell do
            frame = button.spellCooldownFrame["icon" .. i]

            if (frame.spellId == spellId) then
                frame.active = false
                frame.cooldown:Hide()
                frame.cooldownFont:SetText("")
                frame:SetScript("OnUpdate", nil)
            end
        end
    else
        frame.active = false
        frame.cooldown:Hide()
        frame.cooldownFont:SetText("")
        frame:SetScript("OnUpdate", nil)
    end
end
