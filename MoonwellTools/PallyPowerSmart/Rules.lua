local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Rules = {}
NS.Rules = Rules

Rules.BLESSINGS = PallyPower.isWrath and {1, 2, 3, 4} or {1, 2, 3, 4, 5, 6}

Rules.BlessingNames = {
	[1] = "Wisdom", [2] = "Might", [3] = "Kings",
}
if PallyPower.isWrath then
	Rules.BlessingNames[4] = "Sanctuary"
else
	Rules.BlessingNames[4] = "Salvation"
	Rules.BlessingNames[5] = "Light"
	Rules.BlessingNames[6] = "Sanctuary"
end

Rules.BlessingShort = {
	[1] = "Wis", [2] = "Mgt", [3] = "Kng",
}
if PallyPower.isWrath then
	Rules.BlessingShort[4] = "Snc"
else
	Rules.BlessingShort[4] = "Sal"
	Rules.BlessingShort[5] = "Lgt"
	Rules.BlessingShort[6] = "Snc"
end

Rules.SpecNames = {
	ARMS = "Arms", FURY = "Fury", PROT = "Protection",
	BALANCE = "Balance", FERAL = "Feral", FERAL_TANK = "Feral (Tank)", RESTO = "Restoration",
	HOLY = "Holy", RET = "Retribution",
	DISC = "Discipline", SHADOW = "Shadow",
	ELE = "Elemental", ENH = "Enhancement",
}

-- Each class maps to a list of spec groups.
-- key: unique group id within the class
-- label: display name in the priority panel
-- specs: detected spec keys that map into this group
-- tankOnly: if true, MT/MA-flagged players of this class go here regardless of spec
-- isDefault: unknown specs fall into this group
-- defaults: ordered {{blessingID, enabled}, ...} priority list
local W = PallyPower.isWrath
Rules.SpecGroups = {
	WARRIOR = {
		{key = "TANK", label = "Tank", specs = {"PROT"}, tankOnly = true,
		 defaults = W and {{3, true}, {2, true}, {4, true}, {1, true}}
		            or  {{3, true}, {2, true}, {6, true}, {5, true}, {1, true}, {4, false}}},
		{key = "DPS", label = "DPS", specs = {"ARMS", "FURY"}, isDefault = true,
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{4, true}, {2, true}, {3, true}, {1, true}, {5, true}, {6, true}}},
	},
	ROGUE = {
		{key = "DPS", label = "DPS", isDefault = true,
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{2, true}, {4, true}, {3, true}, {1, true}, {5, true}, {6, true}}},
	},
	PRIEST = {
		{key = "HEAL", label = "Healer", specs = {"DISC", "HOLY"}, isDefault = true,
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{3, true}, {4, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
		{key = "SHADOW", label = "Shadow", specs = {"SHADOW"},
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{4, true}, {3, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
	},
	DRUID = {
		{key = "TANK", label = "Tank", specs = {"FERAL_TANK"}, tankOnly = true,
		 defaults = W and {{3, true}, {2, true}, {1, true}, {4, true}}
		            or  {{3, true}, {2, true}, {6, true}, {5, true}, {1, true}, {4, false}}},
		{key = "BALANCE", label = "Balance", specs = {"BALANCE"},
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{4, true}, {3, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
		{key = "FERAL", label = "Feral", specs = {"FERAL"}, isDefault = true,
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{4, true}, {2, true}, {3, true}, {5, true}, {6, true}, {1, true}}},
		{key = "RESTO", label = "Resto", specs = {"RESTO"},
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{3, true}, {4, true}, {1, true}, {5, true}, {2, true}, {6, true}}},
	},
	PALADIN = {
		{key = "HOLY", label = "Holy", specs = {"HOLY"}, isDefault = true,
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{3, true}, {4, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
		{key = "PROT", label = "Prot", specs = {"PROT"},
		 defaults = W and {{3, true}, {2, true}, {1, true}, {4, true}}
		            or  {{3, true}, {6, true}, {2, true}, {5, true}, {1, true}, {4, false}}},
		{key = "RET", label = "Ret", specs = {"RET"},
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{4, true}, {2, true}, {3, true}, {1, true}, {5, true}, {6, true}}},
	},
	HUNTER = {
		{key = "DPS", label = "DPS", isDefault = true,
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{2, true}, {3, true}, {1, true}, {4, true}, {5, true}, {6, true}}},
	},
	MAGE = {
		{key = "DPS", label = "DPS", isDefault = true,
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{4, true}, {3, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
	},
	WARLOCK = {
		{key = "DPS", label = "DPS", isDefault = true,
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{4, true}, {3, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
	},
	SHAMAN = {
		{key = "ELE", label = "Elemental", specs = {"ELE"}, isDefault = true,
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{4, true}, {3, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
		{key = "ENH", label = "Enhance", specs = {"ENH"},
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{4, true}, {2, true}, {3, true}, {1, true}, {5, true}, {6, true}}},
		{key = "RESTO", label = "Resto", specs = {"RESTO"},
		 defaults = W and {{1, true}, {3, true}, {2, true}, {4, true}}
		            or  {{3, true}, {4, true}, {1, true}, {5, true}, {6, true}, {2, true}}},
	},
	DEATHKNIGHT = {
		{key = "TANK", label = "Tank", specs = {"BLOOD"}, tankOnly = true,
		 defaults = {{3, true}, {2, true}, {4, true}, {1, true}}},
		{key = "DPS", label = "DPS", specs = {"FROST", "UNHOLY"}, isDefault = true,
		 defaults = {{2, true}, {3, true}, {1, true}, {4, true}}},
	},
	PET = {
		{key = "PET", label = "Pet", isDefault = true,
		 defaults = W and {{2, true}, {3, true}, {1, true}, {4, true}}
		            or  {{2, true}, {3, true}, {4, true}, {1, true}, {5, true}, {6, true}}},
	},
}

Rules.TabSpecs = {
	WARRIOR = {"ARMS", "FURY", "PROT"},
	PALADIN = {"HOLY", "PROT", "RET"},
	PRIEST = {"DISC", "HOLY", "SHADOW"},
	SHAMAN = {"ELE", "ENH", "RESTO"},
	DRUID = {"BALANCE", "FERAL", "RESTO"},
}

function Rules:SpecFromTabs(class, t1, t2, t3)
	local tabs = self.TabSpecs[class]
	if not tabs then return nil end
	local total = (t1 or 0) + (t2 or 0) + (t3 or 0)
	if total < 11 then return nil end
	local points = {t1 or 0, t2 or 0, t3 or 0}
	local best, bestIdx = -1, nil
	for i = 1, 3 do
		if points[i] > best then
			best, bestIdx = points[i], i
		elseif points[i] == best then
			bestIdx = nil
		end
	end
	return bestIdx and tabs[bestIdx] or nil
end

-- Spec keys that are legal for each class, per SpecGroups. Classes with a single
-- blessing profile (Hunter/Rogue/Mage/Warlock, pets) list no specs at all, so
-- every spec label is rejected for them — they're only ever "DPS". Used as the
-- registry guardrail: a bad broadcast or stale entry (e.g. a hunter "PROT")
-- would otherwise stick forever, since nothing ever re-detects those classes.
local validSpecs
function Rules:IsSpecValid(class, spec)
	if not validSpecs then
		validSpecs = {}
		for cls, groups in pairs(self.SpecGroups) do
			local set = {}
			for _, g in ipairs(groups) do
				if g.specs then
					for _, s in ipairs(g.specs) do set[s] = true end
				end
			end
			validSpecs[cls] = set
		end
	end
	local set = validSpecs[class]
	return (set and set[spec]) and true or false
end

-- A spec that makes its owner a tank with no Main Tank mark in the raid. Feral
-- druids in raids are bears almost always, so every detected feral counts as a
-- tank (no Salvation) while opts.feralIsTank is on. The one way to mark a cat is
-- to pin "Feral" by hand in the spec panel: a manual pin is taken as it is.
function Rules:SpecCountsAsTank(class, spec, src)
	if class ~= "DRUID" then return false end
	if spec == "FERAL_TANK" then return true end
	if spec == "FERAL" and src ~= "manual" and NS.opts and NS.opts.feralIsTank then
		return true
	end
	return false
end

function Rules:MatchSpecGroup(class, spec, isTank)
	local groups = self.SpecGroups[class]
	if not groups then return nil end
	-- tank role match first (MT/MA flag overrides spec for priority selection)
	if isTank then
		for _, g in ipairs(groups) do
			if g.tankOnly then return g end
		end
	end
	-- exact spec match
	if spec then
		for _, g in ipairs(groups) do
			if g.specs then
				for _, s in ipairs(g.specs) do
					if s == spec then return g end
				end
			end
		end
	end
	-- default group
	for _, g in ipairs(groups) do
		if g.isDefault then return g end
	end
	return groups[1]
end

local function deepcopy(t)
	local out = {}
	for i, v in ipairs(t) do
		if type(v) == "table" then
			out[i] = {v[1], v[2]}
		else
			out[i] = v
		end
	end
	return out
end
Rules.DeepCopy = deepcopy

local function prioKey(class, groupKey)
	return class .. "_" .. groupKey
end

function Rules:GetPriority(class, groupKey)
	local key = prioKey(class, groupKey)
	local custom = NS.db and NS.db.priorities and NS.db.priorities[key]
	if custom then return custom end
	local groups = self.SpecGroups[class]
	if groups then
		for _, g in ipairs(groups) do
			if g.key == groupKey then return deepcopy(g.defaults) end
		end
	end
	return {}
end

function Rules:SetPriority(class, groupKey, list)
	if not NS.db.priorities then NS.db.priorities = {} end
	NS.db.priorities[prioKey(class, groupKey)] = list
end

function Rules:ResetPriority(class, groupKey)
	if NS.db.priorities then
		NS.db.priorities[prioKey(class, groupKey)] = nil
	end
end

function Rules:IsCustom(class, groupKey)
	return NS.db.priorities and NS.db.priorities[prioKey(class, groupKey)] ~= nil
end

-- Blessings a class can never benefit from, regardless of spec or the user's
-- priority list. Warriors/Rogues have no mana, so Blessing of Wisdom (1) does
-- nothing; pure casters (Mage/Warlock/Priest) gain nothing from attack power,
-- so Blessing of Might (2) does nothing. Enforced categorically here -- the same
-- way Salvation is stripped from tanks below -- so it never enters a column's
-- Borda vote (see Assigner:BuildColumnList, which only lists blessings some
-- member wishes for) nor a member's Pass-2 coverage, and can't be re-enabled by
-- accident in the priority panel.
Rules.NeverBless = {
	WARRIOR = {[1] = true},  -- Wisdom
	ROGUE   = {[1] = true},  -- Wisdom
	MAGE    = {[2] = true},  -- Might
	WARLOCK = {[2] = true},  -- Might
	PRIEST  = {[2] = true},  -- Might
}

-- When true, wishlists demote Salvation (id 4) to the very bottom. Set by
-- Assigner:Run(pvp) around the synchronous assignment pass and cleared after,
-- so PvP runs skip Salv (no threat to shed against players) while every other
-- consumer sees the normal order. See WishlistForGroup below.
Rules.pvpMode = false

-- "No Salvation Heals" mode (separate button): healers drop Salvation from
-- their wishlist, so with two paladins they end up with Kings + Wisdom instead
-- of the default Kings + Salvation. Set by Assigner:Run and kept until the next
-- run so the blessing report judges the result against the same wishlists the
-- run used.
Rules.noSalvHealsMode = false
Rules.HealerGroups = {
	PRIEST_HEAL = true,
	DRUID_RESTO = true,
	SHAMAN_RESTO = true,
	PALADIN_HOLY = true,
}

-- "Hunters: Salvation" mode (separate button): hunters get Salvation first, then
-- Kings, then Might, whatever the priority panel says. Kings stands above Might on
-- purpose: the stamina keeps them alive in Sunwell. Sticky like noSalvHealsMode.
Rules.hunterSalvMode = false
Rules.HunterSalvOrder = {4, 3, 2}

-- "Melee: Kings" mode (separate button): with one or two paladins in the group
-- the melee damage dealers get Kings where their wishlist has Might, and Might
-- drops to where Kings stood. Assigner:Run turns it on only when the button was
-- used, there are at most two paladins and somebody can cast Kings. Sticky like
-- noSalvHealsMode.
Rules.meleeKingsMode = false
Rules.MeleeGroups = {
	WARRIOR_DPS = true,
	ROGUE_DPS = true,
	SHAMAN_ENH = true,
	DRUID_FERAL = true,
	PALADIN_RET = true,
}

function Rules:IsNeverBless(class, blessingID)
	local n = self.NeverBless[class]
	return (n and n[blessingID]) and true or false
end

function Rules:WishlistForGroup(class, groupKey, isTank)
	local prios = self:GetPriority(class, groupKey)
	local never = self.NeverBless[class]
	local list = {}
	for _, entry in ipairs(prios) do
		if entry[2] and not (never and never[entry[1]]) then
			list[#list + 1] = entry[1]
		end
	end
	if self.hunterSalvMode and class == "HUNTER" then
		local rest = list
		list = {}
		for _, b in ipairs(self.HunterSalvOrder) do list[#list + 1] = b end
		for _, b in ipairs(rest) do
			if b ~= 4 and b ~= 3 and b ~= 2 then list[#list + 1] = b end
		end
	end
	if self.meleeKingsMode and self.MeleeGroups[class .. "_" .. groupKey] then
		local might, kings
		for i = 1, #list do
			if list[i] == 2 then might = i elseif list[i] == 3 then kings = i end
		end
		if might and kings and might < kings then
			list[might], list[kings] = 3, 2
		end
	end
	if isTank then
		for i = #list, 1, -1 do
			if list[i] == 4 then
				table.remove(list, i)
			end
		end
	end
	if self.noSalvHealsMode and self.HealerGroups[class .. "_" .. groupKey] then
		for i = #list, 1, -1 do
			if list[i] == 4 then
				table.remove(list, i)
			end
		end
	end
	if self.pvpMode then
		-- PvP: Salvation only sheds threat, meaningless against players. Demote it
		-- to the bottom so the strict top-N cutoff effectively skips it -- it's only
		-- assigned as a genuine last resort. (No-op for tanks; Salv already gone.)
		for i = 1, #list do
			if list[i] == 4 then
				table.remove(list, i)
				list[#list + 1] = 4
				break
			end
		end
	end
	return list
end

function Rules:WishlistForMember(member)
	local class = member.class or "PET"
	local group = self:MatchSpecGroup(class, member.spec, member.isTank)
	if not group then return {3, 2, 1} end
	return self:WishlistForGroup(class, group.key, member.isTank)
end

function Rules:ResetAll()
	if NS.db then NS.db.priorities = {} end
end

-------------------------------------------------------------------------------
-- manual "improved blessing" overrides
--
-- The user can state per paladin whether Blessing of Wisdom / Might is improved
-- (talent maxed) or not, instead of trusting the PallyPower talent broadcast
-- (missing for paladins without the addon, wrong for old versions). nil = auto
-- (use the broadcast), true = improved (max talent points), false = not improved.
-- Stored in PallyPowerSmartDB.improved[name][slot]; slot 1 = Wisdom, 2 = Might.
-------------------------------------------------------------------------------

Rules.ImprovedMax = { [1] = 2, [2] = 5 } -- Improved Wisdom 2/2, Improved Might 5/5

function Rules:GetImproved(name, slot)
	local t = NS.db and NS.db.improved and NS.db.improved[name]
	if t then return t[slot] end
	return nil
end

function Rules:SetImproved(name, slot, value)
	if not NS.db then return end
	NS.db.improved = NS.db.improved or {}
	local t = NS.db.improved[name] or {}
	t[slot] = value
	if next(t) == nil then
		NS.db.improved[name] = nil
	else
		NS.db.improved[name] = t
	end
end

-- talent points used for paladin `name`'s blessing `slot`, override applied
function Rules:Talent(name, slot)
	local ov = self:GetImproved(name, slot)
	if ov == true then return self.ImprovedMax[slot] or 0 end
	if ov == false then return 0 end
	local info = AllPallys and AllPallys[name]
	return info and info[slot] and tonumber(info[slot].talent) or 0
end

-- PallyPower's rating = rank + talent points; route the talent part through the
-- override so both Smart-Assign and PallyPower's own Auto-Assign see it.
do
	local origCalc = PallyPower.CalcSkillRanks
	PallyPower.CalcSkillRanks = function(pp, name)
		local wis, might, kings, salv, light, sanc = origCalc(pp, name)
		local info = AllPallys[name]
		if wis and info[1] then
			wis = (tonumber(info[1].rank) or 0) + Rules:Talent(name, 1)
		end
		if might and info[2] then
			might = (tonumber(info[2].rank) or 0) + Rules:Talent(name, 2)
		end
		return wis, might, kings, salv, light, sanc
	end
end
