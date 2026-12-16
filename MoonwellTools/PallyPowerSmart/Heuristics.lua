-- Heuristics: spec detection that works at unlimited range.
-- Group members' power type and auras replicate zone-wide; the combat log
-- reveals spec-defining talent casts once people start playing.

local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Heuristics = {}
NS.Heuristics = Heuristics

-- 8606 has no UnitPowerMax; the retail name is only defined by the bundled
-- !compatibility folders of other addons (Details, WeakAuras), which load after
-- MoonwellTools alphabetically. Resolve it per call instead of caching a global
-- that may not exist yet, and fall back to the native UnitManaMax.
local function GetUnitPowerMax(unit, powerType)
	local fn = _G.UnitPowerMax
	if fn then
		local ok, value = pcall(fn, unit, powerType)
		if ok and value then
			return value
		end
	end
	local ok, value = pcall(UnitManaMax, unit)
	if ok and value then
		return value
	end
	return 0
end

-- buff auras that pin a spec (seen via UnitBuff on group members at any range)
local SPEC_AURAS = {
	-- Druid
	[768]   = {"DRUID", "FERAL"},        -- Cat Form
	[5487]  = {"DRUID", "FERAL_TANK"},   -- Bear Form
	[9634]  = {"DRUID", "FERAL_TANK"},   -- Dire Bear Form
	[17007] = {"DRUID", "FERAL"},        -- Leader of the Pack (talent aura)
	[24858] = {"DRUID", "BALANCE"}, -- Moonkin Form
	[33891] = {"DRUID", "RESTO"},   -- Tree of Life (TBC)
	-- Priest
	[15473] = {"PRIEST", "SHADOW"}, -- Shadowform
	-- Shaman (short-duration but still useful if sweep catches them)
	[16166] = {"SHAMAN", "ELE"},    -- Elemental Mastery
	[30823] = {"SHAMAN", "ENH"},    -- Shamanistic Rage (TBC)
	-- Warrior
	[12292] = {"WARRIOR", "FURY"},  -- Death Wish
}

-- spec-defining casts (31-point talents and friends), SPELL_CAST_SUCCESS in the combat log
local CLEU_SPELLS = {
	-- Druid
	[768]   = {"DRUID", "FERAL"}, [5487] = {"DRUID", "FERAL_TANK"}, [9634] = {"DRUID", "FERAL_TANK"},
	[24858] = {"DRUID", "BALANCE"},
	[18562] = {"DRUID", "RESTO"},   -- Swiftmend
	[17116] = {"DRUID", "RESTO"},   -- Nature's Swiftness (druid)
	[5570]  = {"DRUID", "BALANCE"}, [24974] = {"DRUID", "BALANCE"}, [24975] = {"DRUID", "BALANCE"},
	[24976] = {"DRUID", "BALANCE"}, [24977] = {"DRUID", "BALANCE"}, -- Insect Swarm
	[16914] = {"DRUID", "BALANCE"}, [17401] = {"DRUID", "BALANCE"}, [17402] = {"DRUID", "BALANCE"}, -- Hurricane
	[33876] = {"DRUID", "FERAL"}, [33878] = {"DRUID", "FERAL_TANK"}, -- Mangle Cat / Mangle Bear (TBC)
	[33891] = {"DRUID", "RESTO"},   -- Tree of Life (TBC)
	[33831] = {"DRUID", "BALANCE"}, -- Force of Nature (TBC)
	-- Paladin
	[20473] = {"PALADIN", "HOLY"}, [20929] = {"PALADIN", "HOLY"}, [20930] = {"PALADIN", "HOLY"},
	[27174] = {"PALADIN", "HOLY"}, [33072] = {"PALADIN", "HOLY"}, -- Holy Shock r1-5
	[20216] = {"PALADIN", "HOLY"},  -- Divine Favor
	[20066] = {"PALADIN", "RET"},   -- Repentance
	[35395] = {"PALADIN", "RET"},   -- Crusader Strike (TBC)
	[20925] = {"PALADIN", "PROT"}, [20927] = {"PALADIN", "PROT"}, [20928] = {"PALADIN", "PROT"},
	[27179] = {"PALADIN", "PROT"}, -- Holy Shield r1-4
	[31935] = {"PALADIN", "PROT"}, [32699] = {"PALADIN", "PROT"}, [32700] = {"PALADIN", "PROT"}, -- Avenger's Shield (TBC)
	-- Warrior (informational; tank role still comes from MT/MA flags)
	[23922] = {"WARRIOR", "PROT"}, [23923] = {"WARRIOR", "PROT"},
	[23924] = {"WARRIOR", "PROT"}, [23925] = {"WARRIOR", "PROT"},
	[25258] = {"WARRIOR", "PROT"}, [30356] = {"WARRIOR", "PROT"}, -- Shield Slam r1-6
	[12975] = {"WARRIOR", "PROT"},  -- Last Stand
	[12809] = {"WARRIOR", "PROT"},  -- Concussion Blow
	[20243] = {"WARRIOR", "PROT"}, [30016] = {"WARRIOR", "PROT"}, [30022] = {"WARRIOR", "PROT"}, -- Devastate (TBC)
	[12294] = {"WARRIOR", "ARMS"}, [21551] = {"WARRIOR", "ARMS"},
	[21552] = {"WARRIOR", "ARMS"}, [21553] = {"WARRIOR", "ARMS"},
	[25248] = {"WARRIOR", "ARMS"}, [30330] = {"WARRIOR", "ARMS"}, -- Mortal Strike r1-6
	[12328] = {"WARRIOR", "ARMS"},  -- Sweeping Strikes
	[23881] = {"WARRIOR", "FURY"}, [23892] = {"WARRIOR", "FURY"},
	[23893] = {"WARRIOR", "FURY"}, [23894] = {"WARRIOR", "FURY"},
	[25251] = {"WARRIOR", "FURY"}, [30335] = {"WARRIOR", "FURY"}, -- Bloodthirst r1-6
	[12292] = {"WARRIOR", "FURY"},  -- Death Wish
	-- Priest
	[15473] = {"PRIEST", "SHADOW"}, -- Shadowform
	[15286] = {"PRIEST", "SHADOW"}, -- Vampiric Embrace
	[15487] = {"PRIEST", "SHADOW"}, -- Silence
	[34914] = {"PRIEST", "SHADOW"}, [34916] = {"PRIEST", "SHADOW"}, [34917] = {"PRIEST", "SHADOW"}, -- Vampiric Touch (TBC)
	[10060] = {"PRIEST", "DISC"},   -- Power Infusion
	[14751] = {"PRIEST", "DISC"},   -- Inner Focus
	[33206] = {"PRIEST", "DISC"},   -- Pain Suppression (TBC)
	[724]   = {"PRIEST", "HOLY"},   -- Lightwell
	[34861] = {"PRIEST", "HOLY"}, [34863] = {"PRIEST", "HOLY"}, [34864] = {"PRIEST", "HOLY"},
	[34865] = {"PRIEST", "HOLY"}, [34866] = {"PRIEST", "HOLY"}, -- Circle of Healing (TBC)
	-- Shaman
	[17364] = {"SHAMAN", "ENH"},    -- Stormstrike
	[30823] = {"SHAMAN", "ENH"},    -- Shamanistic Rage (TBC)
	[16166] = {"SHAMAN", "ELE"},    -- Elemental Mastery
	[30706] = {"SHAMAN", "ELE"},    -- Totem of Wrath (TBC)
	[974]   = {"SHAMAN", "RESTO"}, [32593] = {"SHAMAN", "RESTO"}, [32594] = {"SHAMAN", "RESTO"}, -- Earth Shield
	[16188] = {"SHAMAN", "RESTO"},  -- Nature's Swiftness (shaman)
	[16190] = {"SHAMAN", "RESTO"},  -- Mana Tide Totem
}

-- units we care about; pets excluded (no spec)
local raidUnits, partyUnits = {}, {}
for i = 1, 40 do raidUnits[i] = "raid" .. i end
partyUnits[1] = "player"
for i = 1, 4 do partyUnits[i + 1] = "party" .. i end

function Heuristics:GroupUnits()
	return IsInRaid() and raidUnits or partyUnits
end

-- guid -> unit map for fast combat-log filtering
local guidToUnit = {}
NS.guidToUnit = guidToUnit

function Heuristics:RebuildGroupIndex()
	wipe(guidToUnit)
	for _, unit in ipairs(self:GroupUnits()) do
		if UnitExists(unit) then
			local guid = UnitGUID(unit)
			if guid then
				guidToUnit[guid] = unit
			end
		end
	end
end

function Heuristics:SweepUnit(unit)
	if not UnitExists(unit) or not UnitIsPlayer(unit) then return end
	local guid = UnitGUID(unit)
	local class = select(2, UnitClass(unit))
	local name = GetUnitName(unit, true)
	if not guid or not class then return end

	-- druids: current power type betrays cat/bear form at any range
	if class == "DRUID" then
		local power = UnitPowerType(unit)
		if power == 1 then -- rage = bear form = tank
			local _, changed = NS.Registry:SetSpec(guid, name, class, "FERAL_TANK", "heuristic")
			if changed then NS.Broadcast:ShareDetected(name, class, "FERAL_TANK") end
		elseif power == 3 then -- energy = cat form = DPS
			local _, changed = NS.Registry:SetSpec(guid, name, class, "FERAL", "heuristic")
			if changed then NS.Broadcast:ShareDetected(name, class, "FERAL") end
		elseif power == 0 and UnitLevel(unit) == 70 then
			local maxMana = GetUnitPowerMax(unit, 0)
			if maxMana > 0 and maxMana < 6400 then
				local _, changed = NS.Registry:SetSpec(guid, name, class, "FERAL", "heuristic")
				if changed then NS.Broadcast:ShareDetected(name, class, "FERAL") end
			end
		end
	end

	-- buff scan for forms and shadowform
	for i = 1, 40 do
		local buffName, _, _, _, _, _, _, _, _, spellId = UnitBuff(unit, i)
		if not buffName then break end
		local hit = spellId and SPEC_AURAS[spellId]
		if hit and hit[1] == class then
			local _, changed = NS.Registry:SetSpec(guid, name, class, hit[2], "heuristic")
			if changed then NS.Broadcast:ShareDetected(name, class, hit[2]) end
		end
	end

	-- shamans: low mana pool at max level strongly suggests Enhancement
	if class == "SHAMAN" and UnitLevel(unit) == 70 then
		local maxMana = GetUnitPowerMax(unit, 0)
		if maxMana > 0 and maxMana < 6000 then
			local _, changed = NS.Registry:SetSpec(guid, name, class, "ENH", "heuristic")
			if changed then NS.Broadcast:ShareDetected(name, class, "ENH") end
		end
	end

	-- paladins: PallyPower already synced their blessing talents; use as a weak proxy
	if class == "PALADIN" and AllPallys and AllPallys[name] then
		local info = AllPallys[name]
		local impWis = info[1] and NS.Rules:Talent(name, 1) or 0
		local impMight = info[2] and NS.Rules:Talent(name, 2) or 0
		local sanc = info[6] and tonumber(info[6].rank) or 0
		if sanc > 0 then
			NS.Registry:SetSpec(guid, name, class, "PROT", "proxy")
		elseif impWis > 0 and impMight == 0 then
			NS.Registry:SetSpec(guid, name, class, "HOLY", "proxy")
		elseif impMight > 0 and impWis == 0 then
			NS.Registry:SetSpec(guid, name, class, "RET", "proxy")
		end
	end
end

function Heuristics:SweepGroup()
	for _, unit in ipairs(self:GroupUnits()) do
		self:SweepUnit(unit)
	end
end

function Heuristics:OnCLEU(...)
	-- 2.4.3 combat-log layout (no hideCaster / raid flags):
	--   timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags,
	--   spellId, spellName, spellSchool
	local subevent = select(2, ...)
	if subevent ~= "SPELL_CAST_SUCCESS" then return end
	local sourceGUID = select(3, ...)
	local sourceName = select(4, ...)
	local spellId = select(9, ...)
	if type(spellId) ~= "number" then return end
	local hit = spellId and CLEU_SPELLS[spellId]
	if not hit then return end
	local unit = guidToUnit[sourceGUID]
	if not unit then return end
	local class = select(2, UnitClass(unit))
	if class ~= hit[1] then return end
	local sName = sourceName or GetUnitName(unit, true)
	local _, changed = NS.Registry:SetSpec(sourceGUID, sName, class, hit[2], "heuristic")
	if changed then NS.Broadcast:ShareDetected(sName, class, hit[2]) end
end
