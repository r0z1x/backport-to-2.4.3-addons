-- The functions of the 2.4.3 layer: the modern calls MRT makes, answered from what the 2.4.3 client knows.

local G = _G
local E = MRT243.env
local fileOf = MRT243.FileOf

local type, pairs, select, tonumber, tostring, next = type, pairs, select, tonumber, tostring, next
local floor, max, min = math.floor, math.max, math.min
local strfind, strmatch, format, band = string.find, string.match, string.format, bit.band
local GetTime = GetTime
local RU = GetLocale() == "ruRU"

--------------------------------------------------------------------------------
-- Libraries: MRT carries its own copies, the rest is taken from the common LibStub
--------------------------------------------------------------------------------
local libs, minors = {}, {}
local PrivateStub = {}
function PrivateStub:NewLibrary(major, minor)
	minor = tonumber(strmatch(tostring(minor), "%d+"))
	if minors[major] and minors[major] >= minor then
		return nil
	end
	local old = minors[major]
	minors[major] = minor
	libs[major] = libs[major] or {}
	return libs[major], old
end
function PrivateStub:GetLibrary(major, silent)
	if libs[major] then
		return libs[major], minors[major]
	end
	return G.LibStub:GetLibrary(major, silent)
end
function PrivateStub:IterateLibraries() return pairs(libs) end
E.LibStub = setmetatable(PrivateStub, { __call = PrivateStub.GetLibrary })

--------------------------------------------------------------------------------
-- GUIDs: 0xF130<entry><spawn> -> Creature-0-0-0-0-<entry>-<spawn>
--------------------------------------------------------------------------------
local guidCache = {}
local GUID_KIND = { F130 = "Creature", F140 = "Pet", F150 = "Vehicle", F110 = "GameObject" }
local function guidOf(raw)
	if not raw then
		return
	end
	local guid = guidCache[raw]
	if guid then
		return guid
	end
	local hex = strmatch(raw, "^0x(%x+)$")
	if not hex or #hex ~= 16 then
		return raw
	end
	hex = hex:upper()
	local high = hex:sub(1, 4)
	if tonumber(hex:sub(1, 8), 16) == 0 and tonumber(hex:sub(9), 16) == 0 then
		guid = ""
	elseif GUID_KIND[high] then
		guid = GUID_KIND[high] .. "-0-0-0-0-" .. tonumber(hex:sub(5, 10), 16) .. "-" .. hex:sub(11)
	else
		guid = "Player-" .. tonumber(hex:sub(1, 8), 16) .. "-" .. hex:sub(9)
	end
	guidCache[raw] = guid
	return guid
end
MRT243.GuidOf = guidOf

local UnitGUID = UnitGUID
function E.UnitGUID(unit)
	if not unit or not UnitExists(unit) then
		return nil
	end
	return guidOf(UnitGUID(unit))
end

-- class, race and name of a player by his guid: the group is looked at when it changes, the rest is gathered from
-- the units the addon meets
local players = {}
MRT243.players = players
local function notePlayer(unit)
	if UnitIsPlayer(unit) then
		local guid = E.UnitGUID(unit)
		if guid and not players[guid] then
			local class, classFile = UnitClass(unit)
			if classFile then
				local race, raceFile = UnitRace(unit)
				players[guid] = { class, classFile, race, raceFile, UnitSex(unit), (UnitName(unit)), "" }
			end
		end
	end
end
function MRT243.ScanPlayers()
	notePlayer("player")
	for i = 1, GetNumPartyMembers() do
		notePlayer("party" .. i)
	end
	for i = 1, GetNumRaidMembers() do
		notePlayer("raid" .. i)
	end
end
MRT243.NotePlayer = notePlayer
function E.GetPlayerInfoByGUID(guid)
	local p = guid and players[guid]
	if p then
		return p[1], p[2], p[3], p[4], p[5], p[6], p[7]
	end
end

--------------------------------------------------------------------------------
-- Units and the group
--------------------------------------------------------------------------------
function E.UnitName(unit)
	if unit == nil then
		return nil
	end
	local name, realm = UnitName(unit)
	return name, realm ~= "" and realm or nil
end
E.UnitNameUnmodified = E.UnitName
E.UnitFullName = function(unit)
	return UnitName(unit), (GetRealmName():gsub("[%s%-]", ""))
end
function E.GetUnitName(unit, withRealm)
	local name, realm = E.UnitName(unit)
	if name and realm and withRealm then
		return name .. "-" .. realm
	end
	return name
end

local CLASS_ID = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
local ID_CLASS = E.tInvert(CLASS_ID)
function E.UnitClass(unit)
	if not unit then
		return nil
	end
	local class, file = UnitClass(unit)
	return class, file, CLASS_ID[file or ""]
end
function E.GetClassInfo(id)
	local file = ID_CLASS[id]
	if file then
		return LOCALIZED_CLASS_NAMES_MALE[file] or file, file, id
	end
end
function E.LocalizedClassList(female)
	return female and LOCALIZED_CLASS_NAMES_FEMALE or LOCALIZED_CLASS_NAMES_MALE
end

-- the player counts himself in a party
function E.GetNumGroupMembers()
	local raid = GetNumRaidMembers()
	if raid > 0 then
		return raid
	end
	local party = GetNumPartyMembers()
	return party > 0 and party + 1 or 0
end
E.GetNumSubgroupMembers = GetNumPartyMembers

-- There are no roles in a group on 2.4.3: what the main tank mark, the class and the talents the addon has learned say.
local ROLE_BY_TREE = {
	WARRIOR = { "DAMAGER", "DAMAGER", "TANK" },
	PALADIN = { "HEALER", "TANK", "DAMAGER" },
	PRIEST = { "HEALER", "HEALER", "DAMAGER" },
	SHAMAN = { "DAMAGER", "DAMAGER", "HEALER" },
	DRUID = { "DAMAGER", "DAMAGER", "HEALER" },
}
local treeOfPlayer
local function treeOf(name)
	if name == UnitName("player") then
		if not treeOfPlayer then
			local best = 0
			for tab = 1, GetNumTalentTabs() or 0 do
				local _, _, points = GetTalentTabInfo(tab)
				if (points or 0) > best then
					treeOfPlayer, best = tab, points
				end
			end
		end
		return treeOfPlayer
	end
	local inspect = MRT243.addon.A and MRT243.addon.A.Inspect
	return inspect and MRT243.TreeOfTalents and MRT243.TreeOfTalents(inspect, name)
end
function MRT243.ForgetOwnTalents() treeOfPlayer = nil end
MRT243.roles = {}	-- [name] = the role given by hand on the Raid Groups page
MRT243.gearScore = {}	-- [name] = the gear score the server counts (the "G/" lines of the same answer)
MRT243.serverSpec = {}	-- [name] = { tree 1-3 or 0, "a/b/c" } the talents as the server has them (the same lines)
MRT243.serverRoles = {}	-- [name] = the role the server reads from the talents
function E.UnitGroupRolesAssigned(unit)
	if not unit then
		return "NONE"
	end
	local given = MRT243.roles[UnitName(unit) or unit]
	if given then
		return given
	elseif not UnitExists(unit) then
		return "NONE"
	end
	if UnitInRaid(unit) and GetPartyAssignment("MAINTANK", unit) then
		return "TANK"
	end
	given = MRT243.serverRoles[UnitName(unit) or unit]
	if given and given ~= "NONE" then
		return given
	end
	local _, class = UnitClass(unit)
	local roles = ROLE_BY_TREE[class or ""]
	if not roles then
		return class and "DAMAGER" or "NONE"
	end
	local tree = treeOf((UnitName(unit)))
	return tree and roles[tree] or "NONE"
end

local GetRaidRosterInfo = GetRaidRosterInfo
function E.GetRaidRosterInfo(i)
	if not i then
		return nil
	end
	if GetNumRaidMembers() > 0 then
		local name, rank, subgroup, level, class, file, zone, online, dead, role, ml = GetRaidRosterInfo(i)
		if not name then
			return nil
		end
		return name, rank, subgroup, level, class, file, zone, online and true or false, dead and true or false, role, ml, E.UnitGroupRolesAssigned("raid" .. i)
	end
	local unit = i == 1 and "player" or "party" .. (i - 1)
	if GetNumPartyMembers() == 0 or not UnitExists(unit) then
		return nil
	end
	local class, file = UnitClass(unit)
	return (UnitName(unit)), UnitIsGroupLeader(unit) and 2 or 0, 1, UnitLevel(unit), class, file, "", UnitIsConnected(unit) and true or false,
		UnitIsDeadOrGhost(unit) and true or false, nil, nil, E.UnitGroupRolesAssigned(unit)
end

function E.GetGuildRosterInfo(i)
	local name, rank, rankIndex, level, class, zone, note, officer, online, status = GetGuildRosterInfo(i)
	local file
	if class then
		for token, text in pairs(LOCALIZED_CLASS_NAMES_MALE) do
			if text == class or LOCALIZED_CLASS_NAMES_FEMALE[token] == class then
				file = token
				break
			end
		end
	end
	return name, rank, rankIndex, level, class, zone, note, officer, online and true or false, status, file or (class and class:upper())
end
E.C_GuildInfo = { GuildRoster = GuildRoster }

E.C_FriendList = {
	GetNumFriends = function() return GetNumFriends() or 0 end,
	GetFriendInfoByIndex = function(i)
		local name, level, class, zone, connected = GetFriendInfo(i)
		return name and { name = name, level = level, className = class, area = zone, connected = connected and true or false }
	end,
}
function E.BNGetNumFriends() return 0, 0 end
function E.BNGetFriendInfo() end
E.BNGetNumFriendGameAccounts = E.BNGetNumFriends
E.BNET_CLIENT_WOW = "WoW"
E.C_BattleNet = false

function E.UnitPower(unit) return UnitMana(unit) or 0 end
function E.UnitPowerMax(unit) return UnitManaMax(unit) or 0 end
function E.UnitGetTotalAbsorbs() return 0 end
function E.UnitSpellHaste() return 0 end
function E.UnitPhaseReason() return nil end
function E.GetSpecialization() return treeOf(UnitName("player")) or 1 end
function E.GetNumSpecializationsForClassID() return 0 end
function E.IsTestBuild() return false end
function E.IsBetaBuild() return false end

--------------------------------------------------------------------------------
-- Spells
--------------------------------------------------------------------------------
local GetSpellInfo = GetSpellInfo
local MAX_SPELL = 100000
-- name, rank, icon, castTime, minRange, maxRange, spellID
function E.GetSpellInfo(spell)
	spell = tonumber(spell) or spell
	if type(spell) == "number" then
		if spell <= 0 or spell > MAX_SPELL then
			return nil
		end
		local name, _, icon, _, _, _, castTime, minRange, maxRange = GetSpellInfo(spell)
		if not name then
			return nil
		end
		return name, nil, icon, castTime or 0, minRange or 0, maxRange or 0, spell
	elseif type(spell) == "string" then
		local name, _, icon, _, _, _, castTime, minRange, maxRange = GetSpellInfo(spell)
		if not icon then
			-- the common wrapper hands back the name it does not know
			return nil
		end
		return name, nil, icon, castTime or 0, minRange or 0, maxRange or 0, MRT243.SpellByName(name)
	end
end
function E.GetSpellTexture(spell)
	local _, _, icon = E.GetSpellInfo(spell)
	return icon
end
-- a missing method of the modern client, not the book function of 2.4.3 with the same name
function E.GetSpellName(spell)
	return (E.GetSpellInfo(spell))
end
function E.GetSpellLink(spell)
	local id = tonumber(spell) or MRT243.SpellByName(spell)
	local name = E.GetSpellInfo(id or spell)
	if name and id then
		return "|cff71d5ff|Hspell:" .. id .. "|h[" .. name .. "]|h|r"
	end
end
function E.GetSpellCooldown(spell)
	local name = E.GetSpellInfo(spell) or spell
	if type(name) ~= "string" then
		return 0, 0, 1
	end
	local slot, i = nil, 1
	while true do
		local book = G.GetSpellName(i, BOOKTYPE_SPELL)
		if not book then
			break
		end
		if book == name then
			slot = i
		end
		i = i + 1
	end
	if not slot then
		return 0, 0, 1
	end
	return G.GetSpellCooldown(slot, BOOKTYPE_SPELL)
end
function E.GetSpellCharges() end
function E.GetSpellBaseCooldown() return 0, 0 end
function E.GetSpellLevelLearned() return 0 end
E.C_Spell = false
E.C_SpellBook = false

-- The client gives the name and the rank of an aura, not its id. The combat log names the id of what it has seen, the
-- rest is looked up among the spells that put auras; their names are read a few hundred a screen after the login.
local byName, byRank, seen = {}, {}, {}
MRT243.seenAuras = seen		-- [guid][name] = id
function MRT243.NoteSpell(id, name)
	byName[name] = id
end
local function reader()
	local data, alphabet = MRT243.auraIds, "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
	local value = {}
	for i = 1, #alphabet do
		value[alphabet:byte(i)] = i - 1
	end
	local pos, id = 1, 0
	return function()
		local v = value[data:byte(pos) or 0]
		if not v then
			return
		elseif v == 61 then
			v = value[data:byte(pos + 1)] * 3600 + value[data:byte(pos + 2)] * 60 + value[data:byte(pos + 3)]
			pos = pos + 3
		end
		pos = pos + 1
		id = id + v
		return id
	end
end
local wanted = {}	-- [name] = the id a reminder waits for: one of several auras of the same name
function MRT243.WantAura(id)
	local name = GetSpellInfo(id)
	if name then
		wanted[name] = id
	end
end
local static = {}	-- the first id of a name, when nothing better is known
function MRT243.ReadAuras(count)
	local read = MRT243.auraReader or reader()
	MRT243.auraReader = read
	for _ = 1, count do
		local id = read()
		if not id then
			MRT243.auraIds = nil
			return true
		end
		local name, rank = GetSpellInfo(id)
		if name then
			static[name] = static[name] or id
			if rank and rank ~= "" then
				local ranks = byRank[name]
				if not ranks then
					ranks = {}
					byRank[name] = ranks
				end
				ranks[rank] = ranks[rank] or id
			end
		end
	end
end
function MRT243.SpellByName(name, rank)
	local ranks = rank and rank ~= "" and byRank[name]
	return ranks and ranks[rank] or byName[name] or static[name]
end
local function auraId(unit, name, rank)
	local guid = guidOf(UnitGUID(unit))
	local own = guid and seen[guid]
	return own and own[name] or wanted[name] or MRT243.SpellByName(name, rank)
end

local function auraData(unit, i, filter)
	if not unit or not i or not UnitExists(unit) then
		return nil
	end
	local harmful = filter and strfind(filter, "HARMFUL")
	local name, rank, icon, count, dispel, duration, left
	if harmful then
		name, rank, icon, count, dispel, duration, left = UnitDebuff(unit, i)
	else
		name, rank, icon, count, duration, left = UnitBuff(unit, i)
	end
	if not name then
		return nil
	end
	-- only the own auras come with their time
	local own = duration and left and duration > 0
	return name, icon, count or 0, dispel ~= "" and dispel or nil, own and duration or 0, own and GetTime() + left or 0, own and "player" or nil,
		auraId(unit, name, rank) or 0, harmful and true or false, rank
end
function E.UnitAura(unit, i, filter)
	local name, icon, count, dispel, duration, expires, source, id = auraData(unit, i, filter)
	if name then
		return name, icon, count, dispel, duration, expires, source, false, false, id
	end
end
E.C_UnitAuras = {
	GetAuraDataByIndex = function(unit, i, filter)
		local name, icon, count, dispel, duration, expires, source, id, harmful, rank = auraData(unit, i, filter)
		if not name then
			return nil
		end
		return {
			name = name, icon = icon, applications = count, dispelName = dispel, duration = duration, expirationTime = expires, sourceUnit = source,
			spellId = id, isHarmful = harmful, isHelpful = not harmful, isFromPlayerOrPlayerPet = source == "player",
			auraInstanceID = (harmful and "-" or "+") .. name .. (rank or "") .. i, points = {},
		}
	end,
}

-- castID is the time the cast began: enough to tell two casts apart
local casting = {}
MRT243.casting = casting	-- [guid] = the id of the cast the combat log has named
local function castId(unit, name, rank)
	local guid = guidOf(UnitGUID(unit))
	local cast = guid and casting[guid]
	if cast and cast[2] == name then
		return cast[1]
	end
	return MRT243.SpellByName(name, rank)
end
function E.UnitCastingInfo(unit)
	local name, rank, text, icon, from, to, trade = UnitCastingInfo(unit)
	if name then
		return name, text, icon, from, to, trade, tostring(from), false, castId(unit, name, rank)
	end
end
function E.UnitChannelInfo(unit)
	local name, rank, text, icon, from, to, trade = UnitChannelInfo(unit)
	if name then
		return name, text, icon, from, to, trade, false, castId(unit, name, rank)
	end
end

--------------------------------------------------------------------------------
-- Items
--------------------------------------------------------------------------------
local CLASS_OF_AUCTION = { 2, 4, 1, 0, 7, 6, 11, 9, 3, 15, 12 }
local itemClass
local function classOfItem(itemType)
	if not itemClass then
		itemClass = {}
		for i, name in pairs({ GetAuctionItemClasses() }) do
			itemClass[name] = CLASS_OF_AUCTION[i]
		end
	end
	return itemClass[itemType or ""] or 15
end
function E.GetItemInfo(item)
	if not item then
		return nil
	end
	local name, link, quality, level, reqLevel, itemType, subType, stack, slot, icon = GetItemInfo(item)
	if name then
		return name, link, quality, level, reqLevel, itemType, subType, stack, slot, icon, 0, classOfItem(itemType), 0
	end
end
function E.GetItemInfoInstant(item)
	local id = tonumber(item) or tonumber(strmatch(tostring(item), "item:(%d+)"))
	if not id then
		return nil
	end
	local _, _, _, _, _, itemType, subType, _, slot, icon = GetItemInfo(id)
	return id, itemType or "", subType or "", slot or "", icon or GetItemIcon(id), classOfItem(itemType), 0
end
function E.GetInventoryItemID(unit, slot)
	local link = GetInventoryItemLink(unit, slot)
	return link and tonumber(strmatch(link, "item:(%d+)"))
end
E.C_Item = {
	GetItemInfo = E.GetItemInfo,
	GetItemInfoInstant = E.GetItemInfoInstant,
	GetItemCount = GetItemCount,
	GetItemQualityColor = GetItemQualityColor,
	GetItemSpell = GetItemSpell,
	GetItemIconByID = GetItemIcon,
	DoesItemExist = function() return false end,
}
function E.GetWeaponEnchantInfo()
	local mh, mhTime, mhCharges, oh, ohTime, ohCharges = GetWeaponEnchantInfo()
	return mh and true or false, mhTime, mhCharges, nil, oh and true or false, ohTime, ohCharges, nil
end

-- The oils, stones, poisons and imbues on the own weapons, for the raid check: "O28;Superior Wizard Oil", "0" a bare weapon,
-- nil no weapon there. O oil, S stone, P poison, W other
local scan
local function weaponText(slot, has, time)
	if not GetInventoryItemLink("player", slot) then
		return
	elseif not has then
		return "0"
	end
	if not scan then
		scan = CreateFrame("GameTooltip", "MRT243OilScan", nil, "GameTooltipTemplate")
	end
	scan:SetOwner(UIParent, "ANCHOR_NONE")
	scan:SetInventoryItem("player", slot)
	local name
	for i = 2, scan:NumLines() do
		local line = _G["MRT243OilScan" .. "TextLeft" .. i]
		name = line and strmatch(line:GetText() or "", "^(.-) %(%d+ ")
		if name and name ~= "" then
			break
		end
	end
	scan:Hide()
	name = name or ""
	local function has(...)
		for i = 1, select("#", ...) do
			if strfind(name, select(i, ...), 1, true) then
				return true
			end
		end
	end
	local kind = has("Oil", "oil", "асло") and "O" or has("Sharpen", "Weight", "очиль", "рузил", "алансир") and "S" or has("oison", "Яд", "яд") and "P" or "W"
	return kind .. ceil((time or 0) / 60000) .. ";" .. (#name <= 70 and name or "")
end
function MRT243.WeaponOils()
	local mh, mhTime, _, oh, ohTime = GetWeaponEnchantInfo()
	return weaponText(16, mh, mhTime), OffhandHasWeapon() and weaponText(17, oh, ohTime) or nil
end

--------------------------------------------------------------------------------
-- Where the player is
--------------------------------------------------------------------------------
local ZONES = {
	["Karazhan"] = { 532, 10 }, ["Zul'Aman"] = { 568, 10 },
	["Gruul's Lair"] = { 565, 25 }, ["Magtheridon's Lair"] = { 544, 25 }, ["Serpentshrine Cavern"] = { 548, 25 }, ["The Eye"] = { 550, 25 },
	["Hyjal Summit"] = { 534, 25 }, ["Black Temple"] = { 564, 25 }, ["Sunwell Plateau"] = { 580, 25 },
	["Molten Core"] = { 409, 40 }, ["Blackwing Lair"] = { 469, 40 }, ["Temple of Ahn'Qiraj"] = { 531, 40 }, ["Ahn'Qiraj"] = { 531, 40 },
	["Naxxramas"] = { 533, 40 }, ["Onyxia's Lair"] = { 249, 40 }, ["Zul'Gurub"] = { 309, 20 }, ["Ruins of Ahn'Qiraj"] = { 509, 20 },
	["Hellfire Ramparts"] = { 543, 5 }, ["The Blood Furnace"] = { 542, 5 }, ["The Shattered Halls"] = { 540, 5 },
	["The Slave Pens"] = { 547, 5 }, ["The Underbog"] = { 546, 5 }, ["The Steamvault"] = { 545, 5 },
	["Mana-Tombs"] = { 557, 5 }, ["Auchenai Crypts"] = { 558, 5 }, ["Sethekk Halls"] = { 556, 5 }, ["Shadow Labyrinth"] = { 555, 5 },
	["The Mechanar"] = { 554, 5 }, ["The Botanica"] = { 553, 5 }, ["The Arcatraz"] = { 552, 5 },
	["Old Hillsbrad Foothills"] = { 560, 5 }, ["The Black Morass"] = { 269, 5 }, ["Magisters' Terrace"] = { 585, 5 }, ["Magister's Terrace"] = { 585, 5 },
	["Ragefire Chasm"] = { 389, 5 }, ["The Deadmines"] = { 36, 5 }, ["Wailing Caverns"] = { 43, 5 }, ["Shadowfang Keep"] = { 33, 5 },
	["The Stockade"] = { 34, 5 }, ["Blackfathom Deeps"] = { 48, 5 }, ["Gnomeregan"] = { 90, 5 }, ["Razorfen Kraul"] = { 47, 5 },
	["Scarlet Monastery"] = { 189, 5 }, ["Razorfen Downs"] = { 129, 5 }, ["Uldaman"] = { 70, 5 }, ["Zul'Farrak"] = { 209, 5 },
	["Maraudon"] = { 349, 5 }, ["The Temple of Atal'Hakkar"] = { 109, 5 }, ["Blackrock Depths"] = { 230, 5 }, ["Blackrock Spire"] = { 229, 5 },
	["Dire Maul"] = { 429, 5 }, ["Stratholme"] = { 329, 5 }, ["Scholomance"] = { 289, 5 },
	["Warsong Gulch"] = { 489, 10 }, ["Arathi Basin"] = { 529, 15 }, ["Alterac Valley"] = { 30, 40 }, ["Eye of the Storm"] = { 566, 15 },
	["Nagrand Arena"] = { 559, 5 }, ["Blade's Edge Arena"] = { 562, 5 }, ["Ruins of Lordaeron"] = { 572, 5 },
}
do
	local lib = G.LibStub and G.LibStub:GetLibrary("LibBabble-Zone-3.0", true)
	local names = lib and lib.GetUnstrictLookupTable and lib:GetUnstrictLookupTable()
	if names then
		local localized = {}
		for name, zone in pairs(ZONES) do
			if names[name] and not ZONES[names[name]] then
				localized[names[name]] = zone
			end
		end
		for name, zone in pairs(localized) do
			ZONES[name] = zone
		end
	end
end
MRT243.raid = {}	-- what the server has said about the copy: map, size
function MRT243.Where()
	local inInstance, kind = IsInInstance()
	local name = GetRealZoneText() or ""
	if not inInstance or kind == "none" then
		return name, "none", 0, 0, 0
	end
	local zone = ZONES[name]
	local map, size = zone and zone[1] or 0, zone and zone[2] or (kind == "party" and 5 or 0)
	if kind == "raid" and MRT243.raid.map == map and MRT243.raid.size then
		size = MRT243.raid.size
	end
	local diff = 0
	if kind == "raid" then
		diff = size == 10 and 175 or size == 20 and 148 or size == 40 and 9 or 176
	elseif kind == "party" then
		diff = GetCurrentDungeonDifficulty() == 2 and 2 or 1
	end
	return name, kind, diff, size, map
end
local DIFF_NAME = {
	[1] = DUNGEON_DIFFICULTY1 or "Normal", [2] = DUNGEON_DIFFICULTY2 or "Heroic",
	[9] = "40", [148] = "20", [175] = "10", [176] = "25", [185] = "20", [186] = "40",
}
function E.GetInstanceInfo()
	local name, kind, diff, size, map = MRT243.Where()
	return name, kind, diff, E.GetDifficultyInfo(diff) or "", size, 0, false, map, E.GetNumGroupMembers(), nil
end
function E.GetDifficultyInfo(id)
	local name = DIFF_NAME[id]
	if name and tonumber(name) then
		name = name .. (RU and " игроков" or " Player")
	end
	return name
end
-- the realm of a server that has not been given a name is called after its core
function E.GetRealmName()
	local name = GetRealmName()
	return name == "MaNGOS" and "Moonwell" or name
end
-- The addon is made for the Moonwell servers and works only there: by the address the client has logged in to or by the
-- name of the realm; a server on this computer or in the local network is the one we develop on
-- turned off by its box on the Moonwell Tools panel (takes effect at the next load of the interface)
function MRT243.IsOff()
	local db = MoonwellToolsDB
	return type(db) == "table" and type(db.modules) == "table" and db.modules.MRT == false
end
function MRT243.IsMoonwell()
	local address = strlower(E.GetCVar("realmList") or "")
	if strfind(address, "moonwell", 1, true) or strfind(strlower(GetRealmName() or ""), "moonwell", 1, true) then
		return true
	end
	return strfind(address, "^127%.") or strfind(address, "^localhost") or strfind(address, "^192%.168%.") or strfind(address, "^10%.")
		or strfind(address, "^172%.[123]%d%.")
end
E.C_Map = {
	GetBestMapForUnit = function()
		local _, _, _, _, map = MRT243.Where()
		return map
	end,
	-- the map ids of MRT are not those of the client: the names come from its own tables
	GetMapInfo = function(id)
		if type(id) == "string" then
			return { name = id, mapID = 0 }
		elseif MRT243.RaidName(id) then
			return { name = MRT243.RaidName(id), mapID = id }
		end
		for name, zone in pairs(ZONES) do
			if zone[1] == id then
				return { name = name, mapID = id }
			end
		end
	end,
	GetMapArtLayers = function() end,
	GetMapArtLayerTextures = function() end,
}

--------------------------------------------------------------------------------
-- Chat, sounds and the rest
--------------------------------------------------------------------------------
local function sendAddon(prefix, text, channel, target)
	if channel == "INSTANCE_CHAT" then
		channel = "RAID"
	end
	if channel == "GUILD" and not IsInGuild() or channel == "WHISPER" and not target then
		return
	elseif (channel == "RAID" or channel == "PARTY") and GetNumRaidMembers() == 0 then
		if GetNumPartyMembers() == 0 then
			return
		end
		channel = "PARTY"
	end
	SendAddonMessage(prefix, text, channel, target)
end
local function sendChat(text, channel, language, target)
	if channel == "INSTANCE_CHAT" then
		channel = GetNumRaidMembers() > 0 and "RAID" or "PARTY"
	end
	SendChatMessage(text, channel, language, target)
end
E.SendAddonMessage = sendAddon
E.SendChatMessage = sendChat
E.C_ChatInfo = {
	SendAddonMessage = sendAddon,
	SendChatMessage = sendChat,
	RegisterAddonMessagePrefix = function() return true end,
	InChatMessagingLockdown = function() return false end,
}
function E.ChatEdit_GetActiveWindow()
	return ChatFrameEditBox and ChatFrameEditBox:IsVisible() and ChatFrameEditBox or nil
end

E.SOUNDKIT = setmetatable({
	IG_MAINMENU_OPTION_CHECKBOX_ON = "igMainMenuOptionCheckBoxOn",
	IG_MAINMENU_OPTION_CHECKBOX_OFF = "igMainMenuOptionCheckBoxOff",
	IG_CHARACTER_INFO_OPEN = "igCharacterInfoOpen",
	RAID_WARNING = "RaidWarning",
	READY_CHECK = "ReadyCheck",
}, { __index = function() return "igMainMenuOptionCheckBoxOn" end })
local KIT = { [8959] = "RaidWarning", [8960] = "ReadyCheck", [856] = "igMainMenuOptionCheckBoxOn", [857] = "igMainMenuOptionCheckBoxOff" }
function E.PlaySound(sound)
	if type(sound) == "number" then
		sound = KIT[sound]
	end
	if sound then
		PlaySound(sound)
	end
	return 1, 0
end
-- a sound by its number is a file of the modern client
function E.PlaySoundFile(file)
	if type(file) == "string" and not tonumber(file) then
		return PlaySoundFile(MRT243.MovedPath(file)), 0
	end
end
E.StopSound = E.noop
E.MuteSoundFile, E.UnmuteSoundFile, E.StopSound = function() end, function() end, function() end

function E.GameTooltip_Hide() GameTooltip:Hide() end
function E.GetServerTime() return time() end
-- the client stops the caller at a setting it does not have; the modern one gives nil
function E.GetCVar(name)
	local known, value = pcall(GetCVar, name)
	return known and value or nil
end
function E.SetCVar(...) return (pcall(SetCVar, ...)) end
function E.GetCVarBool(name) return E.GetCVar(name) == "1" end
E.C_CVar = { GetCVar = E.GetCVar, SetCVar = E.SetCVar, GetCVarBool = E.GetCVarBool }
E.C_AddOns = { IsAddOnLoaded = IsAddOnLoaded, GetAddOnMetadata = GetAddOnMetadata }
E.C_DateAndTime = {
	GetCurrentCalendarTime = function()
		local d = date("*t")
		return { year = d.year, month = d.month, monthDay = d.day, weekday = d.wday, hour = d.hour, minute = d.min }
	end,
}
function E.FormatLargeNumber(value)
	local text = tostring(floor(tonumber(value) or 0))
	local n
	repeat
		text, n = text:gsub("^(%-?%d+)(%d%d%d)", "%1,%2")
	until n == 0
	return text
end
function E.IsEncounterInProgress() return MRT243.encounter ~= nil end
function E.SetPortraitTextureFromCreatureDisplayID(texture) texture:SetTexture(nil) end
function E.StaticPopup_Show(name, ...) return StaticPopup_Show(name, ...) end
-- the countdown of the raid warning window does not exist
E.C_PartyInfo = false
-- pools of frames and textures
local function pool(create, reset)
	local free, active = {}, {}
	return {
		Acquire = function()
			local object = tremove(free)
			local isNew = object == nil
			if isNew then
				object = create()
			end
			active[object] = true
			return object, isNew
		end,
		Release = function(self, object)
			if active[object] then
				active[object] = nil
				free[#free + 1] = object
				if reset then
					reset(self, object)
				else
					object:Hide()
					object:ClearAllPoints()
				end
				return true
			end
		end,
		ReleaseAll = function(self)
			for object in pairs(active) do
				self:Release(object)
			end
		end,
		EnumerateActive = function() return pairs(active) end,
		IsActive = function(_, object) return active[object] end,
	}
end
function E.CreateFramePool(frameType, parent, template, reset)
	return pool(function() return E.CreateFrame(frameType, nil, parent, template) end, reset)
end
function E.CreateTexturePool(parent, layer, _, reset)
	return pool(function() return parent:CreateTexture(nil, layer) end, reset)
end

E.C_PvP = { IsWarModeDesired = function() return false end }
E.C_VoiceChat, E.C_TTSSettings, E.C_NamePlate = false, false, false

E.COMBATLOG_OBJECT_RAIDTARGET_MASK = 0xFF
for i = 1, 8 do
	E["COMBATLOG_OBJECT_RAIDTARGET" .. i] = 2 ^ (i - 1)
end

E.Enum = {
	Damageclass = { MaskNone = 0, MaskPhysical = 1, MaskHoly = 2, MaskFire = 4, MaskNature = 8, MaskFrost = 16, MaskShadow = 32, MaskArcane = 64 },
	VoiceTtsDestination = { QueuedLocalPlayback = 1 },
	TtsVoiceType = { Standard = 0 },
	SpellBookSpellBank = { Player = 0 },
}

--------------------------------------------------------------------------------
-- Texts the 2.4.3 client has no string for
--------------------------------------------------------------------------------
local function text(en, ru) return RU and ru or en end
for key, value in pairs({
	DUNGEONS = text("Dungeons", "Подземелья"),
	RAIDS = text("Raids", "Рейды"),
	APPLY = text("Apply", "Применить"),
	UPDATE = text("Update", "Обновить"),
	TANK = text("Tank", "Танк"),
	HEALER = text("Healer", "Лекарь"),
	DAMAGER = text("Damage", "Боец"),
	ROLE = text("Role", "Роль"),
	OR_CAPS = text("OR", "ИЛИ"),
	UNUSED = text("Unused", "Не используется"),
	WORLD = text("World", "Мир"),
	WEAPON = text("Weapon", "Оружие"),
	TRACKING = text("Tracking", "Отслеживание"),
	SUMMONS = text("Summons", "Призывы"),
	SOURCES = text("Sources", "Источники"),
	STATISTICS = text("Statistics", "Статистика"),
	ACHIEVEMENTS = text("Achievements", "Достижения"),
	ACHIEVEMENT_FILTER_TITLE = text("Filter", "Фильтр"),
	EQUIPMENT_SETS = text("Equipment sets", "Комплекты"),
	DURABILITY = text("Durability", "Прочность"),
	BONUS_ARMOR = text("Bonus armor", "Доп. броня"),
	ADVANCED_LABEL = text("Advanced", "Дополнительно"),
	GENERAL_LABEL = text("General", "Общие"),
	LFG_LIST_SELECT = text("Select", "Выбрать"),
	LFG_LIST_MORE = text("More", "Ещё"),
	LFG_LIST_TITLE = text("Title", "Название"),
	ALL_CLASSES = text("All classes", "Все классы"),
	ALL_SPECS = text("All specializations", "Все специализации"),
	PLAYER_DIFFICULTY1 = text("Normal", "Обычный"),
	PLAYER_DIFFICULTY2 = text("Heroic", "Героический"),
	PLAYER_DIFFICULTY3 = text("Raid Finder", "Поиск рейда"),
	PLAYER_DIFFICULTY6 = text("Mythic", "Эпохальный"),
	PLAYER_DIFFICULTY_MYTHIC_PLUS = "Mythic+",
	DUNGEON_DIFFICULTY_5PLAYER = text("5 Player", "5 игроков"),
	EXPANSION_NAME4 = "Mists of Pandaria",
	EXPANSION_NAME6 = "Legion",
	CALENDAR_TYPE_DUNGEON = text("Dungeon", "Подземелье"),
	CALENDAR_TYPE_PVP = "PvP",
	SCENARIOS = text("Scenarios", "Сценарии"),
	TRACKER_HEADER_SCENARIO = text("Scenario", "Сценарий"),
	CHALLENGES = text("Challenges", "Испытания"),
	AGGRO_WARNING_IN_PARTY = text("In a party", "В группе"),
	BANK_TAB_ASSIGN_EQUIPMENT_CHECKBOX = text("Equipment", "Экипировка"),
	ALT_KEY_TEXT = "ALT",
	STAT_AVERAGE_ITEM_LEVEL = text("Item level", "Уровень предметов"),
	STAT_VERSATILITY = text("Versatility", "Универсальность"),
	RELIC_TOOLTIP_TYPE = "%s",
	RUNES = text("Runes", "Руны"),
	STAT_MASTERY = text("Mastery", "Искусность"),
	SHOW_ITEM_LEVEL = text("Item level", "Уровень предметов"),
	FLEX_RAID_SIZE_LABEL = text("Raid size", "Размер рейда"),
	COMPACT_UNIT_FRAME_PROFILE_SORTBY = text("Sort by", "Сортировать по"),
	GARRISON_DURATION_MINUTES = text("%d min", "%d мин."),
	GARRISON_MISSION_PARTY_BUFFS = text("Buffs", "Баффы"),
	LANDING_PAGE_REPORT = text("Report", "Отчёт"),
	AUCTION_HOUSE_QUANTITY_LABEL = text("Quantity", "Количество"),
	ENCOUNTER_JOURNAL_ENCOUNTER = text("Encounter", "Бой"),
	HUD_EDIT_MODE_ENABLE_ADVANCED_OPTIONS = text("Advanced options", "Дополнительные настройки"),
	HUD_EDIT_MODE_SETTING_CHAT_FRAME_WIDTH = text("Width", "Ширина"),
	VIDEO_OPTIONS_ENABLED = text("Enabled", "Включено"),
	VIDEO_OPTIONS_DISABLED = text("Disabled", "Выключено"),
	STABLE_PET_UNCATEGORIZED = text("Uncategorized", "Без категории"),
	GUILD_NEWS_FORMAT3 = text("%s crafted %s", "%s создаёт %s"),
	EMPOWERS = text("Empowers", "Усиления"),
	ICON_TAG_RAID_TARGET_SKULL3 = text("skull", "череп"),
	REMOVE_WORLD_MARKERS = text("Remove world markers", "Убрать метки с земли"),
	BINDING_HEADER_PING_SYSTEM = text("Pings", "Сигналы"),
	LOOT_ITEM_BONUS_ROLL = "%s receives bonus loot: %s.",
	LOOT_ITEM_BONUS_ROLL_SELF = "You receive bonus loot: %s.",
	TEXT_TO_SPEECH_SAMPLE_TEXT = "",
	COMBO_POINTS = text("Combo Points", "Приёмы серии"),
	POWER_TYPE_ENERGY = text("Energy", "Энергия"),
	POWER_TYPE_FOCUS = text("Focus", "Концентрация"),
	STRING_SCHOOL_ELEMENTAL = text("Elemental", "Стихии"),
	STRING_SCHOOL_CHROMATIC = text("Chromatic", "Цветная магия"),
	STRING_SCHOOL_MAGIC = text("Magic", "Магия"),
	STRING_SCHOOL_CHAOS = text("Chaos", "Хаос"),
	SLASH_WORLD_MARKER1 = "/wm",
	SLASH_CLEAR_WORLD_MARKER1 = "/cwm",
	SLASH_TARGET_MARKER1 = "/tm",
	SLASH_PING1 = "/ping",
	GARRISON_UNUSED = nil,
}) do
	if not G[key] then
		E[key] = value
	end
end
local MONTHS = {
	{ "January", "Январь" }, { "February", "Февраль" }, { "March", "Март" }, { "April", "Апрель" }, { "May", "Май" }, { "June", "Июнь" },
	{ "July", "Июль" }, { "August", "Август" }, { "September", "Сентябрь" }, { "October", "Октябрь" }, { "November", "Ноябрь" }, { "December", "Декабрь" },
}
for _, month in pairs(MONTHS) do
	E["FULLDATE_MONTH_" .. month[1]:upper()] = text(month[1], month[2])
end

--------------------------------------------------------------------------------
-- Deadly Boss Mods of 2.4.3 has no callbacks: they are made from its own functions
--------------------------------------------------------------------------------
if type(DBM) == "table" and DBM.StartStatusBarTimer and not DBM.RegisterCallback then
	local callbacks = {}
	local function fire(event, ...)
		if callbacks[event] then
			for func in pairs(callbacks[event]) do
				func(event, ...)
			end
		end
	end
	E.DBM = setmetatable({
		RegisterCallback = function(_, event, func)
			callbacks[event] = callbacks[event] or {}
			callbacks[event][func] = true
		end,
		UnregisterCallback = function(_, event, func)
			if callbacks[event] then
				callbacks[event][func] = nil
			end
		end,
		IsCallbackRegistered = function(_, event, func) return callbacks[event] and callbacks[event][func] end,
		CreatePizzaTimer = function(_, time, name) DBM.StartStatusBarTimer(time, name) end,
		Mods = {},
	}, { __index = DBM })
	hooksecurefunc(DBM, "StartStatusBarTimer", function(timer, name, icon)
		fire("DBM_TimerStart", name, name, timer, type(icon) == "string" and icon or nil, "cd", type(name) == "string" and MRT243.SpellByName(name) or nil)
	end)
	hooksecurefunc(DBM, "EndStatusBarTimer", function(name) fire("DBM_TimerStop", name) end)
	hooksecurefunc(DBM, "UpdateStatusBarTimer", function(name, elapsed, timer) fire("DBM_TimerUpdate", name, elapsed or 0, timer or 0) end)
	hooksecurefunc(DBM, "Announce", function(warning, localWarning) fire("DBM_Announce", localWarning or warning) end)
	MRT243.DBMPull = function() fire("DBM_Pull") end
	MRT243.DBMEnd = function(win) fire(win and "kill" or "wipe") end
end
