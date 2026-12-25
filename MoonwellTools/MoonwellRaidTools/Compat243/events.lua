-- The events of the 2.4.3 layer: the modern events are made from those of the client, the combat log is brought to the
-- modern order of fields, and the fights with bosses come from the server (prefix MWENC) or, where it does not send
-- them, from the combat log.

local G = _G
local E = MRT243.env
local guidOf = MRT243.GuidOf

local type, pairs, select, tonumber, tostring, next, unpack = type, pairs, select, tonumber, tostring, next, unpack
local floor, max, min = math.floor, math.max, math.min
local strfind, strmatch, band = string.find, string.match, bit.band
local GetTime = GetTime

--------------------------------------------------------------------------------
-- The bus: the frames of MRT that wait for an event the client does not have or gives in another form
--------------------------------------------------------------------------------
local listeners = {}	-- [event][frame] = true
local made = {}			-- the events the bus gives
for _, event in pairs({ "GROUP_ROSTER_UPDATE", "INSPECT_READY", "UNIT_POWER_FREQUENT", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_TALENT_UPDATE",
	"LOADING_SCREEN_DISABLED", "PLAYER_EQUIPMENT_CHANGED", "READY_CHECK_CONFIRM", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP",
	"UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_AURA", "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL",
	"NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }) do
	made[event] = true
end
-- the client gives these itself, and the bus adds those of the bosses
local added = { UNIT_HEALTH = true, UNIT_TARGET = true, INSTANCE_ENCOUNTER_ENGAGE_UNIT = true }

function MRT243.RegisterEvent(frame, event, orig)
	if not made[event] then
		if not added[event] then
			return orig(frame, event)
		end
		orig(frame, event)
	end
	listeners[event] = listeners[event] or {}
	listeners[event][frame] = true
end
function MRT243.UnregisterEvent(frame, event, orig)
	if listeners[event] then
		listeners[event][frame] = nil
	end
	if not made[event] then
		return orig(frame, event)
	end
end
function MRT243.UnregisterAllEvents(frame)
	for _, frames in pairs(listeners) do
		frames[frame] = nil
	end
end
function MRT243.IsEventRegistered(frame, event)
	return listeners[event] and listeners[event][frame]
end

-- a handler may register and unregister frames, so the list is taken first
local function fire(event, ...)
	local frames = listeners[event]
	if not frames or not next(frames) then
		return
	end
	local now = {}
	for frame in pairs(frames) do
		now[#now + 1] = frame
	end
	for i = 1, #now do
		local func = now[i].mrtOnEvent
		if func and frames[now[i]] then
			local ok, err = pcall(func, now[i], event, ...)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
end
MRT243.Fire = fire

--------------------------------------------------------------------------------
-- The fights
--------------------------------------------------------------------------------
-- the numbers of the server (gbk_boss_registry.boss_id) -> the encounter ids of the modern client
local BOSS = {
	[1] = 651, [2] = 649, [3] = 650, [4] = 623, [5] = 624, [6] = 625, [7] = 626, [8] = 627, [9] = 628, [10] = 730, [11] = 731, [12] = 732, [13] = 733,
	[14] = 618, [15] = 619, [16] = 621, [17] = 620, [18] = 622, [19] = 601, [20] = 602, [21] = 603, [22] = 604, [23] = 605, [24] = 606, [25] = 607, [26] = 608,
	[27] = 609, [28] = 724, [29] = 725, [30] = 726, [31] = 727, [32] = 728, [33] = 729, [34] = 652, [35] = 653, [36] = 654, [37] = 656, [38] = 658, [39] = 657,
	[40] = 659, [41] = 661, [42] = 662, [43] = 779, [44] = 778, [45] = 780, [46] = 781, [47] = 782, [48] = 783, [104] = 660, [105] = 655,
}
-- for a server that does not send the fights: the creatures of a boss, and those whose death ends him (all of them)
local FIGHTS = {
	[651] = { { 17257 } }, [649] = { { 18831, 18832, 18834, 18835, 18836 }, { 18831 } }, [650] = { { 19044 } },
	[623] = { { 21216 } }, [624] = { { 21217 } }, [625] = { { 21215 } }, [626] = { { 21214, 21964, 21965, 21966 }, { 21214 } }, [627] = { { 21213 } }, [628] = { { 21212 } },
	[730] = { { 19514 } }, [731] = { { 19516 } }, [732] = { { 18805 } }, [733] = { { 19622, 20060, 20062, 20063, 20064 }, { 19622 } },
	[618] = { { 17767 } }, [619] = { { 17808 } }, [620] = { { 17888 } }, [621] = { { 17842 } }, [622] = { { 17968 } },
	[601] = { { 22887 } }, [602] = { { 22898 } }, [603] = { { 22841 } }, [604] = { { 22871 } }, [605] = { { 22948 } },
	[606] = { { 23418, 23419, 23420 }, { 23420 } }, [607] = { { 22947 } }, [608] = { { 22949, 22950, 22951, 22952 }, { 22949, 22950, 22951, 22952 } }, [609] = { { 22917 } },
	[724] = { { 24850, 24892 }, { 24892 } }, [725] = { { 24882 } }, [726] = { { 25038 } }, [727] = { { 25165, 25166 }, { 25165, 25166 } },
	[728] = { { 25741, 25840 }, { 25840 } }, [729] = { { 25315 } },
	[652] = { { 15550, 16151, 16152 }, { 15550, 16152 }, true }, [653] = { { 15687 } }, [654] = { { 16457 } }, [656] = { { 15691 } }, [657] = { { 15688 } },
	[658] = { { 16524 } }, [659] = { { 15689 } }, [661] = { { 15690 } }, [662] = { { 17225 } },
	[778] = { { 23574 } }, [779] = { { 23576 } }, [780] = { { 23578 } }, [781] = { { 23577 } }, [782] = { { 24239 } }, [783] = { { 23863 } },
}
local fightOf = {}	-- [creature] = encounter
for id, fight in pairs(FIGHTS) do
	for _, entry in pairs(fight[1]) do
		fightOf[entry] = id
	end
end

local serverFeed	-- the server has sent a fight since the login: the combat log is not asked
local function encounterName(id, name)
	local names = MRT243.addon.L and MRT243.addon.L.bossName
	return names and names[id] or name or ("Encounter " .. id)
end
local function startFight(id, name)
	if MRT243.encounter then
		if MRT243.encounter.id == id then
			return
		end
		MRT243.EndFight(false)
	end
	local _, _, diff, size = MRT243.Where()
	local fight = { id = id, name = encounterName(id, name), diff = diff, size = size, start = GetTime(), dead = {} }
	MRT243.encounter = fight
	if MRT243.DBMPull then
		MRT243.DBMPull()
	end
	fire("ENCOUNTER_START", id, fight.name, diff, size)
end
function MRT243.EndFight(win)
	local fight = MRT243.encounter
	if not fight then
		return
	end
	MRT243.encounter = nil
	fire("ENCOUNTER_END", fight.id, fight.name, fight.diff, fight.size, win and 1 or 0)
	if win then
		fire("BOSS_KILL", fight.id, fight.name)
	end
	if MRT243.DBMEnd then
		MRT243.DBMEnd(win)
	end
end

local function serverMessage(text)
	local kind, boss, map, _, size, win = E.strsplit("/", text)
	local id = BOSS[tonumber(boss) or 0]
	MRT243.raid.map, MRT243.raid.size = tonumber(map), tonumber(size)
	if not id then
		return
	end
	serverFeed = true
	if kind == "S" then
		startFight(id)
	elseif kind == "E" and MRT243.encounter and MRT243.encounter.id == id then
		MRT243.EndFight(win == "1")
	end
end

-- a fight begins with the first blow between a boss and a player, and is lost when nobody of the group fights for
-- three seconds
local function entryOf(guid)
	local entry = guid and strmatch(guid, "^%a+%-0%-0%-0%-0%-(%d+)%-")
	return entry and tonumber(entry)
end
MRT243.EntryOf, MRT243.fightOf = entryOf, fightOf
local function logFight(event, source, sourceName, dest, destName, sourceFlags, destFlags)
	local fight = MRT243.encounter
	if event == "UNIT_DIED" then
		local entry = fight and entryOf(dest)
		if entry and fightOf[entry] == fight.id then
			fight.dead[entry] = true
			local data = FIGHTS[fight.id]
			local left
			for _, need in pairs(data[2] or data[1]) do
				if fight.dead[need] then
					if data[3] then		-- any of them is enough
						left = nil
						break
					end
				else
					left = true
				end
			end
			if not left then
				MRT243.EndFight(true)
			end
		end
	elseif not fight and (strfind(event, "_DAMAGE", 1, true) or strfind(event, "_MISSED", 1, true)) and source and dest then
		local entry, name = entryOf(source), sourceName
		local other = destFlags
		if not fightOf[entry or 0] then
			entry, name, other = entryOf(dest), destName, sourceFlags
		end
		local id = fightOf[entry or 0]
		if id and band(other or 0, 0x100) > 0 and IsInInstance() then		-- a player, his pet, totem
			startFight(id, name)
		end
	end
end
local function groupFights()
	if UnitAffectingCombat("player") then
		return true
	end
	local raid = GetNumRaidMembers()
	local prefix, n = "raid", raid
	if raid == 0 then
		prefix, n = "party", GetNumPartyMembers()
	end
	for i = 1, n do
		if UnitAffectingCombat(prefix .. i) and not UnitIsDeadOrGhost(prefix .. i) then
			return true
		end
	end
end

--------------------------------------------------------------------------------
-- boss1, boss2...: 2.4.3 has no such units, they are found among the targets of the group. Their events are made by
-- looking at them ten times a second: the client tells nothing about the targets of others.
--------------------------------------------------------------------------------
local bosses = {}	-- [number] = { guid, unit, what was seen last }
-- nameplate1-8 are the plates of the mobs with the raid marks 1-8, nameplate9 is the plate of an unmarked target: the
-- client names no unit behind a plate, but the mark is seen on it, and whose mark it is the combat log tells
local plates = {}	-- [number] = { guid, frame, name }
local marks = {}	-- [mark] = guid
local function unitWith(guid)
	local function is(unit) return guidOf(UnitGUID(unit)) == guid end
	if is("target") then return "target" elseif is("focus") then return "focus" elseif is("mouseover") then return "mouseover" end
	local raid = GetNumRaidMembers()
	local prefix, n = "raid", raid
	if raid == 0 then
		prefix, n = "party", GetNumPartyMembers()
	end
	for i = 1, n do
		if is(prefix .. i .. "target") then
			return prefix .. i .. "target"
		end
	end
end
local function plateOf(unit)
	return plates[tonumber(strmatch(unit, "^nameplate(%d+)$") or 0)]
end
local function isMade(unit)
	return type(unit) == "string" and (strfind(unit, "^boss%d") or strfind(unit, "^nameplate%d"))
end
local function bossUnit(unit)
	local number, rest = strmatch(unit, "^boss(%d+)(.*)$")
	local boss = number and bosses[tonumber(number)]
	if boss then
		return boss.unit and boss.unit .. rest or "none"
	end
	local plate = plateOf(unit)
	return plate and unitWith(plate.guid) or "none"
end
for _, name in pairs({ "UnitName", "UnitGUID", "UnitExists", "UnitHealth", "UnitHealthMax", "UnitPower", "UnitPowerMax", "UnitPowerType", "UnitMana",
	"UnitManaMax", "UnitClass", "UnitLevel", "UnitIsDead", "UnitIsDeadOrGhost", "UnitAffectingCombat", "UnitCanAttack", "UnitIsEnemy", "UnitIsFriend",
	"UnitReaction", "UnitIsPlayer", "UnitIsVisible", "UnitCreatureType", "UnitClassification", "UnitAura", "UnitBuff", "UnitDebuff", "UnitCastingInfo",
	"UnitChannelInfo", "GetRaidTargetIndex", "SetRaidTarget", "CheckInteractDistance", "UnitIsConnected", "UnitInRange", "SetPortraitTexture" }) do
	local func = rawget(E, name) or G[name]
	if type(func) == "function" then
		E[name] = function(unit, ...)
			if isMade(unit) then
				unit = bossUnit(unit)
			end
			return func(unit, ...)
		end
	end
end
do
	local guid, name, mark = E.UnitGUID, E.UnitName, E.GetRaidTargetIndex
	E.UnitGUID = function(unit)
		local plate = type(unit) == "string" and plateOf(unit)
		if plate then return plate.guid end
		return guid(unit)
	end
	E.UnitName = function(unit)
		local plate = type(unit) == "string" and plateOf(unit)
		if plate then return plate.name end
		return name(unit)
	end
	E.GetRaidTargetIndex = function(unit)
		local plate = type(unit) == "string" and plateOf(unit)
		if plate then return plate.mark end
		return mark(unit)
	end
	E.C_NamePlate = {
		GetNamePlateForUnit = function(unit)
			local plate = plateOf(unit)
			return plate and plate.frame
		end,
		GetNamePlates = function()
			local list = {}
			for _, plate in pairs(plates) do
				list[#list + 1] = plate.frame
			end
			return list
		end,
	}
	local func = rawget(E, "UnitIsUnit") or G.UnitIsUnit
	E.UnitIsUnit = function(a, b)
		if isMade(a) then a = bossUnit(a) end
		if isMade(b) then b = bossUnit(b) end
		return func(a, b)
	end
	for name, func in pairs(E.C_UnitAuras) do
		if strfind(name, "ByIndex$") or strfind(name, "BySpellID$") or strfind(name, "BySpellName$") then
			E.C_UnitAuras[name] = function(unit, ...)
				if isMade(unit) then
					unit = bossUnit(unit)
				end
				return func(unit, ...)
			end
		end
	end
end

local function findBosses(fight)
	local data = FIGHTS[fight.id]
	if not data then
		return
	end
	local found
	for _, boss in pairs(bosses) do
		if boss.unit and guidOf(UnitGUID(boss.unit)) ~= boss.guid then
			boss.unit = nil
		end
	end
	local function look(unit)
		local guid = guidOf(UnitGUID(unit))
		local entry = entryOf(guid)
		if entry and fightOf[entry] == fight.id then
			for i, need in pairs(data[1]) do
				if need == entry then
					local boss = bosses[i]
					if not boss or boss.guid ~= guid and not boss.unit then
						boss = { guid = guid }
						bosses[i] = boss
						found = true
					end
					if boss.guid == guid and not boss.unit then
						boss.unit = unit
					end
				end
			end
		end
	end
	local missing
	for i in pairs(data[1]) do
		if not bosses[i] or not bosses[i].unit then
			missing = true
		end
	end
	if missing then
		look("target")
		look("focus")
		local raid = GetNumRaidMembers()
		local prefix, n = "raid", raid
		if raid == 0 then
			prefix, n = "party", GetNumPartyMembers()
		end
		for i = 1, n do
			look(prefix .. i .. "target")
		end
	end
	if found then
		fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
	end
end
local function aurasOf(unit)
	local str = ""
	for i = 1, 40 do
		local name, _, _, count = UnitDebuff(unit, i)
		if not name then break end
		str = str .. name .. (count or 0)
	end
	for i = 1, 40 do
		local name, _, _, count = UnitBuff(unit, i)
		if not name then break end
		str = str .. "+" .. name .. (count or 0)
	end
	return str
end
local function watchBosses(slow)
	for i, boss in pairs(bosses) do
		local unit, token = boss.unit, "boss" .. i
		if unit then
			local health, power = UnitHealth(unit), UnitMana(unit)
			if health ~= boss.health then
				boss.health = health
				fire("UNIT_HEALTH", token)
			end
			if power ~= boss.power then
				boss.power = power
				fire("UNIT_POWER_FREQUENT", token, "MANA")
			end
			local target = UnitGUID(unit .. "target")
			if target ~= boss.target then
				boss.target = target
				fire("UNIT_TARGET", token)
			end
			if slow then
				local auras = aurasOf(unit)
				if auras ~= boss.auras then
					boss.auras = auras
					fire("UNIT_AURA", token, { isFullUpdate = true })
				end
			end
			local name, _, _, start, _, _, _, _, id = E.UnitCastingInfo(unit)
			local channel
			if not name then
				name, _, _, start, _, _, _, id = E.UnitChannelInfo(unit)
				channel = name and true
			end
			start = name and start or nil
			if start ~= boss.cast then
				if boss.cast then
					fire(boss.channel and "UNIT_SPELLCAST_CHANNEL_STOP" or "UNIT_SPELLCAST_STOP", token)
				end
				boss.cast, boss.channel = start, channel
				if start then
					fire(channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", token, tostring(start), id)
				end
			end
		end
	end
end

-- the plates on the screen
local known, children = {}, 0	-- [frame] = { icon, name }
local PLATE = "Interface\\Tooltips\\Nameplate-Border"
local getChildren = WorldFrame.GetChildren
local function learnPlates(...)
	for i = children + 1, select("#", ...) do
		local frame = select(i, ...)
		local own = frame.UnitFrame		-- ElvUI has taken it already
		if type(own) == "table" and own.RaidIcon and own.oldName then
			known[frame] = { own.RaidIcon, own.oldName }
		elseif not frame:GetName() then
			local health, cast, _, _, name, _, _, icon = frame:GetRegions()
			local is = icon and (health.GetTexture and health:GetTexture() == PLATE or cast.GetTexture and cast:GetTexture() == PLATE)
			if is and name.GetText and icon.GetTexCoord then
				known[frame] = { icon, name }
			end
		end
	end
	children = select("#", ...)
end
local now = {}
local function setPlate(i, guid, frame, name, mark)
	local plate = plates[i]
	if plate and plate.guid == guid and plate.frame == frame then
		return
	end
	if plate then
		fire("NAME_PLATE_UNIT_REMOVED", "nameplate" .. i)
		plates[i] = nil
	end
	if guid then
		plates[i] = { guid = guid, frame = frame, name = name, mark = mark }
		fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i)
	end
end
local function watchPlates()
	if not (next(plates) or listeners.NAME_PLATE_UNIT_ADDED and next(listeners.NAME_PLATE_UNIT_ADDED)) then
		return
	end
	if WorldFrame:GetNumChildren() ~= children then
		learnPlates(getChildren(WorldFrame))
	end
	-- whose mark it is, when the log has not told it yet
	local function mark(unit)
		local i = UnitExists(unit) and GetRaidTargetIndex(unit)
		if i then
			marks[i] = guidOf(UnitGUID(unit))
		end
	end
	mark("target")
	mark("focus")
	for i = 1, GetNumRaidMembers() do
		mark("raid" .. i .. "target")
	end
	for i = 1, GetNumPartyMembers() do
		mark("party" .. i .. "target")
	end
	for i = 1, 8 do
		now[i] = nil
	end
	local target, several
	local targetName = UnitExists("target") and not GetRaidTargetIndex("target") and UnitName("target")
	for frame, plate in pairs(known) do
		if frame:IsShown() then
			if plate[1]:IsShown() then
				local x, y = plate[1]:GetTexCoord()
				now[floor(x * 4 + 0.5) + floor(y * 4 + 0.5) * 4 + 1] = frame
			elseif targetName and plate[2]:GetText() == targetName then
				local own = frame.UnitFrame
				local is
				if type(own) == "table" and own.isTarget ~= nil then
					is = own.isTarget
				else
					is = frame:GetAlpha() > 0.99
				end
				if is then
					several = target and true
					target = frame
				end
			end
		end
	end
	for i = 1, 8 do
		local frame = marks[i] and now[i]
		setPlate(i, frame and marks[i], frame, frame and known[frame][2]:GetText(), i)
	end
	if several then
		target = nil
	end
	setPlate(9, target and guidOf(UnitGUID("target")), target, targetName, nil)
end

local quiet, wait = 0, 0
local look, turn = 0, 0
local watcher = G.CreateFrame("Frame")
function MRT243.Stop()
	for _, frames in pairs(listeners) do
		for frame in pairs(frames) do
			frames[frame] = nil
		end
	end
	watcher:SetScript("OnUpdate", nil)
	MRT243.catcher:UnregisterAllEvents()
	MRT243.catcher:SetScript("OnUpdate", nil)
end
watcher:SetScript("OnUpdate", function(_, elapsed)
	if MRT243.auraIds then
		MRT243.ReadAuras(150)
	end
	look = look + elapsed
	if look >= 0.1 then
		look = 0
		turn = turn + 1
		watchPlates()
		if MRT243.encounter then
			findBosses(MRT243.encounter)
			watchBosses(turn % 5 == 0)
		end
	end
	if not MRT243.encounter and next(bosses) then
		for i in pairs(bosses) do
			bosses[i] = nil
		end
		fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
	end
	wait = wait + elapsed
	if wait < 1 then
		return
	end
	local fight = MRT243.encounter
	if fight then
		-- the server ends its fights itself; a copy left in the middle of one gives no end
		local limit = serverFeed and (IsInInstance() and 600 or 5) or 3
		quiet = groupFights() and 0 or quiet + wait
		if quiet >= limit then
			quiet = 0
			MRT243.EndFight(false)
		end
	else
		quiet = 0
	end
	wait = 0
end)

--------------------------------------------------------------------------------
-- The combat log
--------------------------------------------------------------------------------
local deficit = {}	-- [guid] = { health missing, when }: the part of a heal nobody needed
local unitOf = {}	-- [guid] = unit of the group
local function overheal(guid, amount)
	local unit = unitOf[guid]
	if not unit or guidOf(UnitGUID(unit)) ~= guid then
		return 0
	end
	local now = GetTime()
	local missing = UnitHealthMax(unit) - UnitHealth(unit)
	local d = deficit[guid]
	if not d then
		d = { 0, 0 }
		deficit[guid] = d
	end
	-- the client learns the new health a moment after the log: several heals of one moment share one hole
	if d[2] ~= now or d[3] ~= missing then
		d[1], d[2], d[3] = missing, now, missing
	end
	local over = max(0, amount - max(0, d[1]))
	d[1] = max(0, d[1] - amount)
	return over
end

local function raidFlags(flags)
	return floor((flags or 0) / 0x100000) % 0x100
end

local PLAYER = 0x400
local RENAME = { SPELL_AURA_DISPELLED = "SPELL_DISPEL", SPELL_AURA_STOLEN = "SPELL_STOLEN" }
local function suffix(event, a, b, c, d, e, f, g, h)
	if strfind(event, "_DAMAGE$") or event == "DAMAGE_SHIELD" or event == "DAMAGE_SPLIT" then
		-- amount, overkill, school, resisted, blocked, absorbed, critical, glancing, crushing
		return a, 0, b, c, d, e, f, g, h
	elseif strfind(event, "_MISSED$") then
		-- kind, off hand, amount
		return a, false, b or 0
	elseif strfind(event, "_ENERGIZE$") then
		return a, 0, b
	end
	return a, b, c, d, e, f, g, h
end

-- the fields of the event of 2.4.3 in the order of the modern one
local function modern(time, event, source, sourceName, sourceFlags, dest, destName, destFlags, a, b, c, ...)
	event = RENAME[event] or event
	source, dest = guidOf(source) or "", guidOf(dest) or ""
	local sr, dr = raidFlags(sourceFlags), raidFlags(destFlags)
	if strfind(event, "^SWING") then
		return time, event, false, source, sourceName, sourceFlags, sr, dest, destName, destFlags, dr, suffix(event, a, b, c, ...)
	elseif event == "ENVIRONMENTAL_DAMAGE" then
		return time, event, false, source, sourceName, sourceFlags, sr, dest, destName, destFlags, dr, a, suffix(event, b, c, ...)
	elseif strfind(event, "^SPELL") or strfind(event, "^RANGE") or strfind(event, "^DAMAGE") then
		if strfind(event, "_HEAL$") then
			local amount, critical = ...
			return time, event, false, source, sourceName, sourceFlags, sr, dest, destName, destFlags, dr, a, b, c, amount, overheal(dest, amount or 0), 0, critical
		end
		return time, event, false, source, sourceName, sourceFlags, sr, dest, destName, destFlags, dr, a, b, c, suffix(event, ...)
	end
	return time, event, false, source, sourceName, sourceFlags, sr, dest, destName, destFlags, dr, a, b, c, ...
end
-- the arguments of the event are asked for here by name: the handler in core.lua passes them
E.CombatLogGetCurrentEventInfo = function(...)
	if select("#", ...) == 0 then
		return 0, "NONE", false, "", nil, 0, 0, "", nil, 0, 0
	end
	return modern(...)
end

-- what the addon itself needs from the log: the ids of the spells, the classes of the players, the fights
local seen, casting, players = MRT243.seenAuras, MRT243.casting, MRT243.players
local MARK = { [1] = 1, [2] = 2, [4] = 3, [8] = 4, [16] = 5, [32] = 6, [64] = 7, [128] = 8 }

-- Who pulled: the server tells it (P/boss/player/kind/name), else it is read from the first line of the fight in the
-- log - whose hand, pet, totem or other summon it was
local readyUnits					-- func(unit) for each of the group, below
local summoned, summoner = {}, {}	-- [guid] = guid of the one who called it; [guid] = name of a player
local first = {}					-- the last line before the fight, as the client gave it
local function ownerOf(guid)
	for _ = 1, 3 do
		guid = summoned[guid]
		if not guid then
			return
		elseif summoner[guid] then
			return summoner[guid]
		end
	end
end
local function petOwner(guid)
	local found
	readyUnits(function(unit)
		local pet = unit == "player" and "pet" or (gsub(unit, "^(%a+)(%d+)$", "%1pet%2"))
		if UnitExists(pet) and E.UnitGUID(pet) == guid then
			found = UnitName(unit)
		end
	end)
	return found
end
local function pullerIn(guid, name, flags)
	if not guid or not name or band(flags or 0, 0x100) == 0 then		-- controlled by a player
		return
	elseif band(flags, PLAYER) > 0 then
		return name, "H", name
	end
	guid = guidOf(guid)
	local owner = petOwner(guid)
	if owner then
		return owner, "P", name
	end
	local low = strlower(name)
	local kind = (strfind(low, "totem", 1, true) or strfind(name, "отем", 1, true)) and "T" or "G"
	return ownerOf(guid), kind, name
end
-- player (nil when the owner of the summon is not known), kind H hand, P pet, T totem, G other summon, name of the unit
function MRT243.WhoPulled()
	local pull = MRT243.pull
	if pull and GetTime() - pull[4] < 3 then
		return pull[1], pull[2], pull[3]
	elseif serverFeed then
		return
	end
	local who, kind, name = pullerIn(first[1], first[2], first[3])
	if not kind then
		who, kind, name = pullerIn(first[4], first[5], first[6])
	end
	return who, kind, name
end
function MRT243.HasServerFeed() return serverFeed end

local function ownLog(_, event, source, sourceName, sourceFlags, dest, destName, destFlags, id, name)
	if (sourceFlags or 0) >= 0x100000 then
		local mark = MARK[raidFlags(sourceFlags)]
		if mark then marks[mark] = guidOf(source) end
	end
	if (destFlags or 0) >= 0x100000 then
		local mark = MARK[raidFlags(destFlags)]
		if mark then marks[mark] = guidOf(dest) end
	end
	if type(id) == "number" and type(name) == "string" then
		MRT243.NoteSpell(id, name)
		if event == "SPELL_AURA_APPLIED" or event == "SPELL_AURA_REFRESH" or event == "SPELL_AURA_APPLIED_DOSE" then
			local guid = guidOf(dest)
			local own = seen[guid]
			if not own then
				own = {}
				seen[guid] = own
			end
			own[name] = id
		elseif event == "SPELL_CAST_START" then
			casting[guidOf(source)] = { id, name }
		end
	elseif event == "UNIT_DIED" then
		seen[guidOf(dest)] = nil
		casting[guidOf(dest)] = nil
	end
	if event == "SPELL_SUMMON" or event == "SPELL_CREATE" then
		summoned[guidOf(dest)] = guidOf(source)
		if band(sourceFlags or 0, PLAYER) > 0 then
			summoner[guidOf(source)] = sourceName
		end
	end
	if not serverFeed then
		if not MRT243.encounter then
			first[1], first[2], first[3], first[4], first[5], first[6] = source, sourceName, sourceFlags, dest, destName, destFlags
		end
		logFight(event, guidOf(source), sourceName, guidOf(dest), destName, sourceFlags, destFlags)
	end
end

--------------------------------------------------------------------------------
-- The events of the client
--------------------------------------------------------------------------------
-- 2.4.3 tells only that somebody has answered the ready check; who and what is asked for each member
local ready = {}
readyUnits = function(func)
	local raid = GetNumRaidMembers()
	if raid > 0 then
		for i = 1, raid do
			func("raid" .. i)
		end
	else
		func("player")
		for i = 1, GetNumPartyMembers() do
			func("party" .. i)
		end
	end
end
local function readyAnswers()
	readyUnits(function(unit)
		local status = GetReadyCheckStatus(unit)
		if (status == "ready" or status == "notready") and ready[unit] ~= status then
			ready[unit] = status
			fire("READY_CHECK_CONFIRM", unit, status == "ready")
		end
	end)
end

local inspected	-- the unit of the last inspect request: the answer does not name it
hooksecurefunc("NotifyInspect", function(unit)
	inspected = E.UnitGUID(unit)
end)

local function roster()
	MRT243.ScanPlayers()
	for guid in pairs(unitOf) do
		unitOf[guid] = nil
	end
	readyUnits(function(unit)
		local guid = E.UnitGUID(unit)
		if guid then
			unitOf[guid] = unit
		end
	end)
	MRT243.AskRoles()
	fire("GROUP_ROSTER_UPDATE")
end
local rosterSoon

-- The roles the talents make, from the server (prefix MWROLE): asked for when the group, the talents or a ready check
-- give a reason, two seconds after the last of them and not oftener than the server answers
local ROLE = { T = "TANK", H = "HEALER", D = "DAMAGER" }
local roleAsk, roleLast, roleChange = nil, 0, nil
local scoreChange
function MRT243.AskRoles() roleAsk = GetTime() + 2 end
local function askRoles()
	local now = GetTime()
	if roleAsk and now >= roleAsk and now - roleLast >= 4 then
		roleAsk, roleLast = nil, now
		G.SendAddonMessage("MWROLE", "Q", "WHISPER", (UnitName("player")))
	end
end
local function serverRoles(text)
	if text == "E" then
		if roleChange then
			roleChange = nil
			fire("GROUP_ROSTER_UPDATE")
			if MRT243.OnRoles then
				MRT243.OnRoles()
			end
		end
		if scoreChange then
			scoreChange = nil
			if MRT243.OnGearScore then
				MRT243.OnGearScore()
			end
		end
	elseif strfind(text, "^G/") then
		-- the gear score of the members, as the server counts it (.gs)
		-- name=score:tree:a.b.c (the talents may be absent: an older server build)
		for name, score, rest in string.gmatch(text, "([^/,=]+)=(%d+)([^,]*)") do
			score = tonumber(score)
			if MRT243.gearScore[name] ~= score then
				MRT243.gearScore[name] = score
				scoreChange = true
			end
			local tree, a, b, c = strmatch(rest, "^:(%d+):(%d+)%.(%d+)%.(%d+)")
			if tree then
				local points = a .. "/" .. b .. "/" .. c
				local spec = MRT243.serverSpec[name]
				if not spec or spec[1] ~= tonumber(tree) or spec[2] ~= points then
					local known = spec ~= nil
					MRT243.serverSpec[name] = { tonumber(tree), points }
					scoreChange = true
					if known and MRT243.OnSpecChange then
						MRT243.OnSpecChange(name)
					end
				end
			end
		end
	elseif strfind(text, "^R/") then
		for name, role in string.gmatch(text, "([^/,=]+)=(%a)") do
			role = ROLE[role] or "NONE"
			if MRT243.serverRoles[name] ~= role then
				MRT243.serverRoles[name] = role
				roleChange = true
			end
		end
	end
end

local FULL = { isFullUpdate = true }
local on = {}
-- in a raid both events come, and several of them in a row
function on.RAID_ROSTER_UPDATE() rosterSoon = true end
on.PARTY_MEMBERS_CHANGED = on.RAID_ROSTER_UPDATE
function on.PLAYER_ENTERING_WORLD()
	rosterSoon = true
	for guid in pairs(seen) do
		seen[guid] = nil
	end
	fire("LOADING_SCREEN_DISABLED")
end
function on.PLAYER_LOGIN()
	roster()
end
function on.INSPECT_TALENT_READY()
	if inspected then
		fire("INSPECT_READY", inspected)
	end
end
local function power(unit) fire("UNIT_POWER_FREQUENT", unit, "MANA") end
on.UNIT_MANA, on.UNIT_RAGE, on.UNIT_ENERGY, on.UNIT_FOCUS = power, power, power, power
on.UNIT_MAXMANA = power
function on.CHARACTER_POINTS_CHANGED()
	MRT243.ForgetOwnTalents()
	MRT243.AskRoles()
	fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	fire("PLAYER_TALENT_UPDATE")
end
function on.UNIT_INVENTORY_CHANGED(unit)
	if unit == "player" then
		fire("PLAYER_EQUIPMENT_CHANGED", 0)
	end
end
function on.READY_CHECK()
	MRT243.AskRoles()
	for unit in pairs(ready) do
		ready[unit] = nil
	end
end
on.READY_CHECK_CONFIRM = readyAnswers
function on.UNIT_AURA(unit) fire("UNIT_AURA", unit, FULL) end
function on.RAID_TARGET_UPDATE()
	for i in pairs(marks) do
		marks[i] = nil
	end
end
function on.UPDATE_MOUSEOVER_UNIT() MRT243.NotePlayer("mouseover") end
function on.PLAYER_TARGET_CHANGED() MRT243.NotePlayer("target") end

local function castOf(unit, name, rank)
	local guid = unit and E.UnitGUID(unit)
	local cast = guid and casting[guid]
	if cast and cast[2] == name then
		return cast[1]
	end
	return name and MRT243.SpellByName(name, rank)
end
local counter = 0
function on.UNIT_SPELLCAST_SUCCEEDED(unit, name, rank)
	local id = castOf(unit, name, rank)
	if id then
		counter = counter + 1
		fire("UNIT_SPELLCAST_SUCCEEDED", unit, "Cast-" .. counter, id)
	end
end
function on.UNIT_SPELLCAST_START(unit)
	local name, _, _, start, _, _, _, _, id = E.UnitCastingInfo(unit)
	if name then
		fire("UNIT_SPELLCAST_START", unit, tostring(start), id)
	end
end
function on.UNIT_SPELLCAST_CHANNEL_START(unit)
	local name, _, _, start, _, _, _, id = E.UnitChannelInfo(unit)
	if name then
		fire("UNIT_SPELLCAST_CHANNEL_START", unit, tostring(start), id)
	end
end
function on.UNIT_SPELLCAST_STOP(unit) fire("UNIT_SPELLCAST_STOP", unit) end
function on.UNIT_SPELLCAST_CHANNEL_STOP(unit) fire("UNIT_SPELLCAST_CHANNEL_STOP", unit) end

-- Mythic raids: the server says in the chat when the raid goes over to the mode and back, and to each who enters
local MYTHIC_ON = { "This instance is in Mythic mode", "turned Mythic mode on", "Mythic mode of this instance turned on",
	"Это подземелье в мифическом режиме", "включает мифический режим", "Мифический режим подземелья включён" }
local MYTHIC_OFF = { "This instance is in Normal mode", "turned Mythic mode off", "Mythic mode of this instance turned off",
	"Это подземелье в обычном режиме", "выключает мифический режим", "Мифический режим подземелья выключен" }
local function says(text, list)
	for _, line in pairs(list) do
		if strfind(text, line, 1, true) then
			return true
		end
	end
end
function on.CHAT_MSG_SYSTEM(text)
	if not text then
		return
	elseif says(text, MYTHIC_ON) then
		local was = MRT243.mythic
		MRT243.mythic = tonumber(strmatch(text, "%+(%d)") or 1)
		if not was and MRT243.OnMythic then
			MRT243.OnMythic(true)
		end
	elseif says(text, MYTHIC_OFF) then
		MRT243.mythic = nil
	end
end
function on.ZONE_CHANGED_NEW_AREA()
	local _, kind = IsInInstance()
	if kind ~= "raid" then
		MRT243.mythic = nil
	end
end

local catcher = G.CreateFrame("Frame")
MRT243.catcher = catcher
for event in pairs(on) do
	catcher:RegisterEvent(event)
end
catcher:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
catcher:RegisterEvent("CHAT_MSG_ADDON")
catcher:SetScript("OnEvent", function(_, event, ...)
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		return ownLog(...)
	elseif event == "CHAT_MSG_ADDON" then
		local prefix, text, channel = ...
		if prefix == "MWENC" and channel == "WHISPER" then
			local who, kind, name = strmatch(text, "^P/%d+/([^/]+)/(%a)/(.*)$")
			if who then
				MRT243.pull = { who, kind, name, GetTime() }
			else
				serverMessage(text)
			end
		elseif prefix == "MWROLE" and channel == "WHISPER" then
			serverRoles(text)
		end
		return
	end
	on[event](...)
end)
catcher:SetScript("OnUpdate", function()
	if rosterSoon then
		rosterSoon = nil
		roster()
	end
	askRoles()
end)

-- The environment is complete: what is not in it comes from the client. What the client has to find (the saved
-- variables, the commands, the names of the key bindings) goes to its globals, and so do the frames;
-- the rest stays here.
local PUBLIC = { VMRT = true, VExRT = true, GMRT = true, GExRT = true }
setmetatable(E, { __index = G, __newindex = function(env, name, value)
	if PUBLIC[name] or strfind(name, "^SLASH_") or strfind(name, "^BINDING_") or type(value) == "table" and value[0] then
		G[name] = value
	else
		rawset(env, name, value)
	end
end })
