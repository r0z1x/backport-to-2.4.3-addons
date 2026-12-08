assert(MoonwellRaidAnnouncer, "MoonwellRaidAnnouncer not found!")

------------------------------------------------------------------------
-- Server-driven boss mods
--
-- The Moonwell server is the single source of truth for boss casts, phase
-- transitions and pull timers. It broadcasts them through CHAT_MSG_ADDON
-- (language LANG_ADDON), the same transport MoonwellThreatMeter uses:
--
--   SMSG_ENC_CAST  -> srcGuid/srcName/spellId/castMs/targetGuid/targetName
--   SMSG_ENC_PHASE -> srcGuid/srcName/phase/text
--   SMSG_ENC_PULL  -> srcGuid/srcName/seconds
--   SMSG_ENC_MSG   -> srcGuid/srcName/text
--   SMSG_ENC_HP    -> srcGuid/srcName/healthPct (cross-realm boss HP readout)
--
-- Spell name/icon are resolved client-side from the spellId via GetSpellInfo,
-- so there is no per-boss client data to maintain: any elite/boss in any
-- instance renders bars and warnings automatically. This replaces the old
-- combat-log/yell driven boss modules.
--
-- Per-ability filtering lives in each boss's own options panel, not here: a
-- boss module declares the casts it owns (mod.servercasts) and one checkbox per
-- cast (its toggleoptions), and this plugin shows a cast only when the owning
-- module lists it and its box is ticked (see ShouldShowCast). Casters with no
-- such module are shown unfiltered. The ENCOUNTER table below maps the members
-- of a multi-mob fight to the single module that owns them (modules are named
-- after the encounter, not the individual NPC); single bosses need no entry.
--
-- The only options this plugin keeps are global render preferences (the "Server
-- casts" group): the master switch, hide-instant, only-raid-target and a
-- minimum cast time.
------------------------------------------------------------------------

local GetSpellInfo = GetSpellInfo
local GetTime = GetTime
local tonumber = tonumber
local tostring = tostring
local fmt = string.format

----------------------------
--      Localization      --
----------------------------

local L = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncerServerEvents")

L:RegisterTranslations("enUS", function() return {
	["Server casts"] = true,
	["Choose which casts the server shows, and from which bosses or mobs."] = true,

	["Show cast bars"] = true,
	["Show a timer bar and warning for every cast the server broadcasts."] = true,

	["Hide instant casts"] = true,
	["Hide casts that have no cast time (instant or triggered abilities)."] = true,

	["Only casts on raid targets"] = true,
	["Only show casts that are aimed at a player in your party or raid."] = true,

	["Minimum cast time"] = true,
	["Hide casts shorter than this many seconds. 0 shows everything."] = true,

	["By boss"] = true,
	["Enable or disable casts per boss/mob and per spell. Entries appear here as you see them cast."] = true,

	["Reset filter list"] = true,
	["Forget every discovered source and spell and clear all per-cast filters."] = true,
	["Filter list reset."] = true,

	["Show this source"] = true,
	["Uncheck to hide every cast from this source."] = true,
	["Toggle which casts from %s are shown."] = true,
	["Casts from %s."] = true,
	["Uncheck to hide this cast."] = true,
} end)

-- Translated by wow.playhard.ru translators
L:RegisterTranslations("ruRU", function() return {
	["Server casts"] = "Касты сервера",
	["Choose which casts the server shows, and from which bosses or mobs."] = "Выбор какие касты показывать и от каких боссов или мобов.",

	["Show cast bars"] = "Показывать полосы кастов",
	["Show a timer bar and warning for every cast the server broadcasts."] = "Показывать полосу таймера и предупреждение для каждого каста, присланного сервером.",

	["Hide instant casts"] = "Скрывать мгновенные касты",
	["Hide casts that have no cast time (instant or triggered abilities)."] = "Скрывать касты без времени каста (мгновенные или сработавшие способности).",

	["Only casts on raid targets"] = "Только касты по рейду",
	["Only show casts that are aimed at a player in your party or raid."] = "Показывать только касты, направленные на игрока в вашей группе или рейде.",

	["Minimum cast time"] = "Мин. время каста",
	["Hide casts shorter than this many seconds. 0 shows everything."] = "Скрывать касты короче указанного числа секунд. 0 — показывать все.",

	["By boss"] = "По боссам",
	["Enable or disable casts per boss/mob and per spell. Entries appear here as you see them cast."] = "Включение и отключение кастов по боссу/мобу и по способности. Записи появляются здесь по мере того, как вы их видите.",

	["Reset filter list"] = "Сбросить список фильтра",
	["Forget every discovered source and spell and clear all per-cast filters."] = "Забыть все обнаруженные источники и способности и очистить все фильтры кастов.",
	["Filter list reset."] = "Список фильтра сброшен.",

	["Show this source"] = "Показывать этот источник",
	["Uncheck to hide every cast from this source."] = "Снимите галочку, чтобы скрыть все касты этого источника.",
	["Toggle which casts from %s are shown."] = "Выбор, какие касты от %s показывать.",
	["Casts from %s."] = "Касты от %s.",
	["Uncheck to hide this cast."] = "Снимите галочку, чтобы скрыть этот каст.",
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local plugin = MoonwellRaidAnnouncer:NewModule("ServerEvents")
plugin.revision = 2
plugin.consoleCmd = L["Server casts"]
plugin.defaultDB = {
	enabled = true,
	hideInstant = false,
	onlyRaidTarget = false,
	minCast = 0,
}

-- Throttle identical casts so spammy abilities (e.g. Call Lightning) don't
-- flood the bars/messages. Keyed by spellId.
local lastCast = {}
local CAST_THROTTLE = 1.5

-- Marker-bar length (seconds) for instant/triggered casts that have no cast
-- time, so every boss cast still shows up as a bar.
local INSTANT_CAST_BAR = 2

-- Bars we currently have running, keyed by bar text. Used to wipe stale ability
-- timers when the encounter moves to a new phase (the old phase's abilities are
-- no longer used, so their countdown bars must disappear).
local activeBars = {}

-- Expiry time (GetTime seconds) of each running bar, keyed by bar text. Used to
-- stop a short instant-cast marker from wiping a longer running countdown of the
-- same name: the server sends the "next use" timer for a periodic ability just
-- before the ability's own instant cast, and a 2s marker would otherwise hide it.
local barEnds = {}

-- Names of players currently in our party/raid (plus ourselves). Rebuilt on
-- roster changes; used by the "only casts on raid targets" filter.
local raidNames = {}

-- Casts we have already handled, keyed by the packet body, with the time we saw
-- them. A cast can reach us twice -- once from the server and once relayed over
-- the raid channel by someone who was in range of the boss -- and only the first
-- copy may be acted on.
local seenCast = {}

-- How long a handled cast stays remembered. Long enough to cover the relay
-- arriving after the server's own copy, far shorter than the gap between two
-- casts of the same ability.
local RELAY_DEDUP = 4

-- Relay prefix: a verbatim SMSG_ENC_CAST body passed on over the raid channel.
-- Kept distinct from the server's own prefix so a relay can never be relayed
-- again (only a server-delivered cast is ever rebroadcast).
local RELAY_CAST = "MWRA_RELAY_CAST"

------------------------------------------------------------------------
-- Mob -> encounter mapping for fights made of several distinct casters. Used to
-- find the single boss module that owns every member of a multi-mob fight (the
-- module is named after the encounter, not the individual NPC). Single-boss
-- fights need no entry: the module is named after the boss itself. Keys are the
-- exact in-game NPC names the server sends as srcName.
------------------------------------------------------------------------
local ENCOUNTER = {
	-- The Illidari Council (Black Temple) -- value must equal the boss module name
	["Gathios the Shatterer"] = "The Illidari Council",
	["High Nethermancer Zerevor"] = "The Illidari Council",
	["Lady Malande"] = "The Illidari Council",
	["Veras Darkshadow"] = "The Illidari Council",

	-- Reliquary of Souls (Black Temple) -- one Essence per phase
	["Essence of Suffering"] = "Reliquary of Souls",
	["Essence of Desire"] = "Reliquary of Souls",
	["Essence of Anger"] = "Reliquary of Souls",

	-- Illidan Stormrage (Black Temple) -- helper NPCs fold under the boss
	["Flame of Azzinoth"] = "Illidan Stormrage",
	["Shadow Demon"] = "Illidan Stormrage",

	-- High King Maulgar (Gruul's Lair)
	["High King Maulgar"] = "High King Maulgar",
	["Kiggler the Crazed"] = "High King Maulgar",
	["Blindeye the Seer"] = "High King Maulgar",
	["Olm the Summoner"] = "High King Maulgar",
	["Krosh Firehand"] = "High King Maulgar",

	-- Magtheridon (Magtheridon's Lair) -- phase-1 channelers fold under the boss
	["Hellfire Channeler"] = "Magtheridon",

	-- Fathom-Lord Karathress (Serpentshrine Cavern)
	["Fathom-Lord Karathress"] = "Fathom-Lord Karathress",
	["Fathom-Guard Sharkkis"] = "Fathom-Lord Karathress",
	["Fathom-Guard Tidalvess"] = "Fathom-Lord Karathress",
	["Fathom-Guard Caribdis"] = "Fathom-Lord Karathress",

	-- Kael'thas Sunstrider and advisors (The Eye)
	["Kael'thas Sunstrider"] = "Kael'thas Sunstrider",
	["Thaladred the Darkener"] = "Kael'thas Sunstrider",
	["Lord Sanguinar"] = "Kael'thas Sunstrider",
	["Grand Astromancer Capernian"] = "Kael'thas Sunstrider",
	["Master Engineer Telonicus"] = "Kael'thas Sunstrider",

	-- Attumen the Huntsman (Karazhan) -- the horse Midnight folds under the boss
	["Midnight"] = "Attumen the Huntsman",

	-- Terestian Illhoof (Karazhan)
	["Terestian Illhoof"] = "Terestian Illhoof",
	["Kil'rek"] = "Terestian Illhoof",

	-- Opera Event (Karazhan): all three performances fold under one boss module.
	["Dorothee"] = "Opera Event",
	["Roar"] = "Opera Event",
	["Strawman"] = "Opera Event",
	["Tinhead"] = "Opera Event",
	["The Crone"] = "Opera Event",
	["Romulo"] = "Opera Event",
	["Julianne"] = "Opera Event",
	["The Big Bad Wolf"] = "Opera Event",

	-- Kalecgos (Sunwell Plateau) -- dragon + the spectral-realm corruptor
	["Kalecgos"] = "Kalecgos",
	["Sathrovarr the Corruptor"] = "Kalecgos",

	-- The Eredar Twins (Sunwell Plateau) -- value = boss module name
	["Lady Sacrolash"] = "The Eredar Twins",
	["Grand Warlock Alythess"] = "The Eredar Twins",

	-- M'uru (Sunwell Plateau) -- phase 2 is Entropius
	["M'uru"] = "M'uru",
	["Entropius"] = "M'uru",

	-- The Four Horsemen (Naxxramas)
	["Highlord Mograine"] = "The Four Horsemen",
	["Thane Korth'azz"] = "The Four Horsemen",
	["Lady Blaumeux"] = "The Four Horsemen",
	["Sir Zeliek"] = "The Four Horsemen",

	-- Thaddius (Naxxramas) -- the Stalagg/Feugen add phase folds under the boss
	["Stalagg"] = "Thaddius",
	["Feugen"] = "Thaddius",

	-- Swamplord Musel'ek (The Underbog) -- his bear Claw folds under the boss
	["Swamplord Musel'ek"] = "Swamplord Musel'ek",
	["Claw"] = "Swamplord Musel'ek",

	-- The Twin Emperors (Ahn'Qiraj)
	["Emperor Vek'lor"] = "The Twin Emperors",
	["Emperor Vek'nilash"] = "The Twin Emperors",

	-- The Bug Trio (Ahn'Qiraj)
	["Lord Kri"] = "The Bug Trio",
	["Vem"] = "The Bug Trio",
	["Princess Yauj"] = "The Bug Trio",

	-- Emperor Dagran Thaurissan (Blackrock Depths)
	["Emperor Dagran Thaurissan"] = "Emperor Dagran Thaurissan",
	["Princess Moira Bronzebeard"] = "Emperor Dagran Thaurissan",

	-- Nefarian (Blackwing Lair) -- phase 1 is Lord Victor Nefarius
	["Nefarian"] = "Nefarian",
	["Lord Victor Nefarius"] = "Nefarian",

	-- C'Thun (Ahn'Qiraj) -- phase 1 is the Eye
	["Eye of C'Thun"] = "C'Thun",

	-- Vazruden the Herald (Hellfire Ramparts) -- the fight is Nazan (dragon) and Vazruden (rider)
	["Vazruden the Herald"] = "Vazruden the Herald",
	["Vazruden"] = "Vazruden the Herald",
	["Nazan"] = "Vazruden the Herald",

	-- Balnazzar (Stratholme) -- phase 1 is Grand Crusader Dathrohan
	["Grand Crusader Dathrohan"] = "Balnazzar",
}

------------------------------------------------------------------------
-- Server -> client spell analogs.
--
-- The server (oldmangos) may broadcast a custom spellId (new_entry, the
-- 55xxx range) that does not exist in this 2.4.3 client's Spell.dbc, so
-- GetSpellInfo() returns nil for both the name and the icon and the bar
-- comes up blank. For exactly these spells the server already designates
-- a client-known equivalent in its `spell_analog` table (old_entry); we
-- resolve the name AND icon from that analog instead.
--
-- Generated from WorldDatabase `spell_analog` (new_entry -> old_entry).
-- Regenerate with:  SELECT new_entry, old_entry FROM spell_analog;
------------------------------------------------------------------------
local SPELL_ANALOG = {
	[55115] = 8555,  [55116] = 40163, [55117] = 40419, [55150] = 30039,
	[55151] = 46808, [55155] = 34325, [55156] = 44755, [55157] = 46423,
	[55153] = 9454,  [55161] = 15618, [55163] = 16561, [55166] = 40076,
	[55185] = 21343, [55186] = 22357, [55187] = 35927, [55188] = 6063,
	[55191] = 698,   [55192] = 23214, [55194] = 39331, [55196] = 44016,
	[55197] = 23250, [55198] = 23214, [55202] = 30600, [55201] = 698,
	[55250] = 698,   [55251] = 23214, [55252] = 40733, [55254] = 698,
	[55255] = 23214, [55256] = 698,   [55257] = 23214, [55407] = 698,
	[55269] = 698,   [55270] = 23214, [55258] = 37015, [55259] = 44744,
	[55260] = 49193, [55265] = 698,   [55266] = 23214, [55267] = 698,
	[55268] = 23214, [55261] = 26055, [55262] = 26056, [55263] = 26054,
	[55264] = 25953, [55315] = 37800, [55318] = 30174, [55319] = 30174,
	[55320] = 30174, [55321] = 30174, [55326] = 28737, [55327] = 28737,
	[55328] = 28737, [55329] = 28737, [55330] = 28737, [55331] = 28737,
	[55332] = 28737, [55333] = 28737, [55334] = 28737, [55335] = 28737,
	[55336] = 30232, [55337] = 41265, [55338] = 698,   [55339] = 23214,
	[55358] = 33569, [55357] = 47760, [55356] = 33900, [55355] = 45455,
	[55354] = 19502, [55353] = 46247, [55352] = 38841, [55351] = 13913,
	[55350] = 39205, [55349] = 35850, [55348] = 30205, [55347] = 36151,
	[55346] = 42709, [55345] = 42344, [55344] = 49757, [55343] = 46265,
	[55342] = 22580, [55341] = 39102, [55340] = 39284, [55400] = 698,
	[55402] = 39477, [55403] = 698,   [55404] = 30039, [55406] = 25794,
	[55405] = 24312, [55408] = 39945, [55409] = 43526, [55410] = 26125,
	[55411] = 26126, [55359] = 3105,  [55360] = 19716, [55361] = 24210,
	[55362] = 42867, [55363] = 31884, [55364] = 31260, [55412] = 23101,
	[55413] = 24252, [55417] = 39319, [55418] = 698,   [55001] = 46591,
	[55600] = 698,   [55601] = 35714, [55602] = 10788, [55603] = 16083,
	[55605] = 30065,
}

-- Last-resort icon when a cast has neither a client icon nor a usable
-- analog, so a bar is never completely blank.
local DEFAULT_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

------------------------------------------------------------------------
-- Split a server message on the '/' delimiter (server uses '/', '~', ';';
-- the encounter protocol only uses '/').
------------------------------------------------------------------------
-- Bosses whose server name is shared with another boss module: the creature
-- entry (from the srcGuid) picks the module name that stands in for srcName.
-- Magisters' Terrace Kael'thas 24664 is named exactly like The Eye's 19622.
local ENTRY_SRCNAME = {
	[24664] = "Felblood Kael'thas",
}

-- Creature entry of a server "0x<16 hex>" guid: high 0xF130 (unit) / 0xF150
-- (pet), entry in hex digits 5-10, counter in 11-16.
local function guidEntry(guid)
	if not guid or #guid ~= 18 then return nil end
	local high = guid:sub(3, 6):upper()
	if high ~= "F130" and high ~= "F150" then return nil end
	return tonumber(guid:sub(7, 12), 16)
end

local function split(str)
	local list, prior = {}, 0
	for i = 1, #str do
		local c = str:sub(i, i)
		if c == "/" then
			list[#list + 1] = str:sub(prior + 1, i - 1)
			prior = i
		elseif i == #str then
			list[#list + 1] = str:sub(prior + 1, i)
		end
	end
	local entry = guidEntry(list[1])
	if entry and ENTRY_SRCNAME[entry] then list[2] = ENTRY_SRCNAME[entry] end
	return list
end

------------------------------------------------------------------------
-- Resolve a server spellId to a client name + icon, falling back to the
-- designated analog and finally to a generic label/icon.
------------------------------------------------------------------------
local function resolveSpell(spellId)
	local name, _, icon = GetSpellInfo(spellId)
	if not name then
		local analog = SPELL_ANALOG[spellId]
		if analog then
			name, _, icon = GetSpellInfo(analog)
		end
	end
	if not name then name = fmt("spell %d", spellId) end
	if not icon then icon = DEFAULT_ICON end
	return name, icon
end

----------------------------------
--      Options declaration     --
----------------------------------

plugin.consoleOptions = {
	type = "group",
	name = L["Server casts"],
	desc = L["Choose which casts the server shows, and from which bosses or mobs."],
	pass = true,
	get = function(key) return plugin.db.profile[key] end,
	set = function(key, value) plugin.db.profile[key] = value end,
	args = {
		enabled = {
			type = "toggle",
			order = 1,
			name = L["Show cast bars"],
			desc = L["Show a timer bar and warning for every cast the server broadcasts."],
		},
		hideInstant = {
			type = "toggle",
			order = 2,
			name = L["Hide instant casts"],
			desc = L["Hide casts that have no cast time (instant or triggered abilities)."],
		},
		onlyRaidTarget = {
			type = "toggle",
			order = 3,
			name = L["Only casts on raid targets"],
			desc = L["Only show casts that are aimed at a player in your party or raid."],
		},
		minCast = {
			type = "range",
			order = 4,
			name = L["Minimum cast time"],
			desc = L["Hide casts shorter than this many seconds. 0 shows everything."],
			min = 0,
			max = 15,
			step = 0.5,
		},
	},
}

------------------------------
--      Initialization      --
------------------------------

function plugin:OnEnable()
	self:UpdateRaidTargets()

	self:RegisterEvent("CHAT_MSG_ADDON")
	self:RegisterEvent("RAID_ROSTER_UPDATE", "UpdateRaidTargets")
	self:RegisterEvent("PARTY_MEMBERS_CHANGED", "UpdateRaidTargets")
end

function plugin:OnDisable()
	for k in pairs(lastCast) do lastCast[k] = nil end
	for k in pairs(seenCast) do seenCast[k] = nil end
	self:StopAllBars()
	self:ClearHealth()
	self:ClearStatus()
	self:ClearList()
end

------------------------------
--      Roster / filters    --
------------------------------

function plugin:UpdateRaidTargets()
	for k in pairs(raidNames) do raidNames[k] = nil end
	raidNames[UnitName("player")] = true
	local raid = GetNumRaidMembers()
	if raid > 0 then
		for i = 1, raid do
			local nm = UnitName("raid" .. i)
			if nm then raidNames[nm] = true end
		end
	else
		for i = 1, GetNumPartyMembers() do
			local nm = UnitName("party" .. i)
			if nm then raidNames[nm] = true end
		end
	end
end

-- The boss module (if any) that owns this caster. Single bosses are named after
-- the creature; multi-mob encounters after the encounter (see ENCOUNTER). A
-- module only "owns" its casts once it declares a `servercasts` set; otherwise
-- this returns nil and the cast is shown unfiltered.
local function bossModuleFor(srcName)
	local modName = ENCOUNTER[srcName] or srcName
	if MoonwellRaidAnnouncer:HasModule(modName) then
		local mod = MoonwellRaidAnnouncer:GetModule(modName)
		if mod and mod.servercasts then return mod end
	end
	return nil
end

-- Decide whether a cast should be shown. Per-ability filtering lives in the
-- boss options panel: a boss with a server-cast module uses its checkboxes as a
-- whitelist -- only catalogued spells whose box is ticked are shown, and casts
-- the module does not list (internal selectors, transient triggers) stay hidden.
-- A caster with no such module (uncatalogued -- trash, untracked mobs) is hidden
-- entirely: only scripted bosses that ship a module surface their casts.
-- The catalogues list the old core's spell ids; the server may cast another id of
-- the same ability (another rank, or its own variant of the spell). An id the
-- module does not list is therefore matched to a catalogued spell of the same
-- name, and shares that spell's checkbox.
local catalogByName = setmetatable({}, { __mode = "k" })

local function catalogKey(mod, spellId)
	if mod.servercasts[spellId] then return spellId end
	local name = GetSpellInfo(spellId)
	if not name then return nil end
	local byName = catalogByName[mod]
	if not byName then
		byName = {}
		for id in pairs(mod.servercasts) do
			local n = GetSpellInfo(id)
			if n and not byName[n] then byName[n] = id end
		end
		catalogByName[mod] = byName
	end
	return byName[name]
end

-- The catalogued id an incoming spellId stands for (itself when not catalogued),
-- so icon / raid-warning / timer-only lookups keyed by catalogued ids still apply.
function plugin:CatalogId(srcName, spellId)
	local mod = bossModuleFor(srcName)
	return mod and catalogKey(mod, spellId) or spellId
end

function plugin:ShouldShowCast(srcName, spellId)
	local mod = bossModuleFor(srcName)
	if mod then
		local key = catalogKey(mod, spellId)
		if not key then return false end
		return not mod.db or mod.db.profile[tostring(key)] ~= false
	end
	return false
end

-- Are this boss's phase announcements / phase-countdown bars enabled? Controlled
-- by the "phases" checkbox in the boss panel; bosses with no module (or no saved
-- value yet) default to shown.
function plugin:ArePhasesShown(srcName)
	local mod = bossModuleFor(srcName)
	if mod and mod.db then return mod.db.profile.phases ~= false end
	return true
end

function plugin:IsRaidTarget(targetName)
	if not targetName or targetName == "" then return false end
	return raidNames[targetName] == true
end

-- Start a bar and remember it (and when it ends) so we can clear it on a phase
-- change and stop a shorter marker from wiping it.
function plugin:StartTrackedBar(text, duration, icon)
	activeBars[text] = true
	barEnds[text] = GetTime() + (duration or 0)
	self:TriggerEvent("MoonwellRaidAnnouncer_StartBar", self, text, duration, icon)
end

-- Stop a single bar by its exact text (e.g. a victim's Shadow of Death bar that
-- must end early because they died and turned into the spirit before the timer).
function plugin:StopTrackedBar(text)
	if not text or text == "" then return end
	self:TriggerEvent("MoonwellRaidAnnouncer_StopBar", self, text)
	activeBars[text] = nil
	barEnds[text] = nil
end

-- Stop every bar we started (called when the encounter changes phase, so the
-- previous phase's ability timers don't keep ticking).
function plugin:StopAllBars()
	for text in pairs(activeBars) do
		self:TriggerEvent("MoonwellRaidAnnouncer_StopBar", self, text)
		activeBars[text] = nil
		barEnds[text] = nil
	end
end

------------------------------
--      Event Handlers      --
------------------------------

function plugin:CHAT_MSG_ADDON(prefix, message)
	-- AceEvent-2.0 passes the event args directly; fall back to the legacy
	-- globals just in case.
	prefix = prefix or arg1
	message = message or arg2
	if not prefix or not message then return end

	if prefix == "SMSG_ENC_CAST" then
		-- A server-delivered cast: act on it, then pass it on to the raid. Only
		-- players in range of the boss get the server's copy, so on a fight split
		-- across two places (Kalecgos's dragon and spectral realms are ~127 yards
		-- apart on Z, beyond anyone's visibility of the other boss) the far half
		-- would otherwise never hear the portal call at all.
		if self:MarkCastSeen(message) then
			self:OnCast(message)
			self:RelayCast(message)
		end
	elseif prefix == RELAY_CAST then
		-- Someone in range of the boss passed a cast on to us. Handle it only if
		-- the server's own copy never arrived (we are out of range of that boss).
		if self:MarkCastSeen(message) then
			self:OnCast(message)
		end
	elseif prefix == "SMSG_ENC_PHASE" then
		self:OnPhase(message)
	elseif prefix == "SMSG_ENC_PULL" then
		self:OnPull(message)
	elseif prefix == "SMSG_ENC_MSG" then
		self:OnMessage(message)
	elseif prefix == "SMSG_ENC_TIMER" then
		self:OnTimer(message)
	elseif prefix == "SMSG_ENC_HP" then
		self:OnHealth(message)
	elseif prefix == "SMSG_ENC_STATUS" then
		self:OnStatus(message)
	elseif prefix == "SMSG_ENC_LIST" then
		self:OnList(message)
	elseif prefix == "SMSG_ENC_STOP" then
		self:OnStop(message)
	elseif prefix == "SMSG_ENC_END" then
		-- Encounter over (boss died, raid wiped/evaded or despawned): drop every
		-- lingering cast/timer bar so nothing keeps ticking after the fight.
		self:StopAllBars()
		self:ClearHealth()
		self:ClearStatus()
		self:ClearList()
	end
end

------------------------------------------------------------------------
-- Claim a cast for handling. Returns true the first time a given packet body is
-- seen and false for any repeat within RELAY_DEDUP seconds, so a cast that
-- arrives both from the server and relayed over the raid channel is announced
-- once. Stale entries are swept here, which keeps the table to the handful of
-- casts of the last few seconds without a timer of its own.
------------------------------------------------------------------------
function plugin:MarkCastSeen(body)
	if not body then return false end

	local now = GetTime()
	for k, t in pairs(seenCast) do
		if (t + RELAY_DEDUP) <= now then seenCast[k] = nil end
	end

	if seenCast[body] then return false end
	seenCast[body] = now
	return true
end

------------------------------------------------------------------------
-- Pass a server-delivered cast on to the rest of the raid, so raiders the
-- server could not reach -- out of range or with the boss not on their client --
-- still get it. Sent to RAID only: outside a raid there is nobody to inform, and
-- the addon channel is rate-limited, so we relay only casts a boss module
-- actually raid-warns about rather than every cast of the fight.
------------------------------------------------------------------------
function plugin:RelayCast(body)
	if GetNumRaidMembers() == 0 then return end

	local d = split(body)
	local spellId = tonumber(d[3])
	if not spellId then return end

	local ownerMod = bossModuleFor(d[2] or "?")
	if not (ownerMod and ownerMod.raidwarn and ownerMod.raidwarn[spellId]) then return end

	SendAddonMessage(RELAY_CAST, body, "RAID")
end

------------------------------------------------------------------------
-- Raid subgroup (party number 1-8) of a raid member by name, or nil if they
-- are not in the raid (solo/party, or a non-raid target).
------------------------------------------------------------------------
local function raidSubgroup(name)
	local n = GetNumRaidMembers()
	for i = 1, n do
		local rn, _, subgroup = GetRaidRosterInfo(i)
		if rn == name then return subgroup end
	end
	return nil
end

------------------------------------------------------------------------
-- Names of everyone in a raid subgroup, comma-separated, or nil when not in a
-- raid. The portal target is listed too: the line is read as "this is who goes
-- in", so the group is named in full rather than minus the one player who is
-- already named on the line above.
------------------------------------------------------------------------
local function raidSubgroupNames(subgroup)
	if not subgroup then return nil end
	local out
	for i = 1, GetNumRaidMembers() do
		local rn, _, sg = GetRaidRosterInfo(i)
		if rn and sg == subgroup then
			out = out and (out .. ", " .. rn) or rn
		end
	end
	return out
end

------------------------------------------------------------------------
-- Is this name somewhere in the list?
------------------------------------------------------------------------
local function hasName(names, name)
	for _, n in ipairs(names) do
		if n == name then return true end
	end
	return false
end

------------------------------------------------------------------------
-- Manual party roster (raidwarnparties): the raid split into fixed parties by
-- hand in the boss panel, one edit box per slot, so the portal groups are the
-- ones the raid agreed on rather than whatever the raid frames happen to say.
--
-- Reads spec.raidwarnparties = { parties = <n>, slots = <n>, key = "<prefix>" }:
-- slot j of party i lives in the profile under "<prefix><i>_<j>". Returns a
-- list of parties, each { index = <party number>, names = { "A", "B", ... } },
-- with empty slots dropped and parties left wholly empty skipped.
------------------------------------------------------------------------
local function manualParties(mod, cfg)
	local out = {}
	if not (mod and mod.db and cfg) then return out end
	for i = 1, (cfg.parties or 0) do
		local names = {}
		for j = 1, (cfg.slots or 0) do
			local raw = mod.db.profile[cfg.key .. i .. "_" .. j]
			if type(raw) == "string" then
				-- One name per box, but tolerate a pasted "A, B" by taking the words.
				for word in string.gmatch(raw, "[^,;%s]+") do
					table.insert(names, word)
				end
			end
		end
		if #names > 0 then
			table.insert(out, { index = i, names = names })
		end
	end
	return out
end

------------------------------------------------------------------------
-- Which manual party is this player in? Returns its position in the `parties`
-- list (not the party number), or nil when they are in none of them.
------------------------------------------------------------------------
local function manualPartyOf(parties, name)
	for pos, p in ipairs(parties) do
		if hasName(p.names, name) then return pos end
	end
	return nil
end

------------------------------------------------------------------------
-- Fill the manual party slots from the current raid roster: the first
-- cfg.parties real raid subgroups, each player dropped into the slot matching
-- their position in that subgroup. Slots beyond the roster are cleared, so a
-- re-fill never leaves a stale name from a previous raid behind.
--
-- Bound to the "fill from raid" button in the boss panel (spec.buttons).
------------------------------------------------------------------------
function MoonwellRaidAnnouncer_FillPartiesFromRaid(mod, cfg)
	if not (mod and mod.db and cfg) then return end
	local parties, slots = cfg.parties or 0, cfg.slots or 0

	-- Collect the roster first, grouped by subgroup, so slot order follows the
	-- raid frames rather than raid-index order.
	local byGroup = {}
	for i = 1, GetNumRaidMembers() do
		local rn, _, sg = GetRaidRosterInfo(i)
		if rn and sg and sg <= parties then
			byGroup[sg] = byGroup[sg] or {}
			table.insert(byGroup[sg], rn)
		end
	end

	for i = 1, parties do
		local members = byGroup[i] or {}
		for j = 1, slots do
			mod.db.profile[cfg.key .. i .. "_" .. j] = members[j] or ""
		end
	end

	DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00MoonwellRaidAnnouncer:|r " ..
		fmt("%s: parties filled from the raid roster.", mod.name))
end

------------------------------------------------------------------------
-- Clear every manual party slot, leaving the grid empty for a hand-made
-- split. Only the slot keys are touched, so the rest of the boss profile
-- (cast toggles and so on) is left alone.
--
-- Bound to the "clear all parties" button in the boss panel.
------------------------------------------------------------------------
function MoonwellRaidAnnouncer_ClearParties(mod, cfg)
	if not (mod and mod.db and cfg) then return end
	local parties, slots = cfg.parties or 0, cfg.slots or 0

	for i = 1, parties do
		for j = 1, slots do
			mod.db.profile[cfg.key .. i .. "_" .. j] = ""
		end
	end

	DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00MoonwellRaidAnnouncer:|r " ..
		fmt("%s: all parties cleared.", mod.name))
end

------------------------------------------------------------------------
-- Clear a single manual party's slots, leaving the other parties intact.
--
-- Bound to the per-party "clear" button rendered inside that party's own
-- collapsible group in the boss panel.
------------------------------------------------------------------------
function MoonwellRaidAnnouncer_ClearParty(mod, cfg, party)
	if not (mod and mod.db and cfg and party) then return end
	local slots = cfg.slots or 0

	for j = 1, slots do
		mod.db.profile[cfg.key .. party .. "_" .. j] = ""
	end

	DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00MoonwellRaidAnnouncer:|r " ..
		fmt("%s: party %d cleared.", mod.name, party))
end

------------------------------------------------------------------------
-- SMSG_ENC_CAST: srcGuid/srcName/spellId/castMs/targetGuid/targetName
------------------------------------------------------------------------
function plugin:OnCast(msg)
	local d = split(msg)
	local srcName = d[2] or "?"
	local spellId = tonumber(d[3])
	local castMs = tonumber(d[4]) or 0
	local targetName = d[6]
	if not spellId then return end
	spellId = self:CatalogId(srcName, spellId)

	local db = self.db.profile
	if not db.enabled then return end

	local now = GetTime()
	if lastCast[spellId] and (lastCast[spellId] + CAST_THROTTLE) > now then
		return
	end
	lastCast[spellId] = now

	local name, icon = resolveSpell(spellId)

	-- Per-boss checkbox (the boss options panel) decides what is shown.
	if not self:ShouldShowCast(srcName, spellId) then return end

	local ownerMod = bossModuleFor(srcName)

	-- Raid-warning casts (e.g. Kalecgos Spectral Blast -> portal): announce the
	-- target and their subgroup. Above the display filters below so an instant cast
	-- still warns even when instant bars are hidden. A RAID_WARNING can only be
	-- posted by a raid leader/assistant, so in a raid only they send it (no error,
	-- no spam from everyone else); outside a raid (solo/party, e.g. testing) there is
	-- no warning channel, so we print it to the player's own chat instead.
	if ownerMod and ownerMod.raidwarn and ownerMod.raidwarn[spellId]
		and targetName and targetName ~= "" then
		local inRaid = GetNumRaidMembers() > 0
		-- Post to the given raid channel. RAID_WARNING can only be sent by a raid
		-- leader/assistant, and plain RAID could be sent by everyone -- which would
		-- mean 25 copies of the same line -- so either way only the lead/assist
		-- announces. Outside a raid (solo/party, e.g. testing) there is no channel
		-- to post to, so the line goes to the player's own chat frame instead.
		local announceTo = function(channel, text)
			if inRaid then
				if IsRaidLeader() or IsRaidOfficer() then
					SendChatMessage(text, channel)
				end
			else
				DEFAULT_CHAT_FRAME:AddMessage("|cffff4040" .. text .. "|r")
			end
		end
		local announce = function(text) announceTo("RAID_WARNING", text) end

		local partyCfg = ownerMod.raidwarnparties and ownerMod.raidwarnparties[spellId]
		local parties = partyCfg and manualParties(ownerMod, partyCfg) or nil
		local manualPos = parties and #parties > 0 and manualPartyOf(parties, targetName) or nil

		-- The subgroup named on the warning line: the hand-made party the target was
		-- assigned to when one covers them, else their real raid subgroup.
		local subgroup = manualPos and parties[manualPos].index or raidSubgroup(targetName)
		announce(fmt(ownerMod.raidwarn[spellId], targetName, subgroup or 0))

		-- Who follows them in: everyone listed in the portal target's own party,
		-- named in full. The raid is split into fixed parties by hand in the boss
		-- panel (raidwarnparties), so the names are the ones the raid agreed on
		-- rather than whatever the raid frames happen to say at that moment. Empty
		-- slots are skipped, so a party set up with three names announces three.
		--
		-- This one goes to raid chat rather than as a raid warning: the warning
		-- above is the alert that needs the middle of everyone's screen, while this
		-- is the roll call to read, and a name list is long enough that a second
		-- full-screen banner would cover the first.
		local followFmt = ownerMod.raidwarnfollow and ownerMod.raidwarnfollow[spellId]

		if followFmt and parties and #parties > 0 then
			if manualPos then
				announceTo("RAID", fmt(followFmt, table.concat(parties[manualPos].names, ", ")))
			else
				-- Target is in none of the configured parties (a latecomer, or the
				-- grid is only partly filled): fall back to their real raid subgroup
				-- so the line is never empty.
				local groupNames = raidSubgroupNames(subgroup)
				if groupNames then announceTo("RAID", fmt(followFmt, groupNames)) end
			end
		end
	end

	-- Timer-only casts: hide the cast bar/warning entirely; only the OnTimer "next
	-- use" countdown is shown for these (the per-cast checkbox still gates that).
	if ownerMod and ownerMod.timeronly and ownerMod.timeronly[spellId] then return end

	-- Honour a module's per-cast icon override (e.g. the fixate marker), so the
	-- bar shows the chosen icon instead of the spell's own.
	if ownerMod and ownerMod.casticons[spellId] then
		icon = ownerMod.casticons[spellId]
	end

	-- General filters.
	local castSec = castMs / 1000
	if db.hideInstant and castMs <= 0 then return end
	if db.minCast and db.minCast > 0 and castSec < db.minCast then return end
	if db.onlyRaidTarget and not self:IsRaidTarget(targetName) then return end

	local label = name
	if targetName and targetName ~= "" and targetName ~= srcName then
		label = fmt("%s -> %s", name, targetName)
	end

	-- Always show a bar so every boss cast is visible, not just spells with a
	-- cast time. Spells with a real cast time use it; instant/triggered casts
	-- get a short marker bar so they still appear with their name and icon.
	local duration = castMs > 0 and castSec or INSTANT_CAST_BAR
	-- ...but don't let a short instant marker wipe a longer running countdown of
	-- the same name. For a periodic ability the server sends its "next use" timer
	-- (e.g. Spectral Blast ~22s) just before the ability's own instant cast; a 2s
	-- marker with the same text would overwrite it and hide the upcoming cast. The
	-- chat warning below still fires either way.
	local running = barEnds[label]
	if not (castMs <= 0 and running and (running - GetTime()) > duration) then
		self:StartTrackedBar(label, duration, icon)
	end
	self:TriggerEvent("MoonwellRaidAnnouncer_Message", fmt("%s: %s", srcName, label), "Attention", nil, nil, nil, icon)
end

------------------------------------------------------------------------
-- SMSG_ENC_TIMER: srcGuid/srcName/spellId/seconds[/label]
-- Countdown until a boss ability is next used. Shows a bar (labelled with the
-- spell name) that runs down to the next cast, DBM-style. The bar shares its
-- name with the cast bar, so when the ability finally fires the cast event
-- naturally takes over the same bar.
--
-- The optional 5th field is a free-text label. When present the server is
-- timing something that has no spell of its own -- e.g. the countdown to the
-- next phase -- so we render a plain bar with that text and skip spell
-- resolution and the per-cast filter entirely (spellId is 0 / irrelevant).
------------------------------------------------------------------------
local PHASE_TIMER_ICON = "Interface\\Icons\\Spell_Nature_TimeStop"

function plugin:OnTimer(msg)
	local d = split(msg)
	local srcName = d[2] or "?"
	local spellId = tonumber(d[3])
	local seconds = tonumber(d[4])
	local label = d[5]
	if not seconds or seconds <= 0 then return end
	if spellId and spellId ~= 0 then spellId = self:CatalogId(srcName, spellId) end

	local db = self.db.profile
	if not db.enabled then return end

	-- Server-labelled timer (countdown to the next phase, fixate, etc.): bar with
	-- the given text, no spell/icon lookup.
	if label and label ~= "" then
		-- Spell-bound labelled timer: a per-target countdown whose text is custom
		-- (e.g. "Shadow of Death -> Bob") but which is still gated and iconned by a
		-- real spell. Used for per-victim duration bars, where the text must carry
		-- the target name a plain spell timer cannot show. Shares the spell's own
		-- per-cast checkbox and icon, and (unlike a cast event) is never throttled,
		-- so it cleanly takes over the short auto-mirror cast bar of the same text.
		if spellId and spellId ~= 0 then
			if self:ShouldShowCast(srcName, spellId) then
				local _, icon = resolveSpell(spellId)
				-- Icon precedence: a per-LABEL override (two bars sharing one spellId
				-- that want different icons, e.g. Vanish vs Rogue unstealth), then the
				-- per-cast override, then the spell's own icon (which the 2.4.3 client
				-- may not even know).
				local ownerMod = bossModuleFor(srcName)
				if ownerMod then
					if ownerMod.serverlabelicons and ownerMod.serverlabelicons[label] then
						icon = ownerMod.serverlabelicons[label]
					elseif ownerMod.casticons[spellId] then
						icon = ownerMod.casticons[spellId]
					end
				end
				self:StartTrackedBar(label, seconds, icon)
			end
			return
		end

		local mod = bossModuleFor(srcName)
		local key = mod and mod.serverlabels and mod.serverlabels[label]
		if key then
			-- Named timer, gated by a checkbox in the boss panel (its own, or the
			-- one of the cast it is bound to). Uses the timer's configured icon when
			-- it has one, otherwise the generic countdown clock.
			local icon = (mod.serverlabelicons and mod.serverlabelicons[label]) or PHASE_TIMER_ICON
			if not mod.db or mod.db.profile[key] ~= false then
				self:StartTrackedBar(label, seconds, icon)
			end
		elseif self:ArePhasesShown(srcName) then
			-- Generic phase-transition label, gated by the boss's "phases" toggle. A
			-- module may remap the server's label to a friendlier phase name and/or a
			-- real icon (a spellId, or a texture path) instead of the generic clock.
			local remap = mod and mod.phaselabels and mod.phaselabels[label]
			local shown, picon = label, PHASE_TIMER_ICON
			if type(remap) == "table" then
				shown = remap.text or label
				if remap.icon then
					picon = type(remap.icon) == "number" and select(2, resolveSpell(remap.icon)) or remap.icon
				end
			elseif remap then
				shown = remap
			end
			self:StartTrackedBar(shown, seconds, picon)
		end
		return
	end

	if not spellId then return end

	local name, icon = resolveSpell(spellId)

	-- Respect the same per-boss checkbox as the cast bars, so a silenced ability
	-- does not reappear as a countdown timer.
	if not self:ShouldShowCast(srcName, spellId) then return end

	self:StartTrackedBar(name, seconds, icon)
end

------------------------------------------------------------------------
-- SMSG_ENC_PHASE: srcGuid/srcName/phase/text
------------------------------------------------------------------------
function plugin:OnPhase(msg)
	local d = split(msg)
	local srcName = d[2] or "?"
	local phase = tonumber(d[3])
	local text = d[4]

	-- New phase: the old phase's ability timers/casts are no longer valid, so
	-- clear their bars (regardless of the toggle). The new phase re-sends its own
	-- timers right after.
	self:StopAllBars()

	-- The phase announcement itself is gated by the boss's "phases" toggle.
	if not self:ArePhasesShown(srcName) then return end

	local label
	if text and text ~= "" then
		-- A module may remap the server's phase name (e.g. "Fel Rage" -> "Fel Rage phase").
		local mod = bossModuleFor(srcName)
		local remap = mod and mod.phaselabels and mod.phaselabels[text]
		if type(remap) == "table" then label = remap.text or text
		elseif remap then label = remap
		else label = text end
	elseif phase then
		label = fmt("%s - Phase %d", srcName, phase)
	else
		return
	end

	self:TriggerEvent("MoonwellRaidAnnouncer_Message", label, "Important", nil, "Info")
end

------------------------------------------------------------------------
-- SMSG_ENC_PULL: srcGuid/srcName/seconds
-- Boss is engaging in <seconds> (e.g. an RP/yell-gated start). Show a
-- countdown bar so the raid knows when the fight begins.
------------------------------------------------------------------------
function plugin:OnPull(msg)
	local d = split(msg)
	local srcName = d[2] or "?"
	local seconds = tonumber(d[3])
	if not seconds or seconds <= 0 then return end

	local label = fmt("Pull: %s", srcName)
	self:TriggerEvent("MoonwellRaidAnnouncer_StartBar", self, label, seconds, "Interface\\Icons\\Ability_Warrior_Charge")
	self:TriggerEvent("MoonwellRaidAnnouncer_Message", fmt("%s engages in %d sec", srcName, seconds), "Positive", nil, "Info")
end

------------------------------------------------------------------------
-- SMSG_ENC_MSG: srcGuid/srcName/text  (free-form server warning)
------------------------------------------------------------------------
function plugin:OnMessage(msg)
	local d = split(msg)
	local text = d[3]
	if not text or text == "" then return end
	self:TriggerEvent("MoonwellRaidAnnouncer_Message", text, "Attention")
end

------------------------------------------------------------------------
-- SMSG_ENC_STOP: srcGuid/srcName/label
-- Cancel a single running bar by its exact text before its countdown ends (e.g. a
-- Shadow of Death bar on a player who died early and became the spirit ahead of
-- the timer).
------------------------------------------------------------------------
function plugin:OnStop(msg)
	local d = split(msg)
	local label = d[3]
	self:StopTrackedBar(label)
end

------------------------------------------------------------------------
-- SMSG_ENC_HP: srcGuid/srcName/healthPct
--
-- Cross-realm boss-health readout. Split-realm fights (Kalecgos in the dragon
-- realm "above", Sathrovarr in the spectral realm "below") sit too far apart for
-- a player to see the other boss's health bar, so the server broadcasts each
-- boss's HP% map-wide. We list every reporting boss as "Name: NN%" in a small,
-- draggable frame, so whichever realm you are in you can watch the other boss.
-- Lines that stop refreshing (the boss died/evaded, or the END signal did not
-- reach across realms) are pruned after HP_STALE seconds and the frame hides
-- itself once empty.
------------------------------------------------------------------------
local hpValues = {}    -- srcName -> last reported pct
local hpLastSeen = {}  -- srcName -> GetTime() of last report
local hpFrame
local HP_STALE = 6

local function renderHealth()
	if not hpFrame then return end
	if not plugin.db or not plugin.db.profile.enabled then
		hpFrame:Hide()
		return
	end

	local now = GetTime()
	for name, seen in pairs(hpLastSeen) do
		if now - seen > HP_STALE then
			hpValues[name] = nil
			hpLastSeen[name] = nil
		end
	end

	local names = {}
	for name in pairs(hpValues) do names[#names + 1] = name end
	table.sort(names)

	local shown = 0
	for _, name in ipairs(names) do
		shown = shown + 1
		local fs = hpFrame.lines[shown]
		if not fs then
			fs = hpFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			fs:SetPoint("TOPLEFT", hpFrame, "TOPLEFT", 0, -((shown - 1) * 16))
			hpFrame.lines[shown] = fs
		end
		local pct = hpValues[name]
		fs:SetText(fmt("%s: %d%%", name, pct))
		if pct > 50 then
			fs:SetTextColor(0.3, 1.0, 0.3)
		elseif pct > 20 then
			fs:SetTextColor(1.0, 1.0, 0.3)
		else
			fs:SetTextColor(1.0, 0.3, 0.3)
		end
		fs:Show()
	end

	for i = shown + 1, #hpFrame.lines do
		hpFrame.lines[i]:Hide()
	end

	if shown > 0 then hpFrame:Show() else hpFrame:Hide() end
end

local function ensureHealthFrame()
	if hpFrame then return end
	local f = CreateFrame("Frame", "MoonwellRaidAnnouncerBossHP", UIParent)
	f:SetWidth(170)
	f:SetHeight(48)
	f:SetPoint("CENTER", UIParent, "CENTER", 260, 160)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() this:StartMoving() end)
	f:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
	f.lines = {}
	f.elapsed = 0
	-- Refresh on a slow tick so stale lines disappear even if no END arrives.
	f:SetScript("OnUpdate", function()
		hpFrame.elapsed = hpFrame.elapsed + arg1
		if hpFrame.elapsed < 0.5 then return end
		hpFrame.elapsed = 0
		renderHealth()
	end)
	f:Hide()
	hpFrame = f
end

function plugin:OnHealth(msg)
	local d = split(msg)
	local srcName = d[2]
	local pct = tonumber(d[3])
	if not srcName or srcName == "" or not pct then return end
	if not self.db.profile.enabled then return end

	ensureHealthFrame()
	hpValues[srcName] = pct
	hpLastSeen[srcName] = GetTime()
	renderHealth()
end

function plugin:ClearHealth()
	for k in pairs(hpValues) do hpValues[k] = nil end
	for k in pairs(hpLastSeen) do hpLastSeen[k] = nil end
	if hpFrame then hpFrame:Hide() end
end

------------------------------------------------------------------------
-- SMSG_ENC_STATUS: srcGuid/srcName/text
--
-- A persistent, on-screen single-line readout the server keeps up to date by
-- re-sending on a poll (e.g. Shade of Akama's live "Channelers to kill: N"). The
-- server sends empty text to drop the line, and the END signal clears all lines.
-- Gated per boss by the module's status toggle (mod.statustoggle), so it doubles
-- as a normal boss-panel checkbox.
------------------------------------------------------------------------
local statusValues = {}   -- srcName -> readout text
local statusFrame

local function renderStatus()
	if not statusFrame then return end
	if not plugin.db or not plugin.db.profile.enabled then
		statusFrame:Hide()
		return
	end

	local names = {}
	for name in pairs(statusValues) do names[#names + 1] = name end
	table.sort(names)

	local shown = 0
	for _, name in ipairs(names) do
		shown = shown + 1
		local fs = statusFrame.lines[shown]
		if not fs then
			fs = statusFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
			fs:SetPoint("TOP", statusFrame, "TOP", 0, -((shown - 1) * 18))
			statusFrame.lines[shown] = fs
		end
		fs:SetText(statusValues[name])
		fs:SetTextColor(1.0, 0.82, 0.0)
		fs:Show()
	end

	for i = shown + 1, #statusFrame.lines do
		statusFrame.lines[i]:Hide()
	end

	if shown > 0 then statusFrame:Show() else statusFrame:Hide() end
end

local function ensureStatusFrame()
	if statusFrame then return end
	local f = CreateFrame("Frame", "MoonwellRaidAnnouncerStatus", UIParent)
	f:SetWidth(280)
	f:SetHeight(40)
	f:SetPoint("TOP", UIParent, "TOP", 0, -140)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() this:StartMoving() end)
	f:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
	f.lines = {}
	f:Hide()
	statusFrame = f
end

function plugin:OnStatus(msg)
	local d = split(msg)
	local srcName = d[2]
	local text = d[3]
	if not srcName or srcName == "" then return end
	if not self.db.profile.enabled then return end

	-- Per-boss checkbox gate: if the owning module's status toggle is off, keep the
	-- line hidden (and drop any existing one).
	local mod = bossModuleFor(srcName)
	if mod and mod.statustoggle and mod.db and mod.db.profile[mod.statustoggle] == false then
		text = nil
	end

	if not text or text == "" then
		statusValues[srcName] = nil
	else
		statusValues[srcName] = text
	end
	ensureStatusFrame()
	renderStatus()
end

function plugin:ClearStatus()
	for k in pairs(statusValues) do statusValues[k] = nil end
	if statusFrame then statusFrame:Hide() end
end

------------------------------------------------------------------------
-- SMSG_ENC_LIST: srcGuid/srcName/title/body   (body = "Name:sec;Name2:sec2")
--
-- A titled, multi-line window (like the boss-HP readout) listing players and a
-- per-player countdown -- e.g. everyone who currently has Spectral Exhaustion and
-- their remaining lockout. The server pushes the list only when the set changes;
-- the client counts each entry down locally and drops it at zero, so there is no
-- per-second packet spam or flicker. An empty body clears the window.
------------------------------------------------------------------------
local listEntries = {}   -- name -> expiry (GetTime seconds)
local listTitle = ""
local listFrame

local function renderList()
	if not listFrame then return end
	if not (plugin.db and plugin.db.profile.enabled) then listFrame:Hide(); return end

	local now = GetTime()
	for name, endt in pairs(listEntries) do
		if endt - now <= 0 then listEntries[name] = nil end
	end

	local names = {}
	for name in pairs(listEntries) do names[#names + 1] = name end
	table.sort(names)

	-- Build the rows: a gold title line, then one red "Name: Ns" line per player.
	local rows = {}
	if #names > 0 and listTitle ~= "" then
		rows[1] = { text = listTitle, r = 1.0, g = 0.82, b = 0.0 }
	end
	for _, name in ipairs(names) do
		local left = math.max(0, math.floor(listEntries[name] - now + 0.5))
		rows[#rows + 1] = { text = name .. ": " .. left .. "s", r = 1.0, g = 0.4, b = 0.4 }
	end

	for i = 1, #rows do
		local fs = listFrame.lines[i]
		if not fs then
			fs = listFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			fs:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, -((i - 1) * 16))
			listFrame.lines[i] = fs
		end
		fs:SetText(rows[i].text)
		fs:SetTextColor(rows[i].r, rows[i].g, rows[i].b)
		fs:Show()
	end
	for i = #rows + 1, #listFrame.lines do listFrame.lines[i]:Hide() end

	if #rows > 0 then listFrame:Show() else listFrame:Hide() end
end

local function ensureListFrame()
	if listFrame then return end
	local f = CreateFrame("Frame", "MoonwellRaidAnnouncerList", UIParent)
	f:SetWidth(190)
	f:SetHeight(120)
	f:SetPoint("CENTER", UIParent, "CENTER", 260, 60)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() this:StartMoving() end)
	f:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
	f.lines = {}
	f.elapsed = 0
	-- Local countdown tick so entries run down (and vanish) without server spam.
	f:SetScript("OnUpdate", function()
		listFrame.elapsed = listFrame.elapsed + arg1
		if listFrame.elapsed < 0.25 then return end
		listFrame.elapsed = 0
		renderList()
	end)
	f:Hide()
	listFrame = f
end

function plugin:OnList(msg)
	local d = split(msg)
	local title = d[3] or ""
	local body = d[4] or ""
	if not self.db.profile.enabled then return end

	listTitle = title
	for k in pairs(listEntries) do listEntries[k] = nil end
	if body ~= "" then
		for entry in string.gmatch(body, "([^;]+)") do
			local name, sec = string.match(entry, "^(.+):(%d+)$")
			if name and sec then listEntries[name] = GetTime() + tonumber(sec) end
		end
	end

	ensureListFrame()
	renderList()
end

function plugin:ClearList()
	for k in pairs(listEntries) do listEntries[k] = nil end
	if listFrame then listFrame:Hide() end
end

------------------------------------------------------------------------
-- Boss catalog helper (used by the per-boss module files).
--
-- A boss module declares its server casts declaratively; this builds everything
-- the rest of the system needs:
--   * the options panel -- one labeled section per `header`, one checkbox per
--     cast, with the spell icon inlined into each label (|T...|t);
--   * mod.servercasts   -- the whitelist ShouldShowCast reads;
--   * mod.toggledefaults -- casts that ship unchecked.
--
-- A cast entry is a spellId, or { spellId, off = true } to list it but leave it
-- unchecked by default (broadcast but spammy/low-value). For a multi-mob fight,
-- pass triggers so the module auto-enables on any member, and remember the
-- ENCOUNTER table above must map every member name to this exact boss name.
--
--   MoonwellRaidAnnouncer:RegisterServerCasts("Boss Name", "Zone", {
--       triggers = { "Mob A", "Mob B" },          -- optional; defaults to boss
--       sections = {
--           { header = "Mob A", casts = { 123, { 456, off = true } } },
--           { header = "Mob B", casts = { 789 } },
--       },
--   })
------------------------------------------------------------------------
function MoonwellRaidAnnouncer:RegisterServerCasts(boss, zonename, spec)
	-- Localized labels with an inlined icon, resolved from the client so they
	-- match the bar text. Registered before the module so the options builder
	-- (Core RegisterModule) finds them.
	local L = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncer"..boss)
	L:RegisterTranslations("enUS", function()
		local t = {
			cmd = boss,
			-- Toggle for the boss's phase announcements and the "Next: <phase>"
			-- countdown bars (handled by OnPhase / labelled OnTimer, not casts).
			phases = "Phase changes & timers",
			phases_desc = "Show this boss's phase announcements and the countdown bars between its phases.",
		}
		for _, section in ipairs(spec.sections) do
			for _, c in ipairs(section.casts) do
				local id = type(c) == "table" and c[1] or c
				local n, _, icon = GetSpellInfo(id)
				-- A cast may override its bar icon (e.g. a display-only fixate spell);
				-- show the overridden icon in the options label too, so it matches.
				if type(c) == "table" and c.icon then icon = c.icon end
				n = n or fmt("Spell %d", id)
				t[tostring(id)] = icon and ("|T"..icon..":14:14:0:0|t "..n) or n
				t[tostring(id).."_desc"] = ("Show a bar and warning for %s."):format(n)
			end
		end
		if spec.timers then
			for i, tm in ipairs(spec.timers) do
				-- A bound timer shares the checkbox of the cast it belongs to, so it
				-- has no option label of its own.
				if not tm.bind then
					local key = tm.key or ("timer"..i)
					local label = tm.name or tm.label
					t[key] = tm.icon and ("|T"..tm.icon..":14:14:0:0|t "..label) or label
					t[key.."_desc"] = ("Show the %s bar(s)."):format(label)
				end
			end
		end
		if spec.status then
			t[spec.status.key] = spec.status.name
			t[spec.status.key.."_desc"] = ("Show the %s on-screen readout."):format(spec.status.name)
		end
		-- Free-text fields carry their own label/description/usage text.
		if spec.textinputs then
			for _, ti in ipairs(spec.textinputs) do
				t[ti.key] = ti.name
				t[ti.key.."_desc"] = ti.desc or ti.name
				t[ti.key.."_usage"] = ti.usage or "<text>"
			end
		end
		-- Party grid: one label per slot box, plus its header and fill button.
		if spec.partygrid then
			local g = spec.partygrid
			for i = 1, g.parties do
				for j = 1, g.slots do
					local key = g.key .. i .. "_" .. j
					-- The label sits inside the party's own group, so it is given the
					-- slot number first (party second, for a flat layout that wants both).
					t[key] = fmt(g.slotname or "%d", j, i)
					t[key.."_desc"] = fmt(g.slotdesc or "Party %d, slot %d.", i, j)
					t[key.."_usage"] = g.slotusage or "<name>"
				end
			end
			if g.fillkey then
				t[g.fillkey] = g.fillname or "Fill from raid"
				t[g.fillkey.."_desc"] = g.filldesc or g.fillname or "Fill from raid"
			end
			if g.clearkey then
				t[g.clearkey] = g.clearname or "Clear all parties"
				t[g.clearkey.."_desc"] = g.cleardesc or g.clearname or "Clear all parties"
			end
			if g.clearpartykey then
				for i = 1, g.parties do
					local key = g.clearpartykey .. i
					t[key] = fmt(g.clearpartyname or "Clear party %d", i)
					t[key.."_desc"] = fmt(g.clearpartydesc or "Clear every slot of party %d.", i)
				end
			end
		end
		-- Action buttons carry their own label/description.
		if spec.buttons then
			for _, b in ipairs(spec.buttons) do
				t[b.key] = b.name
				t[b.key.."_desc"] = b.desc or b.name
			end
		end
		return t
	end)

	local mod = self:NewModule(boss)
	mod.zonename = zonename
	mod.enabletrigger = spec.triggers or boss
	mod.revision = 1
	mod.toggleoptions = {}
	mod.servercasts = {}
	mod.toggledefaults = {}
	-- Per-cast bar icon overrides: spellId -> texture path. Used when a cast's
	-- client icon (resolved from the spellId) is not the one we want to show, e.g.
	-- a display-only spell repurposed to mark a fixate target.
	mod.casticons = {}
	-- Optional display remap for the server's generic phase-countdown labels, so a
	-- bar the server sends as e.g. "Next: Fel Rage" can read "Fel Rage phase" instead.
	-- Keyed by the exact server label; only affects the bar text, not any gating.
	mod.phaselabels = spec.phaselabels
	-- Casts flagged timer-only: the boss still broadcasts the cast, but we hide the
	-- actual cast bar/warning and keep only the "next use" countdown timer (e.g. a
	-- spammy chain-cast like Spirit Shock, where the cast bar is noise and only the
	-- countdown to the next one is wanted). The per-cast checkbox still gates the timer.
	mod.timeronly = {}
	-- Casts that additionally fire a raid-warning naming the target (and their raid
	-- subgroup): spellId -> format string, arg1 = target name, arg2 = subgroup number.
	-- Used for "portal/mark on <player>" mechanics (e.g. Kalecgos Spectral Blast).
	mod.raidwarn = spec.raidwarn
	-- Follow-up line for a raidwarn cast, naming everyone who goes in with the
	-- target: spellId -> format string, arg1 = the comma-separated names.
	mod.raidwarnfollow = spec.raidwarnfollow
	-- Hand-made party grid for a raidwarn cast: spellId -> { parties = <n>,
	-- slots = <n>, key = "<profile key prefix>" }. The boss panel gets one edit
	-- box per slot ("<key><party>_<slot>"), filled by hand or by the "fill from
	-- raid" button. OnCast names the party the target was assigned to.
	mod.raidwarnparties = spec.raidwarnparties

	-- Register one cast's gating state (servercasts/timeronly/icon/default) and
	-- append its key to the given toggle list (the flat list, or a sub-group's).
	local function registerCast(c, list)
		local id, off, icon
		if type(c) == "table" then id, off, icon = c[1], c.off, c.icon else id = c end
		table.insert(list, tostring(id))
		mod.servercasts[id] = true
		if off then mod.toggledefaults[tostring(id)] = false end
		if icon then mod.casticons[id] = icon end
		if type(c) == "table" and c.timeronly then mod.timeronly[id] = true end
	end

	for _, section in ipairs(spec.sections) do
		if section.subgroup then
			-- Collapsible group of toggles in the boss panel (e.g. copied abilities
			-- by class). Rendered as a "+/-" accordion by Core's option builder.
			local sub = { subgroup = section.subgroup, options = {} }
			for _, c in ipairs(section.casts) do registerCast(c, sub.options) end
			table.insert(mod.toggleoptions, sub)
		else
			if section.header then
				table.insert(mod.toggleoptions, { header = section.header })
			end
			for _, c in ipairs(section.casts) do registerCast(c, mod.toggleoptions) end
		end
	end

	-- Named timer bars: server "label" timers that are not a spell (e.g. a
	-- target-switch / fixate countdown). Each gets its own checkbox; the labelled
	-- OnTimer handler maps the server's label text back to it via serverlabels.
	mod.serverlabels = {}
	-- Per-label bar icons, so a named countdown shows its own icon instead of the
	-- generic clock (see OnTimer).
	mod.serverlabelicons = {}
	if spec.timers then
		for i, tm in ipairs(spec.timers) do
			if tm.labels then
				-- A group of server labels sharing ONE checkbox (e.g. all the prismatic
				-- school bars under a single "auras" toggle). tm.labels maps each
				-- server label -> its own bar icon.
				local key = tm.key or ("timer"..i)
				for lbl, icon in pairs(tm.labels) do
					mod.serverlabels[lbl] = key
					mod.serverlabelicons[lbl] = icon
				end
				table.insert(mod.toggleoptions, key)
			elseif tm.bind then
				-- Bound to a cast: no checkbox of its own -- gate on the cast's key and
				-- borrow its icon (override, else the spell's own).
				mod.serverlabels[tm.label] = tostring(tm.bind)
				local _, _, spellIcon = GetSpellInfo(tm.bind)
				mod.serverlabelicons[tm.label] = mod.casticons[tm.bind] or spellIcon
			else
				local key = tm.key or ("timer"..i)
				mod.serverlabels[tm.label] = key
				mod.serverlabelicons[tm.label] = tm.icon
				table.insert(mod.toggleoptions, key)
			end
		end
	end

	-- Per-label bar icon overrides, independent of any toggle: lets two bars that
	-- share one spellId (e.g. "Vanish" vs "Rogue unstealth", both spell 41476) show
	-- different icons. Keyed by the exact server label; gating is unchanged.
	if spec.labelicons then
		for lbl, ic in pairs(spec.labelicons) do
			mod.serverlabelicons[lbl] = ic
		end
	end

	-- Persistent on-screen status readout (SMSG_ENC_STATUS), with its own checkbox.
	-- OnStatus gates the line on mod.statustoggle.
	if spec.status then
		mod.statustoggle = spec.status.key
		table.insert(mod.toggleoptions, spec.status.key)
	end

	-- Free-text fields in the boss panel (e.g. an extra name list appended to a
	-- raid-warning). Each is { key = "<key>", default = "<text>" }; Core renders
	-- them as an edit box and stores the string in the boss profile.
	if spec.textinputs then
		for _, ti in ipairs(spec.textinputs) do
			table.insert(mod.toggleoptions, { textinput = ti.key, default = ti.default })
		end
	end

	-- Party grid: a header, the fill-from-raid button, then one edit box per slot
	-- grouped under a collapsible section per party, so 25 boxes stay readable.
	if spec.partygrid then
		local g = spec.partygrid
		if g.header then
			table.insert(mod.toggleoptions, { header = g.header })
		end
		if g.fillkey then
			table.insert(mod.toggleoptions, {
				button = g.fillkey,
				func = function(m) MoonwellRaidAnnouncer_FillPartiesFromRaid(m, g) end,
			})
		end
		if g.clearkey then
			table.insert(mod.toggleoptions, {
				button = g.clearkey,
				func = function(m) MoonwellRaidAnnouncer_ClearParties(m, g) end,
			})
		end
		for i = 1, g.parties do
			local sub = { subgroup = fmt(g.partyname or "Party %d", i), options = {} }
			for j = 1, g.slots do
				table.insert(sub.options, { textinput = g.key .. i .. "_" .. j, default = "" })
			end
			-- Per-party clear sits at the bottom of that party's own group, so it
			-- is unambiguous which list it empties.
			if g.clearpartykey then
				local party = i
				table.insert(sub.options, {
					button = g.clearpartykey .. party,
					func = function(m) MoonwellRaidAnnouncer_ClearParty(m, g, party) end,
				})
			end
			table.insert(mod.toggleoptions, sub)
		end
	end

	-- Standalone action buttons (spec.buttons): each { key, name, desc, func }.
	if spec.buttons then
		for _, b in ipairs(spec.buttons) do
			table.insert(mod.toggleoptions, { button = b.key, func = b.func })
		end
	end

	table.insert(mod.toggleoptions, "phases")
	table.insert(mod.toggleoptions, "bosskill")

	mod.OnEnable = function() end
	return mod
end
