--[[----------------------------------------------------------------------------
	AtlasLootClassic - 2.4.3 (build 8606) backport compatibility layer.

	The addon was written for TBC-Classic (interface 20504) which ships a much
	newer Lua API than the original 2.4.3 client. This file re-creates the
	handful of modern globals/namespaces the addon relies on, implemented on
	top of the vanilla-TBC API. It MUST be the first file loaded in the .toc so
	that every later file can up-value these functions at file scope.

	Anything that cannot be faithfully reproduced on 2.4.3 (e.g. resolving an
	arbitrary spell id to a name without a client-side spell db) is stubbed to
	fail gracefully (return a harmless value) rather than error.
------------------------------------------------------------------------------]]
local _G = getfenv(0)

-- ---------------------------------------------------------------------------
-- Convenience: /rl and /ra reload aliases (2.4.3 only ships /reload &
-- /reloadui). Registered only if not already taken by another addon.
-- ---------------------------------------------------------------------------
if _G.SlashCmdList and not _G.SlashCmdList["MW_RELOADUI"] then
	_G.SLASH_MW_RELOADUI1 = "/rl"
	_G.SLASH_MW_RELOADUI2 = "/ra"
	_G.SlashCmdList["MW_RELOADUI"] = function() _G.ReloadUI() end
end

-- ---------------------------------------------------------------------------
-- Addon vararg emulation.
-- The per-file `local name, private = ...` addon vararg was introduced in
-- patch 3.0 (WotLK). On 2.4.3 addon files receive NO varargs, so every
-- `local ALName, ALPrivate = ...` would yield nil and the whole addon fails to
-- initialise. The backport rewrites those file-scope reads to use these two
-- shared globals instead. ALPRIV_ATLASLOOT must be a single shared table so all
-- core files see the same private namespace (ALPrivate.IS_BC, etc.).
-- ---------------------------------------------------------------------------
_G.ALPRIV_ATLASLOOT = _G.ALPRIV_ATLASLOOT or {}

-- ---------------------------------------------------------------------------
-- GetCurrentRegion()  (added in 6.x) - used by AceDB-3.0.
-- Return 1 (US); the value only feeds region-scoped DB profiles which are
-- irrelevant on a single-realm private server.
-- ---------------------------------------------------------------------------
if not _G.GetCurrentRegion then
	function _G.GetCurrentRegion() return 1 end
end

-- ---------------------------------------------------------------------------
-- WOW_PROJECT_* constants (added in 8.1). Some libraries (LibSharedMedia)
-- branch on `WOW_PROJECT_ID == WOW_PROJECT_MAINLINE`; on 2.4.3 both would be
-- nil (nil == nil -> true), wrongly enabling retail-only restrictions. Define
-- distinct values so the comparison is false.
-- ---------------------------------------------------------------------------
if _G.WOW_PROJECT_ID == nil then
	_G.WOW_PROJECT_MAINLINE = 1
	_G.WOW_PROJECT_CLASSIC = 2
	_G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC = 5
	_G.WOW_PROJECT_ID = _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC
end

-- ---------------------------------------------------------------------------
-- table.wipe / wipe
-- ---------------------------------------------------------------------------
if not _G.wipe then
	function _G.wipe(t)
		if type(t) == "table" then
			for k in pairs(t) do
				t[k] = nil
			end
		end
		return t
	end
end
if not table.wipe then table.wipe = _G.wipe end

-- ---------------------------------------------------------------------------
-- string.split (alias of strsplit, which exists on 2.4.3)
-- ---------------------------------------------------------------------------
if not string.split and _G.strsplit then
	string.split = function(sep, str, ...) return _G.strsplit(sep, str, ...) end
end

-- ---------------------------------------------------------------------------
-- GetItemIcon(itemID) -> texture   (added in 3.0; emulate via GetItemInfo)
-- ---------------------------------------------------------------------------
if not _G.GetItemIcon then
	function _G.GetItemIcon(item)
		if not item then return nil end
		return select(10, _G.GetItemInfo(item))
	end
end

-- ---------------------------------------------------------------------------
-- GetItemInfoInstant(item) -> itemID, itemType, itemSubType, equipLoc, icon,
--                             classID, subclassID   (added in 7.0)
-- 2.4.3 has no synchronous "instant" call; approximate from GetItemInfo.
-- ---------------------------------------------------------------------------
if not _G.GetItemInfoInstant then
	-- Reverse maps (English item type/subtype -> numeric class id) so the class
	-- filter can resolve numeric classIDs. Works on enUS clients; on other
	-- locales these stay nil and the filter simply passes the item.
	local CLASS_ID_BY_NAME = {
		["Consumable"]=0, ["Container"]=1, ["Weapon"]=2, ["Gem"]=3, ["Armor"]=4,
		["Reagent"]=5, ["Projectile"]=6, ["Trade Goods"]=7, ["Recipe"]=9,
		["Quiver"]=11, ["Quest"]=12, ["Key"]=13, ["Miscellaneous"]=15,
	}
	local SUBCLASS_ID_BY_NAME = {
		-- weapon
		["One-Handed Axes"]=0, ["Two-Handed Axes"]=1, ["Bows"]=2, ["Guns"]=3,
		["One-Handed Maces"]=4, ["Two-Handed Maces"]=5, ["Polearms"]=6,
		["One-Handed Swords"]=7, ["Two-Handed Swords"]=8, ["Staves"]=10,
		["Fist Weapons"]=13, ["Daggers"]=15, ["Thrown"]=16, ["Crossbows"]=18,
		["Wands"]=19, ["Fishing Poles"]=20,
		-- armor
		["Cloth"]=1, ["Leather"]=2, ["Mail"]=3, ["Plate"]=4, ["Shields"]=6,
		["Librams"]=7, ["Idols"]=8, ["Totems"]=9,
	}
	function _G.GetItemInfoInstant(item)
		if not item then return nil end
		local name, _, _, _, _, itemType, itemSubType, _, equipLoc, icon = _G.GetItemInfo(item)
		if not name then return nil end
		local itemID = tonumber(item) or (type(item) == "string" and tonumber(item:match("item:(%d+)")))
		return itemID, itemType, itemSubType, equipLoc, icon,
			CLASS_ID_BY_NAME[itemType], SUBCLASS_ID_BY_NAME[itemSubType]
	end
end

-- ---------------------------------------------------------------------------
-- Model_Reset(self)  (FrameXML helper missing on 2.4.3). Used as the model
-- frames' :Reset(); a light reset keeps the preview model visible.
-- ---------------------------------------------------------------------------
if not _G.Model_Reset then
	function _G.Model_Reset(self)
		if not self then return end
		if self.SetPosition then pcall(self.SetPosition, self, 0, 0, 0) end
		if self.SetFacing then pcall(self.SetFacing, self, 0) end
	end
end

-- ---------------------------------------------------------------------------
-- GetItemStats(itemLink)  (added in 3.1). No equivalent by id on 2.4.3;
-- return nil so the (optional) stat filter is skipped instead of erroring.
-- ---------------------------------------------------------------------------
if not _G.GetItemStats then
	function _G.GetItemStats(itemLink)
		return nil
	end
end

-- ---------------------------------------------------------------------------
-- GetServerTime()  (added in 3.0)
-- ---------------------------------------------------------------------------
if not _G.GetServerTime then
	function _G.GetServerTime() return time() end
end

-- ---------------------------------------------------------------------------
-- GetAddOnEnableState(character, index)  (added in 4.x)
-- Fall back to the enabled flag returned by GetAddOnInfo on 2.4.3.
-- ---------------------------------------------------------------------------
if not _G.GetAddOnEnableState then
	function _G.GetAddOnEnableState(character, index)
		local _, _, _, enabled = _G.GetAddOnInfo(index)
		return enabled and 2 or 0
	end
end

-- ---------------------------------------------------------------------------
-- GetSpellInfo(spellID)  (added in 3.0.2)
-- 2.4.3 cannot resolve an arbitrary spell id to a name client-side.
-- Return an empty name (never nil, so string.format("%s", ...) is safe) and
-- attempt a texture via GetSpellTexture where possible.
-- ---------------------------------------------------------------------------
if not _G.GetSpellInfo then
	-- Names for the profession spell ids AtlasLoot resolves for tab/section and
	-- source labels (IngameLocales). Everything else returns "" (never nil, so
	-- string.format is safe); Profession buttons then fall back to the crafted
	-- item's name.
	local SPELL_NAME = {
		[3273]="First Aid", [2018]="Blacksmithing", [2108]="Leatherworking",
		[2259]="Alchemy", [2366]="Herbalism", [2550]="Cooking", [2575]="Mining",
		[3908]="Tailoring", [4036]="Engineering", [7411]="Enchanting",
		[7732]="Fishing", [8618]="Skinning", [2842]="Poisons",
		[353970]="Jewelcrafting", [2656]="Smelting", [53428]="Runeforging",
	}
	function _G.GetSpellInfo(spellID)
		if not spellID then return nil end
		local texture
		if _G.GetSpellTexture then
			texture = _G.GetSpellTexture(spellID)
		end
		-- name, rank, icon, castTime, minRange, maxRange
		return (SPELL_NAME[spellID] or ""), nil, texture, 0, 0, 0
	end
end

-- ---------------------------------------------------------------------------
-- LE_ITEM_* enum constants (added in 5.x) + INVSLOT_AMMO.
-- Used throughout the class filter as numeric table keys; nil would raise
-- "table index is nil". Values mirror the modern Enum.Item* numbering.
-- ---------------------------------------------------------------------------
do
	local C = {
		-- Enum.ItemClass
		LE_ITEM_CLASS_CONSUMABLE=0, LE_ITEM_CLASS_CONTAINER=1, LE_ITEM_CLASS_WEAPON=2,
		LE_ITEM_CLASS_GEM=3, LE_ITEM_CLASS_ARMOR=4, LE_ITEM_CLASS_REAGENT=5,
		LE_ITEM_CLASS_PROJECTILE=6, LE_ITEM_CLASS_TRADEGOODS=7,
		LE_ITEM_CLASS_ITEM_ENHANCEMENT=8, LE_ITEM_CLASS_RECIPE=9,
		LE_ITEM_CLASS_QUIVER=11, LE_ITEM_CLASS_QUESTITEM=12, LE_ITEM_CLASS_KEY=13,
		LE_ITEM_CLASS_MISCELLANEOUS=15,
		-- Enum.ItemWeaponSubclass
		LE_ITEM_WEAPON_AXE1H=0, LE_ITEM_WEAPON_AXE2H=1, LE_ITEM_WEAPON_MACE1H=4,
		LE_ITEM_WEAPON_MACE2H=5, LE_ITEM_WEAPON_SWORD1H=7, LE_ITEM_WEAPON_SWORD2H=8,
		LE_ITEM_WEAPON_BOWS=2, LE_ITEM_WEAPON_GUNS=3, LE_ITEM_WEAPON_POLEARM=6,
		LE_ITEM_WEAPON_WARGLAIVE=9, LE_ITEM_WEAPON_STAFF=10, LE_ITEM_WEAPON_BEARCLAW=11,
		LE_ITEM_WEAPON_CATCLAW=12, LE_ITEM_WEAPON_UNARMED=13, LE_ITEM_WEAPON_GENERIC=14,
		LE_ITEM_WEAPON_DAGGER=15, LE_ITEM_WEAPON_THROWN=16, LE_ITEM_WEAPON_CROSSBOW=18,
		LE_ITEM_WEAPON_WAND=19, LE_ITEM_WEAPON_FISHINGPOLE=20,
		-- Enum.ItemArmorSubclass
		LE_ITEM_ARMOR_GENERIC=0, LE_ITEM_ARMOR_CLOTH=1, LE_ITEM_ARMOR_LEATHER=2,
		LE_ITEM_ARMOR_MAIL=3, LE_ITEM_ARMOR_PLATE=4, LE_ITEM_ARMOR_COSMETIC=5,
		LE_ITEM_ARMOR_SHIELD=6, LE_ITEM_ARMOR_LIBRAM=7, LE_ITEM_ARMOR_IDOL=8,
		LE_ITEM_ARMOR_TOTEM=9, LE_ITEM_ARMOR_SIGIL=10, LE_ITEM_ARMOR_RELIC=11,
		-- Enum.ItemRecipeSubclass
		LE_ITEM_RECIPE_BOOK=0, LE_ITEM_RECIPE_LEATHERWORKING=1, LE_ITEM_RECIPE_TAILORING=2,
		LE_ITEM_RECIPE_ENGINEERING=3, LE_ITEM_RECIPE_BLACKSMITHING=4, LE_ITEM_RECIPE_COOKING=5,
		LE_ITEM_RECIPE_ALCHEMY=6, LE_ITEM_RECIPE_FIRST_AID=7, LE_ITEM_RECIPE_ENCHANTING=8,
		LE_ITEM_RECIPE_FISHING=9, LE_ITEM_RECIPE_JEWELCRAFTING=10, LE_ITEM_RECIPE_INSCRIPTION=11,
		-- Enum.ItemMiscellaneousSubclass
		LE_ITEM_MISCELLANEOUS_JUNK=0, LE_ITEM_MISCELLANEOUS_REAGENT=1,
		LE_ITEM_MISCELLANEOUS_COMPANION_PET=2, LE_ITEM_MISCELLANEOUS_HOLIDAY=3,
		LE_ITEM_MISCELLANEOUS_OTHER=4, LE_ITEM_MISCELLANEOUS_MOUNT=5,
		LE_ITEM_MISCELLANEOUS_MOUNT_EQUIPMENT=6,
		-- Enum.ItemQuality
		LE_ITEM_QUALITY_UNCOMMON=2,
	}
	for k, v in pairs(C) do
		if _G[k] == nil then _G[k] = v end
	end
	-- INVSLOT_* equipment slot constants (nil on this 2.4.3 client).
	local INV = {
		INVSLOT_AMMO=0, INVSLOT_HEAD=1, INVSLOT_NECK=2, INVSLOT_SHOULDER=3,
		INVSLOT_BODY=4, INVSLOT_CHEST=5, INVSLOT_WAIST=6, INVSLOT_LEGS=7,
		INVSLOT_FEET=8, INVSLOT_WRIST=9, INVSLOT_HAND=10, INVSLOT_FINGER1=11,
		INVSLOT_FINGER2=12, INVSLOT_TRINKET1=13, INVSLOT_TRINKET2=14,
		INVSLOT_BACK=15, INVSLOT_MAINHAND=16, INVSLOT_OFFHAND=17,
		INVSLOT_SECONDARYHAND=17, INVSLOT_RANGED=18, INVSLOT_TABARD=19,
		INVSLOT_FIRST_EQUIPPED=1, INVSLOT_LAST_EQUIPPED=19,
	}
	for k, v in pairs(INV) do
		if _G[k] == nil then _G[k] = v end
	end
	-- Model preview default rotation constant (FrameXML global, absent on 2.4.3).
	if _G.MODELFRAME_DEFAULT_ROTATION == nil then _G.MODELFRAME_DEFAULT_ROTATION = 0.61 end
end

-- ---------------------------------------------------------------------------
-- IsInRaid() / IsInGroup()  (added in 5.x)
-- ---------------------------------------------------------------------------
if not _G.IsInRaid then
	function _G.IsInRaid()
		return (_G.GetNumRaidMembers and _G.GetNumRaidMembers() or 0) > 0
	end
end
if not _G.IsInGroup then
	function _G.IsInGroup()
		return ((_G.GetNumPartyMembers and _G.GetNumPartyMembers() or 0) > 0)
			or ((_G.GetNumRaidMembers and _G.GetNumRaidMembers() or 0) > 0)
	end
end

-- ---------------------------------------------------------------------------
-- GetItemSetInfo(setID)  (added in 3.0). Used only as a fallback for a set
-- name the addon usually already has; returning nil is handled by callers.
-- ---------------------------------------------------------------------------
if not _G.GetItemSetInfo then
	function _G.GetItemSetInfo(setID)
		return nil
	end
end

-- ---------------------------------------------------------------------------
-- GetSpellDescription(spellID)  (added in 5.x). No client-side spell text by
-- id on 2.4.3; return "" (never nil, so concatenation/format is safe).
-- ---------------------------------------------------------------------------
if not _G.GetSpellDescription then
	function _G.GetSpellDescription(spellID)
		return ""
	end
end

-- ---------------------------------------------------------------------------
-- GetFactionInfoByID(factionID)  (added in 5.x)
-- 2.4.3 has no faction lookup by id; return a non-nil placeholder name so
-- callers that use the result directly (as a display name) don't break.
-- ---------------------------------------------------------------------------
if not _G.GetFactionInfoByID then
	-- 2.4.3 has no faction lookup by id. Provide names for the reputations
	-- AtlasLoot lists, plus safe numeric defaults so the rep-bar math
	-- (barValue - barMin) never operates on nil.
	local FACTION_NAME = {
		[59]="Thorium Brotherhood", [87]="Bloodsail Buccaneers",
		[270]="Zandalar Tribe", [529]="Argent Dawn", [576]="Timbermaw Hold",
		[909]="Darkmoon Faire",
		[589]="Wintersaber Trainers", [609]="Cenarion Circle",
		[749]="Hydraxian Waterlords", [910]="Brood of Nozdormu",
		[922]="Tranquillien", [932]="The Aldor", [933]="The Consortium",
		[934]="The Scryers", [935]="The Sha'tar", [941]="The Mag'har",
		[942]="Cenarion Expedition", [946]="Honor Hold", [947]="Thrallmar",
		[967]="The Violet Eye", [970]="Sporeggar", [978]="Kurenai",
		[989]="Keepers of Time", [990]="The Scale of the Sands",
		[1011]="Lower City", [1012]="Ashtongue Deathsworn", [1015]="Netherwing",
		[1031]="Sha'tari Skyguard", [1038]="Ogri'la",
		[1077]="Shattered Sun Offensive",
	}
	-- 2.4.3 has no lookup by id, but GetFactionInfo(index) exposes the player's real
	-- standings by NAME. Scan that list (temporarily expanding collapsed headers so
	-- nothing is hidden, then restoring them) into a name -> rep cache, and resolve
	-- factionID -> name -> real standing/bar values. Rebuilt lazily and only after an
	-- actual UPDATE_FACTION, so opening the Faction tab scans once then hits cache.
	local repCache, repDirty, scanning = nil, true, false

	local function BuildRepCache()
		scanning = true
		local expanded, cache = {}, {}
		local guard, i = 0, 1
		while i <= GetNumFactions() and guard < 1000 do
			guard = guard + 1
			local name, _, _, _, _, _, _, _, isHeader, isCollapsed = GetFactionInfo(i)
			if isHeader and isCollapsed then
				if name then expanded[name] = true end
				ExpandFactionHeader(i)
				i = 1  -- list re-indexed
			else
				i = i + 1
			end
		end
		for j = 1, GetNumFactions() do
			local name, _, standingID, barMin, barMax, barValue, _, _, isHeader = GetFactionInfo(j)
			if name and not isHeader then
				cache[name] = { standingID, barMin, barMax, barValue }
			end
		end
		guard, i = 0, 1
		while i <= GetNumFactions() and guard < 1000 do
			guard = guard + 1
			local name, _, _, _, _, _, _, _, isHeader, isCollapsed = GetFactionInfo(i)
			if isHeader and not isCollapsed and name and expanded[name] then
				CollapseFactionHeader(i)
				i = 1
			else
				i = i + 1
			end
		end
		scanning = false
		return cache
	end

	local function GetRep(name)
		if repDirty or not repCache then
			repCache = BuildRepCache()
			repDirty = false
		end
		return repCache[name]
	end

	-- Expand/Collapse fire UPDATE_FACTION themselves; the `scanning` guard stops that
	-- from re-dirtying the cache and looping.
	local watcher = CreateFrame("Frame")
	watcher:RegisterEvent("UPDATE_FACTION")
	watcher:SetScript("OnEvent", function() if not scanning then repDirty = true end end)

	function _G.GetFactionInfoByID(factionID)
		local name = FACTION_NAME[factionID] or ("Faction "..tostring(factionID))
		local info = GetRep(name)
		local standingID = info and info[1] or 4
		local barMin     = info and info[2] or 0
		local barMax     = info and info[3] or 1
		local barValue   = info and info[4] or 0
		-- name, description, standingID, barMin, barMax, barValue, atWarWith,
		-- canToggleAtWar, isHeader, isCollapsed, hasRep, isWatched, isChild, factionID
		return name, "", standingID, barMin, barMax, barValue, nil, nil, false, false, info and true or false, false, false, factionID
	end
end

-- ---------------------------------------------------------------------------
-- RAID_CLASS_COLORS[class].colorStr  (the .colorStr field was added in 4.x).
-- Build it from the r/g/b components already present on 2.4.3.
-- ---------------------------------------------------------------------------
if _G.RAID_CLASS_COLORS then
	for _, c in pairs(_G.RAID_CLASS_COLORS) do
		if type(c) == "table" and not c.colorStr and c.r and c.g and c.b then
			c.colorStr = string.format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
		end
	end
end

-- ---------------------------------------------------------------------------
-- LOOT_BORDER_BY_QUALITY (Legion global atlas table). Absent on 2.4.3; provide
-- an empty table so `pairs()` over it doesn't error (item borders fall back to
-- the addon's own defaults).
-- ---------------------------------------------------------------------------
if _G.LOOT_BORDER_BY_QUALITY == nil then
	_G.LOOT_BORDER_BY_QUALITY = {}
end

-- ---------------------------------------------------------------------------
-- FillLocalizedClassList(tbl[, isFemale])  (added in 3.0). Called directly by
-- Constants.lua. Fill with English class names (no reliable by-token localized
-- source exists on 2.4.3).
-- ---------------------------------------------------------------------------
if not _G.FillLocalizedClassList then
	local NAMES = {
		WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue",
		PRIEST="Priest", DEATHKNIGHT="Death Knight", SHAMAN="Shaman",
		MAGE="Mage", WARLOCK="Warlock", DRUID="Druid",
	}
	function _G.FillLocalizedClassList(tbl, isFemale)
		if type(tbl) ~= "table" then return tbl end
		for k, v in pairs(NAMES) do tbl[k] = v end
		return tbl
	end
end

-- ---------------------------------------------------------------------------
-- LOCALIZED_CLASS_NAMES_MALE / _FEMALE  (added in 3.0).
-- Populate via FillLocalizedClassList when available, else a static English
-- fallback so class-coloured headers render a name instead of erroring.
-- ---------------------------------------------------------------------------
if not _G.LOCALIZED_CLASS_NAMES_MALE then
	local m = {}
	if _G.FillLocalizedClassList then
		pcall(_G.FillLocalizedClassList, m, false)
	end
	if not next(m) then
		m = {
			WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue",
			PRIEST="Priest", DEATHKNIGHT="Death Knight", SHAMAN="Shaman",
			MAGE="Mage", WARLOCK="Warlock", DRUID="Druid",
		}
	end
	_G.LOCALIZED_CLASS_NAMES_MALE = m
end
if not _G.LOCALIZED_CLASS_NAMES_FEMALE then
	local f = {}
	if _G.FillLocalizedClassList then
		pcall(_G.FillLocalizedClassList, f, true)
	end
	if not next(f) then f = _G.LOCALIZED_CLASS_NAMES_MALE end
	_G.LOCALIZED_CLASS_NAMES_FEMALE = f
end

-- ---------------------------------------------------------------------------
-- GetItemClassInfo(classID) / GetItemSubClassInfo(classID, subClassID)
-- (added in 5.x). Return localized item class/subclass names. 2.4.3 has no
-- equivalent by numeric id; use a static table keyed by the modern Enum values
-- the addon queries. Fallbacks are unique & non-nil so callers that use the
-- result as a table key never hit "table index is nil".
-- ---------------------------------------------------------------------------
if not _G.GetItemClassInfo then
	local ITEM_CLASS = {
		[0]="Consumable", [1]="Container", [2]="Weapon", [3]="Gem", [4]="Armor",
		[5]="Reagent", [6]="Projectile", [7]="Trade Goods", [8]="Generic",
		[9]="Recipe", [10]="Money", [11]="Quiver", [12]="Quest", [13]="Key",
		[14]="Permanent", [15]="Miscellaneous", [16]="Glyph",
	}
	function _G.GetItemClassInfo(classID)
		return ITEM_CLASS[classID] or ("Class"..tostring(classID))
	end
end
if not _G.GetItemSubClassInfo then
	local ITEM_SUBCLASS = {
		[2] = { -- Weapon
			[0]="One-Handed Axes", [1]="Two-Handed Axes", [2]="Bows", [3]="Guns",
			[4]="One-Handed Maces", [5]="Two-Handed Maces", [6]="Polearms",
			[7]="One-Handed Swords", [8]="Two-Handed Swords", [10]="Staves",
			[13]="Fist Weapons", [14]="Miscellaneous", [15]="Daggers",
			[16]="Thrown", [17]="Spears", [18]="Crossbows", [19]="Wands",
			[20]="Fishing Poles",
		},
		[4] = { -- Armor
			[0]="Miscellaneous", [1]="Cloth", [2]="Leather", [3]="Mail",
			[4]="Plate", [5]="Bucklers", [6]="Shields", [7]="Librams",
			[8]="Idols", [9]="Totems",
		},
	}
	function _G.GetItemSubClassInfo(classID, subClassID)
		local t = ITEM_SUBCLASS[classID]
		return (t and t[subClassID]) or ("Class"..tostring(classID).."Sub"..tostring(subClassID))
	end
end

-- ---------------------------------------------------------------------------
-- GetSpellTexture(spellID): on 2.4.3 this returns nil for arbitrary spell ids
-- (only works for spellbook/action slots). The addon feeds the result straight
-- into string.format("|T%s:0|t", ...) which errors on nil. Wrap it to always
-- return a texture path.
-- ---------------------------------------------------------------------------
do
	local _GetSpellTexture = _G.GetSpellTexture
	-- Known profession/tradeskill spell ids -> icon path (AtlasLoot uses these
	-- for the source-type icons; GetSpellTexture(id) returns nil on 2.4.3).
	local SPELL_ICON = {
		[3273] = "Interface\\Icons\\INV_Misc_Bandage_01",   -- First Aid
		[2018] = "Interface\\Icons\\Trade_BlackSmithing",   -- Blacksmithing
		[2108] = "Interface\\Icons\\Trade_LeatherWorking",  -- Leatherworking
		[2259] = "Interface\\Icons\\Trade_Alchemy",         -- Alchemy
		[2366] = "Interface\\Icons\\Trade_Herbalism",       -- Herbalism
		[2550] = "Interface\\Icons\\INV_Misc_Food_15",      -- Cooking
		[2575] = "Interface\\Icons\\Trade_Mining",          -- Mining
		[3908] = "Interface\\Icons\\Trade_Tailoring",       -- Tailoring
		[4036] = "Interface\\Icons\\Trade_Engineering",     -- Engineering
		[7411] = "Interface\\Icons\\Trade_Engraving",       -- Enchanting
		[7732] = "Interface\\Icons\\Trade_Fishing",         -- Fishing
		[8618] = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", -- Skinning
		[2842] = "Interface\\Icons\\Trade_BrewPoison",      -- Poisons
		[25229] = "Interface\\Icons\\INV_Misc_Gem_01",      -- Jewelcrafting (Apprentice)
	}
	_G.GetSpellTexture = function(spellID, ...)
		local tex = _GetSpellTexture and _GetSpellTexture(spellID, ...)
		if tex then return tex end
		return SPELL_ICON[spellID] or "Interface\\Icons\\INV_Misc_QuestionMark"
	end
end

-- ---------------------------------------------------------------------------
-- SystemFont_Tiny font object (added post-2.4.3). Alias to an existing one so
-- SystemFont_Tiny:GetFont() works.
-- ---------------------------------------------------------------------------
if not _G.SystemFont_Tiny then
	_G.SystemFont_Tiny = _G.GameFontNormalSmall or _G.GameFontWhiteSmall or _G.GameFontNormal
end

-- ---------------------------------------------------------------------------
-- Missing widget methods added in 3.0-9.0 (SetSize, animations, lines,
-- SetColorTexture, ...). On 2.4.3 a widget metatable's __index may be a
-- FUNCTION (a C dispatcher) rather than a method table, so we can't just add
-- keys - handle both cases. We patch Frame/Button/... metatables and the
-- Texture metatable.
-- ---------------------------------------------------------------------------
do
	local noop = function() end

	-- Generic dummy object: every method call is a no-op returning the dummy so
	-- chained calls don't error. Used for animation groups and Lines.
	local dummyMT = { __index = function(t) return function() return t end end }
	local function newDummy() return setmetatable({}, dummyMT) end
	local groupMT = { __index = function(t, k)
		if k == "CreateAnimation" then return function() return newDummy() end end
		return function() return t end
	end }

	-- Insert stubs into a metatable, handling both table and function __index.
	local function patch(mt, stubs, seen)
		if not mt or seen[mt] then return end
		seen[mt] = true
		local idx = mt.__index
		if type(idx) == "table" then
			pcall(function()
				for k, v in pairs(stubs) do if idx[k] == nil then idx[k] = v end end
			end)
		elseif type(idx) == "function" then
			pcall(function()
				mt.__index = function(self, key)
					local s = stubs[key]
					if s ~= nil then return s end
					return idx(self, key)
				end
			end)
		end
	end

	local frameStubs = {
		SetFixedFrameStrata = noop,
		SetFixedFrameLevel = noop,
		CreateAnimationGroup = function() return setmetatable({}, groupMT) end,
		CreateLine = function() return newDummy() end,   -- 7.x line objects
		SetSize = function(self, w, h)
			if w then self:SetWidth(w) end
			if h then self:SetHeight(h) end
		end,
		SetNormalFontObject = function(self, font)
			if self.SetTextFontObject then self:SetTextFontObject(font) end
		end,
		SetHighlightFontObject = noop,
		SetDisabledFontObject = noop,
		IsForbidden = function() return false end,
		-- IsMouseOver frame method added in 3.0; map to the 2.4.3 global.
		IsMouseOver = function(self) return _G.MouseIsOver and _G.MouseIsOver(self) or false end,
		SetPortraitZoom = noop,  -- Model method absent on 2.4.3 (set/preview models)  -- 8.x; nothing is forbidden on 2.4.3
		-- DressUpModel:UndressSlot(slot) added in 3.0; absent on 2.4.3. TryOn/Undress
		-- DO exist natively here, so only stub the missing one (a function __index
		-- makes stubs shadow natives, so adding TryOn would break the real preview).
		UndressSlot = noop,
		-- Model:SetDisplayInfo(displayID) does not exist on 2.4.3, and neither does
		-- SetCreature (added in 3.0) -- only SetModel(filePath) can show a creature.
		-- So resolve the creature display id to a model file path via the map built
		-- from the client DBCs (AtlasLoot.Data.Mount.MODEL_BY_DISPLAY) and SetModel it.
		-- SetCamera(0) frames the model (a DressUpModel's default camera is set up for
		-- a dressed humanoid and leaves a raw creature off-frame). Resolved lazily so
		-- the Mount data (loaded after this file) is available at hover time.
		-- NOTE: SetModel() on this client's DressUpModel crashes the client with
		-- "AsyncFileReadWait(): s_waiting != FALSE" (error #134) -- the async model
		-- loader chokes when a raw creature model is pushed onto a dress-up model
		-- (and/or on rapid re-calls). Until a crash-free path is found this is a
		-- no-op so hovering a mount is at worst an empty preview, never a crash.
		SetDisplayInfo = noop,
		-- SetCamDistanceScale (4.x camera zoom) has no 2.4.3 equivalent; no-op it.
		SetCamDistanceScale = noop,
		-- GameTooltip helpers (SetItemByID added 4.x, SetSpellByID 5.x).
		-- Map to SetHyperlink, which 2.4.3 supports.
		SetItemByID = function(self, id)
			if id and self.SetHyperlink then
				pcall(self.SetHyperlink, self, "item:"..id)
			end
		end,
		SetSpellByID = function(self, id)
			if id and self.SetHyperlink then
				pcall(self.SetHyperlink, self, "spell:"..id)
			end
		end,
	}

	local textureStubs = {
		-- 7.x: solid colour texture -> 2.4.3 SetTexture(r,g,b,a)
		SetColorTexture = function(self, r, g, b, a) self:SetTexture(r, g, b, a) end,
		SetAtlas = noop,      -- Legion atlas system absent on 2.4.3
		SetGradient = noop,   -- 9.x signature; 2.4.3 only has SetGradientAlpha
		SetHorizTile = noop,  -- tiling helpers absent/renamed on 2.4.3
		SetVertTile = noop,
		IsForbidden = function() return false end,
		-- FontString: GetUnboundedStringWidth (8.x) -> GetStringWidth on 2.4.3.
		GetUnboundedStringWidth = function(self)
			if self.GetStringWidth then return self:GetStringWidth() end
			return 0
		end,
	}

	local seen = {}
	local FRAME_TYPES = {
		"Frame", "Button", "CheckButton", "StatusBar", "Slider", "ScrollFrame",
		"EditBox", "GameTooltip", "MessageFrame", "ScrollingMessageFrame",
		"SimpleHTML", "ColorSelect", "Model", "Cooldown", "PlayerModel",
		"DressUpModel", "TabardModel",
	}
	for _, ftype in ipairs(FRAME_TYPES) do
		local ok, f = pcall(CreateFrame, ftype)
		if ok and f then
			-- IMPORTANT: a freshly created EditBox is shown with autoFocus=true
			-- and immediately steals keyboard focus (the player then cannot type
			-- in chat). Neutralise every throwaway probe frame we make here.
			pcall(function()
				if f.SetAutoFocus then f:SetAutoFocus(false) end
				if f.ClearFocus then f:ClearFocus() end
				if f.Hide then f:Hide() end
			end)
			patch(getmetatable(f), frameStubs, seen)
		end
	end

	-- Texture / FontString metatables (created via a frame, not CreateFrame).
	local ok, base = pcall(CreateFrame, "Frame")
	if ok and base then
		local okT, tex = pcall(function() return base:CreateTexture() end)
		if okT and tex then patch(getmetatable(tex), textureStubs, seen) end
		local okF, fs = pcall(function() return base:CreateFontString() end)
		if okF and fs then patch(getmetatable(fs), textureStubs, seen) end
	end
end

-- ---------------------------------------------------------------------------
-- UnitPosition(unit) -> posY, posX, posZ, instanceID  (added in 6.x). No
-- world-position API on 2.4.3; return nil so position-based auto-select is
-- skipped instead of erroring.
-- ---------------------------------------------------------------------------
if not _G.UnitPosition then
	function _G.UnitPosition(unit)
		return nil, nil, nil, nil
	end
end

-- ---------------------------------------------------------------------------
-- UnitClassBase(unit) -> classFile  (added in 5.x)
-- ---------------------------------------------------------------------------
if not _G.UnitClassBase then
	function _G.UnitClassBase(unit)
		return select(2, _G.UnitClass(unit))
	end
end

-- ---------------------------------------------------------------------------
-- C_Timer.After(delay, callback)  (added in 6.0)
-- OnUpdate driven scheduler.
-- ---------------------------------------------------------------------------
if not _G.C_Timer then
	local C_Timer = {}
	_G.C_Timer = C_Timer

	local scheduler = CreateFrame("Frame")
	local timers = {}      -- list of {at = <GetTime()+delay>, cb = <fn>}

	scheduler:Hide()
	scheduler:SetScript("OnUpdate", function()
		local now = GetTime()
		local i = 1
		while i <= #timers do
			local t = timers[i]
			if now >= t.at then
				table.remove(timers, i)
				local ok, err = pcall(t.cb)
				if not ok and _G.geterrorhandler then _G.geterrorhandler()(err) end
			else
				i = i + 1
			end
		end
		if #timers == 0 then scheduler:Hide() end
	end)

	function C_Timer.After(delay, callback)
		if type(callback) ~= "function" then return end
		timers[#timers + 1] = { at = GetTime() + (tonumber(delay) or 0), cb = callback }
		scheduler:Show()
	end

	-- Minimal NewTimer/NewTicker for completeness (not used by the core, but
	-- harmless to provide).
	function C_Timer.NewTimer(delay, callback)
		C_Timer.After(delay, callback)
		return { Cancel = function() end }
	end
end

-- ---------------------------------------------------------------------------
-- C_Map.GetAreaInfo(areaID) -> localized area name  (added in 8.0)
-- No client-side area-id -> name table exists on 2.4.3; return nil so the
-- (only) caller falls back to its own placeholder string.
-- ---------------------------------------------------------------------------
if not _G.C_Map then
	_G.C_Map = {}
end
if not _G.C_Map.GetAreaInfo then
	-- 2.4.3 has no area-id -> name API. Provide names for the AreaTable ids
	-- AtlasLoot references; fall back to a non-nil placeholder for the rest
	-- (some callers concatenate the result directly, so it must never be nil).
	local AREA_NAME = {
		-- Classic dungeons / raids
		[209]  = "Shadowfang Keep",     [491]  = "Razorfen Kraul",
		[717]  = "The Stockade",        [718]  = "Wailing Caverns",
		[719]  = "Blackfathom Deeps",   [721]  = "Gnomeregan",
		[722]  = "Razorfen Downs",      [796]  = "Scarlet Monastery",
		[1176] = "Zul'Farrak",          [1337] = "Uldaman",
		[1477] = "The Temple of Atal'Hakkar", [1581] = "The Deadmines",
		[1583] = "Blackrock Spire",     [1584] = "Blackrock Depths",
		[1977] = "Zul'Gurub",           [2017] = "Stratholme",
		[2057] = "Scholomance",         [2100] = "Maraudon",
		[2159] = "Onyxia's Lair",       [2437] = "Ragefire Chasm",
		[2557] = "Dire Maul",           [2677] = "Blackwing Lair",
		[2717] = "Molten Core",         [3428] = "Temple of Ahn'Qiraj",
		[3429] = "Ruins of Ahn'Qiraj",  [3456] = "Naxxramas",
		-- TBC dungeons / raids
		[2366] = "The Black Morass",    [2367] = "Old Hillsbrad Foothills",
		[3457] = "Karazhan",            [3562] = "Hellfire Ramparts",
		[3606] = "Hyjal Summit",        [3607] = "Serpentshrine Cavern",
		[3713] = "The Blood Furnace",   [3714] = "The Shattered Halls",
		[3715] = "The Steamvault",      [3716] = "The Underbog",
		[3717] = "The Slave Pens",      [3789] = "Shadow Labyrinth",
		[3790] = "Auchenai Crypts",     [3791] = "Sethekk Halls",
		[3792] = "Mana-Tombs",          [3805] = "Zul'Aman",
		[3836] = "Magtheridon's Lair",  [3845] = "Tempest Keep",
		[3847] = "The Botanica",        [3848] = "The Arcatraz",
		[3849] = "The Mechanar",        [3923] = "Gruul's Lair",
		[3959] = "Black Temple",        [4075] = "Sunwell Plateau",
		[4131] = "Magisters' Terrace",
		-- PvP zones / battlegrounds
		[2597] = "Alterac Valley",      [3277] = "Warsong Gulch",
		[3358] = "Arathi Basin",        [3483] = "Hellfire Peninsula",
		[3518] = "Nagrand",             [3519] = "Terokkar Forest",
		[3521] = "Zangarmarsh",
	}
	function _G.C_Map.GetAreaInfo(areaID)
		return AREA_NAME[areaID] or ("Area "..tostring(areaID))
	end
end

-- ---------------------------------------------------------------------------
-- C_CurrencyInfo.GetCurrencyInfo(id) -> table  (added in 8.0)
-- 2.4.3 has no currency system (badges/marks are plain items); return nil so
-- callers skip the currency branch and use the item branch instead.
-- ---------------------------------------------------------------------------
if not _G.C_CurrencyInfo then
	_G.C_CurrencyInfo = {}
end
if not _G.C_CurrencyInfo.GetCurrencyInfo then
	function _G.C_CurrencyInfo.GetCurrencyInfo(id)
		return nil
	end
end

-- ---------------------------------------------------------------------------
-- C_Item.*  (added in 8.x)
-- ---------------------------------------------------------------------------
if not _G.C_Item then
	_G.C_Item = {}
end
if not _G.C_Item.DoesItemExistByID then
	function _G.C_Item.DoesItemExistByID(item)
		-- We cannot cheaply verify existence on 2.4.3; assume valid ids exist.
		return item and true or false
	end
end
if not _G.C_Item.GetItemQualityByID then
	function _G.C_Item.GetItemQualityByID(item)
		if not item then return nil end
		return select(3, _G.GetItemInfo(item))
	end
end
if not _G.C_Item.GetItemIconByID then
	function _G.C_Item.GetItemIconByID(item)
		return _G.GetItemIcon(item)
	end
end

-- ---------------------------------------------------------------------------
-- C_ChatInfo.*  (added in 8.0)
-- ---------------------------------------------------------------------------
if not _G.C_ChatInfo then
	_G.C_ChatInfo = {}
end
if not _G.C_ChatInfo.SendAddonMessage then
	function _G.C_ChatInfo.SendAddonMessage(prefix, message, channel, target)
		return _G.SendAddonMessage(prefix, message, channel, target)
	end
end
if not _G.C_ChatInfo.RegisterAddonMessagePrefix then
	function _G.C_ChatInfo.RegisterAddonMessagePrefix(prefix)
		-- 2.4.3 has no prefix registration; addon messages are always received.
		return true
	end
end
