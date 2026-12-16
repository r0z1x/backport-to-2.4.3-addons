-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local _detalhes = 		_G._detalhes
local Loc = LibStub("AceLocale-3.0"):GetLocale( "Details" )
local _tempo = time()
local _
local DetailsFramework = DetailsFramework
local UnitGroupRolesAssigned = DetailsFramework.UnitGroupRolesAssigned

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers

local _UnitAffectingCombat = UnitAffectingCombat --wow api local
local _UnitHealth = UnitHealth --wow api local
local _UnitHealthMax = UnitHealthMax --wow api local
local _UnitIsFeignDeath = UnitIsFeignDeath --wow api local
local _UnitGUID = UnitGUID --wow api local
local _GetUnitName = GetUnitName --wow api local
local _GetInstanceInfo = GetInstanceInfo --wow api local
local _GetCurrentMapAreaID = GetCurrentMapAreaID --wow api local
local _IsInRaid = IsInRaid --wow api local
local _IsInGroup = IsInGroup --wow api local
local _GetNumGroupMembers = GetNumGroupMembers --wow api local
local _GetTime = GetTime
local _UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff --wow api local
local UnitReaction = UnitReaction --wow api local

local _cstr = string.format --lua local
local _str_sub = string.sub --lua local
local _table_insert = table.insert --lua local
local _select = select --lua local
local _bit_band = bit.band --lua local
local _bit_rshift = bit.rshift --lua local
local _math_floor = math.floor --lua local
local _table_remove = table.remove --lua local
local _ipairs = ipairs --lua local
local _pairs = pairs --lua local
local _table_sort = table.sort --lua local
local _type = type --lua local
local _math_ceil = math.ceil --lua local
local _table_wipe = table.wipe --lua local
local _strsplit = strsplit
local _tonumber = tonumber

local _GetSpellInfo = _detalhes.getspellinfo --details api
local escudo = _detalhes.escudos --details local
local parser = _detalhes.parser --details local
local absorb_spell_list = _detalhes.AbsorbSpells --details local
local fire_ward_absorb_list = _detalhes.MageFireWardSpells
local frost_ward_absorb_list = _detalhes.MageFrostWardSpells
local shadow_ward_absorb_list = _detalhes.WarlockShadowWardSpells
local ice_barrier_absorb_list = _detalhes.MageIceBarrierSpells
local sacrifice_absorb_list = _detalhes.WarlockSacrificeSpells

local cc_spell_list = DetailsFramework.CrowdControlSpells

local container_combatentes = _detalhes.container_combatentes --details local
local container_habilidades = _detalhes.container_habilidades --details local

--> localize the cooldown table from the framework
local defensive_cooldowns = DetailsFramework.CooldownsAllDeffensive

local spell_damage_func = _detalhes.habilidade_dano.Add --details local
local spell_damageMiss_func = _detalhes.habilidade_dano.AddMiss --details local
local spell_damageFF_func = _detalhes.habilidade_dano.AddFF --details local

local spell_heal_func = _detalhes.habilidade_cura.Add --details local
local spell_energy_func = _detalhes.habilidade_e_energy.Add --details local
local spell_misc_func = _detalhes.habilidade_misc.Add --details local

--> current combat and overall pointers
local _current_combat = _detalhes.tabela_vigente or {} --> placeholder table
local _current_combat_cleu_events = {n = 1} --> placeholder

--> total container pointers
local _current_total = _current_combat.totals
local _current_gtotal = _current_combat.totals_grupo
--> actors container pointers
local _current_damage_container = _current_combat[1]
local _current_heal_container = _current_combat[2]
local _current_energy_container = _current_combat[3]
local _current_misc_container = _current_combat[4]

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> cache

--> damage
local damage_cache = setmetatable({}, _detalhes.weaktable)
local damage_cache_pets = setmetatable({}, _detalhes.weaktable)
local damage_cache_petsOwners = setmetatable({}, _detalhes.weaktable)
--> heaing
local healing_cache = setmetatable({}, _detalhes.weaktable)
--> energy
local energy_cache = setmetatable({}, _detalhes.weaktable)
--> misc
local misc_cache = setmetatable({}, _detalhes.weaktable)
local misc_cache_pets = setmetatable({}, _detalhes.weaktable)
local misc_cache_petsOwners = setmetatable({}, _detalhes.weaktable)
--> party & raid members
local raid_members_cache = setmetatable({}, _detalhes.weaktable)
--> bitfield swap cache
local bitfield_swap_cache = {}
--> damage and heal last events
local last_events_cache = {} --> initialize table(placeholder)
--> npcId cache
local npcid_cache = {}
--> pets
local container_pets = {} --> initialize table(placeholder)
--> ignore deaths
local ignore_death = {}
--> temp ignored
local ignore_actors = {}
--> spell reflection
local reflection_damage = {} --self-inflicted damage
local reflection_debuffs = {} --self-inflicted debuffs
local reflection_events = {} --spell_missed reflected events
local reflection_auras = {} --active reflecting auras
local reflection_dispels = {} --active reflecting dispels
local reflection_spellid = {
	--> we can track which spell caused the reflection
	--> this is used to credit this aura as the one doing the damage
	[23920] = true, --warrior spell reflection
}
local reflection_dispelid = {
	--> some dispels also reflect, and we can track them
}
local reflection_ignore = {
	--> common self-harm spells that we know weren't reflected
	--> this list can be expanded
}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

local container_damage_target = _detalhes.container_type.CONTAINER_DAMAGETARGET_CLASS
local container_misc = _detalhes.container_type.CONTAINER_MISC_CLASS
local duel_candidates = _detalhes.duel_candidates

local _token_ids = _detalhes.TokenID

local OBJECT_TYPE_ENEMY		= 0x00000040
local OBJECT_TYPE_PLAYER	= 0x00000400
local OBJECT_TYPE_PETS		= 0x00003000
local OBJECT_TYPE_GUARDIAN	= 0x00002000
local OBJECT_CONTROL_NPC	= 0x00000200
local AFFILIATION_GROUP		= 0x00000007
local REACTION_FRIENDLY		= 0x00000010
local REACTION_MINE			= 0x00000001

local ENVIRONMENTAL_FALLING_NAME	= Loc["STRING_ENVIRONMENTAL_FALLING"]
local ENVIRONMENTAL_DROWNING_NAME	= Loc["STRING_ENVIRONMENTAL_DROWNING"]
local ENVIRONMENTAL_FATIGUE_NAME	= Loc["STRING_ENVIRONMENTAL_FATIGUE"]
local ENVIRONMENTAL_FIRE_NAME		= Loc["STRING_ENVIRONMENTAL_FIRE"]
local ENVIRONMENTAL_LAVA_NAME		= Loc["STRING_ENVIRONMENTAL_LAVA"]
local ENVIRONMENTAL_SLIME_NAME		= Loc["STRING_ENVIRONMENTAL_SLIME"]

local RAID_TARGET_FLAGS = {
	[128] = true, --0x80 skull
	[64] = true, --0x40 cross
	[32] = true, --0x20 square
	[16] = true, --0x10 moon
	[8] = true, --0x8 triangle
	[4] = true, --0x4 diamond
	[2] = true, --0x2 circle
	[1] = true, --0x1 star
}

--> spellIds override
local override_spellId = {
	[27576] = 5374, --rogue mutilate

	[32175] = 17364, -- shaman Stormstrike(from Turkar on github)
	[32176] = 17364, -- shaman Stormstrike
}

local bitfield_debuffs_ids = _detalhes.BitfieldSwapDebuffsIDs
local bitfield_debuffs = {}
--> key by both name and id: GetSpellInfo may not resolve a name on 2.4.3, and the
--> lookups below see the combat log spellname/spellid pair, not one or the other.
for _, spellid in ipairs(bitfield_debuffs_ids) do
	local spellname = GetSpellInfo(spellid)
	if spellname then
		bitfield_debuffs[spellname] = true
	end
	bitfield_debuffs[spellid] = true
end

--expose the override spells table to external scripts
_detalhes.OverridedSpellIds = override_spellId

--> list of ignored npcs by the user
local ignored_npcids = {}

--> spells with special treatment
local special_damage_spells = {}

--> damage spells to ignore
local damage_spells_to_ignore = {
	--> Moonwell: Teron Gorefiend - abilities of a dead player's Vengeful Spirit
	--> used on the Shadowy Constructs; it is not the player's own damage
	[40157] = true, --Spirit Lance
	[40314] = true, --Spirit Volley
	[40325] = true, --Spirit Strike
}

--> expose the ignore spells table to external scripts
_detalhes.SpellsToIgnore = damage_spells_to_ignore

--> is parser allowed to replace spellIDs?
local is_using_spellId_override = false

--> recording data options flags
local _recording_self_buffs = false
local _recording_ability_with_buffs = false
local _recording_healing = false
local _recording_buffs_and_debuffs = false

--> in combat flag
local _in_combat = false
--> [playerName] = {[spellid] = true} - potions credited by the pre-pot scan of
--> the current combat, so the matching cast does not count a second time.
local prepot_credited = {}

--> [targetName] = {[spellName] = {casterSerial, casterName, casterFlags, spellid}}
--> who applied which debuff to whom, filled from the combat log regardless of
--> combat state, so the pull scan can attribute debuffs that are already up.
local debuff_caster_cache = {}
--> search key: ~kickpress
--> The pure interrupt buttons: nothing else to press them for, so every cast is an
--> attempt to interrupt. Their casts are what the Interrupts display counts; the
--> SPELL_INTERRUPT event then says which of those attempts landed. Spells that are
--> also pressed for damage or movement (Earth Shock, Feral Charge) and pet spells
--> are not here - they are still counted by successful interrupts only.
--> Ids are the trainer ranks from the world database.
_detalhes.interrupt_press_spells = {
	[6552] = true, [6554] = true,						-- Pummel
	[72] = true, [1671] = true, [1672] = true, [29704] = true,		-- Shield Bash
	[1766] = true, [1767] = true, [1768] = true, [1769] = true, [38768] = true,	-- Kick
	[2139] = true,								-- Counterspell
}
--> also interrupts, but pressed for damage as well: one counts as an attempt only when
--> its target started a cast a moment ago (see enemy_casting)
_detalhes.interrupt_soft_spells = {
	[8042] = true, [8044] = true, [8045] = true, [8046] = true,
	[10412] = true, [10413] = true, [10414] = true, [25454] = true,		-- Earth Shock
}
--> [enemy serial] = time its last SPELL_CAST_START was seen; cleared when the cast ends
_detalhes.enemy_casting = {}

--> search key: ~procowner
--> Debuffs applied by a critical hit instead of a cast of their own (Deep Wounds, Ignite):
--> no cast ever names them, and "whoever was casting at the target" is a coin toss in a
--> raid. The owner is the last player of the right class who landed a crit on that target.
_detalhes.recent_class_crits = {}
do
	local by_name
	local sources = {{12721, "Deep Wounds", "WARRIOR"}, {12162, "Deep Wound", "WARRIOR"}, {12654, "Ignite", "MAGE"}}
	function _detalhes.GetProcDebuffClass(spellname)
		if(not by_name) then
			by_name = {}
			for i = 1, #sources do
				by_name[sources[i][2]] = sources[i][3]
				local localized = GetSpellInfo and GetSpellInfo(sources[i][1])
				if(type(localized) == "string") then
					by_name[localized] = sources[i][3]
				end
			end
		end
		return spellname and by_name[spellname]
	end
end
--> buff name -> last spellid seen in the combat log, see ~buffuptime
_detalhes.buff_spellid_cache = _detalhes.buff_spellid_cache or {}

local NULL_GUID = "0x0000000000000000"

--> [spellName] = true for debuffs the local player can cast himself. Used to
--> reclaim events the core sends with no source (see SPELL_ATTR_HIDE_IN_COMBAT_LOG).
local player_own_debuffs = {}
local player_own_debuffs_stamp = 0

------------------------------------------------------------------------------
--> search key: ~debuffowner
--> Attributing a debuff to the player who applied it.
--> On 2.4.3 the aura events carry no source at all: the client synthesises
--> SPELL_AURA_APPLIED by diffing the target's aura array, and the server only
--> tells a client which auras IT cast (Player::BuildAurasForTarget skips any
--> holder whose caster is not the receiving player). So the aura tells us
--> "what and on whom", never "by whom".
--> SPELL_CAST_SUCCESS, on the other hand, is broadcast from SMSG_SPELL_GO with
--> the real caster. Pairing the two is what makes attribution possible: a cast
--> seen moments before an aura of the same spell landing on the same target is
--> that aura's owner.

--> [targetSerial .. spellid] = {time, serial, name, flags} of the last cast.
--> Keyed by what the aura event actually knows - the target and the spell -
--> because the aura carries no caster to key on. Two players landing the same
--> debuff on the same target within the window is inherently ambiguous; the
--> most recent cast wins, which is also who owns the aura in game.
local recent_casts = {}

--> how long a cast may precede its aura and still be considered its source.
--> Travel time and server latency sit well under a second; anything older is
--> a different cast of the same spell.
local CAST_TO_AURA_WINDOW = 2

--> Because SPELL_AURA_APPLIED is synthesised from a diff of the target's aura
--> array rather than sent by the server, one press can produce several events:
--> the aura is re-seen when it moves between slots or the array is rebuilt.
--> Counting each of those as an application makes a single Hunter's Mark read
--> as three. Applications closer together than this are the same one.
--> Deliberately shorter than any real global cooldown, so a genuine re-apply
--> is never swallowed.
local REAPPLY_DEBOUNCE = 0.5

--> Most casts apply no debuff, so their entry is never claimed and would sit
--> in recent_casts forever. They are swept out every this many casts - often
--> enough that a raid fight keeps the table small, rarely enough that the
--> walk costs nothing next to the combat log traffic itself.
local CAST_SWEEP_EVERY = 100
local recent_casts_written = 0

--> [targetSerial] = {[spellid] = {serial, name, flags, started}} - the debuff
--> currently up on that target and who owns it, while it is up.
local debuff_open_intervals = {}

--> [casterName] = {[spellid] = {uptime = seconds, name = casterName, count = n,
--> segments = {{from, to}, ...}}} - completed uptime per caster, published into
--> the segment. The segment list is the timeline: when the debuff was actually
--> up, in seconds from the start of the fight.
local debuff_owner_uptime = {}

--> start of the current fight on the combat log's clock, the origin the
--> timeline above is measured from
local debuff_timeline_origin = 0

--> search key: ~totemowner
--> [totemName] = {serial, name, flags} of the shaman who dropped it.
--> A totem acts under its own name and is not one of Details' pets, so the
--> mana from Mana Spring would be credited to "Mana Spring Totem V" rather
--> than to the shaman. The summoning cast is the only place the two are seen
--> together, so it is remembered here.
local totem_owner_cache = {}

--> diagnostics only: the debuff auras seen recently, keyed the same way the
--> casts are. Comparing the two sides is what tells whether a failed pairing is
--> a timing problem or a key mismatch.
local recent_debuff_auras = {}
local recent_auras_written = 0

--> [targetSerial] = {serial, name, flags, time} - the most recent cast aimed at
--> that target, whatever the spell was.
--> Not every debuff is applied by a spell of its own name: Devastate applies
--> the Sunder Armor debuff, Mortal Strike applies Mortal Wounds, and a trinket
--> proc names neither. In those cases no cast will ever carry the aura's
--> spellID, so the exact match above cannot fire. The caster is still the
--> person who was hitting that target a moment ago, which this remembers.
local recent_target_casts = {}

local function debuff_cast_key(targetSerial, spellid)
	return (targetSerial or "") .. ":" .. (spellid or 0)
end

--> Move a finished interval into the per-caster totals. Called when the debuff
--> is removed and when it changes hands, so the time is always credited to
--> whoever actually held it.
local function bank_debuff_interval(interval, spellid, time, spellname)
	local elapsed = time - interval.started

	--> a debuff that never actually ticked is noise, and a bogus timestamp must
	--> not poison the total
	if(elapsed <= 0 or elapsed >= 3600) then
		return
	end

	local byCaster = debuff_owner_uptime[interval.name]
	if(not byCaster) then
		byCaster = {}
		debuff_owner_uptime[interval.name] = byCaster
	end

	local entry = byCaster[spellid]
	if(not entry) then
		entry = {uptime = 0, count = 0, spellname = interval.spellname or spellname, segments = {}}
		byCaster[spellid] = entry
	end

	entry.uptime = entry.uptime + elapsed
	--> every application counts, not just the one that opened the interval:
	--> five stacks of Sunder Armor are five applications
	entry.count = entry.count + (interval.applications or 1)

	--> Keep the interval itself, not only its length: a total says the debuff
	--> was up for three minutes, the segments say which three minutes, which is
	--> what shows the gaps where it dropped. Stamped relative to the start of
	--> the fight so it survives into the segment.
	if(entry.segments and debuff_timeline_origin > 0) then
		entry.segments[#entry.segments+1] = {
			interval.started - debuff_timeline_origin,
			time - debuff_timeline_origin,
		}
	end
end

--> Rebuilt on demand rather than on a spellbook event: the first source-less
--> debuff can arrive before any combat starts, and the book is cheap to walk.
--> Re-read at most once a minute so a newly trained rank is picked up.
local function knows_spell(spellName)
	if(not spellName) then
		return false
	end

	local now = _GetTime()
	if(now - player_own_debuffs_stamp > 60) then
		player_own_debuffs_stamp = now
		_table_wipe(player_own_debuffs)

		local bookType = BOOKTYPE_SPELL or "spell"
		local i = 1
		while(true) do
			local bookSpell = GetSpellName(i, bookType)
			if(not bookSpell) then
				break
			end
			player_own_debuffs[bookSpell] = true
			i = i + 1
		end
	end

	return player_own_debuffs[spellName]
end

--> kept for the console check
function _detalhes:RefreshPlayerOwnDebuffs()
	player_own_debuffs_stamp = 0
	knows_spell("")
	return player_own_debuffs
end
local _current_encounter_id
local _is_storing_cleu = false
local _in_resting_zone = false

--> deathlog
local _death_event_amt = 16

--> map type
local _is_in_instance = false

--> hooks
local _hook_cooldowns = false
local _hook_deaths = false
local _hook_battleress = false
local _hook_interrupt = false

local _hook_cooldowns_container = _detalhes.hooks["HOOK_COOLDOWN"]
local _hook_deaths_container = _detalhes.hooks["HOOK_DEATH"]
local _hook_battleress_container = _detalhes.hooks["HOOK_BATTLERESS"]
local _hook_interrupt_container = _detalhes.hooks["HOOK_INTERRUPT"]

local sub_pet_ids = {
	[15352] = true, -- earth elemental
	[15438] = true, -- fire elemental
}

local spell_create_is_summon = {
	[34600] = true, -- snake trap
}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> internal functions

-----------------------------------------------------------------------------------------------------------------------------------------
	--> DAMAGE 	serach key: ~damage											|
-----------------------------------------------------------------------------------------------------------------------------------------

function parser:swing(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, amount, school, resisted, blocked, absorbed, critical, glacing, crushing)
	return parser:spell_dmg(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, 1, "Corpo-a-Corpo", 00000001, amount, school, resisted, blocked, absorbed, critical, glacing, crushing) --> localize-me
end

function parser:range(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, school, resisted, blocked, absorbed, critical, glacing, crushing)
	return parser:spell_dmg(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, school, resisted, blocked, absorbed, critical, glacing, crushing) --> localize-me
end

--	/run local f=CreateFrame("Frame");f:RegisterAllEvents();f:SetScript("OnEvent", function(self, ...)print(...);end)
--	/run local f=CreateFrame("Frame");f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED");f:SetScript("OnEvent", function(self, ...) print(...) end)
--	/run local f=CreateFrame("Frame");f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED");f:SetScript("OnE

--	/run local f=CreateFrame("Frame");f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED");f:SetScript("OnEvent", function(self, ...)print(...);end)
--	/run local f=CreateFrame("Frame");f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED");f:SetScript("OnEvent",function(self, ...) local a = select(6, ...);if(a=="<chr name>")then print(...) end end)
--	/run local f=CreateFrame("Frame");f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED");f:SetScript("OnEvent",function(self, ...) local a = select(3, ...);print(a);if(a=="SPELL_CAST_SUCCESS")then print(...) end end)

--> who pulled a boss, as the Moonwell server tells it (addon whisper, prefix MWENC, "P/bossId/player/kind/name"):
--> kind H the player himself, P his pet, T his totem, G another summon of his. It comes for raid bosses only; for the
--> rest, and where the server is silent, the first hit of the combat log answers as before.
local who_aggro
do
	local SERVER_PULL_FRESH = 15 --> seconds the word of the server stands for the fight that begins
	local kinds = GetLocale() == "ruRU" and {P = "питомец", T = "тотем", G = "призванное существо"} or {P = "pet", T = "totem", G = "summon"}

	who_aggro = function(self)
		local pull = _detalhes.ServerPull
		if pull and _GetTime() - pull.time > SERVER_PULL_FRESH then
			pull = nil
		end

		--> already told for this fight
		if pull and pull.announced then
			_detalhes.WhoAggroTimer = nil
			_detalhes.WhoAggroRetries = nil
			return
		end

		--> a hit from before the boss was pulled belongs to the trash
		local hitName = _detalhes.FirstHitName
		if pull and hitName and (_detalhes.FirstHitTime or 0) < pull.time - 2 then
			hitName = nil
		end

		--> the first hit can land slightly after ENCOUNTER_START (server-driven). wait for the capture
		--> (retry up to ~3s) instead of printing "*?*".
		if not hitName then
			_detalhes.WhoAggroRetries = (_detalhes.WhoAggroRetries or 0) + 1
			if _detalhes.WhoAggroRetries <= 6 then
				_detalhes.WhoAggroTimer = C_Timer.NewTicker(0.5, who_aggro, 1)
				return
			end
		end

		if not pull and (_detalhes.LastPullMsg or 0) + 3 > time() then
			_detalhes.WhoAggroTimer = nil
			_detalhes.WhoAggroRetries = nil
			return
		end

		_detalhes.LastPullMsg = time()

		local hitLine
		if hitName then
			--> the owner of a pet, a totem or a guardian, when the pet container knows him
			local owner = _detalhes.FirstHitSerial and container_pets[_detalhes.FirstHitSerial]
			local ownerName = owner and owner[2] ~= _detalhes.FirstHitSerial and owner[1]

			hitLine = "|cFFFFFF00First Hit|r: "..(_detalhes.FirstHitSpell or "").." from "..hitName
			if not pull then
				hitLine = hitLine.."  |cFFFFBB00Who pulled|r: "..(ownerName and (ownerName.." ("..hitName..")") or hitName)
			end
		elseif not pull then
			hitLine = (self and self.HitBy) or "|cFFFFBB00First Hit|r: *?*"
		end

		if pull then
			pull.announced = true
			local who = pull.name
			if kinds[pull.kind] then
				who = who.." ("..kinds[pull.kind]..": "..pull.unit..")"
			end
			hitLine = (hitLine and (hitLine.."  ") or "").."|cFFFFBB00Who pulled|r: "..who
		end

		local targetLine = ""

		for i = 1, 4 do
			local boss = UnitExists("boss"..i)
			if boss then
				local target = UnitName("boss"..i.."target")
				if target and type(target) == "string" then
					targetLine = " |cFFFFBB00Boss First Target|r: "..target
					break
				end
			end
		end

		_detalhes:Msg(hitLine..targetLine)
		_detalhes.WhoAggroTimer = nil
		_detalhes.WhoAggroRetries = nil
	end

	local pullListener = CreateFrame("Frame")
	pullListener:RegisterEvent("CHAT_MSG_ADDON")
	pullListener:SetScript("OnEvent", function(_, _, prefix, text, channel)
		if prefix ~= "MWENC" or channel ~= "WHISPER" or type(text) ~= "string" then
			return
		end
		local name, kind, unit = text:match("^P/%d+/([^/]+)/(%a)/(.*)$")
		if not name then
			return
		end
		_detalhes.ServerPull = {name = name, kind = kind, unit = unit, time = _GetTime()}
		if _detalhes.announce_firsthit and _detalhes.announce_firsthit.enabled then
			_detalhes.WhoAggroRetries = nil
			if not _detalhes.WhoAggroTimer then
				_detalhes.WhoAggroTimer = C_Timer.NewTicker(0.5, who_aggro, 1)
			end
		end
	end)
end

local lastRecordFound = {id = 0, diff = 0, combatTime = 0}

_detalhes.PrintEncounterRecord = function(self)
	--> this block won't execute if the storage isn't loaded
	--> self is a timer reference from C_Timer

	local encounterID = self.Boss
	local diff = self.Diff

	local value, rank, combatTime = 0, 0, 0

	if encounterID == lastRecordFound.id and diff == lastRecordFound.diff then
		--> is the same encounter, no need to find the value again.
		value, rank, combatTime = lastRecordFound.value, lastRecordFound.rank, lastRecordFound.combatTime
	else
		local db = _detalhes.GetStorage()

		local role = UnitGroupRolesAssigned("player")
		local isDamage = (role == "DAMAGER" or role == "NONE") or (role == "TANK") --or true
		local bestRank, encounterTable = _detalhes.storage:GetBestFromPlayer(diff, encounterID, isDamage and "damage" or "healing", _detalhes.playername, true)

		if bestRank then
			local playerTable, onEncounter, rankPosition = _detalhes.storage:GetPlayerGuildRank(diff, encounterID, isDamage and "damage" or "healing", _detalhes.playername, true)

			value = bestRank[1] or 0
			rank = rankPosition or 0
			combatTime = encounterTable.elapsed

			--> if found the result, cache the values so no need to search again next pull
			lastRecordFound.value = value
			lastRecordFound.rank = rank
			lastRecordFound.id = encounterID
			lastRecordFound.diff = diff
			lastRecordFound.combatTime = combatTime
		else
			--> if didn't found, no reason to search again on next pull
			lastRecordFound.value = 0
			lastRecordFound.rank = 0
			lastRecordFound.combatTime = 0
			lastRecordFound.id = encounterID
			lastRecordFound.diff = diff
		end
	end

	_detalhes:Msg("|cFFFFBB00Your Best Score|r:", _detalhes:ToK2((value) / combatTime) .. "[|cFFFFFF00Guild Rank: " .. rank .. "|r]") --> localize-me

	if (not combatTime or combatTime == 0) and not _detalhes.SyncWarning then
		_detalhes:Msg("|cFFFF3300you may need sync the rank within the guild, type '|cFFFFFF00/details rank|r'|r") --> localize-me
		_detalhes.SyncWarning = true
	end
end

--[=[
[1]="Blood Shield",
[2]=538744,
[3]=0,
[5]=0,
[6]=0,
[7]="nameplate12",
[8]=false,
[9]=false,
[10]=263217,
[11]=false,
[12]=false,
[13]=false,
[14]=false,
[15]=1
--]=]

local function check_boss(npcID)
	if not _is_in_instance or (_current_encounter_id or not npcID) then
		return
	end

	local mapID = _detalhes.zone_id
	local bossIDs = _detalhes:GetBossIds(mapID)
	if not bossIDs then
		for id, data in _pairs(_detalhes.EncounterInformation) do
			if data.name == _detalhes.zone_name then
				bossIDs = _detalhes:GetBossIds(id)
				mapID = id
				break
			end
		end
		if not bossIDs then
			return
		end
	end

	local bossIndex = bossIDs[npcID]
	if bossIndex then
		local _, _, _, _, maxPlayers = GetInstanceInfo()
		local difficulty = GetInstanceDifficulty()
		_detalhes.parser_functions:ENCOUNTER_START(_detalhes:GetBossEncounter(mapID, bossIndex), _detalhes:GetBossName(mapID, bossIndex), difficulty, maxPlayers)
	end
end

function parser:spell_dmg(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, school, resisted, blocked, absorbed, critical, glacing, crushing)
------------------------------------------------------------------------------------------------
--> early checks and fixes
	if who_serial == "" then
		if who_flags and _bit_band(who_flags, OBJECT_TYPE_PETS) ~= 0 then --> � um pet
			--> pets must have a serial
			return
		end
		--who_serial = nil
	end

	if not alvo_name then
		--> no target name, just quit
		return
	elseif not who_name then
		--> no actor name, use spell name instead
		who_name = "[*] "..spellname
		who_flags = 0xa48
		who_serial = ""
	end

	--> check if the spell isn't in the backlist
	if damage_spells_to_ignore[spellid] then
		return
	end

	--check if the target actor isn't in the temp blacklist
--	if ignore_actors[alvo_serial] then
--		return
--	end

	------------------------------------------------------------------------------------------------
	--> spell reflection
	if who_serial == alvo_serial and not reflection_ignore[spellid] then
		--> this spell could've been reflected, check it
		if reflection_events[who_serial] and reflection_events[who_serial][spellid] and time - reflection_events[who_serial][spellid].time > 3.5 and (not reflection_debuffs[who_serial] or (reflection_debuffs[who_serial] and not reflection_debuffs[who_serial][spellid])) then
			--> here we check if we have to filter old reflection data
			--> we check for two conditions
			--> the first is to see if this is an old reflection
			--> if more than 3.5 seconds have past then we can say that it is old... but!
			--> the second condition is to see if there is an active debuff with the same spellid
			--> if there is one then we ignore the timer and skip this
			--> this should be cleared afterwards somehow... don't know how...
			reflection_events[who_serial][spellid] = nil
			if next(reflection_events[who_serial]) == nil then
				--> there should be some better way of handling this kind of filtering, any suggestion?
				reflection_events[who_serial] = nil
			end
		end

		local reflection = reflection_events[who_serial] and reflection_events[who_serial][spellid]
		if reflection then
			--> if we still have the reflection data then we conclude it was reflected
			reflection_events[who_serial][spellid].time = time
			--> extend the duration of the timer to catch the rare channelling spells

			who_serial = reflection.who_serial
			who_name = reflection.who_name
			who_flags = reflection.who_flags
			-- crediting the source of the reflection aura

			spellid = reflection.spellid
			spellname = reflection.spellname
			spelltype = reflection.spelltype
			--> data of the aura that caused the reflection

			return parser:spell_dmg(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, nil, nil, nil, nil, false, false, false)
		else
			--> saving information about this damage because it may occurred before a reflect event
			reflection_damage[who_serial] = reflection_damage[who_serial] or {}
			reflection_damage[who_serial][spellid] = {
				amount = amount,
				time = time,
			}
		end
	end

	--> if the parser are allowed to replace spellIDs
	if is_using_spellId_override then
		spellid = override_spellId[spellid] or spellid
	end

	--> npcId check for ignored npcs
	if _bit_band(alvo_flags, OBJECT_CONTROL_NPC) ~= 0 then
		local npcId = npcid_cache[alvo_serial]
		if not npcId then
			npcId = _tonumber(_str_sub(alvo_serial, 8, 12), 16) or 0
			npcid_cache[alvo_serial] = npcId
		end

		check_boss(npcId)

		if ignored_npcids[npcId] then
			return
		end
	end

	if _bit_band(who_flags, OBJECT_CONTROL_NPC) ~= 0 then
		local npcId = npcid_cache[who_serial]
		if not npcId then
			npcId = _tonumber(_str_sub(who_serial, 8, 12), 16) or 0
			npcid_cache[who_serial] = npcId
		end

		check_boss(npcId)

		if ignored_npcids[npcId] then
			return
		end
	end

	--> capture the puller for the "First Hit / Who pulled" announce. works even when already in combat
	--> (e.g. a server-driven ENCOUNTER_START fired while fighting trash), unlike the not-_in_combat block below.
	if _current_encounter_id and not _detalhes.FirstHitName and _detalhes.announce_firsthit.enabled then
		if who_name and who_flags and _bit_band(who_flags, AFFILIATION_GROUP) ~= 0 and alvo_flags and _bit_band(alvo_flags, OBJECT_TYPE_ENEMY) ~= 0 then
			local link = spellid and (spellid <= 10 and _GetSpellInfo(spellid) or _detalhes.SpellLink(spellid))
			_detalhes.FirstHitName = who_name
			_detalhes.FirstHitSerial = who_serial
			_detalhes.FirstHitTime = _GetTime()
			_detalhes.FirstHitSpell = link or spellname or ""
		end
	end

	if absorbed and absorbed > 0 and alvo_name and escudo[alvo_name] and who_name then
		parser:heal_absorb(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, absorbed, spelltype)
	end

------------------------------------------------------------------------------------------------
--> check if need start an combat
	if not _in_combat then
		if not (_bit_band(who_flags, REACTION_FRIENDLY) ~= 0 and _bit_band(alvo_flags, REACTION_FRIENDLY) ~= 0) and (_bit_band(who_flags, AFFILIATION_GROUP) ~= 0 or _bit_band(who_flags, AFFILIATION_GROUP) ~= 0) then
			_detalhes:EntrarEmCombate(who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags)
			--> announce the puller on any instance combat start (trash or a boss pulled while out of combat).
			--> the source of the first combat hit is always a group member (see the condition above), i.e. the puller.
			if _detalhes.announce_firsthit.enabled and _is_in_instance then
				local link = spellid <= 10 and _GetSpellInfo(spellid) or _detalhes.SpellLink(spellid)
				_detalhes.FirstHitName = who_name
				_detalhes.FirstHitSerial = who_serial
				_detalhes.FirstHitTime = _GetTime()
				_detalhes.FirstHitSpell = link or spellname or ""
				_detalhes.WhoAggroRetries = nil
				if _detalhes.WhoAggroTimer then
					_detalhes.WhoAggroTimer:Cancel()
				end
				_detalhes.WhoAggroTimer = C_Timer.NewTicker(0.5, who_aggro, 1)
				_detalhes.WhoAggroTimer.HitBy = "|cFFFFFF00First Hit|r: "..(link or "").." from "..(who_name or UNKNOWN)
			end
		end
	end

	--[[statistics]]-- _detalhes.statistics.damage_calls = _detalhes.statistics.damage_calls + 1

	_current_damage_container.need_refresh = true

------------------------------------------------------------------------------------------------
--> get actors
	--> source damager
	local este_jogador, meu_dono = damage_cache[who_serial] or damage_cache_pets[who_serial] or damage_cache[who_name], damage_cache_petsOwners[who_serial]
	if not este_jogador then --> pode ser um desconhecido ou um pet
		este_jogador, meu_dono, who_name = _current_damage_container:PegarCombatente(who_serial, who_name, who_flags, true)

		if meu_dono then --> � um pet
			if who_serial ~= "" then
				damage_cache_pets[who_serial] = este_jogador
				damage_cache_petsOwners[who_serial] = meu_dono
			end

			--conferir se o dono j� esta no cache
			if not damage_cache[meu_dono.serial] and meu_dono.serial ~= "" then
				damage_cache[meu_dono.serial] = meu_dono
			end
		else
			if who_flags then --> ter certeza que n�o � um pet
				if who_serial ~= "" then
					damage_cache[who_serial] = este_jogador
				else
					if who_name:find("%[") then
						damage_cache[who_name] = este_jogador
						local _, _, icon = _GetSpellInfo(spellid or 1)
						este_jogador.spellicon = icon
						--print("no serial actor", spellname, who_name, "added to cache.")
					else
						--_detalhes:Msg("Unknown actor with unknown serial ", spellname, who_name)
					end
				end
			end
		end
	elseif meu_dono then
		--> � um pet
		who_name = who_name.." <"..meu_dono.nome..">"
	end

	--> his target
	local jogador_alvo, alvo_dono = damage_cache[alvo_serial] or damage_cache_pets[alvo_serial] or damage_cache[alvo_name], damage_cache_petsOwners[alvo_serial]
	if not jogador_alvo then
		jogador_alvo, alvo_dono, alvo_name = _current_damage_container:PegarCombatente(alvo_serial, alvo_name, alvo_flags, true)

		if alvo_dono then
			if alvo_serial ~= "" then
				damage_cache_pets[alvo_serial] = jogador_alvo
				damage_cache_petsOwners[alvo_serial] = alvo_dono
			end

			--conferir se o dono j� esta no cache
			if not damage_cache[alvo_dono.serial] and alvo_dono.serial ~= "" then
				damage_cache[alvo_dono.serial] = alvo_dono
			end
		else
			if alvo_flags and alvo_serial ~= "" then --> ter certeza que n�o � um pet
				damage_cache[alvo_serial] = jogador_alvo
			end
		end
	elseif alvo_dono then
		--> � um pet
		alvo_name = alvo_name.." <"..alvo_dono.nome..">"
	end

	--> last event
	este_jogador.last_event = _tempo

------------------------------------------------------------------------------------------------
--> group checks and avoidance

	if absorbed then
		amount = absorbed +(amount or 0)
	end

	if _is_in_instance then
		if overkill and overkill > 0 then
			--if enabled it'll cut the amount of overkill from the last hit(which killed the actor)
			--when disabled it'll show the total damage done for the latest hit
			--amount = amount - overkill
		end
	end

	if este_jogador.grupo and not este_jogador.arena_enemy and not este_jogador.enemy then --> source = friendly player and not an enemy player
		--dano to adversario estava caindo aqui por nao estar checando .enemy
		_current_gtotal[1] = _current_gtotal[1] + amount
	elseif jogador_alvo.grupo then --> source = arena enemy or friendly player
		--> record death log
		local t = last_events_cache[alvo_name]
		if not t then
			t = _current_combat:CreateLastEventsTable(alvo_name)
		end

		local i = t.n

		local this_event = t[i]

		if not this_event then
			return print("Parser Event Error -> Set to 16 DeathLogs and /reload", i, _death_event_amt)
		end

		this_event[1] = true --> true if this is a damage || false for healing
		this_event[2] = spellid --> spellid || false if this is a battle ress line
		this_event[3] = amount --> amount of damage or healing
		this_event[4] = time --> parser time
		this_event[5] = _UnitHealth(alvo_name) --> current unit heal
		this_event[6] = who_name --> source name
		this_event[7] = absorbed
		this_event[8] = spelltype or school
		this_event[9] = false
		this_event[10] = overkill
		this_event[11] = resisted --> amount resisted (partial resist)
		this_event[12] = blocked --> amount blocked
		this_event[13] = critical --> the hit was a critical
		this_event[14] = crushing --> the hit was a crushing blow

		i = i + 1

		if i == _death_event_amt + 1 then
			t.n = 1
		else
			t.n = i
		end
	end

------------------------------------------------------------------------------------------------
--> time start
	if not este_jogador.dps_started then
		este_jogador:Iniciar(true) --registra na timemachine

		if meu_dono and not meu_dono.dps_started then
			meu_dono:Iniciar(true)
			if meu_dono.end_time then
				meu_dono.end_time = nil
			else
				--meu_dono:IniciarTempo(_tempo)
				meu_dono.start_time = _tempo
			end
		end

		if este_jogador.end_time then
			este_jogador.end_time = nil
		else
			--este_jogador:IniciarTempo(_tempo)
			este_jogador.start_time = _tempo
		end

		if este_jogador.nome == _detalhes.playername and token ~= "SPELL_PERIODIC_DAMAGE" then --> iniciando o dps do "PLAYER"
			if _detalhes.solo then
				--> save solo attributes
				_detalhes:UpdateSolo()
			end

			if _UnitAffectingCombat("player") then
				_detalhes:SendEvent("COMBAT_PLAYER_TIMESTARTED", nil, _current_combat, este_jogador)
			end
		end
	end

	------------------------------------------------------------------------------------------------
	--> firendly fire ~friendlyfire
		local is_friendly_fire = false

		if(_is_in_instance) then
			if(bitfield_swap_cache[who_serial] or meu_dono and bitfield_swap_cache[meu_dono.serial]) then
				if(jogador_alvo.grupo or alvo_dono and alvo_dono.grupo) then
					is_friendly_fire = true
				end
			else
				if(bitfield_swap_cache[alvo_serial] or alvo_dono and bitfield_swap_cache[alvo_dono.serial]) then
				else
					if((jogador_alvo.grupo or alvo_dono and alvo_dono.grupo) and(este_jogador.grupo or meu_dono and meu_dono.grupo)) then
						is_friendly_fire = true
					end
				end
			end
		else
			if(
				(_bit_band(alvo_flags, REACTION_FRIENDLY) ~= 0 and _bit_band(who_flags, REACTION_FRIENDLY) ~= 0) or --ajdt d' brx
				(raid_members_cache[alvo_serial] and raid_members_cache[who_serial] and alvo_serial:find("Player") and who_serial:find("Player")) --amrl
			) then
				is_friendly_fire = true
			end
		end

		if(is_friendly_fire) then
			if(este_jogador.grupo) then --> se tiver ele n�o adiciona o evento l� em cima
				local t = last_events_cache[alvo_name]

				if(not t) then
					t = _current_combat:CreateLastEventsTable(alvo_name)
				end

				local i = t.n

				local this_event = t[i]

				this_event[1] = true --> true if this is a damage || false for healing
				this_event[2] = spellid --> spellid || false if this is a battle ress line
				this_event[3] = amount --> amount of damage or healing
				this_event[4] = time --> parser time
				this_event[5] = _UnitHealth(alvo_name) --> current unit heal
				this_event[6] = who_name --> source name
				this_event[7] = absorbed
				this_event[8] = spelltype or school
				this_event[9] = true
				this_event[10] = overkill
				this_event[11] = resisted --> amount resisted (partial resist)
				this_event[12] = blocked --> amount blocked
				this_event[13] = critical --> the hit was a critical
				this_event[14] = crushing --> the hit was a crushing blow
				i = i + 1

				if(i == _death_event_amt+1) then
					t.n = 1
				else
					t.n = i
				end
			end

			este_jogador.friendlyfire_total = este_jogador.friendlyfire_total + amount

			local friend = este_jogador.friendlyfire[alvo_name] or este_jogador:CreateFFTable(alvo_name)

			friend.total = friend.total + amount
			friend.spells[spellid] =(friend.spells[spellid] or 0) + amount

			------------------------------------------------------------------------------------------------
			--> damage taken

				--> target
				jogador_alvo.damage_taken = jogador_alvo.damage_taken + amount -(absorbed or 0) --> adiciona o dano tomado
				if(not jogador_alvo.damage_from[who_name]) then --> adiciona a pool de dano tomado de quem
					jogador_alvo.damage_from[who_name] = true
				end

			return true
		else
			_current_total[1] = _current_total[1]+amount

			------------------------------------------------------------------------------------------------
			--> damage taken

				--> target
				jogador_alvo.damage_taken = jogador_alvo.damage_taken + amount --> adiciona o dano tomado
				if(not jogador_alvo.damage_from[who_name]) then --> adiciona a pool de dano tomado de quem
					jogador_alvo.damage_from[who_name] = true
				end
		end

	------------------------------------------------------------------------------------------------
	--> amount add
		local targetRaidFlags = _bit_rshift(alvo_flags, 20)

		--> actor owner(if any)
		if(meu_dono) then --> se for dano de um Pet
			meu_dono.total = meu_dono.total + amount --> e adiciona o dano ao pet

			--> add owner targets
			meu_dono.targets[alvo_name] =(meu_dono.targets[alvo_name] or 0) + amount

			meu_dono.last_event = _tempo
			if (RAID_TARGET_FLAGS [targetRaidFlags]) then
				--add the amount done for the owner
				meu_dono.raid_targets [targetRaidFlags] = (meu_dono.raid_targets [targetRaidFlags] or 0) + amount
			end
		end

		--raid targets
		if (RAID_TARGET_FLAGS[targetRaidFlags]) then
			este_jogador.raid_targets[targetRaidFlags] = (este_jogador.raid_targets[targetRaidFlags] or 0) + amount
		end

		--> actor
		este_jogador.total = este_jogador.total + amount

		--> actor without pets
		este_jogador.total_without_pet = este_jogador.total_without_pet + amount

		--> actor targets
		este_jogador.targets[alvo_name] =(este_jogador.targets[alvo_name] or 0) + amount

		--> actor spells table
		local spell = este_jogador.spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.spells:PegaHabilidade(spellid, true, token)
			spell.spellschool = spelltype or school
			if spellname and (_current_combat.is_boss and who_flags and _bit_band(who_flags, OBJECT_TYPE_ENEMY) ~= 0) then
				_detalhes.spell_school_cache[spellname] = spelltype or school
			end
		end

		if(_is_storing_cleu) then
			_current_combat_cleu_events[_current_combat_cleu_events.n] = {_tempo, _token_ids[token] or 0, who_name, alvo_name or "", spellid, amount}
			_current_combat_cleu_events.n = _current_combat_cleu_events.n + 1
		end

		--> ~procowner: remember who of a proc-debuff class just crit this target
		if(critical and este_jogador.grupo and alvo_serial) then
			local class = este_jogador.classe
			if(class == "WARRIOR" or class == "MAGE") then
				local crits = _detalhes.recent_class_crits
				local byTarget = crits[alvo_serial]
				if(not byTarget) then
					byTarget = {}
					crits[alvo_serial] = byTarget
				end
				local crit = byTarget[class]
				if(not crit) then
					crit = {}
					byTarget[class] = crit
				end
				crit.time, crit.serial, crit.name, crit.flags = time, who_serial, who_name, who_flags
			end
		end

		return spell_damage_func(spell, alvo_serial, alvo_name, alvo_flags, amount, who_name, resisted, blocked, absorbed, critical, glacing, token, crushing)
	end

	--special rule for LOTM
	function parser:LOTM_damage(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, overkill, school, resisted, blocked, absorbed, critical, glacing, crushing)

		if(absorbed) then
			amount = absorbed +(amount or 0)
		end

		local healingActor = healing_cache[who_serial]
		if(healingActor and healingActor.spells) then
			healingActor.total = healingActor.total -(amount or 0)

			local spellTable = healingActor.spells:GetSpell(183998)
			if(spellTable) then
				spellTable.anti_heal =(spellTable.anti_heal or 0) + amount
			end
		end

		local t = last_events_cache[who_name]

		if(not t) then
			t = _current_combat:CreateLastEventsTable(who_name)
		end

		local i = t.n

		local this_event = t[i]

		if(not this_event) then
			return print("Parser Event Error -> Set to 16 DeathLogs and /reload", i, _death_event_amt)
		end

		this_event[1] = true --> true if this is a damage || false for healing
		this_event[2] = spellid --> spellid || false if this is a battle ress line
		this_event[3] = amount --> amount of damage or healing
		this_event[4] = time --> parser time
		this_event[5] = _UnitHealth(who_name) --> current unit heal
		this_event[6] = who_name --> source name
		this_event[7] = absorbed
		this_event[8] = school
		this_event[9] = true --> friendly fire
		this_event[10] = overkill
		this_event[11] = resisted --> amount resisted (partial resist)
		this_event[12] = blocked --> amount blocked
		this_event[13] = critical --> the hit was a critical
		this_event[14] = crushing --> the hit was a crushing blow

		i = i + 1

		if(i == _death_event_amt+1) then
			t.n = 1
		else
			t.n = i
		end

		local damageActor = damage_cache[who_serial]
		if(damageActor) then
			--damage taken
			damageActor.damage_taken = damageActor.damage_taken + amount
			if(not damageActor.damage_from[who_name]) then --> adiciona a pool de dano tomado de quem
				damageActor.damage_from[who_name] = true
			end

			--friendly fire
			damageActor.friendlyfire_total = damageActor.friendlyfire_total + amount
			local friend = damageActor.friendlyfire[who_name] or damageActor:CreateFFTable(who_name)
			friend.total = friend.total + amount
			friend.spells[spellid] =(friend.spells[spellid] or 0) + amount
		end
	end

	--special rule of SLT
	function parser:SLT_damage(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, overkill, school, resisted, blocked, absorbed, critical, glacing, crushing)

		--> damager
		local este_jogador, meu_dono = damage_cache[who_serial] or damage_cache_pets[who_serial] or damage_cache[who_name], damage_cache_petsOwners[who_serial]

		if(not este_jogador) then --> pode ser um desconhecido ou um pet

			este_jogador, meu_dono, who_name = _current_damage_container:PegarCombatente(who_serial, who_name, who_flags, true)

			if(meu_dono) then --> � um pet
				if(who_serial ~= "") then
					damage_cache_pets[who_serial] = este_jogador
					damage_cache_petsOwners[who_serial] = meu_dono
				end
				--conferir se o dono j� esta no cache
				if(not damage_cache[meu_dono.serial] and meu_dono.serial ~= "") then
					damage_cache[meu_dono.serial] = meu_dono
				end
			else
				if(who_flags) then --> ter certeza que n�o � um pet
					if(who_serial ~= "") then
						damage_cache[who_serial] = este_jogador
					else
						if(who_name:find("%[")) then
							damage_cache[who_name] = este_jogador
							local _, _, icon = _GetSpellInfo(spellid or 1)
							este_jogador.spellicon = icon
							--print("no serial actor", spellname, who_name, "added to cache.")
						else
							--_detalhes:Msg("Unknown actor with unknown serial ", spellname, who_name)
						end
					end
				end
			end

		elseif(meu_dono) then
			--> � um pet
			who_name = who_name .. " <" .. meu_dono.nome .. ">"
		end

		--> his target
		local jogador_alvo, alvo_dono = damage_cache[alvo_serial] or damage_cache_pets[alvo_serial] or damage_cache[alvo_name], damage_cache_petsOwners[alvo_serial]

		if(not jogador_alvo) then

			jogador_alvo, alvo_dono, alvo_name = _current_damage_container:PegarCombatente(alvo_serial, alvo_name, alvo_flags, true)

			if(alvo_dono) then
				if(alvo_serial ~= "") then
					damage_cache_pets[alvo_serial] = jogador_alvo
					damage_cache_petsOwners[alvo_serial] = alvo_dono
				end
				--conferir se o dono j� esta no cache
				if(not damage_cache[alvo_dono.serial] and alvo_dono.serial ~= "") then
					damage_cache[alvo_dono.serial] = alvo_dono
				end
			else
				if(alvo_flags and alvo_serial ~= "") then --> ter certeza que n�o � um pet
					damage_cache[alvo_serial] = jogador_alvo
				end
			end

		elseif(alvo_dono) then
			--> � um pet
			alvo_name = alvo_name .. " <" .. alvo_dono.nome .. ">"
		end

		--> last event
		este_jogador.last_event = _tempo

		--> record death log
		local t = last_events_cache[alvo_name]

		if(not t) then
			t = _current_combat:CreateLastEventsTable(alvo_name)
		end

		local i = t.n

		local this_event = t[i]

		if(not this_event) then
			return print("Parser Event Error -> Set to 16 DeathLogs and /reload", i, _death_event_amt)
		end

		this_event[1] = true --> true if this is a damage || false for healing
		this_event[2] = spellid --> spellid || false if this is a battle ress line
		this_event[3] = amount --> amount of damage or healing
		this_event[4] = time --> parser time
		this_event[5] = _UnitHealth(alvo_name) --> current unit heal
		this_event[6] = who_name --> source name
		this_event[7] = absorbed
		this_event[8] = spelltype or school
		this_event[9] = false
		this_event[10] = overkill
		this_event[11] = resisted --> amount resisted (partial resist)
		this_event[12] = blocked --> amount blocked
		this_event[13] = critical --> the hit was a critical
		this_event[14] = crushing --> the hit was a crushing blow

		i = i + 1

		if(i == _death_event_amt+1) then
			t.n = 1
		else
			t.n = i
		end

	end

	--function parser:swingmissed(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, missType, amountMissed)
	function parser:swingmissed(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, missType, amountMissed) --, amountMissed, arg1
		return parser:missed(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, 1, "Corpo-a-Corpo", 00000001, missType, amountMissed) --, amountMissed, arg1
	end

	function parser:rangemissed(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, missType, amountMissed) --, amountMissed, arg1
		return parser:missed(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, 2, "Tiro-Autom�tico", 00000001, missType, amountMissed) --, amountMissed, arg1
	end

	-- ~miss
	function parser:missed(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, missType, amountMissed, arg1, arg2, arg3)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		if(not alvo_name) then
			--> no target name, just quit
			return

		elseif(not who_name) then
			--> no actor name, use spell name instead
			who_name = "[*] " .. spellname
			who_flags = 0xa48
			who_serial = ""
		end

	------------------------------------------------------------------------------------------------
	--> get actors
		--print("MISS", "|", missType, "|", "|", amountMissed, "|", arg1)


		--print(missType, who_name,  spellname, amountMissed)


		--> 'misser'
		local este_jogador = damage_cache[who_serial]
		if(not este_jogador) then
			--este_jogador, meu_dono, who_name = _current_damage_container:PegarCombatente(nil, who_name)
			local meu_dono
			este_jogador, meu_dono, who_name = _current_damage_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not este_jogador) then
				return --> just return if actor doen't exist yet
			end
		end

		este_jogador.last_event = _tempo

		if missType == "ABSORB" and amountMissed and amountMissed > 0 and alvo_name and escudo[alvo_name] and who_name then
			parser:heal_absorb(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, amountMissed, spelltype)
		end

	------------------------------------------------------------------------------------------------
	--> avoidance ~avoidance
	--
	--> This block was commented out upstream and gated on tanks_members_cache,
	--> a table that no longer exists anywhere in the parser - uncommenting it
	--> as-is would index a nil. It is rewritten here to track every group
	--> member instead of only tanks, which is what makes "how often did the
	--> boss miss/dodge/parry against me" answerable for the whole raid.
	--
	--> Measured on this server before enabling any of it: 2.4.3 does send the
	--> events, in both directions, with missType as the LAST argument -
	--> SWING_MISSED carries 9 args (type at [9]), SPELL_MISSED 12 (type at
	--> [12]). A Brutallus pull produced PARRY=11, MISS=4, DODGE=1, RESIST=9,
	--> IMMUNE=3 onto the tank, so the table below actually fills.
	--
	--> The per-mob breakdown (avoidance[who_name]) is what the Avoidance tab in
	--> janela_info.lua already knows how to read, so nothing downstream needs
	--> to change for the numbers to show up.
		local TargetActor = damage_cache[alvo_serial] or damage_cache[alvo_name]

		if(TargetActor and TargetActor.grupo) then
			do

				local avoidance = TargetActor.avoidance

				if(not avoidance) then
					TargetActor.avoidance = _detalhes:CreateActorAvoidanceTable()
					avoidance = TargetActor.avoidance
				end

				local missTable = avoidance.overall[missType]

				if(missTable) then
					--> overall
					local overall = avoidance.overall
					overall[missType] = missTable + 1 --> adicionado a quantidade do miss

					--> from this mob
					local mob = avoidance[who_name]
					if(not mob) then --> if isn't in the table, build on the fly
						mob = _detalhes:CreateActorAvoidanceTable(true)
						avoidance[who_name] = mob
					end

					mob[missType] = mob[missType] + 1

					--> ALL counts every avoidance event, not just absorbs: the
					--> Avoidance tab divides by it to get the percentages, and
					--> upstream only bumped it inside the ABSORB branch, which
					--> left dodge/parry/miss dividing by zero.
					overall["ALL"] = overall["ALL"] + 1
					mob["ALL"] = mob["ALL"] + 1

					if(missType == "ABSORB") then --full absorb
						--> ALL is bumped once for every event above, so it is
						--> deliberately not bumped again here
						overall["FULL_ABSORBED"] = overall["FULL_ABSORBED"] + 1 --amount
						overall["ABSORB_AMT"] = overall["ABSORB_AMT"] +(amountMissed or 0)
						overall["FULL_ABSORB_AMT"] = overall["FULL_ABSORB_AMT"] +(amountMissed or 0)

						mob["FULL_ABSORBED"] = mob["FULL_ABSORBED"] + 1 --amount
						mob["ABSORB_AMT"] = mob["ABSORB_AMT"] +(amountMissed or 0)
						mob["FULL_ABSORB_AMT"] = mob["FULL_ABSORB_AMT"] +(amountMissed or 0)
					end

				end

			end

		------------------------------------------------------------------------------------------------
		--> death log ~deathlog
		--
		--> An avoided hit is part of the story of a death - "the boss swung
		--> four times and was parried twice before the killing blow" reads very
		--> differently from four landed hits - but only damage and healing ever
		--> reached the death log, so those seconds looked empty.
		--
		--> The log stores one event per slot in a ring buffer; event[1] is the
		--> type tag(true = damage, false = heal, 1 = cooldown, 2 = battle ress,
		--> 3 = last cooldown, 4 = debuff). 5 is added here for an avoided hit,
		--> carrying the missType in the amount slot so the tooltip can name it.
			local t = last_events_cache[alvo_name]
			if(not t) then
				t = _current_combat:CreateLastEventsTable(alvo_name)
			end

			local i = t.n
			local this_event = t[i]

			if(this_event) then
				this_event[1] = 5 --> avoided hit
				this_event[2] = spellid --> 1 for a melee swing, the spell otherwise
				this_event[3] = missType --> DODGE / PARRY / MISS / RESIST / ...
				this_event[4] = time
				this_event[5] = _UnitHealth(alvo_name)
				this_event[6] = who_name
				this_event[7] = 0
				this_event[8] = spelltype
				this_event[9] = false
				this_event[10] = 0

				i = i + 1
				if(i == _death_event_amt + 1) then
					t.n = 1
				else
					t.n = i
				end
			end
		end

	------------------------------------------------------------------------------------------------
	--> amount add

		if(missType == "ABSORB") then

			if amountMissed == nil then amountMissed = 0 end

			if(token == "SWING_MISSED") then
				este_jogador.totalabsorbed = este_jogador.totalabsorbed + amountMissed
				return parser:swing("SWING_DAMAGE", time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, amountMissed, -1, nil, nil, nil, false, false, false, false)

			elseif(token == "RANGE_MISSED") then
				este_jogador.totalabsorbed = este_jogador.totalabsorbed + amountMissed
				return parser:range("RANGE_DAMAGE", time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amountMissed, -1, nil, nil, nil, false, false, false, false)

			else
				este_jogador.totalabsorbed = este_jogador.totalabsorbed + amountMissed
				return parser:spell_dmg(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amountMissed, -1, nil, nil, nil, false, false, false, false)

			end
	------------------------------------------------------------------------------------------------
	--> spell reflection
		elseif missType == "REFLECT" and reflection_auras[alvo_serial] then
			--> a reflect event and we have the reflecting aura data
			if reflection_damage[who_serial] and reflection_damage[who_serial][spellid] and time - reflection_damage[who_serial][spellid].time > 3.5 and (not reflection_debuffs[who_serial] or (reflection_debuffs[who_serial] and not reflection_debuffs[who_serial][spellid])) then
				--> here we check if we have to filter old damage data
				--> we check for two conditions
				--> the first is to see if this is an old damage
				--> if more than 3.5 seconds have past then we can say that it is old... but!
				--> the second condition is to see if there is an active debuff with the same spellid
				--> if there is one then we ignore the timer and skip this
				--> this should be cleared afterwards somehow... don't know how...
				reflection_damage[who_serial][spellid] = nil
				if next(reflection_damage[who_serial]) == nil then
					--> there should be some better way of handling this kind of filtering, any suggestion?
					reflection_damage[who_serial] = nil
				end
			end
			local damage = reflection_damage[who_serial] and reflection_damage[who_serial][spellid]
			local reflection = reflection_auras[alvo_serial]
			if damage then
				--> damage ocurred first, so we have its data
				local amount = reflection_damage[who_serial][spellid].amount

				alvo_serial = reflection.who_serial
				alvo_name = reflection.who_name
				alvo_flags = reflection.who_flags
				spellid = reflection.spellid
				spellname = reflection.spellname
				spelltype = reflection.spelltype
				--> crediting the source of the aura that caused the reflection
				--> also saying that the damage came from the aura that reflected the spell

				reflection_damage[who_serial][spellid] = nil
				if next(reflection_damage[who_serial]) == nil then
					--> this is so bad at clearing, there should be a better way of handling this
					reflection_damage[who_serial] = nil
				end
				return parser:spell_dmg(token, time, alvo_serial, alvo_name, alvo_flags, who_serial, who_name, who_flags, spellid, spellname, spelltype, amount, nil, nil, nil, nil, false, false, false)
			else
				--> saving information about this reflect because it occurred before the damage event
				reflection_events[who_serial] = reflection_events[who_serial] or {}
				reflection_events[who_serial][spellid] = reflection
				reflection_events[who_serial][spellid].time = time
			end
		else
			--colocando aqui apenas pois ele confere o override dentro do damage
			if(is_using_spellId_override) then
				spellid = override_spellId[spellid] or spellid
			end

			--> actor spells table
			local spell = este_jogador.spells._ActorTable[spellid]
			if(not spell) then
				spell = este_jogador.spells:PegaHabilidade(spellid, true, token)
				spell.spellschool = spelltype
				if(_current_combat.is_boss and who_flags and _bit_band(who_flags, OBJECT_TYPE_ENEMY) ~= 0) then
					_detalhes.spell_school_cache[spellname] = spelltype
				end
			end
			return spell_damageMiss_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, missType)
		end


	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> SUMMON 	serach key: ~summon										|
-----------------------------------------------------------------------------------------------------------------------------------------
	function parser:summon(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellName)

		--[[statistics]]-- _detalhes.statistics.pets_summons = _detalhes.statistics.pets_summons + 1

		--> search key: ~totemowner
		--> Recorded before the capture gate below: a totem's mana is credited
		--> through the energy capture, which can be on while damage and heal are
		--> off. This summon is the only time the totem's name and its owner are
		--> seen together, and a later energize carries nothing but the name.
		if(alvo_name and who_name and who_serial and who_serial ~= NULL_GUID) then
			totem_owner_cache[alvo_name] = {who_serial, who_name, who_flags}
		end

		if(not _detalhes.capture_real["damage"] and not _detalhes.capture_real["heal"]) then
			return
		end

		-- only treat SPELL_CREATE like SPELL_SUMMON for snake trap.
		if (token == "SPELL_CREATE" and not spell_create_is_summon[spellid]) then
			return
		end

		if(not who_name) then
			who_name = "[*] " .. spellName
		end

		--> pet summon another pet
		local sou_pet = container_pets[who_serial]
		if(sou_pet) then --> okey, ja � um pet
			who_name, who_serial, who_flags = sou_pet[1], sou_pet[2], sou_pet[3]
		end

		local alvo_pet = container_pets[alvo_serial]
		if(alvo_pet) then
			who_name, who_serial, who_flags = alvo_pet[1], alvo_pet[2], alvo_pet[3]
		end

		--> pet summoned another pet, but the pet was summoned first
		if _bit_band(who_flags, OBJECT_TYPE_PETS) ~= 0 then
			local mobid = tonumber(alvo_serial:sub(3+6,3+9),16)
			if sub_pet_ids[mobid] then
				C_Timer.After(0.1, function()
					parser:summon(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellName)
				end)
				return
			end
		end
		--print()

		_detalhes.tabela_pets:Adicionar(alvo_serial, alvo_name, alvo_flags, who_serial, who_name, who_flags)

		--print("SUMMON", alvo_name, _detalhes.tabela_pets.pets, _detalhes.tabela_pets.pets[alvo_serial], alvo_serial)

		return
	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> HEALING 	serach key: ~heal											|
-----------------------------------------------------------------------------------------------------------------------------------------

	-- https://github.com/TrinityCore/TrinityCore/blob/d81a9e5bc3b3e13b47332b3e7817bd0a0b228cbc/src/server/game/Spells/Auras/SpellAuraEffects.h#L313-L367
	-- absorb order from trinitycore
	local function AbsorbAuraOrderPred(a, b)

		local spellA = a.spellid
		local spellB = b.spellid

		-- puts oldest absorb first if there is two with the same id.
		if spellA == spellB then
			return a.timestamp < b.timestamp
		end

		-- twin val'kyr light essence
		if spellA == 65686 then
			return true
		end
		if spellB == 65686 then
			return false
		end

		-- twin val'kyr dark essence
		if spellA == 65684 then
			return true
		end
		if spellB == 65684 then
			return false
		end

		--frost ward
		if frost_ward_absorb_list[spellA] then
			return true
		end
		if frost_ward_absorb_list[spellB] then
			return false
		end

		-- fire ward
		if fire_ward_absorb_list[spellA] then
			return true
		end
		if fire_ward_absorb_list[spellB] then
			return false
		end

		--shadow ward
		if shadow_ward_absorb_list[spellA] then
			return true
		end
		if shadow_ward_absorb_list[spellB] then
			return false
		end

		-- sacred shield
		if spellA == 58597 then
			return true
		end
		if spellB == 58597 then
			return false
		end

		--fell blossom
		if spellA == 28527 then
			return true
		end
		if spellB == 28527 then
			return false
		end

		-- Divine Aegis
		if spellA == 47753 then
			return true
		end
		if spellB == 47753 then
			return false
		end

		-- Ice Barrier
		if ice_barrier_absorb_list[spellA] then
			return true
		end
		if ice_barrier_absorb_list[spellB] then
			return false
		end

		-- Warlock Sacrifice
		if sacrifice_absorb_list[spellA] then
			return true
		end
		if sacrifice_absorb_list[spellB] then
			return false
		end

		-- sort oldest buffs to the top
		return a.timestamp < b.timestamp
	end

	function parser:heal_absorb(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, absorbed, spelltype)
		local found_absorb

		escudo[alvo_name] = escudo[alvo_name] or {}
		for _, absorb in ipairs(escudo[alvo_name]) do
			-- check if we have twin val'kyr light essence and we took fire damage
			if absorb.spellid == 65686 then
				if _bit_band(spelltype, 0x4) == spelltype then
					-- honestly I don't think this should be tracked as healing by details, the healing meters would be flooded with useless info.
					--found_absorb = absorb
					--break
					return
				end
			-- check if we have twin val'kyr dark essence and we took shadow damage
			elseif absorb.spellid == 65684 then
				if _bit_band(spelltype, 0x20) == spelltype then
					-- see above
					--found_absorb = absorb
					--break
					return
				end
			-- check if its a frost ward
			elseif frost_ward_absorb_list[absorb.spellid] then
				-- only pick if its frost damage
				if (_bit_band(spelltype, 0x10) == spelltype) then
					found_absorb = absorb
					break -- exit since wards are priority
				end
			-- check if its a fire ward
			elseif fire_ward_absorb_list[absorb.spellid] then
				-- only pick if its fire damage
				if (_bit_band(spelltype, 0x4) == spelltype) then
					found_absorb = absorb
					break -- exit since wards are priority
				end
			-- check if its a shadow ward
			elseif shadow_ward_absorb_list[absorb.spellid] then
				-- only pick if its shadow damage
				if (_bit_band(spelltype, 0x20) == spelltype) then
					found_absorb = absorb
					break -- exit since wards are priority
				end
			else
				found_absorb = absorb
				break -- exit since this should be the oldest absorb added and not a ward
			end
		end
		if found_absorb then
			return parser:heal(token, time, found_absorb.serial, found_absorb.name, found_absorb.flags, alvo_serial, alvo_name, alvo_flags, found_absorb.spellid, found_absorb.spellname, nil, absorbed, nil, true)
		end -- should we do something if it expected to absorb but couldn't?
	end

	--> ~overheal: the 2.4.3 combat log carries no overhealing - SPELL_HEAL is
	--> (spellid, spellname, school, amount, critical) and amount is the raw
	--> heal. The overheal is estimated from the target's missing health.
	--> The server sends the heal log at once but the health field only with
	--> the next object update, so UnitHealth still reads the pre-heal value;
	--> several heals landing before that update would all see the same stale
	--> health, so the effective part of each is remembered and subtracted
	--> from the room left for the next one until the reading moves.
	local OVERHEAL_STALE_WINDOW = 0.5
	local overheal_pending = {} --> [target name] = {health reading, healed since, time}

	local function estimate_overheal(alvo_name, amount)
		local max_health = _UnitHealthMax(alvo_name)
		--> 0 = name does not resolve to a unit, 100 = a percent value(not a
		--> group member); either way there is nothing to measure against, so
		--> the heal is taken as effective rather than as all overheal
		if (not max_health or max_health <= 100) then
			return 0
		end

		local health = _UnitHealth(alvo_name) or 0
		if (health <= 0) then
			return 0 --> dead or unknown: no reading to trust
		end

		local now = _GetTime()
		local pending = overheal_pending[alvo_name]
		local healed_since = 0
		if (pending and pending[1] == health and now - pending[3] <= OVERHEAL_STALE_WINDOW) then
			healed_since = pending[2]
		else
			pending = pending or {}
			overheal_pending[alvo_name] = pending
			pending[1] = health
		end

		local missing = max_health - health - healed_since
		if (missing < 0) then
			missing = 0
		end

		local overhealing = 0
		if (amount > missing) then
			overhealing = amount - missing
		end

		pending[2] = healed_since + (amount - overhealing)
		pending[3] = now

		return overhealing
	end

	function _detalhes:ClearOverhealPending()
		overheal_pending = {}
	end

	function parser:heal(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, critical, is_shield) --is_shield does not exist

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		--> only capture heal if is in combat
		if(not _in_combat) then
			if(not _in_resting_zone) then
				return
			end
		end

		--> check invalid serial against pets
		if(who_serial == "") then
			if(who_flags and _bit_band(who_flags, OBJECT_TYPE_PETS) ~= 0) then --> � um pet
				return
			end
			--who_serial = nil
		end

		--> no name, use spellname
		if(not who_name) then
			--who_name = "[*] " ..(spellname or "--unknown spell--")
			who_name = "[*] "..spellname
		end

		--> no target, just ignore
		if(not alvo_name) then
			return
		end

		if(is_using_spellId_override) then
			spellid = override_spellId[spellid] or spellid
		end

		--[[statistics]]-- _detalhes.statistics.heal_calls = _detalhes.statistics.heal_calls + 1
		--> a shield event carries no overheal, and neither does a heal logged
		--> without one, but the totals below add it unconditionally. Normalise
		--> before the branch so both paths are covered: doing it inside the else
		--> left is_shield with a nil overhealing, which blew up on the
		--> "overhealing > 0" test further down.
		--> overhealing and absorbed are not parameters of this event on 2.4.3;
		--> they used to be read as globals, which leaked the value of the
		--> previous heal(another healer, another target) into this one
		amount = amount or 0
		local absorbed = 0
		local overhealing = 0

		local cura_efetiva
		if(is_shield) then
			--> the shield passes the exact amount it soaked: all of it effective
			cura_efetiva = amount
		else
			--> estimated before any total is touched, so the actor total, the
			--> overheal and the per-spell numbers all agree(see ~overheal)
			overhealing = estimate_overheal(alvo_name, amount)
			cura_efetiva = absorbed + amount - overhealing
		end

		_current_heal_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors

		local este_jogador, meu_dono = healing_cache[who_serial]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_heal_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono and who_flags and who_serial ~= "") then --> se n�o for um pet, adicionar no cache
				healing_cache[who_serial] = este_jogador
			end
		end

		local jogador_alvo, alvo_dono = healing_cache[alvo_serial]
		if(not jogador_alvo) then
			jogador_alvo, alvo_dono, alvo_name = _current_heal_container:PegarCombatente(alvo_serial, alvo_name, alvo_flags, true)
			if(not alvo_dono and alvo_flags and alvo_serial ~= "") then
				healing_cache[alvo_serial] = jogador_alvo
			end
		end

		este_jogador.last_event = _tempo

	------------------------------------------------------------------------------------------------
	--> an enemy healing enemy or an player actor healing a enemy

		if(_bit_band(alvo_flags, REACTION_FRIENDLY) == 0 and not _detalhes.is_in_arena and not _detalhes.is_in_battleground) then
			if(not este_jogador.heal_enemy[spellid]) then
				este_jogador.heal_enemy[spellid] = cura_efetiva
			else
				este_jogador.heal_enemy[spellid] = este_jogador.heal_enemy[spellid] + cura_efetiva
			end

			este_jogador.heal_enemy_amt = este_jogador.heal_enemy_amt + cura_efetiva

			return
		end

	------------------------------------------------------------------------------------------------
	--> group checks

		if(este_jogador.grupo) then
			--_current_combat.totals_grupo[2] = _current_combat.totals_grupo[2] + cura_efetiva
			_current_gtotal[2] = _current_gtotal[2] + cura_efetiva
		end

		if(jogador_alvo.grupo) then

			local t = last_events_cache[alvo_name]

			if(not t) then
				t = _current_combat:CreateLastEventsTable(alvo_name)
			end

			local i = t.n

			local this_event = t[i]

			this_event[1] = false --> true if this is a damage || false for healing
			this_event[2] = spellid --> spellid || false if this is a battle ress line
			this_event[3] = amount --> amount of damage or healing
			this_event[4] = time --> parser time
			this_event[5] = _UnitHealth(alvo_name) --> current unit heal
			this_event[6] = who_name --> source name
			this_event[7] = is_shield
			this_event[8] = absorbed
			this_event[13] = overhealing --> overheal part of this heal

			i = i + 1

			if(i == _death_event_amt+1) then
				t.n = 1
			else
				t.n = i
			end

		end

	------------------------------------------------------------------------------------------------
	--> timer

		if(not este_jogador.iniciar_hps) then

			este_jogador:Iniciar(true) --inicia o hps do jogador

			if(meu_dono and not meu_dono.iniciar_hps) then
				meu_dono:Iniciar(true)
				if(meu_dono.end_time) then
					meu_dono.end_time = nil
				else
					--meu_dono:IniciarTempo(_tempo)
					meu_dono.start_time = _tempo
				end
			end

			if(este_jogador.end_time) then --> o combate terminou, reabrir o tempo
				este_jogador.end_time = nil
			else
				--este_jogador:IniciarTempo(_tempo)
				este_jogador.start_time = _tempo
			end
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> actor target

		if(cura_efetiva > 0) then

			--> combat total
			_current_total[2] = _current_total[2] + cura_efetiva

			--> actor healing amount
			este_jogador.total = este_jogador.total + cura_efetiva
			este_jogador.total_without_pet = este_jogador.total_without_pet + cura_efetiva

			--> healing taken
			jogador_alvo.healing_taken = jogador_alvo.healing_taken + cura_efetiva --> adiciona o dano tomado
			if(not jogador_alvo.healing_from[who_name]) then --> adiciona a pool de dano tomado de quem
				jogador_alvo.healing_from[who_name] = true
			end

			if(is_shield) then
				este_jogador.totalabsorb = este_jogador.totalabsorb + cura_efetiva
				este_jogador.targets_absorbs[alvo_name] =(este_jogador.targets_absorbs[alvo_name] or 0) + cura_efetiva
			end

			--> pet
			if(meu_dono) then
				meu_dono.total = meu_dono.total + cura_efetiva --> heal do pet
				meu_dono.targets[alvo_name] =(meu_dono.targets[alvo_name] or 0) + cura_efetiva
			end

			--> target amount
			este_jogador.targets[alvo_name] =(este_jogador.targets[alvo_name] or 0) + cura_efetiva
		end

		if(meu_dono) then
			meu_dono.last_event = _tempo
		end

		if(overhealing > 0) then
			este_jogador.totalover = este_jogador.totalover + overhealing
			este_jogador.targets_overheal[alvo_name] =(este_jogador.targets_overheal[alvo_name] or 0) + overhealing

			if(meu_dono) then
				meu_dono.totalover = meu_dono.totalover + overhealing
			end
		end

		--> actor spells table
		local spell = este_jogador.spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.spells:PegaHabilidade(spellid, true, token)
			if(is_shield) then
				spell.is_shield = true
			end
			if spellname and (_current_combat.is_boss and who_flags and _bit_band(who_flags, OBJECT_TYPE_ENEMY) ~= 0) then
				_detalhes.spell_school_cache[spellname] = spelltype
			end
		end

		if(_is_storing_cleu) then
			_current_combat_cleu_events[_current_combat_cleu_events.n] = {_tempo, _token_ids[token] or 0, who_name, alvo_name or "", spellid, amount}
			_current_combat_cleu_events.n = _current_combat_cleu_events.n + 1
		end

		if(is_shield) then
			--return spell:Add(alvo_serial, alvo_name, alvo_flags, cura_efetiva, who_name, 0, 		  nil, 	     overhealing, true)
			return spell_heal_func(spell, alvo_serial, alvo_name, alvo_flags, cura_efetiva, who_name, 0, 		  nil, 	     overhealing, true)
		else
			--return spell:Add(alvo_serial, alvo_name, alvo_flags, cura_efetiva, who_name, absorbed, critical, overhealing)
			return spell_heal_func(spell, alvo_serial, alvo_name, alvo_flags, cura_efetiva, who_name, absorbed, critical, overhealing)
		end
	end

	function parser:SLT_healing(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, overhealing, absorbed, critical, is_shield)

	--> get actors
		local este_jogador, meu_dono = healing_cache[who_serial]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_heal_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono and who_flags and who_serial ~= "") then --> se n�o for um pet, adicionar no cache
				healing_cache[who_serial] = este_jogador
			end
		end

		local jogador_alvo, alvo_dono = healing_cache[alvo_serial]
		if(not jogador_alvo) then
			jogador_alvo, alvo_dono, alvo_name = _current_heal_container:PegarCombatente(alvo_serial, alvo_name, alvo_flags, true)
			if(not alvo_dono and alvo_flags and alvo_serial ~= "") then
				healing_cache[alvo_serial] = jogador_alvo
			end
		end

		este_jogador.last_event = _tempo

		local t = last_events_cache[alvo_name]

		if(not t) then
			t = _current_combat:CreateLastEventsTable(alvo_name)
		end

		local i = t.n

		local this_event = t[i]

		this_event[1] = false --> true if this is a damage || false for healing
		this_event[2] = spellid --> spellid || false if this is a battle ress line
		this_event[3] = amount --> amount of damage or healing
		this_event[4] = time --> parser time
		this_event[5] = _UnitHealth(alvo_name) --> current unit heal
		this_event[6] = who_name --> source name
		this_event[7] = is_shield
		this_event[8] = absorbed
		this_event[13] = overhealing --> overheal part of this heal

		i = i + 1

		if(i == _death_event_amt+1) then
			t.n = 1
		else
			t.n = i
		end

		local spell = este_jogador.spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.spells:PegaHabilidade(spellid, true, token)
			spell.neutral = true
		end

		--> the arithmetic below adds all three unconditionally
		amount = amount or 0
		absorbed = absorbed or 0

		if alvo_name and _UnitHealthMax(alvo_name)~=100 then
			local HealthMissing = _UnitHealthMax(alvo_name)-_UnitHealth(alvo_name)
			if HealthMissing<amount then
				overhealing=amount-HealthMissing
			else
				overhealing=0
			end
		elseif overhealing == nil then
			overhealing=0
		end

		return spell_heal_func(spell, alvo_serial, alvo_name, alvo_flags, absorbed + amount - overhealing, who_name, absorbed, critical, overhealing, nil)
	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> BUFFS & DEBUFFS 	search key: ~buff ~aura ~shield								|
-----------------------------------------------------------------------------------------------------------------------------------------

	function parser:buff(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, tipo, amount, arg1, arg2, arg3)

	--> search key: ~debuffowner
	--> Resolve the real owner before Details rewrites who_name into the
	--> "[*] <spell>" placeholder below: once that happens the true caster is
	--> unrecoverable. The aura itself never carries a source on 2.4.3, so the
	--> cast that just landed this spell on this target is the only witness.
		local paired_serial, paired_name, paired_flags

		if(tipo == "DEBUFF" and alvo_serial and alvo_serial ~= "") then
			--> diagnostics: record the aura side of the pairing, see DumpDebuffOwnerState
			recent_debuff_auras[debuff_cast_key(alvo_serial, spellid)] = {
				time = time,
				spellname = spellname,
			}
			recent_auras_written = recent_auras_written + 1
			if(recent_auras_written >= CAST_SWEEP_EVERY) then
				recent_auras_written = 0
				for key, aura in pairs(recent_debuff_auras) do
					if(time - aura.time > CAST_TO_AURA_WINDOW * 10) then
						recent_debuff_auras[key] = nil
					end
				end
			end

			local cast = recent_casts[debuff_cast_key(alvo_serial, spellid)]
			local owner_serial, owner_name, owner_flags

			--> A cast naming this very spell is the strongest evidence, so it is
			--> tried first. Failing that, the last cast aimed at this target wins:
			--> the debuff may simply have a different name from the ability that
			--> applied it (Devastate -> Sunder Armor), and whoever was casting at
			--> the target is the one who put it there.
			--> That fallback is a guess, and it is tracked as one: it may name an
			--> owner nobody else can, but it must never take a debuff away from
			--> someone the evidence actually pointed at. Hunter's Mark is the case
			--> in point - it is hidden from the combat log, so no cast ever names
			--> it, and with two hunters on the target the guess would hand the
			--> aura back and forth on every re-seen event.
			local owner_is_guess = false

			--> ~procowner: a proc debuff takes its owner from the crit that caused it and
			--> is never handed to whoever happened to be casting at the target
			local proc_class = _detalhes.GetProcDebuffClass(spellname)
			if(proc_class) then
				local crits = _detalhes.recent_class_crits[alvo_serial]
				local crit = crits and crits[proc_class]
				cast = (crit and crit.time and (time - crit.time) <= 1.5) and crit or false
			end

			if(not proc_class and not (cast and (time - cast.time) <= CAST_TO_AURA_WINDOW)) then
				local byTargetCast = recent_target_casts[alvo_serial]
				if(byTargetCast and (time - byTargetCast.time) <= CAST_TO_AURA_WINDOW) then
					cast = byTargetCast
					owner_is_guess = true
				end
			end

			if(cast and (time - cast.time) <= CAST_TO_AURA_WINDOW) then
				owner_serial, owner_name, owner_flags = cast.serial, cast.name, cast.flags
				paired_serial, paired_name, paired_flags = cast.serial, cast.name, cast.flags
			elseif(who_name and who_serial and who_serial ~= NULL_GUID and who_serial ~= "") then
				owner_serial, owner_name, owner_flags = who_serial, who_name, who_flags
				owner_is_guess = false
			end

			if(owner_name) then
				local byTarget = debuff_open_intervals[alvo_serial]
				if(not byTarget) then
					byTarget = {}
					debuff_open_intervals[alvo_serial] = byTarget
				end
				local interval = byTarget[spellid]

				--> Re-applying a debuff that is already up must not restart the
				--> interval: a stacking debuff (Sunder Armor) is applied over and
				--> over by design, and overwriting it would throw away everything
				--> held so far. Only the application count moves.
				if(interval and interval.name == owner_name) then
					--> a re-seen aura is not a re-application, see REAPPLY_DEBOUNCE
					if(time - (interval.last_applied or interval.started) >= REAPPLY_DEBOUNCE) then
						interval.applications = (interval.applications or 1) + 1
						interval.last_applied = time
					end
				elseif(interval and owner_is_guess) then
					--> somebody else was cast at this target, which says nothing
					--> about who owns a debuff that is already up: leave it alone
					--> rather than passing it around on every re-seen event
				else
					--> a different player took the debuff over: bank what the
					--> previous owner held before handing it on
					if(interval) then
						bank_debuff_interval(interval, spellid, time, spellname)
					end

					byTarget[spellid] = {
						serial = owner_serial,
						name = owner_name,
						flags = owner_flags,
						started = time,
						spellname = spellname,
						applications = 1,
						--> a guessed owner may be overruled by a cast that arrives
						--> after the aura, see the retro pairing in parser:spellcast
						guess = owner_is_guess or nil,
					}
				end
			end
		end

	--> Reclaim events the core sends with no source. Spells flagged
	--> SPELL_ATTR_HIDE_IN_COMBAT_LOG (0x4000000) - Hunter's Mark among them -
	--> arrive with a zeroed GUID and no caster name, which would otherwise file
	--> them under a phantom "[*] <spell>" actor below.
	--> The cast that landed the aura names the real owner, so it wins: that is
	--> what makes other people's debuffs land on them instead of being dropped.
	--> Only when no cast was witnessed does the spellbook guess apply, and even
	--> then it must stay the local player's own spell.
		if(not who_name or who_serial == NULL_GUID) then
			if(paired_name) then
				who_serial, who_name, who_flags = paired_serial, paired_name, paired_flags or 0x00000417
			elseif(knows_spell(spellname)) then
				who_serial = _UnitGUID("player")
				who_name = _detalhes.playername or _GetUnitName("player", true)
				who_flags = 0x00000417
			end
		end

	--> not yet well know about unnamed buff casters
		if(not alvo_name) then
			alvo_name = "[*] Unknown shield target"

		elseif(not who_name) then
			--> no actor name, use spell name instead
			who_name = "[*] " .. spellname
			who_flags = 0xa48
			who_serial = ""
		end

	------------------------------------------------------------------------------------------------
	--> spell reflection
		if reflection_spellid[spellid] then
			--> this is a spell reflect aura
			--> we save the info on who received this aura and from whom
			--> this will be used to credit this spell as the one doing the damage
			reflection_auras[alvo_serial] = {
				who_serial = who_serial,
				who_name = who_name,
				who_flags = who_flags,
				spellid = spellid,
				spellname = spellname,
				spelltype = spellschool,
			}
		end
	------------------------------------------------------------------------------------------------
	--> handle shields

	------------------------------------------------------------------------------------------------
		--> healing done absorbs
		-- this needs to be outside buff / debuffs for boss mechanics which absorb damage.
		if(absorb_spell_list[spellid]) then
			escudo[alvo_name] = escudo[alvo_name] or {}

			-- create absorb data
			local absorb = {}
			absorb.timestamp = time
			absorb.name = who_name
			absorb.serial = who_serial
			absorb.flags = who_flags
			absorb.spellid = spellid
			absorb.spellname = spellname
			-- insert absorb at the end of the absorb stack
			_table_insert(escudo[alvo_name], absorb)
			_table_sort(escudo[alvo_name], AbsorbAuraOrderPred)
		end

		if(tipo == "BUFF") then
			------------------------------------------------------------------------------------------------
			--> ~spectralbuff
			--> Faction-swap marking, the BUFF half of the pair at ~friendlyfire.
			--> Spectral Realm (44852 force reaction / 46021 phase+invisibility)
			--> carries no negative attribute and applies only positive-classified
			--> auras, so the core sends it as a BUFF application. The matching
			--> mark below in the DEBUFF branch therefore never ran and
			--> bitfield_swap_cache stayed empty for the whole fight, which left
			--> the friendly-fire gate unable to tell that the Spectral Blast
			--> caster is phased out. Marked here as well, before the
			--> _recording_buffs_and_debuffs / _in_combat gates, because the
			--> swap state is needed for damage attribution even when aura
			--> uptime recording is switched off.
			if((bitfield_debuffs[spellname] or bitfield_debuffs[spellid]) and alvo_serial) then
				bitfield_swap_cache[alvo_serial] = true
			end

			------------------------------------------------------------------------------------------------
			--> buff uptime

			if(spellid == 27827) then --> spirit of redemption(holy priest)
				parser:dead("UNIT_DIED", time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags)
				--> the aura carries no source on 2.4.3, the priest is the one wearing it
				ignore_death[alvo_name] = true
				return
			end

			--> search key: ~buffuptime
			--> On 2.4.3 a buff application carries no caster (the core tells only the
			--> caster himself who owns an aura) and UnitBuff returns neither caster nor
			--> spellid. So buff uptime answers "which buffs did this player have and
			--> for how long", credited to the wearer, whoever cast it - totems and
			--> other people's buffs included. The name -> spellid map below is the only
			--> way the pull scan (CatchRaidBuffUptime) can turn UnitBuff names into
			--> ids, hence it is fed out of combat as well.
			if(spellname and spellid) then
				_detalhes.buff_spellid_cache[spellname] = spellid
			end

			--> ~pullbuffs: a flask or food taken during the fight (after a battle res) counts too
			if(_in_combat and spellname and raid_members_cache[alvo_serial] and DetailsFramework.GetPullBuffCategory) then
				local pull_category = DetailsFramework.GetPullBuffCategory(spellname)
				if(pull_category) then
					parser:add_pull_buff(alvo_serial, alvo_name, alvo_flags, pull_category, spellname)
				end
			end

			if(_recording_buffs_and_debuffs) then
				if(_in_combat and raid_members_cache[alvo_serial]) then --> see ~buffuptime
					--> call record buffs uptime
					parser:add_buff_uptime(token, time, alvo_serial, alvo_name, alvo_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "BUFF_UPTIME_IN")

				elseif(container_pets[who_serial] and container_pets[who_serial][2] == alvo_serial) then
					--um pet colocando uma aura do dono
					parser:add_buff_uptime(token, time, alvo_serial, alvo_name, alvo_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "BUFF_UPTIME_IN")
				end
			end

	------------------------------------------------------------------------------------------------
	--> recording debuffs applied by player

		elseif(tipo == "DEBUFF") then
		------------------------------------------------------------------------------------------------
		--> spell reflection
			if who_serial == alvo_serial and not reflection_ignore[spellid] then
				--> self-inflicted debuff that could've been reflected
				--> just saving it as a boolean to check for reflections
				reflection_debuffs[who_serial] = reflection_debuffs[who_serial] or {}
				reflection_debuffs[who_serial][spellid] = true
			end

			--> Remember who applied this debuff, even out of combat. UnitDebuff on
			--> 2.4.3 returns only name/rank/icon/count/type - no caster and no
			--> spellid - so a debuff already up at the pull cannot be attributed
			--> from the API alone. The combat log is the only source for that, and
			--> it does report the application; it is just dropped by the in-combat
			--> gate below. Keeping it here is what makes a pre-applied Hunter's
			--> Mark countable when the fight starts.
			--> the raid cache is only rebuilt when a fight starts, so out of combat
			--> it is empty and even our own GUID is not in it yet. A pre-pull
			--> debuff is exactly the case this cache exists for, so recognise the
			--> local player directly instead of trusting the cache alone.
			if((raid_members_cache[who_serial] or who_serial == _UnitGUID("player")) and alvo_name) then
				local byTarget = debuff_caster_cache[alvo_name]
				if(not byTarget) then
					byTarget = {}
					debuff_caster_cache[alvo_name] = byTarget
				end
				byTarget[spellname] = {who_serial, who_name, who_flags, spellid}
			end

			if(_in_combat) then

			------------------------------------------------------------------------------------------------
			--> buff uptime
				if(_recording_buffs_and_debuffs) then

					if(cc_spell_list[spellid]) then
						parser:add_cc_done(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)
					end

					if((bitfield_debuffs[spellname] or bitfield_debuffs[spellid]) and raid_members_cache[alvo_serial]) then
						bitfield_swap_cache[alvo_serial] = true
					end

					if(raid_members_cache[who_serial]) then
						--> call record debuffs uptime
						parser:add_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "DEBUFF_UPTIME_IN")

					elseif(raid_members_cache[alvo_serial] and not raid_members_cache[who_serial]) then --> alvo � da raide e who � alguem de fora da raide
						parser:add_bad_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, "DEBUFF_UPTIME_IN")
					end
				end

				if(_recording_ability_with_buffs) then
					if(who_name == _detalhes.playername) then

						--> record debuff uptime
						local SoloDebuffUptime = _current_combat.SoloDebuffUptime
						if(not SoloDebuffUptime) then
							SoloDebuffUptime = {}
							_current_combat.SoloDebuffUptime = SoloDebuffUptime
						end

						local ThisDebuff = SoloDebuffUptime[spellid]

						if(not ThisDebuff) then
							ThisDebuff = {name = spellname, duration = 0, start = _tempo, castedAmt = 1, refreshAmt = 0, droppedAmt = 0, Active = true}
							SoloDebuffUptime[spellid] = ThisDebuff
						else
							ThisDebuff.castedAmt = ThisDebuff.castedAmt + 1
							ThisDebuff.start = _tempo
							ThisDebuff.Active = true
						end

						--> record debuff spell and attack power
						local SoloDebuffPower = _current_combat.SoloDebuffPower
						if(not SoloDebuffPower) then
							SoloDebuffPower = {}
							_current_combat.SoloDebuffPower = SoloDebuffPower
						end

						local ThisDebuff = SoloDebuffPower[spellid]
						if(not ThisDebuff) then
							ThisDebuff = {}
							SoloDebuffPower[spellid] = ThisDebuff
						end

						local ThisDebuffOnTarget = ThisDebuff[alvo_serial]

						local base, posBuff, negBuff = UnitAttackPower("player")
						local AttackPower = base+posBuff+negBuff
						local base, posBuff, negBuff = UnitRangedAttackPower("player")
						local RangedAttackPower = base+posBuff+negBuff
						local SpellPower = GetSpellBonusDamage(3)

						--> record buffs active on player when the debuff was applied
						local BuffsOn = {}
						for BuffName, BuffTable in _pairs(_detalhes.Buffs.BuffsTable) do
							if(BuffTable.active) then
								BuffsOn[#BuffsOn+1] = BuffName
							end
						end

						if(not ThisDebuffOnTarget) then --> apply
							ThisDebuff[alvo_serial] = {power = math.max(AttackPower, RangedAttackPower, SpellPower), onTarget = true, buffs = BuffsOn}
						else --> re applying
							ThisDebuff[alvo_serial].power = math.max(AttackPower, RangedAttackPower, SpellPower)
							ThisDebuff[alvo_serial].buffs = BuffsOn
							ThisDebuff[alvo_serial].onTarget = true
						end

						--> send event for plugins
						_detalhes:SendEvent("BUFF_UPDATE_DEBUFFPOWER")

					end
				end
			end
		end
	end

	-- ~crowd control ~ccdone
	function parser:add_cc_done(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors

		--> main actor
		local este_jogador, meu_dono = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				misc_cache[who_name] = este_jogador
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.cc_done) then
			este_jogador.cc_done = _detalhes:GetOrderNumber()
			este_jogador.cc_done_spells = container_habilidades:NovoContainer(container_misc)
			este_jogador.cc_done_targets = {}
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> update last event
		este_jogador.last_event = _tempo

		--> add amount
		este_jogador.cc_done = este_jogador.cc_done + 1
		este_jogador.cc_done_targets[alvo_name] =(este_jogador.cc_done_targets[alvo_name] or 0) + 1

		--> actor spells table
		local spell = este_jogador.cc_done_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.cc_done_spells:PegaHabilidade(spellid, true)
		end

		spell.targets[alvo_name] =(spell.targets[alvo_name] or 0) + 1
		spell.counter = spell.counter + 1

		--> add the crowd control for the pet owner
		if(meu_dono) then

			if(not meu_dono.cc_done) then
				meu_dono.cc_done = _detalhes:GetOrderNumber()
				meu_dono.cc_done_spells = container_habilidades:NovoContainer(container_misc)
				meu_dono.cc_done_targets = {}
			end

			--> add amount
			meu_dono.cc_done = meu_dono.cc_done + 1
			meu_dono.cc_done_targets[alvo_name] =(meu_dono.cc_done_targets[alvo_name] or 0) + 1

			--> actor spells table
			local spell = meu_dono.cc_done_spells._ActorTable[spellid]
			if(not spell) then
				spell = meu_dono.cc_done_spells:PegaHabilidade(spellid, true)
			end

			spell.targets[alvo_name] =(spell.targets[alvo_name] or 0) + 1
			spell.counter = spell.counter + 1
		end

		--> verifica a classe
		if(who_flags and _bit_band(who_flags, OBJECT_TYPE_PLAYER) ~= 0) then
			if(este_jogador.classe == "UNKNOW" or este_jogador.classe == "UNGROUPPLAYER") then
				local damager_object = damage_cache[who_serial]
				if(damager_object and(damager_object.classe ~= "UNKNOW" and damager_object.classe ~= "UNGROUPPLAYER")) then
					este_jogador.classe = damager_object.classe
				else
					local healing_object = healing_cache[who_serial]
					if(healing_object and(healing_object.classe ~= "UNKNOW" and healing_object.classe ~= "UNGROUPPLAYER")) then
						este_jogador.classe = healing_object.classe
					end
				end
			end
		end
	end

	function parser:buff_refresh(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, tipo, amount)

	------------------------------------------------------------------------------------------------
	--> handle shields
	------------------------------------------------------------------------------------------------
		--> healing done(shields)
		-- this needs to be outside buff / debuffs for boss mechanics which absorb damage.
		if(absorb_spell_list[spellid]) then
			escudo[alvo_name] = escudo[alvo_name] or {}

			-- refresh absorb if it's already applied by this player
			local found = false
			for _, applied_absorb in ipairs(escudo[alvo_name]) do

				if applied_absorb.spellid == spellid and applied_absorb.serial == who_serial then
					applied_absorb.timestamp = time
					found = true
					break
				end
			end

			-- create absorb data (this absorb was probably caused out of combat)
			if not found then
				local absorb = {}
				absorb.timestamp = time
				absorb.name = who_name
				absorb.serial = who_serial
				absorb.flags = who_flags
				absorb.spellid = spellid
				absorb.spellname = spellname
				-- insert absorb at the end of the absorb stack
				_table_insert(escudo[alvo_name], absorb)
				_table_sort(escudo[alvo_name], AbsorbAuraOrderPred)
			end
		end

		if (tipo == "BUFF") then

			------------------------------------------------------------------------------------------------
			--> buff uptime
				if(_recording_buffs_and_debuffs) then
					if(_in_combat and raid_members_cache[alvo_serial]) then --> see ~buffuptime
						--> call record buffs uptime
						parser:add_buff_uptime(token, time, alvo_serial, alvo_name, alvo_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "BUFF_UPTIME_REFRESH")
					elseif(container_pets[who_serial] and container_pets[who_serial][2] == alvo_serial) then
						--um pet colocando uma aura do dono
						parser:add_buff_uptime(token, time, alvo_serial, alvo_name, alvo_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "BUFF_UPTIME_REFRESH")
					end
				end


			------------------------------------------------------------------------------------------------
			--> recording buffs

				if(_recording_self_buffs) then
					if(who_name == _detalhes.playername or alvo_name == _detalhes.playername) then --> foi colocado pelo player

						local bufftable = _detalhes.Buffs.BuffsTable[spellname]
						if(bufftable) then
							return bufftable:UpdateBuff("refresh")
						else
							return false
						end
					end
				end

	------------------------------------------------------------------------------------------------
	--> recording debuffs applied by player

		elseif(tipo == "DEBUFF") then
		--print("debuff - ", token, spellname)

		--> search key: ~debuffowner
		--> Same source recovery as on apply. It matters more here than anywhere:
		--> a stacking debuff is applied once and refreshed from then on, so if
		--> only the refreshes are witnessed - the opening cast fell outside the
		--> pairing window, or landed before the pull - this is the sole chance to
		--> learn who owns it. Without it every gate below sees a null GUID and
		--> another player's Sunder Armor is dropped on the floor.
			if(alvo_serial and alvo_serial ~= "") then
				local recovered_serial, recovered_name, recovered_flags

				if(not who_name or who_serial == NULL_GUID) then
					local cast = recent_casts[debuff_cast_key(alvo_serial, spellid)]
					local byTarget = debuff_open_intervals[alvo_serial]
					local interval = byTarget and byTarget[spellid]

					if(cast and (time - cast.time) <= CAST_TO_AURA_WINDOW) then
						--> a cast naming this very spell settles it
						recovered_serial, recovered_name, recovered_flags = cast.serial, cast.name, cast.flags
					elseif(interval and interval.name) then
						--> the debuff is already up and its owner is known: whoever
						--> else happens to be casting at the target does not take it
						--> over, or a hidden spell like Hunter's Mark would change
						--> hands on every event
						recovered_serial, recovered_name, recovered_flags = interval.serial, interval.name, interval.flags
					else
						--> nothing else to go on: the ability that applied the debuff
						--> need not share its name (Devastate -> Sunder Armor), so
						--> the last cast aimed at this target is the best guess
						local byTargetCast = recent_target_casts[alvo_serial]
						local proc_class = _detalhes.GetProcDebuffClass(spellname)
						if(proc_class) then
							--> ~procowner
							local crits = _detalhes.recent_class_crits[alvo_serial]
							local crit = crits and crits[proc_class]
							if(crit and crit.time and (time - crit.time) <= 1.5) then
								recovered_serial, recovered_name, recovered_flags = crit.serial, crit.name, crit.flags
							end
						elseif(byTargetCast and (time - byTargetCast.time) <= CAST_TO_AURA_WINDOW) then
							recovered_serial, recovered_name, recovered_flags = byTargetCast.serial, byTargetCast.name, byTargetCast.flags
						end
					end

					if(recovered_name) then
						who_serial, who_name, who_flags = recovered_serial, recovered_name, recovered_flags or 0x00000417
					elseif(knows_spell(spellname)) then
						who_serial = _UnitGUID("player")
						who_name = _detalhes.playername or _GetUnitName("player", true)
						who_flags = 0x00000417
					end
				end

				--> A debuff whose application was never seen has no open interval,
				--> so its uptime would never be credited to anyone. Open one now.
				if(who_name and who_serial and who_serial ~= NULL_GUID and who_serial ~= "") then
					local byTarget = debuff_open_intervals[alvo_serial]
					if(not byTarget) then
						byTarget = {}
						debuff_open_intervals[alvo_serial] = byTarget
					end

					local interval = byTarget[spellid]

					if(not interval) then
						byTarget[spellid] = {
							serial = who_serial,
							name = who_name,
							flags = who_flags,
							started = time,
							spellname = spellname,
							applications = 1,
						}
					elseif(interval.name == who_name) then
						--> a refresh is an application too: this is what makes five
						--> stacks of Sunder Armor read as five, not as one. The
						--> debounce keeps a re-seen aura from inflating that.
						if(time - (interval.last_applied or interval.started) >= REAPPLY_DEBOUNCE) then
							interval.applications = (interval.applications or 1) + 1
							interval.last_applied = time
						end
					else
						--> somebody else refreshed it, so the debuff changed hands
						bank_debuff_interval(interval, spellid, time, spellname)
						byTarget[spellid] = {
							serial = who_serial,
							name = who_name,
							flags = who_flags,
							started = time,
							spellname = spellname,
							applications = 1,
						}
					end
				end
			end

			--> A stacking debuff (Sunder Armor, Expose Armor) is applied once and
			--> then only refreshed, so the cache has to be fed here too - the
			--> opening APPLIED may well have happened before the pull.
			if((raid_members_cache[who_serial] or who_serial == _UnitGUID("player")) and alvo_name) then
				local byTarget = debuff_caster_cache[alvo_name]
				if(not byTarget) then
					byTarget = {}
					debuff_caster_cache[alvo_name] = byTarget
				end
				byTarget[spellname] = {who_serial, who_name, who_flags, spellid}
			end

			if(_in_combat) then
			------------------------------------------------------------------------------------------------
			--> buff uptime
				if(_recording_buffs_and_debuffs) then
					if(raid_members_cache[who_serial]) then
						--> call record debuffs uptime
						parser:add_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "DEBUFF_UPTIME_REFRESH")
					elseif(raid_members_cache[alvo_serial] and not raid_members_cache[who_serial]) then --> alvo � da raide e o caster � inimigo
						parser:add_bad_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, "DEBUFF_UPTIME_REFRESH", amount)
					end
				end

				if(_recording_ability_with_buffs) then
					if(who_name == _detalhes.playername) then

						--> record debuff uptime
						local SoloDebuffUptime = _current_combat.SoloDebuffUptime
						if(SoloDebuffUptime) then
							local ThisDebuff = SoloDebuffUptime[spellid]
							if(ThisDebuff and ThisDebuff.Active) then
								ThisDebuff.refreshAmt = ThisDebuff.refreshAmt + 1
								ThisDebuff.duration = ThisDebuff.duration +(_tempo - ThisDebuff.start)
								ThisDebuff.start = _tempo

								--> send event for plugins
								_detalhes:SendEvent("BUFF_UPDATE_DEBUFFPOWER")
							end
						end

						--> record debuff spell and attack power
						local SoloDebuffPower = _current_combat.SoloDebuffPower
						if(SoloDebuffPower) then
							local ThisDebuff = SoloDebuffPower[spellid]
							if(ThisDebuff) then
								local ThisDebuffOnTarget = ThisDebuff[alvo_serial]
								if(ThisDebuffOnTarget) then
									local base, posBuff, negBuff = UnitAttackPower("player")
									local AttackPower = base+posBuff+negBuff
									local base, posBuff, negBuff = UnitRangedAttackPower("player")
									local RangedAttackPower = base+posBuff+negBuff
									local SpellPower = GetSpellBonusDamage(3)

									local BuffsOn = {}
									for BuffName, BuffTable in _pairs(_detalhes.Buffs.BuffsTable) do
										if(BuffTable.active) then
											BuffsOn[#BuffsOn+1] = BuffName
										end
									end

									ThisDebuff[alvo_serial].power = math.max(AttackPower, RangedAttackPower, SpellPower)
									ThisDebuff[alvo_serial].buffs = BuffsOn

									--> send event for plugins
									_detalhes:SendEvent("BUFF_UPDATE_DEBUFFPOWER")
								end
							end
						end

					end
				end
			end
		end
	end

	function parser:unbuff_shield(alvo_name, who_serial, spellid)
		escudo[alvo_name] = escudo[alvo_name] or {}
		local index
		for i, applied_absorb in ipairs(escudo[alvo_name]) do
			if applied_absorb.serial == who_serial and applied_absorb.spellid == spellid then
				index = i
				break
			end
		end

		if index then
			_table_remove(escudo[alvo_name], index)
			_table_sort(escudo[alvo_name], AbsorbAuraOrderPred)
		end
	end

	function parser:unbuff(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, tipo, amount)

	------------------------------------------------------------------------------------------------
	--> handle shields
	------------------------------------------------------------------------------------------------
		--> healing done(shields)
		-- this needs to be outside buff / debuffs for boss mechanics which absorb damage.
		if absorb_spell_list[spellid] then
			escudo[alvo_name] = escudo[alvo_name] or {}
			-- locate buff
			for _, applied_absorb in ipairs(escudo[alvo_name]) do
				if applied_absorb.serial == who_serial and applied_absorb.spellid == spellid then
					-- schedule removal of shield buff since absorbed damage is sent after unbuff is called.
					C_Timer.After(0.1, function() parser:unbuff_shield(alvo_name, who_serial, spellid) end)
					break
				end
			end
		end

		if(tipo == "BUFF") then

			------------------------------------------------------------------------------------------------
			--> ~spectralbuff
			--> clears the mark set on aura application; mirrors the DEBUFF-side
			--> clear further down. Without this a player who left the Spectral
			--> Realm would stay flagged as phased for the rest of the fight.
			if((bitfield_debuffs[spellname] or bitfield_debuffs[spellid]) and alvo_serial) then
				bitfield_swap_cache[alvo_serial] = nil
			end

			------------------------------------------------------------------------------------------------
			--> buff uptime
				if(_recording_buffs_and_debuffs) then
					if(_in_combat and raid_members_cache[alvo_serial]) then --> see ~buffuptime
						--> call record buffs uptime
						parser:add_buff_uptime(token, time, alvo_serial, alvo_name, alvo_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "BUFF_UPTIME_OUT")
					elseif(container_pets[who_serial] and container_pets[who_serial][2] == alvo_serial) then
						--um pet colocando uma aura do dono
						parser:add_buff_uptime(token, time, alvo_serial, alvo_name, alvo_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "BUFF_UPTIME_OUT")
					end
				end
			------------------------------------------------------------------------------------------------
			--> recording buffs
				if(_recording_self_buffs) then
					if(who_name == _detalhes.playername or alvo_name == _detalhes.playername) then --> foi colocado pelo player

						local bufftable = _detalhes.Buffs.BuffsTable[spellname]
						if(bufftable) then
							return bufftable:UpdateBuff("remove")
						else
							return false
						end
					end
				end

	------------------------------------------------------------------------------------------------
	--> recording debuffs applied by player
		elseif(tipo == "DEBUFF") then
		------------------------------------------------------------------------------------------------
		--> spell reflection
			if reflection_dispels[alvo_serial] and reflection_dispels[alvo_serial][spellid] then
				--> debuff was dispelled by a reflecting dispel and could've been reflected
				--> save the data about whom dispelled who and the spell that was dispelled
				local reflection = reflection_dispels[alvo_serial][spellid]
				reflection_events[who_serial] = reflection_events[who_serial] or {}
				reflection_events[who_serial][spellid] = {
					who_serial = reflection.who_serial,
					who_name = reflection.who_name,
					who_flags = reflection.who_flags,
					spellid = reflection.spellid,
					spellname = reflection.spellname,
					spelltype = reflection.spelltype,
					time = time,
				}
				reflection_dispels[alvo_serial][spellid] = nil
				if next(reflection_dispels[alvo_serial]) == nil then
					--suggestion on how to make this better?
					reflection_dispels[alvo_serial] = nil
				end
			end

		------------------------------------------------------------------------------------------------
		--> spell reflection
			if reflection_debuffs[who_serial] and reflection_debuffs[who_serial][spellid] then
				--> self-inflicted debuff was removed, so we just clear this data
				reflection_debuffs[who_serial][spellid] = nil
				if next(reflection_debuffs[who_serial]) == nil then
					--> better way of doing this? accepting suggestions
					reflection_debuffs[who_serial] = nil
				end
			end

			--> the debuff is gone, so drop it from the caster cache as well
			if(alvo_name and debuff_caster_cache[alvo_name]) then
				debuff_caster_cache[alvo_name][spellname] = nil
			end

		--> Mirror of the source recovery done on apply: a removal for a hidden
		--> spell carries no caster either. Remember whether the source was
		--> missing, because the open interval below is the better witness and
		--> must be allowed to overrule the spellbook guess made here.
			local source_was_missing = (not who_name or who_serial == NULL_GUID)

			if(source_was_missing and knows_spell(spellname)) then
				who_serial = _UnitGUID("player")
				who_name = _detalhes.playername or _GetUnitName("player", true)
				who_flags = 0x00000417
			end

			--> search key: ~debuffowner
			--> close the interval opened when this debuff landed and bank the
			--> time against whoever cast it
			if(alvo_serial and debuff_open_intervals[alvo_serial]) then
				local interval = debuff_open_intervals[alvo_serial][spellid]
				if(interval) then
					debuff_open_intervals[alvo_serial][spellid] = nil

					--> The removal carries no source either, so the uptime below
					--> would close against the wrong actor and leave the real one
					--> running until the fight ended. The interval knows who
					--> opened it, which beats the spellbook guess above.
					if(source_was_missing and interval.name) then
						who_serial, who_name, who_flags = interval.serial, interval.name, interval.flags or 0x00000417
					end

					bank_debuff_interval(interval, spellid, time, spellname)
				end
			end

			if(_in_combat) then
			------------------------------------------------------------------------------------------------
			--> buff uptime
				if(_recording_buffs_and_debuffs) then
					if(raid_members_cache[who_serial]) then
						--> call record debuffs uptime
						parser:add_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, "DEBUFF_UPTIME_OUT")
					elseif(raid_members_cache[alvo_serial] and not raid_members_cache[who_serial]) then --> alvo � da raide e o caster � inimigo
						parser:add_bad_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, "DEBUFF_UPTIME_OUT")
					end
				end

				if((bitfield_debuffs[spellname] or bitfield_debuffs[spellid]) and alvo_serial) then
					bitfield_swap_cache[alvo_serial] = nil
				end

				if(_recording_ability_with_buffs) then

					if(who_name == _detalhes.playername) then

						--> record debuff uptime
						local SoloDebuffUptime = _current_combat.SoloDebuffUptime
						local sendevent = false
						if(SoloDebuffUptime) then
							local ThisDebuff = SoloDebuffUptime[spellid]
							if(ThisDebuff and ThisDebuff.Active) then
								ThisDebuff.duration = ThisDebuff.duration +(_tempo - ThisDebuff.start)
								ThisDebuff.droppedAmt = ThisDebuff.droppedAmt + 1
								ThisDebuff.start = nil
								ThisDebuff.Active = false
								sendevent = true
							end
						end

						--> record debuff spell and attack power
						local SoloDebuffPower = _current_combat.SoloDebuffPower
						if(SoloDebuffPower) then
							local ThisDebuff = SoloDebuffPower[spellid]
							if(ThisDebuff) then
								ThisDebuff[alvo_serial] = nil
								sendevent = true
							end
						end

						if(sendevent) then
							_detalhes:SendEvent("BUFF_UPDATE_DEBUFFPOWER")
						end
					end
				end
			end
		end
	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> MISC 	search key: ~buffuptime ~buffsuptime									|
-----------------------------------------------------------------------------------------------------------------------------------------

	function parser:add_bad_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spellschool, in_out, stack_amount)

		if(not alvo_name) then
			--> no target name, just quit
			return
		elseif(not who_name) then
			--> no actor name, use spell name instead
			who_name = "[*] "..spellname
		end

		------------------------------------------------------------------------------------------------
		--> get actors
			--> nome do debuff ser� usado para armazenar o nome do ator
			local este_jogador = misc_cache[spellname]
			if(not este_jogador) then --> pode ser um desconhecido ou um pet
				este_jogador = _current_misc_container:PegarCombatente(who_serial, spellname, who_flags, true)
				misc_cache[spellname] = este_jogador
			end

		------------------------------------------------------------------------------------------------
		--> build containers on the fly

			if(not este_jogador.debuff_uptime) then
				este_jogador.boss_debuff = true
				este_jogador.damage_twin = who_name
				este_jogador.spellschool = spellschool
				este_jogador.damage_spellid = spellid
				este_jogador.debuff_uptime = 0
				este_jogador.debuff_uptime_spells = container_habilidades:NovoContainer(container_misc)
				este_jogador.debuff_uptime_targets = {}
			end

		------------------------------------------------------------------------------------------------
		--> add amount

			--> update last event
			este_jogador.last_event = _tempo

			--> actor target
			local este_alvo = este_jogador.debuff_uptime_targets[alvo_name]
			if(not este_alvo) then
				este_alvo = _detalhes.atributo_misc:CreateBuffTargetObject()
				este_jogador.debuff_uptime_targets[alvo_name] = este_alvo
			end

			if(in_out == "DEBUFF_UPTIME_IN") then
				este_alvo.actived = true
				este_alvo.activedamt = este_alvo.activedamt + 1
				if(este_alvo.actived_at and este_alvo.actived) then
					este_alvo.uptime = este_alvo.uptime + _tempo - este_alvo.actived_at
					este_jogador.debuff_uptime = este_jogador.debuff_uptime + _tempo - este_alvo.actived_at
				end
				este_alvo.actived_at = _tempo

				--death log
					--> record death log
					local t = last_events_cache[alvo_name]

					if(not t) then
						t = _current_combat:CreateLastEventsTable(alvo_name)
					end

					local i = t.n

					local this_event = t[i]

					if(not this_event) then
						return print("Parser Event Error -> Set to 16 DeathLogs and /reload", i, _death_event_amt)
					end

					--print("DebuffIN", ">", "Added to the DeathLog")

					this_event[1] = 4 --> 4 = debuff aplication
					this_event[2] = spellid --> spellid
					this_event[3] = 1
					this_event[4] = time --> parser time
					this_event[5] = _UnitHealth(alvo_name) --> current unit heal
					this_event[6] = who_name --> source name
					this_event[7] = false
					this_event[8] = false
					this_event[9] = false
					this_event[10] = false

					i = i + 1

					if(i == _death_event_amt+1) then
						t.n = 1
					else
						t.n = i
					end

			elseif(in_out == "DEBUFF_UPTIME_REFRESH") then
				if(este_alvo.actived_at and este_alvo.actived) then
					este_alvo.uptime = este_alvo.uptime + _tempo - este_alvo.actived_at
					este_jogador.debuff_uptime = este_jogador.debuff_uptime + _tempo - este_alvo.actived_at
				end
				este_alvo.actived_at = _tempo
				este_alvo.actived = true

				--death log

					--local name, rank, texture, count, debuffType, duration, expirationTime, caster, canStealOrPurge, nameplateShowPersonal, spellId = UnitAura(alvo_name, spellname, nil, "HARMFUL")
					--UnitAura("Kastfall", "Gulp Frog Toxin", nil, "HARMFUL")
					--print("Hello World", spellname, name)

					--if(name) then
						--> record death log
						local t = last_events_cache[alvo_name]

						if(not t) then
							t = _current_combat:CreateLastEventsTable(alvo_name)
						end

						local i = t.n

						local this_event = t[i]

						if(not this_event) then
							return print("Parser Event Error -> Set to 16 DeathLogs and /reload", i, _death_event_amt)
						end

						--print("DebuffRefresh", ">", "Added to the DeathLog", stack_amount)

						this_event[1] = 4 --> 4 = debuff aplication
						this_event[2] = spellid --> spellid
						this_event[3] = stack_amount or 1
						this_event[4] = time --> parser time
						this_event[5] = _UnitHealth(alvo_name) --> current unit heal
						this_event[6] = who_name --> source name
						this_event[7] = false
						this_event[8] = false
						this_event[9] = false
						this_event[10] = false

						i = i + 1

						if(i == _death_event_amt+1) then
							t.n = 1
						else
							t.n = i
						end
					--end

			elseif(in_out == "DEBUFF_UPTIME_OUT") then
				if(este_alvo.actived_at and este_alvo.actived) then
					este_alvo.uptime = este_alvo.uptime + _detalhes._tempo - este_alvo.actived_at
					este_jogador.debuff_uptime = este_jogador.debuff_uptime + _tempo - este_alvo.actived_at --> token = actor misc object
				end

				este_alvo.activedamt = este_alvo.activedamt - 1

				if(este_alvo.activedamt == 0) then
					este_alvo.actived = false
					este_alvo.actived_at = nil
				else
					este_alvo.actived_at = _tempo
				end
			end
	end

	-- ~debuff
	function parser:add_debuff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, in_out)
	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors
		local este_jogador = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			misc_cache[who_name] = este_jogador
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.debuff_uptime) then
			este_jogador.debuff_uptime = 0
			este_jogador.debuff_uptime_spells = container_habilidades:NovoContainer(container_misc)
			este_jogador.debuff_uptime_targets = {}
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> update last event
		este_jogador.last_event = _tempo

		--> actor spells table
		local spell = este_jogador.debuff_uptime_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.debuff_uptime_spells:PegaHabilidade(spellid, true, "DEBUFF_UPTIME")
		end
		return spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, este_jogador, "BUFF_OR_DEBUFF", in_out)

	end

	function parser:add_buff_uptime(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, in_out)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors
		local este_jogador = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			misc_cache[who_name] = este_jogador
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.buff_uptime) then
			este_jogador.buff_uptime = 0
			este_jogador.buff_uptime_spells = container_habilidades:NovoContainer(container_misc)
			este_jogador.buff_uptime_targets = {}
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> update last event
		este_jogador.last_event = _tempo

		--> actor spells table
		local spell = este_jogador.buff_uptime_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.buff_uptime_spells:PegaHabilidade(spellid, true, "BUFF_UPTIME")
		end
		return spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, este_jogador, "BUFF_OR_DEBUFF", in_out)

	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> CONSUMABLES	search key: ~potion											|
-----------------------------------------------------------------------------------------------------------------------------------------

	--> Potions and runes are counted per actor in a flat table instead of going
	--> through buff uptime: the instant ones apply no aura at all, and counting
	--> a use is not the same question as measuring how long a buff was up.
	function parser:add_consumable_used(who_serial, who_name, who_flags, spellid)
		if(not who_name) then
			return
		end

		local este_jogador = misc_cache[who_name]
		if(not este_jogador) then
			este_jogador = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			misc_cache[who_name] = este_jogador
		end

		local consumables = este_jogador.consumables_used
		if(not consumables) then
			consumables = {}
			este_jogador.consumables_used = consumables
		end

		consumables[spellid] = (consumables[spellid] or 0) + 1
		return consumables[spellid]
	end

	--> search key: ~pullbuffs
	--> flask / elixirs / food / scrolls a player has in this fight, by aura name;
	--> see functions\consumables.lua. The value is the aura icon when known.
	function parser:add_pull_buff(who_serial, who_name, who_flags, category, auraName, icon)
		if(not who_name or not category or not auraName) then
			return
		end

		local este_jogador = misc_cache[who_name]
		if(not este_jogador) then
			este_jogador = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			misc_cache[who_name] = este_jogador
		end
		if(not este_jogador) then
			return
		end

		local pull_buffs = este_jogador.pull_buffs
		if(not pull_buffs) then
			pull_buffs = {}
			este_jogador.pull_buffs = pull_buffs
		end

		local group = pull_buffs[category]
		if(not group) then
			group = {}
			pull_buffs[category] = group
		end

		if(type(icon) == "string" and icon ~= "") then
			group[auraName] = icon
		elseif(not group[auraName]) then
			group[auraName] = true
		end
	end

	--> A buff potion drunk a moment before the pull is seen twice: once by the
	--> pre-pot aura scan, once by its own cast landing in this segment. The scan
	--> marks what it credited, and the first cast of that same spell is skipped.
	function parser:consumable_already_counted(who_name, spellid)
		if(not who_name) then
			return false
		end

		local credited = prepot_credited[who_name]
		if(credited and credited[spellid]) then
			credited[spellid] = nil
			return true
		end

		return false
	end

	--> A pre-pot is drunk before the pull, so its cast lands in the previous
	--> segment. Buff potions survive into the fight as an aura, so the combat
	--> start scans what is already up and credits it to the new segment.
	function parser:scan_prepot_auras()
		local units = {}

		_table_wipe(prepot_credited)

		if(_IsInRaid()) then
			for i = 1, _GetNumGroupMembers() do
				units[#units+1] = "raid" .. i
			end
		elseif(_IsInGroup()) then
			for i = 1, _GetNumGroupMembers() do
				units[#units+1] = "party" .. i
			end
			units[#units+1] = "player"
		else
			units[#units+1] = "player"
		end

		for _, unit in ipairs(units) do
			local serial = _UnitGUID(unit)
			local name = _GetUnitName(unit, true)

			if(serial and name) then
				for i = 1, 40 do
					--> 2.4.3 UnitAura returns no spellid, so the aura is matched by
					--> name against the potion list resolved through GetSpellInfo.
					local auraName, _, auraIcon = _UnitBuff(unit, i)
					if(not auraName) then
						break
					end

					--> ~pullbuffs: flask, elixirs, food and scrolls the player walked in with
					local pull_category = DetailsFramework.GetPullBuffCategory and DetailsFramework.GetPullBuffCategory(auraName)
					if(pull_category) then
						parser:add_pull_buff(serial, name, 0x00000417, pull_category, auraName, auraIcon)
					end

					local spellid = DetailsFramework.PotionAuraNames[auraName]
					if(spellid) then
						parser:add_consumable_used(serial, name, 0x00000417, spellid)

						local credited = prepot_credited[name]
						if(not credited) then
							credited = {}
							prepot_credited[name] = credited
						end
						credited[spellid] = true
					end
				end
			end
		end
	end

	--> called from control.lua when a new combat starts
	function _detalhes:ScanPrePotAuras()
		return parser:scan_prepot_auras()
	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> TARGET DEBUFF UPTIME	search key: ~targetuptime							|
-----------------------------------------------------------------------------------------------------------------------------------------

	--> This core does not name the caster of a debuff applied by anyone else:
	--> SPELL_AURA_APPLIED arrives with a nil source, and UnitDebuff on 2.4.3
	--> returns no caster either. So a debuff someone else put on the boss can
	--> never be credited to them from the client side.
	--> What can still be answered is the question actually being asked - how long
	--> was the debuff on the target during the fight - by polling the target and
	--> accumulating presence. The rows are keyed by the debuff, not by a player.

	local target_uptime_last_poll = 0

	--> [targetName] = {[spellName] = {uptime = seconds, seen_at = timestamp}}
	local target_debuff_uptime = {}

	--> scratch set of debuff names already credited in the current poll tick,
	--> reused between ticks so a 0.2s timer does not feed the collector
	local poll_seen_debuffs = {}

	--> returns a detached copy: the live table is wiped when the next fight
	--> starts, and the segment has to keep its own numbers
	function _detalhes:GetTargetDebuffUptime()
		local copy = {}
		for targetName, byTarget in pairs(target_debuff_uptime) do
			local targetCopy = {}
			for spellName, entry in pairs(byTarget) do
				targetCopy[spellName] = {uptime = entry.uptime}
			end
			copy[targetName] = targetCopy
		end
		return copy
	end

	--> search key: ~debuffowner
	--> Per-caster debuff uptime, detached like the table above. Any interval
	--> still open is counted up to now, so a debuff that is still ticking when
	--> the fight ends is not silently dropped.
	function _detalhes:GetDebuffOwnerUptime()
		--> intervals are stamped with the combat log's own clock, not GetTime,
		--> so an open interval has to be measured against the same clock
		local now = time()
		local copy = {}

		for casterName, byCaster in pairs(debuff_owner_uptime) do
			local casterCopy = {}
			for spellid, entry in pairs(byCaster) do
				local segments
				if(entry.segments) then
					--> copied element by element: the snapshot outlives the wipe
					--> that the next fight does on the live table
					segments = {}
					for i, segment in ipairs(entry.segments) do
						segments[i] = {segment[1], segment[2]}
					end
				end

				casterCopy[spellid] = {
					uptime = entry.uptime,
					count = entry.count,
					spellname = entry.spellname,
					segments = segments,
				}
			end
			copy[casterName] = casterCopy
		end

		for _, byTarget in pairs(debuff_open_intervals) do
			for spellid, interval in pairs(byTarget) do
				local elapsed = now - interval.started
				if(elapsed > 0 and elapsed < 3600) then
					local casterCopy = copy[interval.name]
					if(not casterCopy) then
						casterCopy = {}
						copy[interval.name] = casterCopy
					end

					local entry = casterCopy[spellid]
					if(not entry) then
						entry = {uptime = 0, count = 0, spellname = interval.spellname}
						casterCopy[spellid] = entry
					end
					entry.uptime = entry.uptime + elapsed

					--> the interval is still running, so the timeline ends at now
					if(debuff_timeline_origin > 0) then
						entry.segments = entry.segments or {}
						entry.segments[#entry.segments+1] = {
							interval.started - debuff_timeline_origin,
							now - debuff_timeline_origin,
						}
					end
					--> count is banked when an interval closes, so a debuff that
					--> is still up during the fight would read as zero applications
					--> while plainly having been applied. It is counted here for
					--> the same reason its uptime is - including every refresh,
					--> so a debuff standing at five stacks reads as five.
					entry.count = entry.count + (interval.applications or 1)
				end
			end
		end

		return copy
	end

	--> diagnostics: what the cast/aura pairing currently holds
	--> Only the casts still inside the pairing window are listed: those are the
	--> ones an incoming aura could actually be matched against. A raid fight
	--> holds far too many casts to print them all, and the stale ones say
	--> nothing about whether attribution is working.
	function _detalhes:DumpDebuffOwnerState()
		local now = time()

		local casts, fresh = 0, 0
		for _, cast in pairs(recent_casts) do
			casts = casts + 1
			if(now - cast.time <= CAST_TO_AURA_WINDOW) then
				fresh = fresh + 1
			end
		end

		local open = 0
		for _, byTarget in pairs(debuff_open_intervals) do
			for _ in pairs(byTarget) do
				open = open + 1
			end
		end

		print("recent casts:", casts, "(within window:", fresh, ") open intervals:", open)

		--> every cast, not just the fresh ones: when pairing fails the useful
		--> question is which keys were recorded at all, and by the time this is
		--> called from a chat command they have all gone stale
		for key, cast in pairs(recent_casts) do
			print("  cast", key, cast.name, "age", now - cast.time)
		end

		for key, aura in pairs(recent_debuff_auras) do
			print("  aura", key, aura.spellname, "age", now - aura.time)
		end

		for targetSerial, byTarget in pairs(debuff_open_intervals) do
			for spellid, interval in pairs(byTarget) do
				print("  open", targetSerial, interval.spellname or spellid, "<-", interval.name)
			end
		end
	end

	--> End of a fight: bank every interval still open and forget it. The segment has already taken
	--> its snapshot; without this the live numbers (shown for a segment that has none, the overall
	--> one included) kept counting the open intervals against the clock until the next pull.
	function _detalhes:CloseDebuffOwnerIntervals()
		local now = time()
		for _, byTarget in pairs(debuff_open_intervals) do
			for spellid, interval in pairs(byTarget) do
				bank_debuff_interval(interval, spellid, now, interval.spellname)
			end
		end
		_table_wipe(debuff_open_intervals)
	end

	function _detalhes:ResetDebuffOwnerUptime(previousCombat)
		if(previousCombat and previousCombat.debuff_owner_uptime == nil) then
			previousCombat.debuff_owner_uptime = _detalhes:GetDebuffOwnerUptime()
		end

		_table_wipe(debuff_owner_uptime)
		_table_wipe(debuff_open_intervals)
		_table_wipe(recent_casts)
		recent_casts_written = 0

		--> The interval timeline is stamped relative to this. The combat object's
		--> own start_time comes from GetTime(), while intervals are stamped with
		--> the combat log's time(): subtracting one from the other would be
		--> meaningless, so the start of the fight is marked on the log's clock.
		debuff_timeline_origin = _tempo

	end

	--> Called when a new fight starts. The previous segment is still holding the
	--> live table, so it is detached into a snapshot of its own before the table
	--> is wiped for the new fight - otherwise the old segment would show the new
	--> fight's numbers, climbing as they are measured.
	function _detalhes:ResetTargetDebuffUptime(previousCombat)
		if(previousCombat and previousCombat.target_debuff_uptime == target_debuff_uptime) then
			previousCombat.target_debuff_uptime = _detalhes:GetTargetDebuffUptime()
		end

		_table_wipe(target_debuff_uptime)
		target_uptime_last_poll = 0

		local combat = _detalhes.tabela_vigente
		if(combat) then
			combat.target_debuff_window = 0
		end
	end

	--> called on a repeating timer while in combat
	function _detalhes:PollTargetDebuffs()
		--> Details keeps its own combat flag up on targets that never die and
		--> never drop aggro - a training dummy is the usual case - so the
		--> client's own combat state is checked too. Without it the numbers
		--> would keep climbing long after the fight is over.
		if(not _detalhes.in_combat or not UnitAffectingCombat("player")) then
			--> Combat is over as far as the player is concerned. Details may not
			--> have closed the segment (a target that never dies keeps it open),
			--> so detach the segment here: it must keep the numbers it measured
			--> instead of following the live table into the next fight.
			local combat = _detalhes.tabela_vigente
			if(combat and combat.target_debuff_uptime == target_debuff_uptime) then
				combat.target_debuff_uptime = _detalhes:GetTargetDebuffUptime()
			end
			return
		end

		local now = _GetTime()
		local elapsed = now - target_uptime_last_poll
		target_uptime_last_poll = now

		--> first tick of the fight, or a gap long enough that crediting it would
		--> be a guess rather than a measurement
		if(elapsed <= 0 or elapsed > 2) then
			return
		end

		local targetName = _GetUnitName("target", true)
		if(not targetName) then
			return
		end

		local reaction = UnitReaction("target", "player")
		if(not reaction or reaction > 4) then
			return
		end

		local byTarget = target_debuff_uptime[targetName]
		if(not byTarget) then
			byTarget = {}
			target_debuff_uptime[targetName] = byTarget
		end

		--> The same debuff can occupy several slots at once (two warriors each
		--> land their own Sunder Armor, and 2.4.3 keeps those as separate auras).
		--> Uptime asks whether the debuff was up, not how many copies were up, so
		--> each name is credited once per tick no matter how many slots it fills.
		local seen_this_tick = poll_seen_debuffs
		for name in pairs(seen_this_tick) do
			seen_this_tick[name] = nil
		end

		for i = 1, 40 do
			local name = UnitDebuff("target", i)
			if(not name) then
				break
			end

			if(not seen_this_tick[name]) then
				seen_this_tick[name] = true

				local entry = byTarget[name]
				if(not entry) then
					entry = {uptime = 0}
					byTarget[name] = entry
				end
				entry.uptime = entry.uptime + elapsed
			end
		end

		--> Publish to the segment on every tick rather than only when the fight
		--> ends: the display reads the segment, and on a target that never dies
		--> the end-of-combat hook may never run. The measured window is stored
		--> alongside so the percentage divides by the time actually observed,
		--> which stops it from drifting while the segment's own clock runs on.
		--> Only the fight being recorded gets the live table; it is detached into
		--> a snapshot when that fight ends. Handing the live table to a segment
		--> and leaving it there would make an old segment keep showing the
		--> numbers of the fight happening now.
		local combat = _detalhes.tabela_vigente
		if(combat) then
			combat.target_debuff_uptime = target_debuff_uptime
			combat.target_debuff_window = (combat.target_debuff_window or 0) + elapsed
		end
	end

	--> used by CatchRaidDebuffUptime to resolve the owner of a debuff that is
	--> already on the target when the fight starts
	function _detalhes:GetDebuffCaster(targetName, spellName)
		local byTarget = debuff_caster_cache[targetName]
		if(not byTarget) then
			return nil
		end
		return byTarget[spellName]
	end

-----------------------------------------------------------------------------------------------------------------------------------------
	--> ENERGY	serach key: ~energy												|
-----------------------------------------------------------------------------------------------------------------------------------------

local SPELL_POWER_MANA = SPELL_POWER_MANA or 0
local SPELL_POWER_RAGE = SPELL_POWER_RAGE or 1
local SPELL_POWER_ENERGY = SPELL_POWER_ENERGY or 3
local SPELL_POWER_RUNIC_POWER = SPELL_POWER_RUNIC_POWER or 6

local energy_types = {
	[SPELL_POWER_MANA] = true,
	[SPELL_POWER_RAGE] = true,
	[SPELL_POWER_ENERGY] = true,
	[SPELL_POWER_RUNIC_POWER] = true,
}

	_detalhes.resource_strings = {

	}

	_detalhes.resource_icons = {

	}

	-- ~energy ~resource
	function parser:energize(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, amount, powertype)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		--print(who_name, alvo_name, spellid, spellname, spelltype, amount, powertype)

		if(not who_name) then
			who_name = "[*] "..spellname
		elseif(not alvo_name) then
			return
		end

	------------------------------------------------------------------------------------------------
	--> check if is energy or resource

		--> check if is valid
		if(not energy_types[powertype]) then
			return
		end

		--[[statistics]]-- _detalhes.statistics.energy_calls = _detalhes.statistics.energy_calls + 1

		_current_energy_container.need_refresh = true

--print(who_name, spellid, spellname, spelltype, amount, powertype, p6, p7) powertype = 0 p6 = 17
--4/27 13:45:54.903  SPELL_ENERGIZE,
--Player-3208-0A085522,"Licelystiri-Nemesis",0x511,0x0,
--Player-3208-0A085522,"Licelystiri-Nemesis",0x511,0x0,
--162243,"Demon's Bite",0x1,Player-3208-0A085522,0000000000000000,233158,242700,3555,662,17,70,100,0,1030.46,3134.93,660,28,0,17,100

------------------------------------------------------------------------------------------------
	--> get actors

		--> main actor
		local este_jogador, meu_dono = energy_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_energy_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				energy_cache[who_name] = este_jogador
			end
		end

		--> target
		local jogador_alvo, alvo_dono = energy_cache[alvo_name]
		if(not jogador_alvo) then
			jogador_alvo, alvo_dono, alvo_name = _current_energy_container:PegarCombatente(alvo_serial, alvo_name, alvo_flags, true)
			if(not alvo_dono) then
				energy_cache[alvo_name] = jogador_alvo
			end
		end

		--> The power type belongs to the event, not to the actor: it says which
		--> resource this particular gain was. Branding an actor with the first
		--> type ever seen and then dropping every event that disagreed is what
		--> hid Judgement of Wisdom - its energize comes FROM the mob, and a mob
		--> already marked as rage could never hand out mana again.
		--> The recipient is the one whose bar actually moved, so the type is
		--> recorded on the recipient, and on the source only when it has none.
		jogador_alvo.powertype = powertype
		if(alvo_dono) then
			alvo_dono.powertype = powertype
		end

		if(not este_jogador.powertype) then
			este_jogador.powertype = powertype
		end

		este_jogador.last_event = _tempo

	------------------------------------------------------------------------------------------------
	--> search key: ~manaprovider
	--> Who is actually owed the credit for this mana.
	--> The source of the event often is not the person who provided it:
	--> Judgement of Wisdom fires from the mob that was hit, Mana Spring from a
	--> totem, and only a direct gift like Vampiric Touch names its giver. The
	--> recipient already gets the mana counted; this credits the provider.
		local provider_name, provider_serial, provider_flags = who_name, who_serial, who_flags

		local totem_owner = totem_owner_cache[who_name]

		if(meu_dono) then
			--> a pet: the mana is its owner's doing
			provider_name = meu_dono.nome or provider_name
			provider_serial, provider_flags = meu_dono.serial, meu_dono.flag_original

		elseif(totem_owner) then
			--> a totem, credited to the shaman who dropped it (~totemowner)
			provider_serial, provider_name, provider_flags = totem_owner[1], totem_owner[2], totem_owner[3]

		elseif(alvo_serial and who_serial ~= alvo_serial and not raid_members_cache[who_serial]) then
			--> the source is not one of us, so it is a mob proccing somebody's
			--> debuff. The debuff caster cache knows whose it was: this is what
			--> puts Judgement of Wisdom on the paladin who judged.
			--> the energize and the debuff that caused it share a name here
			--> (both are "Judgement of Wisdom"), so the cache answers directly
			local caster = _detalhes:GetDebuffCaster(who_name, spellname)
			if(caster) then
				provider_serial, provider_name, provider_flags = caster[1], caster[2], caster[3]
			end
		end

		if(provider_name and provider_name ~= alvo_name) then
			local provider = energy_cache[provider_name]
			if(not provider) then
				provider = _current_energy_container:PegarCombatente(provider_serial, provider_name, provider_flags or 0x00000417, true)
				energy_cache[provider_name] = provider
			end

			if(provider and provider ~= jogador_alvo) then
				provider.provided = (provider.provided or 0) + amount
				provider.provided_spells = provider.provided_spells or {}
				provider.provided_spells[spellid] = (provider.provided_spells[spellid] or 0) + amount
			end
		end

	------------------------------------------------------------------------------------------------
	--> amount add

		--amount = amount - overpower

		--> add to targets
		este_jogador.targets[alvo_name] =(este_jogador.targets[alvo_name] or 0) + amount

		--> add to combat total
		_current_total[3][powertype] = _current_total[3][powertype] + amount

		if(este_jogador.grupo) then
			_current_gtotal[3][powertype] = _current_gtotal[3][powertype] + amount
		end

		--> regen produced amount
		este_jogador.total = este_jogador.total + amount

		--> target regenerated amount
		jogador_alvo.received = jogador_alvo.received + amount

		--> owner
		if(meu_dono) then
			meu_dono.total = meu_dono.total + amount
		end

		--> actor spells table
		local spell = este_jogador.spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.spells:PegaHabilidade(spellid, true, token)
		end

		--return spell:Add(alvo_serial, alvo_name, alvo_flags, amount, who_name, powertype)
		return spell_energy_func(spell, alvo_serial, alvo_name, alvo_flags, amount, who_name, powertype)
	end



-----------------------------------------------------------------------------------------------------------------------------------------
	--> MISC 	search key: ~cooldown											|
-----------------------------------------------------------------------------------------------------------------------------------------

	function parser:add_defensive_cooldown(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors

		--> main actor
		local este_jogador, meu_dono = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				misc_cache[who_name] = este_jogador
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly
		if(not este_jogador.cooldowns_defensive) then
			este_jogador.cooldowns_defensive = _detalhes:GetOrderNumber(who_name)
			este_jogador.cooldowns_defensive_targets = {}
			este_jogador.cooldowns_defensive_spells = container_habilidades:NovoContainer(container_misc) --> cria o container das habilidades
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> actor cooldowns used
		este_jogador.cooldowns_defensive = este_jogador.cooldowns_defensive + 1

		--> combat totals
		_current_total[4].cooldowns_defensive = _current_total[4].cooldowns_defensive + 1

		if(este_jogador.grupo) then
			_current_gtotal[4].cooldowns_defensive = _current_gtotal[4].cooldowns_defensive + 1

			if(who_name == alvo_name) then

				local damage_actor = damage_cache[who_serial]
				if(not damage_actor) then --> pode ser um desconhecido ou um pet
					damage_actor = _current_damage_container:PegarCombatente(who_serial, who_name, who_flags, true)
					if(who_flags) then --> se n�o for um pet, adicionar no cache
						damage_cache[who_serial] = damage_actor
					end
				end

				--> last events
				local t = last_events_cache[who_name]

				if(not t) then
					t = _current_combat:CreateLastEventsTable(who_name)
				end

				local i = t.n
				local this_event = t[i]

				this_event[1] = 1 --> true if this is a damage || false for healing || 1 for cooldown
				this_event[2] = spellid --> spellid || false if this is a battle ress line
				this_event[3] = 1 --> amount of damage or healing
				this_event[4] = time --> parser time
				this_event[5] = _UnitHealth(who_name) --> current unit heal
				this_event[6] = who_name --> source name

				i = i + 1
				if(i == _death_event_amt+1) then
					t.n = 1
				else
					t.n = i
				end

				este_jogador.last_cooldown = {time, spellid}

			end

		end

		--> update last event
		este_jogador.last_event = _tempo

		--> actor targets
		este_jogador.cooldowns_defensive_targets[alvo_name] =(este_jogador.cooldowns_defensive_targets[alvo_name] or 0) + 1

		--> actor spells table
		local spell = este_jogador.cooldowns_defensive_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.cooldowns_defensive_spells:PegaHabilidade(spellid, true, token)
		end

		if(_hook_cooldowns) then
			--> send event to registred functions
			for _, func in _ipairs(_hook_cooldowns_container) do
				func(nil, token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)
			end
		end

		return spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, token, "BUFF_OR_DEBUFF", "COOLDOWN")
	end


	--serach key: ~interrupts
	function parser:interrupt(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, extraSpellID, extraSpellName, extraSchool)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		if(not who_name) then
			who_name = "[*] "..spellname
		elseif(not alvo_name) then
			return
		end

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors

		--> main actor
		local este_jogador, meu_dono = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				misc_cache[who_name] = este_jogador
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.interrupt) then
			este_jogador.interrupt = _detalhes:GetOrderNumber(who_name)
			este_jogador.interrupt_targets = {}
			este_jogador.interrupt_spells = container_habilidades:NovoContainer(container_misc)
			este_jogador.interrompeu_oque = {}
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> ~kickpress: .interrupt counts attempts. For the pure interrupt buttons the
		--> attempt is counted from the cast (parser:spellcast), so a landed interrupt
		--> must not count it again - unless its cast has not been seen: the two events
		--> come in either order, and then this one counts it and leaves a note for
		--> the cast that follows.
		local press_counted = false
		if(alvo_serial) then
			--> the cast it broke is over
			_detalhes.enemy_casting[alvo_serial] = nil
		end
		if((_detalhes.interrupt_press_spells[spellid] or _detalhes.interrupt_soft_spells[spellid]) and not meu_dono) then
			local press_time = este_jogador.interrupt_press_time
			if(press_time and (time - press_time) <= 2) then
				press_counted = true
				este_jogador.interrupt_press_time = nil
			else
				este_jogador.interrupt_credit_time = time
				este_jogador.interrupt_pressed = (este_jogador.interrupt_pressed or 0) + 1
			end
		end

		if(not press_counted) then
			--> actor interrupt amount
			este_jogador.interrupt = este_jogador.interrupt + 1

			--> combat totals
			_current_total[4].interrupt = _current_total[4].interrupt + 1

			if(este_jogador.grupo) then
				_current_gtotal[4].interrupt = _current_gtotal[4].interrupt + 1
			end
		end

		--> update last event
		este_jogador.last_event = _tempo

		--> spells interrupted
		este_jogador.interrompeu_oque[extraSpellID] =(este_jogador.interrompeu_oque[extraSpellID] or 0) + 1

		--> actor targets
		este_jogador.interrupt_targets[alvo_name] =(este_jogador.interrupt_targets[alvo_name] or 0) + 1

		--> actor spells table
		local spell = este_jogador.interrupt_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.interrupt_spells:PegaHabilidade(spellid, true, token)
		end
		spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, token, extraSpellID, extraSpellName)

		--> verifica se tem dono e adiciona o interrupt para o dono
		if(meu_dono) then

			if(not meu_dono.interrupt) then
				meu_dono.interrupt = _detalhes:GetOrderNumber(who_name)
				meu_dono.interrupt_targets = {}
				meu_dono.interrupt_spells = container_habilidades:NovoContainer(container_misc)
				meu_dono.interrompeu_oque = {}
			end

			-- adiciona ao total
			meu_dono.interrupt = meu_dono.interrupt + 1

			-- adiciona aos alvos
			meu_dono.interrupt_targets[alvo_name] =(meu_dono.interrupt_targets[alvo_name] or 0) + 1

			-- update last event
			meu_dono.last_event = _tempo

			-- spells interrupted
			meu_dono.interrompeu_oque[extraSpellID] =(meu_dono.interrompeu_oque[extraSpellID] or 0) + 1

			--> pet interrupt
			if(_hook_interrupt) then
				for _, func in _ipairs(_hook_interrupt_container) do
					func(nil, token, time, meu_dono.serial, meu_dono.nome, meu_dono.flag_original, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, extraSpellID, extraSpellName, extraSchool)
				end
			end
		else
			--> player interrupt
			if(_hook_interrupt) then
				for _, func in _ipairs(_hook_interrupt_container) do
					func(nil, token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, extraSpellID, extraSpellName, extraSchool)
				end
			end
		end

	end

	--> search key: ~spellcast ~castspell ~cast
	function parser:spellcast(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		--> consumables are counted from the cast, before the in-combat gate below.
		--> a healing/mana potion or a rune leaves no aura, so the buff-uptime path
		--> can never see it; and a pre-pot is drunk while _in_combat is still false.
		--> both go into the potion container of the segment the cast belongs to.
		if(DetailsFramework.PotionIDs[spellid] and raid_members_cache[who_serial]) then
			if(not parser:consumable_already_counted(who_name, spellid)) then
				parser:add_consumable_used(who_serial, who_name, who_flags, spellid)
			end
		end

		--> Remember the cast so the aura it is about to apply can be credited to
		--> this caster (see ~debuffowner). Recorded before the in-combat gate:
		--> the opening Sunder of a pull is cast while _in_combat is still false.
		--> A cast carrying no target serial is a self-cast (Bloodrage, Innervate
		--> and the like): every caster keys into the same NULL:spellid slot and
		--> overwrites the previous one, and such a cast can never be the source
		--> of a debuff sitting on somebody else. Recording those would only add
		--> noise and risk crediting the wrong player, so they are skipped.
		if(who_serial and who_name and alvo_serial and alvo_serial ~= "" and alvo_serial ~= NULL_GUID) then
			recent_casts[debuff_cast_key(alvo_serial, spellid)] = {
				time = time,
				serial = who_serial,
				name = who_name,
				flags = who_flags,
			}

			--> also remembered without the spellID, for auras no cast can name
			recent_target_casts[alvo_serial] = {
				time = time,
				serial = who_serial,
				name = who_name,
				flags = who_flags,
			}

			--> search key: ~debuffowner (retro pairing)
			--> The pairing in parser:buff only looks back: it reads the casts already
			--> seen when the aura arrives. For instants (Sunder Armor, Faerie Fire)
			--> the client often delivers the aura first and the cast a moment later,
			--> so the aura found nothing, fell back to "whoever was casting at this
			--> target" - or to nobody - and that stuck for the whole debuff.
			--> A cast naming the very spell of an aura that landed on this target
			--> within the window is its real source, so it corrects the owner here.
			do
				local aura = recent_debuff_auras[debuff_cast_key(alvo_serial, spellid)]
				local age = aura and (time - aura.time)
				if(age and age >= 0 and age <= CAST_TO_AURA_WINDOW) then
					local byTarget = debuff_open_intervals[alvo_serial]
					local interval = byTarget and byTarget[spellid]

					if(not interval) then
						--> nobody was credited at all: open it from the aura's time
						if(not byTarget) then
							byTarget = {}
							debuff_open_intervals[alvo_serial] = byTarget
						end
						byTarget[spellid] = {
							serial = who_serial,
							name = who_name,
							flags = who_flags,
							started = aura.time,
							spellname = aura.spellname or spellname,
							applications = 1,
						}

					elseif(interval.guess) then
						if(interval.name ~= who_name) then
							if(aura.time - interval.started > CAST_TO_AURA_WINDOW) then
								--> the guessed owner held it for a while before this
								--> application: that part stays his, the rest moves
								bank_debuff_interval(interval, spellid, aura.time, spellname)
								interval.started = aura.time
								interval.applications = 1
								interval.last_applied = nil
							end
							interval.serial, interval.name, interval.flags = who_serial, who_name, who_flags
						end
						interval.guess = nil
					end
				end
			end

			--> The age of a cast is checked when one is read, but nothing ever
			--> dropped the entries no aura ever claimed, so the table grew for
			--> the length of the fight. Sweeping it here keeps it bounded
			--> without a timer, and the walk is amortised: it runs once every
			--> CAST_SWEEP_EVERY casts, not on each one.
			recent_casts_written = recent_casts_written + 1
			if(recent_casts_written >= CAST_SWEEP_EVERY) then
				recent_casts_written = 0
				for key, cast in pairs(recent_casts) do
					if(time - cast.time > CAST_TO_AURA_WINDOW) then
						recent_casts[key] = nil
					end
				end
				for key, cast in pairs(recent_target_casts) do
					if(time - cast.time > CAST_TO_AURA_WINDOW) then
						recent_target_casts[key] = nil
					end
				end
			end
		end

		--> only capture if is in combat
		if(not _in_combat) then
			return
		end

		if(not who_name) then
			who_name = "[*] " .. spellname
		end

	------------------------------------------------------------------------------------------------
	--> get actors

		--> main actor

		local este_jogador, meu_dono = misc_cache[who_serial] or misc_cache_pets[who_serial] or misc_cache[who_name], misc_cache_petsOwners[who_serial]
		--local este_jogador = misc_cache[who_name]

		if(not este_jogador) then

			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)

			if(meu_dono) then --> � um pet
				if(who_serial ~= "") then
					misc_cache_pets[who_serial] = este_jogador
					misc_cache_petsOwners[who_serial] = meu_dono
				end

				--conferir se o dono j� esta no cache
				if(not misc_cache[meu_dono.serial] and meu_dono.serial ~= "") then
					misc_cache[meu_dono.serial] = meu_dono
				end
			else
				if(who_flags) then
					misc_cache[who_name] = este_jogador
				end
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly
		local spell_cast = este_jogador.spell_cast
		if(not spell_cast) then
			este_jogador.spell_cast = {[spellid] = 1}
		else
			spell_cast[spellid] =(spell_cast[spellid] or 0) + 1
		end

		--> ~kickpress: count the attempt, whether or not it interrupts anything
		local is_kick_press = _detalhes.interrupt_press_spells[spellid]
		if(not is_kick_press and _detalhes.interrupt_soft_spells[spellid] and alvo_serial) then
			local cast_started = _detalhes.enemy_casting[alvo_serial]
			is_kick_press = cast_started and (time - cast_started) <= 2.5
		end

		if(is_kick_press and not meu_dono) then
			local credit_time = este_jogador.interrupt_credit_time
			if(credit_time and (time - credit_time) <= 2) then
				--> its SPELL_INTERRUPT arrived first and already counted this press
				este_jogador.interrupt_credit_time = nil
			else
				if(not este_jogador.interrupt) then
					este_jogador.interrupt = _detalhes:GetOrderNumber(who_name)
					este_jogador.interrupt_targets = {}
					este_jogador.interrupt_spells = container_habilidades:NovoContainer(container_misc)
					este_jogador.interrompeu_oque = {}
				end

				este_jogador.interrupt = este_jogador.interrupt + 1
				este_jogador.interrupt_pressed = (este_jogador.interrupt_pressed or 0) + 1
				este_jogador.interrupt_press_time = time

				_current_total[4].interrupt = _current_total[4].interrupt + 1
				if(este_jogador.grupo) then
					_current_gtotal[4].interrupt = _current_gtotal[4].interrupt + 1
				end

				_current_misc_container.need_refresh = true
			end
		end

	------------------------------------------------------------------------------------------------
	--> record cooldowns cast which can't track with buff applyed.

		--> foi um jogador que castou
		if(raid_members_cache[who_serial]) then
			--> check if is a cooldown :D
			if(defensive_cooldowns[spellid]) then
				--> usou cooldown
				if(not alvo_name) then
					if(DetailsFramework.CooldownsDeffense[spellid]) then
						alvo_name = who_name

					elseif(DetailsFramework.CooldownsRaid[spellid]) then
						alvo_name = Loc["STRING_RAID_WIDE"]

					else
						alvo_name = "--x--x--"
					end
				end
				return parser:add_defensive_cooldown(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)
			end

		else
			--> enemy successful casts(not interrupted)
			if(_bit_band(who_flags, 0x00000040) ~= 0 and who_name) then --> byte 2 = 4(enemy)
				--> damager
				local este_jogador = damage_cache[who_serial]
				if(not este_jogador) then
					este_jogador = _current_damage_container:PegarCombatente(who_serial, who_name, who_flags, true)
				end
				--> actor spells table
				local spell = este_jogador.spells._ActorTable[spellid]
				if(not spell) then
					spell = este_jogador.spells:PegaHabilidade(spellid, true, token)
				end
				spell.successful_casted = spell.successful_casted + 1

				--> search key: ~missedkicks
				--> successful_casted is fed by SPELL_CAST_START and SPELL_CAST_SUCCESS alike,
				--> so it cannot tell a cast that began from one that finished. Starts are
				--> counted apart: started minus interrupted is what went through.
				if(token == "SPELL_CAST_START") then
					spell.casts_started = (spell.casts_started or 0) + 1
					if(who_serial) then
						_detalhes.enemy_casting[who_serial] = time
					end
				elseif(who_serial) then
					_detalhes.enemy_casting[who_serial] = nil
				end
			end
			return
		end
	end


	--serach key: ~dispell
	function parser:dispell(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, extraSpellID, extraSpellName, extraSchool, auraType)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		--> esta dando erro onde o nome � NIL, fazendo um fix para isso
		if(not who_name) then
			who_name = "[*] "..extraSpellName
		end
		if(not alvo_name) then
			alvo_name = "[*] "..spellid
		end

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors]
		local este_jogador, meu_dono = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				misc_cache[who_name] = este_jogador
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.dispell) then
			--> constr�i aqui a tabela dele
			este_jogador.dispell = _detalhes:GetOrderNumber(who_name)
			este_jogador.dispell_targets = {}
			este_jogador.dispell_spells = container_habilidades:NovoContainer(container_misc)
			este_jogador.dispell_oque = {}
		end

	------------------------------------------------------------------------------------------------
	--> spell reflection
		if reflection_dispelid[spellid] then
			--> this aura could've been reflected to the caster after the dispel
			--> save data about whom was dispelled by who and what spell it was
			reflection_dispels[alvo_serial] = reflection_dispels[alvo_serial] or {}
			reflection_dispels[alvo_serial][extraSpellID] = {
				who_serial = who_serial,
				who_name = who_name,
				who_flags = who_flags,
				spellid = spellid,
				spellname = spellname,
				spelltype = spelltype,
			}
		end
	------------------------------------------------------------------------------------------------
	--> add amount

		--> last event update
		este_jogador.last_event = _tempo

		--> total dispells in combat
		_current_total[4].dispell = _current_total[4].dispell + 1

		if(este_jogador.grupo) then
			_current_gtotal[4].dispell = _current_gtotal[4].dispell + 1
		end

		--> actor dispell amount
		este_jogador.dispell = este_jogador.dispell + 1

		--> dispell what
		if(extraSpellID) then
			este_jogador.dispell_oque[extraSpellID] =(este_jogador.dispell_oque[extraSpellID] or 0) + 1
		end

		--> actor targets
		este_jogador.dispell_targets[alvo_name] =(este_jogador.dispell_targets[alvo_name] or 0) + 1

		--> actor spells table
		local spell = este_jogador.dispell_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.dispell_spells:PegaHabilidade(spellid, true, token)
		end
		spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, token, extraSpellID, extraSpellName)

		--> verifica se tem dono e adiciona o interrupt para o dono
		if(meu_dono) then
			if(not meu_dono.dispell) then
				meu_dono.dispell = _detalhes:GetOrderNumber(who_name)
				meu_dono.dispell_targets = {}
				meu_dono.dispell_spells = container_habilidades:NovoContainer(container_misc)
				meu_dono.dispell_oque = {}
			end

			meu_dono.dispell = meu_dono.dispell + 1

			meu_dono.dispell_targets[alvo_name] =(meu_dono.dispell_targets[alvo_name] or 0) + 1

			meu_dono.last_event = _tempo

			if(extraSpellID) then
				meu_dono.dispell_oque[extraSpellID] =(meu_dono.dispell_oque[extraSpellID] or 0) + 1
			end
		end
	end

	--serach key: ~ress
	function parser:ress(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		if(_bit_band(who_flags, AFFILIATION_GROUP) == 0) then
			return
		end

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors

		--> main actor
		local este_jogador, meu_dono = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				misc_cache[who_name] = este_jogador
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.ress) then
			este_jogador.ress = _detalhes:GetOrderNumber(who_name)
			este_jogador.ress_targets = {}
			este_jogador.ress_spells = container_habilidades:NovoContainer(container_misc) --> cria o container das habilidades usadas para interromper
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> update last event
		este_jogador.last_event = _tempo

		--> combat ress total
		_current_total[4].ress = _current_total[4].ress + 1

		if(este_jogador.grupo) then
			_current_combat.totals_grupo[4].ress = _current_combat.totals_grupo[4].ress+1
		end

		--> add ress amount
		este_jogador.ress = este_jogador.ress + 1

		--> add battle ress
		if(_UnitAffectingCombat(who_name)) then
			--> procura a �ltima morte do alvo na tabela do combate:
			for i = 1, #_current_combat.last_events_tables do
				if(_current_combat.last_events_tables[i][3] == alvo_name) then

					local deadLog = _current_combat.last_events_tables[i][1]
					local jaTem = false
					for _, evento in _ipairs(deadLog) do
						if(evento[1] and not evento[3]) then
							jaTem = true
						end
					end

					if(not jaTem) then
						_table_insert(_current_combat.last_events_tables[i][1], 1, {
							2,
							spellid,
							1,
							time,
							_UnitHealth(alvo_name),
							who_name
						})
						break
					end
				end
			end

			if(_hook_battleress) then
				for _, func in _ipairs(_hook_battleress_container) do
					func(nil, token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname)
				end
			end

		end

		--> actor targets
		este_jogador.ress_targets[alvo_name] =(este_jogador.ress_targets[alvo_name] or 0) + 1

		--> actor spells table
		local spell = este_jogador.ress_spells._ActorTable[spellid]
		if(not spell) then
			spell = este_jogador.ress_spells:PegaHabilidade(spellid, true, token)
		end
		return spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, token, spellid, spellname)
	end

	--serach key: ~cc
	function parser:break_cc(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spellid, spellname, spelltype, extraSpellID, extraSpellName, extraSchool, auraType)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes
		if(not cc_spell_list[spellid]) then
			return
			--print("NO CC:", spellid, spellname, extraSpellID, extraSpellName)
		end

		if(_bit_band(who_flags, AFFILIATION_GROUP) == 0) then
			return
		end

		if(not spellname) then
			spellname = "Melee"
		end

		if(not alvo_name) then
			--> no target name, just quit
			return

		elseif(not who_name) then
			--> no actor name, use spell name instead
			who_name = "[*] " .. spellname
			who_flags = 0xa48
			who_serial = ""
		end

		_current_misc_container.need_refresh = true

	------------------------------------------------------------------------------------------------
	--> get actors

		local este_jogador, meu_dono = misc_cache[who_name]
		if(not este_jogador) then --> pode ser um desconhecido ou um pet
			este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(who_serial, who_name, who_flags, true)
			if(not meu_dono) then --> se n�o for um pet, adicionar no cache
				misc_cache[who_name] = este_jogador
			end
		end

	------------------------------------------------------------------------------------------------
	--> build containers on the fly

		if(not este_jogador.cc_break) then
			--> constr�i aqui a tabela dele
			este_jogador.cc_break = _detalhes:GetOrderNumber(who_name)
			este_jogador.cc_break_targets = {}
			este_jogador.cc_break_spells = container_habilidades:NovoContainer(container_misc)
			este_jogador.cc_break_oque = {}
		end

	------------------------------------------------------------------------------------------------
	--> add amount

		--> update last event
		este_jogador.last_event = _tempo

		--> combat cc break total
		_current_total[4].cc_break = _current_total[4].cc_break + 1

		if(este_jogador.grupo) then
			_current_combat.totals_grupo[4].cc_break = _current_combat.totals_grupo[4].cc_break+1
		end

		--> add amount
		este_jogador.cc_break = este_jogador.cc_break + 1

		--> broke what
		este_jogador.cc_break_oque[spellid] =(este_jogador.cc_break_oque[spellid] or 0) + 1

		--> actor targets
		este_jogador.cc_break_targets[alvo_name] =(este_jogador.cc_break_targets[alvo_name] or 0) + 1

		--> actor spells table
		local spell = este_jogador.cc_break_spells._ActorTable[extraSpellID]
		if(not spell) then
			spell = este_jogador.cc_break_spells:PegaHabilidade(extraSpellID, true, token)
		end
		return spell_misc_func(spell, alvo_serial, alvo_name, alvo_flags, who_name, token, spellid, spellname)
	end

	--serach key: ~dead ~death ~morte
	function parser:dead(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags)

	------------------------------------------------------------------------------------------------
	--> early checks and fixes

		if(not alvo_name) then
			return
		end

	------------------------------------------------------------------------------------------------
	--> build dead
		if _bit_band(alvo_flags, OBJECT_CONTROL_NPC) ~= 0 then
			local npcID = npcid_cache[alvo_serial]
			if npcID then
				_table_insert(_detalhes.cache_dead_npc, npcID)
			end
		end

		if(_in_combat and alvo_flags and _bit_band(alvo_flags, 0x00000008) ~= 0) then -- and _in_combat --byte 1 = 8(AFFILIATION_OUTSIDER)
			--> outsider death while in combat

			--> frags

				if(_detalhes.only_pvp_frags and(_bit_band(alvo_flags, 0x00000400) == 0 or(_bit_band(alvo_flags, 0x00000040) == 0 and _bit_band(alvo_flags, 0x00000020) == 0))) then --byte 2 = 4(HOSTILE) byte 3 = 4(OBJECT_TYPE_PLAYER)
					return
				end

				if(not _current_combat.frags[alvo_name]) then
					_current_combat.frags[alvo_name] = 1
				else
					_current_combat.frags[alvo_name] = _current_combat.frags[alvo_name] + 1
				end

				_current_combat.frags_need_refresh = true

		--> player death
		elseif(not _UnitIsFeignDeath(alvo_name)) then
			if(
				--> player in your group
				_bit_band(alvo_flags, AFFILIATION_GROUP) ~= 0 and
				--> must be a player
				_bit_band(alvo_flags, OBJECT_TYPE_PLAYER) ~= 0 and
				--> must be in combat
				_in_combat
			) then

				if(ignore_death[alvo_name]) then
					ignore_death[alvo_name] = nil
					return
				end

				if(alvo_name == _detalhes.playername) then
					--print("DEATH", GetTime())

					if(_detalhes.LatestCombatDone and _detalhes.LatestCombatDone+0.2 > GetTime()) then
					--	print("Eh Maior que 0.2")
					end
				end

				_current_misc_container.need_refresh = true

				--> combat totals
				_current_total[4].dead = _current_total[4].dead + 1
				_current_gtotal[4].dead = _current_gtotal[4].dead + 1

				--> main actor no container de misc que ir� armazenar a morte
				local este_jogador, meu_dono = misc_cache[alvo_name]
				if(not este_jogador) then --> pode ser um desconhecido ou um pet
					este_jogador, meu_dono, who_name = _current_misc_container:PegarCombatente(alvo_serial, alvo_name, alvo_flags, true)
					if(not meu_dono) then --> se n�o for um pet, adicionar no cache
						misc_cache[alvo_name] = este_jogador
					end
				end

				--> objeto da morte
				local esta_morte = {}

				--> add events
				local t = last_events_cache[alvo_name]
				if(not t) then
					t = _current_combat:CreateLastEventsTable(alvo_name)
				end

				--lesses index = older / higher index = newer
				--> events of the last 40 seconds are kept: the time window used to be the
				--> number of records, which tied "how far back" to "how many lines"

				local last_index = t.n --or 'next index'
				if(last_index < _death_event_amt+1 and not t[last_index][4]) then
					for i = 1, last_index-1 do
						if(t[i][4] and t[i][4]+40 > time) then
							_table_insert(esta_morte, t[i])
						end
					end
				else
					for i = last_index, _death_event_amt do --next index to 16
						if(t[i][4] and t[i][4]+40 > time) then
							_table_insert(esta_morte, t[i])
						end
					end
					for i = 1, last_index-1 do --1 to latest index
						if(t[i][4] and t[i][4]+40 > time) then
							_table_insert(esta_morte, t[i])
						end
					end
				end

				if(_hook_deaths) then
					--> send event to registred functions
					local death_at = _GetTime() - _current_combat:GetStartTime()
					local max_health = _UnitHealthMax(alvo_name)

					for _, func in _ipairs(_hook_deaths_container) do
						local new_death_table = table_deepcopy(esta_morte)
						local successful, errortext = pcall(func, nil, token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, new_death_table, este_jogador.last_cooldown, death_at, max_health)
						if(not successful) then
							_detalhes:Msg("error occurred on a death hook function:", errortext)
						end
						--func(nil, token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, new_death_table, este_jogador.last_cooldown, death_at, max_health)
					end
				end

				--if(_detalhes.deadlog_limit and #esta_morte > _detalhes.deadlog_limit) then
				--	while(#esta_morte > _detalhes.deadlog_limit) do
				--		_table_remove(esta_morte, 1)
				--	end
				--end

				if(este_jogador.last_cooldown) then
					local t = {}
					t[1] = 3 --> true if this is a damage || false for healing || 1 for cooldown usage || 2 for last cooldown
					t[2] = este_jogador.last_cooldown[2] --> spellid || false if this is a battle ress line
					t[3] = 1 --> amount of damage or healing
					t[4] = este_jogador.last_cooldown[1] --> parser time
					t[5] = 0 --> current unit heal
					t[6] = alvo_name --> source name
					esta_morte[#esta_morte+1] = t
				else
					local t = {}
					t[1] = 3 --> true if this is a damage || false for healing || 1 for cooldown usage || 2 for last cooldown
					t[2] = 0 --> spellid || false if this is a battle ress line
					t[3] = 0 --> amount of damage or healing
					t[4] = 0 --> parser time
					t[5] = 0 --> current unit heal
					t[6] = alvo_name --> source name
					esta_morte[#esta_morte+1] = t
				end

				local decorrido = _GetTime() - _current_combat:GetStartTime()
				local minutos, segundos = _math_floor(decorrido/60), _math_floor(decorrido%60)

				local t = {esta_morte, time, este_jogador.nome, este_jogador.classe, _UnitHealthMax(alvo_name), minutos.."m "..segundos.."s", ["dead"] = true,["last_cooldown"] = este_jogador.last_cooldown,["dead_at"] = decorrido}

				_table_insert(_current_combat.last_events_tables, #_current_combat.last_events_tables+1, t)

				--> reseta a pool
				last_events_cache[alvo_name] = nil
			end
		end
	end

	function parser:environment(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, env_type, amount, school, resisted, blocked, absorbed, critical, glacing, crushing)

		local spelid

		if(env_type == "Falling" or env_type == "FALLING") then
			who_name = ENVIRONMENTAL_FALLING_NAME
			spelid = 3
		elseif(env_type == "Drowning" or env_type == "DROWNING") then
			who_name = ENVIRONMENTAL_DROWNING_NAME
			spelid = 4
		elseif(env_type == "Fatigue" or env_type == "FATIGUE") then
			who_name = ENVIRONMENTAL_FATIGUE_NAME
			spelid = 5
		elseif(env_type == "Fire" or env_type == "FIRE") then
			who_name = ENVIRONMENTAL_FIRE_NAME
			spelid = 6
		elseif(env_type == "Lava" or env_type == "LAVA") then
			who_name = ENVIRONMENTAL_LAVA_NAME
			spelid = 7
		elseif(env_type == "Slime" or env_type == "SLIME") then
			who_name = ENVIRONMENTAL_SLIME_NAME
			spelid = 8
		end

		if absorbed and absorbed > 0 and alvo_name and escudo[alvo_name] and who_name then
			parser:heal_absorb(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, absorbed, 0)
		end

		return parser:spell_dmg(token, time, who_serial, who_name, who_flags, alvo_serial, alvo_name, alvo_flags, spelid or 1, env_type, 00000003, amount, 1) --> localize-me
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> core

local token_list = {
	-- neutral
	["SPELL_SUMMON"] = parser.summon,
	["SPELL_CREATE"] = parser.summon,
--	["SPELL_CAST_FAILED"] = parser.spell_fail
}

--serach key: ~capture
_detalhes.capture_types = {"damage", "heal", "energy", "miscdata", "aura", "spellcast"}
_detalhes.capture_schedules = {}

function _detalhes:CaptureIsAllEnabled()
	for _, _thisType in _ipairs(_detalhes.capture_types) do
		if not _detalhes.capture_real[_thisType] then
			return false
		end
	end
	return true
end

function _detalhes:CaptureIsEnabled(capture)
	if _detalhes.capture_real[capture] then
		return true
	end
	return false
end

function _detalhes:CaptureRefresh()
	for _, _thisType in _ipairs(_detalhes.capture_types) do
		if(_detalhes.capture_current[_thisType]) then
			_detalhes:CaptureEnable(_thisType)
		else
			_detalhes:CaptureDisable(_thisType)
		end
	end
end

function _detalhes:CaptureGet(capture_type)
	return _detalhes.capture_real[capture_type]
end

function _detalhes:CaptureSet(on_off, capture_type, real, time)
	if on_off == nil then
		on_off = _detalhes.capture_real[capture_type]
	end

	if real then
		--> hard switch
		_detalhes.capture_real[capture_type] = on_off
		_detalhes.capture_current[capture_type] = on_off
	else
		--> soft switch
		_detalhes.capture_current[capture_type] = on_off

		if time then
			local schedule_id = math.random(1, 10000000)
			local new_schedule = _detalhes:ScheduleTimer("CaptureTimeout", time, {capture_type, schedule_id})
			tinsert(_detalhes.capture_schedules, {new_schedule, schedule_id})
		end
	end

	_detalhes:CaptureRefresh()
end

function _detalhes:CancelAllCaptureSchedules()
	for i = 1, #_detalhes.capture_schedules do
		local schedule_table, schedule_id = unpack(_detalhes.capture_schedules[i])
		_detalhes:CancelTimer(schedule_table)
	end

	_table_wipe(_detalhes.capture_schedules)
end

function _detalhes:CaptureTimeout(table)
	local capture_type, schedule_id = unpack(table)
	_detalhes.capture_current[capture_type] = _detalhes.capture_real[capture_type]
	_detalhes:CaptureRefresh()

	for index, table in ipairs(_detalhes.capture_schedules) do
		local id = table[2]
		if schedule_id == id then
			tremove(_detalhes.capture_schedules, index)
			break
		end
	end
end

function _detalhes:CaptureDisable(capture_type)
	capture_type = string.lower(capture_type)

	if capture_type == "damage" then
		token_list["SPELL_PERIODIC_DAMAGE"] = nil
		token_list["SPELL_EXTRA_ATTACKS"] = nil
		token_list["SPELL_DAMAGE"] = nil
		token_list["SWING_DAMAGE"] = nil
		token_list["RANGE_DAMAGE"] = nil
		token_list["DAMAGE_SHIELD"] = nil
		token_list["DAMAGE_SPLIT"] = nil
		token_list["RANGE_MISSED"] = nil
		token_list["SWING_MISSED"] = nil
		token_list["SPELL_MISSED"] = nil
		token_list["SPELL_BUILDING_MISSED"] = nil
		token_list["SPELL_PERIODIC_MISSED"] = nil
		token_list["DAMAGE_SHIELD_MISSED"] = nil
		token_list["ENVIRONMENTAL_DAMAGE"] = nil
		token_list["SPELL_BUILDING_DAMAGE"] = nil
	elseif capture_type == "heal" then
		token_list["SPELL_HEAL"] = nil
		token_list["SPELL_PERIODIC_HEAL"] = nil
		token_list["SPELL_HEAL_ABSORBED"] = nil
		_recording_healing = false
	elseif capture_type == "aura" then
		token_list["SPELL_AURA_APPLIED"] = parser.buff
		token_list["SPELL_AURA_REMOVED"] = parser.unbuff
		token_list["SPELL_AURA_REFRESH"] = parser.buff_refresh
		token_list["SPELL_AURA_APPLIED_DOSE"] = parser.buff_refresh
		_recording_buffs_and_debuffs = false
	elseif capture_type == "energy" then
		token_list["SPELL_ENERGIZE"] = nil
		token_list["SPELL_PERIODIC_ENERGIZE"] = nil
	elseif capture_type == "spellcast" then
		token_list["SPELL_CAST_SUCCESS"] = nil
		token_list["SPELL_CAST_START"] = nil
	elseif capture_type == "miscdata" then
		-- dispell
		token_list["SPELL_DISPEL"] = nil
		token_list["SPELL_STOLEN"] = nil
		-- cc broke
		token_list["SPELL_AURA_BROKEN"] = nil
		token_list["SPELL_AURA_BROKEN_SPELL"] = nil
		-- ress
		token_list["SPELL_RESURRECT"] = nil
		-- interrupt
		token_list["SPELL_INTERRUPT"] = nil
		-- dead
		token_list["UNIT_DIED"] = nil
		token_list["UNIT_DESTROYED"] = nil
	end
end

--SPELL_DRAIN --> need research
--SPELL_LEECH --> need research
--SPELL_PERIODIC_DRAIN --> need research
--SPELL_PERIODIC_LEECH --> need research
--SPELL_DISPEL_FAILED --> need research
--SPELL_BUILDING_HEAL --> need research

function _detalhes:CaptureEnable(capture_type)
	capture_type = string.lower(capture_type)

	if capture_type == "damage" then
		token_list["SPELL_PERIODIC_DAMAGE"] = parser.spell_dmg
		token_list["SPELL_EXTRA_ATTACKS"] = parser.spell_dmg
		token_list["SPELL_DAMAGE"] = parser.spell_dmg
		token_list["SPELL_BUILDING_DAMAGE"] = parser.spell_dmg
		token_list["SWING_DAMAGE"] = parser.swing
		token_list["RANGE_DAMAGE"] = parser.range
		token_list["DAMAGE_SHIELD"] = parser.spell_dmg
		token_list["DAMAGE_SPLIT"] = parser.spell_dmg
		token_list["RANGE_MISSED"] = parser.rangemissed
		token_list["SWING_MISSED"] = parser.swingmissed
		token_list["SPELL_MISSED"] = parser.missed
		token_list["SPELL_PERIODIC_MISSED"] = parser.missed
		token_list["SPELL_BUILDING_MISSED"] = parser.missed
		token_list["DAMAGE_SHIELD_MISSED"] = parser.missed
		token_list["ENVIRONMENTAL_DAMAGE"] = parser.environment
	elseif capture_type == "heal" then
		token_list["SPELL_HEAL"] = parser.heal
		token_list["SPELL_PERIODIC_HEAL"] = parser.heal
		_recording_healing = true
	elseif capture_type == "aura" then
		token_list["SPELL_AURA_APPLIED"] = parser.buff
		token_list["SPELL_AURA_REMOVED"] = parser.unbuff
		token_list["SPELL_AURA_REFRESH"] = parser.buff_refresh
		token_list["SPELL_AURA_APPLIED_DOSE"] = parser.buff_refresh
		_recording_buffs_and_debuffs = true
	elseif capture_type == "energy" then
		token_list["SPELL_ENERGIZE"] = parser.energize
		token_list["SPELL_PERIODIC_ENERGIZE"] = parser.energize
	elseif capture_type == "spellcast" then
		token_list["SPELL_CAST_SUCCESS"] = parser.spellcast
		token_list["SPELL_CAST_START"] = parser.spellcast
	elseif capture_type == "miscdata" then
		-- dispell
		token_list["SPELL_DISPEL"] = parser.dispell
		token_list["SPELL_STOLEN"] = parser.dispell
		-- cc broke
		token_list["SPELL_AURA_BROKEN"] = parser.break_cc
		token_list["SPELL_AURA_BROKEN_SPELL"] = parser.break_cc
		-- ress
		token_list["SPELL_RESURRECT"] = parser.ress
		-- interrupt
		token_list["SPELL_INTERRUPT"] = parser.interrupt
		-- dead
		token_list["UNIT_DIED"] = parser.dead
		token_list["UNIT_DESTROYED"] = parser.dead
	end
end

parser.original_functions = {
	["spell_dmg"] = parser.spell_dmg,
	["swing"] = parser.swing,
	["range"] = parser.range,
	["rangemissed"] = parser.rangemissed,
	["swingmissed"] = parser.swingmissed,
	["missed"] = parser.missed,
	["environment"] = parser.environment,
	["heal"] = parser.heal,
	["buff"] = parser.buff,
	["unbuff"] = parser.unbuff,
	["buff_refresh"] = parser.buff_refresh,
	["energize"] = parser.energize,
	["spellcast"] = parser.spellcast,
	["dispell"] = parser.dispell,
	["break_cc"] = parser.break_cc,
	["ress"] = parser.ress,
	["interrupt"] = parser.interrupt,
	["dead"] = parser.dead,
}

function parser:SetParserFunction(token, func)
	if parser.original_functions[token] then
		if type(func) == "function" then
			parser[token] = func
		else
			parser[token] = parser.original_functions[token]
		end

		parser:RefreshFunctions()
	else
		return _detalhes:Msg("Invalid Token for SetParserFunction.")
	end
end

local all_parser_tokens = {
	["SPELL_PERIODIC_DAMAGE"] = "spell_dmg",
	["SPELL_EXTRA_ATTACKS"] = "spell_dmg",
	["SPELL_DAMAGE"] = "spell_dmg",
	["SPELL_BUILDING_DAMAGE"] = "spell_dmg",
	["SWING_DAMAGE"] = "swing",
	["RANGE_DAMAGE"] = "range",
	["DAMAGE_SHIELD"] = "spell_dmg",
	["DAMAGE_SPLIT"] = "spell_dmg",
	["RANGE_MISSED"] = "rangemissed",
	["SWING_MISSED"] = "swingmissed",
	["SPELL_MISSED"] = "missed",
	["SPELL_PERIODIC_MISSED"] = "missed",
	["SPELL_BUILDING_MISSED"] = "missed",
	["DAMAGE_SHIELD_MISSED"] = "missed",
	["ENVIRONMENTAL_DAMAGE"] = "environment",

	["SPELL_HEAL"] = "heal",
	["SPELL_PERIODIC_HEAL"] = "heal",

	["SPELL_AURA_APPLIED"] = "buff",
	["SPELL_AURA_REMOVED"] = "unbuff",
	["SPELL_AURA_REFRESH"] = "buff_refresh",
	["SPELL_AURA_APPLIED_DOSE"] = "buff_refresh",
	["SPELL_ENERGIZE"] = "energize",
	["SPELL_PERIODIC_ENERGIZE"] = "energize",

	["SPELL_CAST_SUCCESS"] = "spellcast",
	["SPELL_CAST_START"] = "spellcast",
	["SPELL_DISPEL"] = "dispell",
	["SPELL_STOLEN"] = "dispell",
	["SPELL_AURA_BROKEN"] = "break_cc",
	["SPELL_AURA_BROKEN_SPELL"] = "break_cc",
	["SPELL_RESURRECT"] = "ress",
	["SPELL_INTERRUPT"] = "interrupt",
	["UNIT_DIED"] = "dead",
	["UNIT_DESTROYED"] = "dead",
}

function parser:RefreshFunctions()
	for CLUE_ID, token in pairs(all_parser_tokens) do
		if(token_list[CLUE_ID]) then --> not disabled
			token_list[CLUE_ID] = parser[token]
		end
	end
end

function _detalhes:CallWipe(from_slash)
	if _detalhes.wipe_called then
		if from_slash then
			return _detalhes:Msg(Loc["STRING_WIPE_ERROR1"])
		else
			return
		end
	elseif not _detalhes.encounter_table.id then
		if from_slash then
			return _detalhes:Msg(Loc["STRING_WIPE_ERROR2"])
		else
			return
		end
	end

	local eTable = _detalhes.encounter_table

	--> finish the encounter
	local successful_ended = _detalhes.parser_functions:ENCOUNTER_END(eTable.id, eTable.name, eTable.diff, eTable.size, 0)
	if successful_ended then
		--> we wiped
		_detalhes.wipe_called = true

		--> cancel the on going captures schedules
		_detalhes:CancelAllCaptureSchedules()

		--> captures stay on: nothing switches them back on after a wipe call
		--> (the re-enable block in the update handler is disabled)

		if from_slash then
			if UnitIsGroupLeader("player") then
				_detalhes:SendHomeRaidData("WI")
			end
		end

		local lower_instance = _detalhes:GetLowerInstanceNumber()
		if lower_instance then
			lower_instance = _detalhes:GetInstance(lower_instance)
			lower_instance:InstanceAlert(Loc["STRING_WIPE_ALERT"], {[[Interface\CHARACTERFRAME\UI-StateIcon]], 18, 18, false, 0.5, 1, 0, 0.5}, 4)
		end
	else
		if from_slash then
			return _detalhes:Msg(Loc["STRING_WIPE_ERROR3"])
		else
			return
		end
	end
end

-- PARSER
--serach key: ~parser ~events ~start ~inicio

function _detalhes:FlagCurrentCombat()
	if _detalhes.is_in_battleground then
		_detalhes.tabela_vigente.pvp = true
		_detalhes.tabela_vigente.is_pvp = {name = _detalhes.zone_name, mapid = _detalhes.zone_id}
	elseif _detalhes.is_in_arena then
		_detalhes.tabela_vigente.arena = true
		_detalhes.tabela_vigente.is_arena = {name = _detalhes.zone_name, zone = _detalhes.zone_name, mapid = _detalhes.zone_id}
	end
end

function _detalhes:GetZoneType()
	return _detalhes.zone_type
end
function _detalhes.parser_functions:ZONE_CHANGED_NEW_AREA(...)
	return _detalhes:ScheduleTimer("Check_ZONE_CHANGED_NEW_AREA", 0.5)
end

function _detalhes:Check_ZONE_CHANGED_NEW_AREA(...)
	local zoneName, zoneType = _GetInstanceInfo()
	local zoneMapID = _GetCurrentMapAreaID()

	_detalhes.zone_type = zoneType
	_detalhes.zone_id = zoneMapID
	_detalhes.zone_name = zoneName

	_in_resting_zone = IsResting()

	_is_in_instance = false

	if zoneType == "party" or zoneType == "raid" then
		_is_in_instance = true
	end

	if _detalhes.last_zone_type ~= zoneType then
		_detalhes:SendEvent("ZONE_TYPE_CHANGED", nil, zoneType)
		_detalhes.last_zone_type = zoneType

		for index, instancia in ipairs(_detalhes.tabela_instancias) do
			if instancia.ativa and instancia.hide_in_combat_type ~= 1 then --> 1 = none, we doesn't need to call
				instancia:SetCombatAlpha(nil, nil, true)
			end
		end
	end

	-- TODO
--	if _detalhes.encounter_table and _detalhes.encounter_table.id == 36597 then
--		_table_wipe(_detalhes.encounter_table)
--		if _detalhes.debug then
--			_detalhes:Msg ("(debug) map changed with encounter table pointing to the lich king encounter, wiping the encounter table.")
--		end
--	end

	_detalhes.time_type = _detalhes.time_type_original

	_detalhes:CheckChatOnZoneChange(zoneType)

	if _detalhes.debug then
		_detalhes:Msg("(debug) zone change:", _detalhes.zone_name, "is a", _detalhes.zone_type, "zone.")
	end

	if _detalhes.is_in_arena and zoneType ~= "arena" then
		_detalhes:LeftArena()
	end

	if _detalhes.is_in_battleground and zoneType ~= "pvp" then
		_detalhes.is_in_battleground = nil
		_detalhes.time_type = _detalhes.time_type_original
	end

	if zoneType == "pvp" then --> battlegrounds
		if _detalhes.debug then
			_detalhes:Msg("(debug) zone type is now 'pvp'.")
		end

		_detalhes.is_in_battleground = true

		if _in_combat and not _current_combat.pvp then
			_detalhes:SairDoCombate()
		end

		if not _in_combat then
			_detalhes:EntrarEmCombate()
		end

		_current_combat.pvp = true
		_current_combat.is_pvp = {name = zoneName, mapid = zoneMapID}

		if _detalhes.use_battleground_server_parser then
			if _detalhes.time_type == 1 then
				_detalhes.time_type_original = 1
				_detalhes.time_type = 2
			end
		else
			if _detalhes.force_activity_time_pvp then
				_detalhes.time_type_original = _detalhes.time_type
				_detalhes.time_type = 1
			end
		end
	elseif zoneType == "arena" then
		if _detalhes.debug then
			_detalhes:Msg("(debug) zone type is now 'arena'.")
		end

		if _detalhes.force_activity_time_pvp then
			_detalhes.time_type_original = _detalhes.time_type
			_detalhes.time_type = 1
		end

		if not _detalhes.is_in_arena then
			--> reset spec cache if broadcaster requested
			if _detalhes.streamer_config.reset_spec_cache then
				wipe(_detalhes.cached_specs)
			end
		end

		_detalhes.is_in_arena = true
		_detalhes:EnteredInArena()
	else
		local inInstance = IsInInstance()
		if (zoneType == "raid" or zoneType == "party") and inInstance then
			_detalhes:CheckForAutoErase(zoneMapID)

			--> if the current raid is current tier raid, pre-load the storage database
			if zoneType == "raid" then
				if _detalhes.InstancesToStoreData[zoneMapID] then
					_detalhes.ScheduleLoadStorage()
				end
			end
		end

		if _detalhes:IsInInstance() then
			_detalhes.last_instance = zoneMapID
		end

--		if _current_combat.pvp then
--			_current_combat.pvp = false
--		end
	end

	_detalhes:DispatchAutoRunCode("on_zonechanged")

	_detalhes:SchedulePetUpdate(7)
	_detalhes:CheckForPerformanceProfile()
end

function _detalhes.parser_functions:PLAYER_ENTERING_WORLD(...)
	return _detalhes.parser_functions:ZONE_CHANGED_NEW_AREA(...)
end

-- ~encounter
function _detalhes.parser_functions:ENCOUNTER_START(encounterID, encounterName, difficultyID, raidSize)
	if _detalhes.debug then
		_detalhes:Msg("(debug) |cFFFFFF00ENCOUNTER_START|r event triggered.")
	end

	_detalhes.latest_ENCOUNTER_END = _detalhes.latest_ENCOUNTER_END or 0
	if _detalhes.latest_ENCOUNTER_END + 10 > _GetTime() then
		return
	end

	--> reset the First Hit / Who pulled capture for this new pull
	_detalhes.FirstHitName = nil
	_detalhes.FirstHitSerial = nil
	_detalhes.FirstHitSpell = nil
	_detalhes.WhoAggroRetries = nil

	--> leave the current (trash) combat when the encounter starts, so the boss gets its own clean segment.
	--> after this SairDoCombate the next boss damage event creates a fresh combat, and EntrarEmCombate
	--> flags it as is_boss via boss_found() because encounter_table.id is set below.
	if (_in_combat and not _detalhes.tabela_vigente.is_boss) then
		_detalhes:SairDoCombate()
	end

	if not _detalhes.WhoAggroTimer and _detalhes.announce_firsthit.enabled then
		_detalhes.WhoAggroTimer = C_Timer.NewTicker(0.5, who_aggro, 1)
	end

	if IsInGuild() and IsInRaid() and _detalhes.announce_damagerecord.enabled and _detalhes.StorageLoaded then
		_detalhes.TellDamageRecord = C_Timer.NewTicker(0.6, _detalhes.PrintEncounterRecord, 1)
		_detalhes.TellDamageRecord.Boss = encounterID
		_detalhes.TellDamageRecord.Diff = difficultyID
	end

	_current_encounter_id = encounterID
	_detalhes.boss1_health_percent = 1

	local dbm_mod, dbm_time = _detalhes.encounter_table.DBM_Mod, _detalhes.encounter_table.DBM_ModTime
	_table_wipe(_detalhes.encounter_table)

	local zoneMapID = _detalhes.zone_id

	--print(encounterID, encounterName, difficultyID, raidSize)
	_detalhes.encounter_table.phase = 1

	--store the encounter time inside the encounter table for the encounter plugin
	_detalhes.encounter_table["start"] = _GetTime()
	_detalhes.encounter_table["end"] = nil
	_detalhes.encounter_table.id = encounterID
	_detalhes.encounter_table.name = encounterName
	_detalhes.encounter_table.diff = difficultyID
	_detalhes.encounter_table.size = raidSize
	_detalhes.encounter_table.zone = _detalhes.zone_name
	_detalhes.encounter_table.mapid = zoneMapID

	if dbm_mod and dbm_time == time() then --pode ser time() � usado no start pra saber se foi no mesmo segundo.
		_detalhes.encounter_table.DBM_Mod = dbm_mod
	end

	local encounter_start_table = _detalhes:GetEncounterStartInfo(zoneMapID, encounterID)
	if encounter_start_table then
		if encounter_start_table.delay then
			if type(encounter_start_table.delay) == "function" then
				local delay = encounter_start_table.delay()
				if delay then
					_detalhes.encounter_table["start"] = _GetTime() + delay
				end
			else
				_detalhes.encounter_table["start"] = _GetTime() + encounter_start_table.delay
			end
		end

		if encounter_start_table.func then
			encounter_start_table:func()
		end
	end

	local encounter_table, boss_index = _detalhes:GetBossEncounterDetailsFromEncounterId(zoneMapID, encounterID)
	if encounter_table then
		_detalhes.encounter_table.index = boss_index
	end

	_detalhes:SendEvent("COMBAT_ENCOUNTER_START", nil, encounterID, encounterName, difficultyID, raidSize)
end

function _detalhes.parser_functions:ENCOUNTER_END(...)
	if _detalhes.debug then
		_detalhes:Msg("(debug) |cFFFFFF00ENCOUNTER_END|r event triggered.")
	end

	_current_encounter_id = nil

	local _, instanceType = GetInstanceInfo() --> let's make sure it isn't a dungeon
	if _detalhes.zone_type == "party" or instanceType == "party" then
		if _detalhes.debug then
			_detalhes:Msg("(debug) the zone type is 'party', ignoring ENCOUNTER_END.")
		end
		--return --rnu encounter end for dungeons as well
	end

	local encounterID, encounterName, difficultyID, raidSize, endStatus = ...

	--_detalhes:Msg("encounter against|cFFFFC000", encounterName, "|rended.")

	if not _detalhes.encounter_table.start then
		return
	end

	_detalhes.latest_ENCOUNTER_END = _detalhes.latest_ENCOUNTER_END or 0
	if _detalhes.latest_ENCOUNTER_END + 15 > _GetTime() then
		return
	end

	--_detalhes.latest_ENCOUNTER_END = _detalhes._tempo
	_detalhes.latest_ENCOUNTER_END = _GetTime()
	_detalhes.encounter_table["end"] = _GetTime() -- 0.351

	if _in_combat then
		if endStatus then
			_detalhes.encounter_table.kill = false
			_detalhes:SairDoCombate(false, {encounterID, encounterName, difficultyID, raidSize, endStatus}) --wipe
		else
			_detalhes.encounter_table.kill = true
			_detalhes:SairDoCombate(true, {encounterID, encounterName, difficultyID, raidSize, endStatus}) --killed
		end
	else
		if (_detalhes.tabela_vigente:GetEndTime() or 0) + 2 >= _detalhes.encounter_table["end"] then
			_detalhes.tabela_vigente:SetStartTime(_detalhes.encounter_table["start"])
			_detalhes.tabela_vigente:SetEndTime(_detalhes.encounter_table["end"])
			_detalhes:AtualizaGumpPrincipal(-1, true)
		end
	end

	_detalhes:SendEvent("COMBAT_ENCOUNTER_END", nil, ...)

	_table_wipe(_detalhes.encounter_table)

	return true
end

function _detalhes.parser_functions:UNIT_PET(...)
	_detalhes.container_pets:Unpet(...)
	_detalhes:SchedulePetUpdate(1)
end

function _detalhes.parser_functions:PLAYER_REGEN_DISABLED(...)
	if _detalhes.zone_type == "pvp" and not _detalhes.use_battleground_server_parser then
		if _in_combat then
			_detalhes:SairDoCombate()
		end

		_detalhes:EntrarEmCombate()
	end

	if not _detalhes:CaptureGet("damage") then
		_detalhes:EntrarEmCombate()
	end

	--> essa parte do solo mode ainda sera usada?
	if _detalhes.solo and _detalhes.PluginCount.SOLO > 0 then --> solo mode
		local esta_instancia = _detalhes.tabela_instancias[_detalhes.solo]
		esta_instancia.atualizando = true
	end

	for index, instancia in ipairs(_detalhes.tabela_instancias) do
		if instancia.ativa and instancia.hide_in_combat_type ~= 1 then --> 1 = none, we doesn't need to call
			instancia:SetCombatAlpha(nil, nil, true)
		end
	end

	_detalhes:DispatchAutoRunCode("on_entercombat")

	_detalhes.tabela_vigente.CombatStartedAt = GetTime()
end

--in case the player left the raid during the encounter
local check_for_encounter_end = function()
	if not _current_encounter_id then
		return
	end

	if IsInRaid() then
		--raid
		local inCombat = false
		for i = 1, GetNumGroupMembers() do
			if UnitAffectingCombat("raid" .. i) then
				inCombat = true
				break
			end
		end

		if not inCombat then
			_current_encounter_id = nil
		end
	elseif IsInGroup() then
		--party(dungeon)
		local inCombat = false
		for i = 1, GetNumGroupMembers() -1 do
			if UnitAffectingCombat("party" .. i) then
				inCombat = true
				break
			end
		end

		if not inCombat then
			_current_encounter_id = nil
		end
	else
		_current_encounter_id = nil
	end
end

--> this function is guaranteed to run after a combat is done
--> can also run when the player leaves combat state(regen enabled)
function _detalhes:RunScheduledEventsAfterCombat(OnRegenEnabled)
	if _detalhes.debug then
		_detalhes:Msg("(debug) running scheduled events after combat end.")
	end

	--when the user requested data from the storage but is in combat lockdown
	if _detalhes.schedule_storage_load then
		_detalhes.schedule_storage_load = nil
		_detalhes.ScheduleLoadStorage()
	end

	--store a boss encounter when out of combat since it might need to load the storage
	if _detalhes.schedule_store_boss_encounter then
		if not _detalhes.logoff_saving_data then
			--_detalhes.StoreEncounter()
			local successful, errortext = pcall(_detalhes.StoreEncounter)
			if not successful then
				_detalhes:Msg("error occurred on StoreEncounter():", errortext)
			end
		end

		_detalhes.schedule_store_boss_encounter = nil
	end

	--when a large amount of data has been removed and the player is in combat, schedule to run the hard garbage collector(the blizzard one, not the details! internal)
	if _detalhes.schedule_hard_garbage_collect then
		if _detalhes.debug then
			_detalhes:Msg("(debug) found schedule collectgarbage().")
		end

		_detalhes.schedule_hard_garbage_collect = false
		collectgarbage()
	end

	for index, instancia in ipairs(_detalhes.tabela_instancias) do
		if instancia.ativa and instancia.hide_in_combat_type ~= 1 then --> 1 = none, we doesn't need to call
			instancia:SetCombatAlpha(nil, nil, true)
		end
	end

	if not OnRegenEnabled then
		_table_wipe(bitfield_swap_cache)
		_table_wipe(ignore_actors)
		_detalhes:DispatchAutoRunCode("on_leavecombat")
	end

	if _detalhes.solo and _detalhes.PluginCount.SOLO > 0 then --code too old and I don't have documentation for it
		if _detalhes.SoloTables.Plugins[_detalhes.SoloTables.Mode].Stop then
			_detalhes.SoloTables.Plugins[_detalhes.SoloTables.Mode].Stop()
		end
	end

	--deprecated shcedules
	do
		if _detalhes.schedule_add_to_overall and #_detalhes.schedule_add_to_overall > 0 then --deprecated(combat are now added immediatelly since there's no script run too long)
			if _detalhes.debug then
				_detalhes:Msg("(debug) adding ", #_detalhes.schedule_add_to_overall, "combats in queue to overall data.")
			end

			for i = #_detalhes.schedule_add_to_overall, 1, -1 do
				local CombatToAdd = tremove(_detalhes.schedule_add_to_overall, i)
				if CombatToAdd then
					_detalhes.historico:adicionar_overall(CombatToAdd)
				end
			end
		end

		if _detalhes.schedule_flag_boss_components then --deprecated(combat are now added immediatelly since there's no script run too long)
			_detalhes.schedule_flag_boss_components = false
			_detalhes:FlagActorsOnBossFight()
		end

		if _detalhes.schedule_remove_overall then --deprecated(combat are now added immediatelly since there's no script run too long)
			if _detalhes.debug then
				_detalhes:Msg("(debug) found schedule overall data clean up.")
			end

			_detalhes.schedule_remove_overall = false
			_detalhes.tabela_historico:resetar_overall()
		end

		if _detalhes.wipe_called and false then --disabled
			_detalhes.wipe_called = nil
			_detalhes:CaptureSet(nil, "damage", true)
			_detalhes:CaptureSet(nil, "energy", true)
			_detalhes:CaptureSet(nil, "aura", true)
			_detalhes:CaptureSet(nil, "energy", true)
			_detalhes:CaptureSet(nil, "spellcast", true)

			_detalhes:CaptureSet(false, "damage", false, 10)
			_detalhes:CaptureSet(false, "energy", false, 10)
			_detalhes:CaptureSet(false, "aura", false, 10)
			_detalhes:CaptureSet(false, "energy", false, 10)
			_detalhes:CaptureSet(false, "spellcast", false, 10)
		end
	end
end

local function sair_do_combate()
	_detalhes.tabela_vigente.playing_solo = true
	_detalhes:SairDoCombate()
end

function _detalhes.parser_functions:PLAYER_REGEN_ENABLED(...)
	if _detalhes.debug then
		_detalhes:Msg("(debug) |cFFFFFF00PLAYER_REGEN_ENABLED|r event triggered.")

		print("combat lockdown:", InCombatLockdown())
		print("affecting combat:", UnitAffectingCombat("player"))

		if _current_encounter_id and IsInInstance() then
			print("has a encounter ID")
			print("player is dead:", UnitHealth("player") < 1)
		end
	end

	for _, npcID in _ipairs(_detalhes.cache_dead_npc) do
		if _detalhes.encounter_table and _detalhes.encounter_table.id == npcID then
			local mapID = _detalhes.zone_id
			local bossIDs = _detalhes:GetBossIds(mapID)
			if not bossIDs then
				for id, data in _pairs(_detalhes.EncounterInformation) do
					if data.name == _detalhes.zone_name then
						bossIDs = _detalhes:GetBossIds(id)
						mapID = id
						break
					end
				end
			end

			local bossIndex = bossIDs and bossIDs[npcID]
			if bossIndex then
				local _, _, _, _, maxPlayers = GetInstanceInfo()
				local difficulty = GetInstanceDifficulty()
				_detalhes.parser_functions:ENCOUNTER_END(npcID, _detalhes:GetBossName(mapID, bossIndex), difficulty, maxPlayers)
				break
			end
		end
	end

	--elapsed combat time
	_detalhes.LatestCombatDone = GetTime()
	_detalhes.tabela_vigente.CombatEndedAt = GetTime()
	_detalhes.tabela_vigente.TotalElapsedCombatTime = _detalhes.tabela_vigente.CombatEndedAt -(_detalhes.tabela_vigente.CombatStartedAt or 0)

	--
	C_Timer.After(10, check_for_encounter_end)

	--> playing alone, just finish the combat right now
	if not _IsInGroup() and not IsInRaid() then
		C_Timer.After(1, sair_do_combate)
	else
		--is in a raid or party group
		C_Timer.After(1, function()
			local inCombat
			if IsInRaid() then
				--raid
				local inCombat = false
				for i = 1, GetNumGroupMembers() do
					if UnitAffectingCombat("raid" .. i) then
						inCombat = true
						break
					end
				end

				if not inCombat then
					_detalhes:RunScheduledEventsAfterCombat(true)
				end
			elseif IsInGroup() then
				--party(dungeon)
				local inCombat = false
				for i = 1, GetNumGroupMembers() -1 do
					if(UnitAffectingCombat("party" .. i)) then
						inCombat = true
						break
					end
				end

				if not inCombat then
					_detalhes:RunScheduledEventsAfterCombat(true)
				end
			end
		end)
	end
end

function _detalhes.parser_functions:PLAYER_TALENT_UPDATE()
	if IsInGroup() or IsInRaid() then
		if _detalhes.SendTalentTimer and not _detalhes.SendTalentTimer._cancelled then
			_detalhes.SendTalentTimer:Cancel()
		end

		_detalhes.SendTalentTimer = C_Timer.NewTicker(11, function()
			_detalhes:SendCharacterData()
		end, 1)
	end
end

function _detalhes.parser_functions:ACTIVE_TALENT_GROUP_CHANGED()
	local specIndex = DetailsFramework.GetSpecialization()
	if specIndex then
		local specID = DetailsFramework.GetSpecializationInfo(specIndex)
		if specID and specID ~= 0 then
			local guid = UnitGUID("player")
			if guid then
				_detalhes.cached_specs[guid] = specID
			end
		end
	end

	if IsInGroup() or IsInRaid() then
		if _detalhes.SendTalentTimer and not _detalhes.SendTalentTimer._cancelled then
			_detalhes.SendTalentTimer:Cancel()
		end

		_detalhes.SendTalentTimer = C_Timer.NewTicker(11, function()
			_detalhes:SendCharacterData()
		end, 1)
	end
end

--> this is mostly triggered when the player enters in a dual against another player
function _detalhes.parser_functions:UNIT_FACTION(unit)
	if true then
		--> disable until figure out how to make this work properlly
		--> at the moment this event is firing at bgs, arenas, etc making horde icons to show at random
		return
	end

	--> check if outdoors
	--unit was nil, nameplate might bug here, it should track after the event
	if _detalhes.zone_type == "none" and unit then
		local serial = UnitGUID(unit)
		--> the serial is valid and isn't THE player and the serial is from a player?
		if serial and serial ~= UnitGUID("player") and serial:find("Player") then
			_detalhes.duel_candidates[serial] = GetTime()

			local playerName = _detalhes:GetCLName(unit)

			--> check if the player is inside the current combat and flag the objects
			if playerName and _current_combat then
				local enemyPlayer1 = _current_combat:GetActor(1, playerName)
				local enemyPlayer2 = _current_combat:GetActor(2, playerName)
				local enemyPlayer3 = _current_combat:GetActor(3, playerName)
				local enemyPlayer4 = _current_combat:GetActor(4, playerName)
				if enemyPlayer1 then
					--> set to show when the player is solo play
					enemyPlayer1.grupo = true
					enemyPlayer1.enemy = true

					if IsInGroup() then
						--> broadcast the enemy to group members so they can "watch" the damage
					end
				end

				if enemyPlayer2 then
					enemyPlayer2.grupo = true
					enemyPlayer2.enemy = true
				end

				if enemyPlayer3 then
					enemyPlayer3.grupo = true
					enemyPlayer3.enemy = true
				end

				if enemyPlayer4 then
					enemyPlayer4.grupo = true
					enemyPlayer4.enemy = true
				end
			end
		end
	end
end

function _detalhes.parser_functions:PLAYER_ROLES_ASSIGNED(...)
	if _detalhes.last_assigned_role ~= UnitGroupRolesAssigned("player") then
		_detalhes:CheckSwitchOnLogon(true)
		_detalhes.last_assigned_role = UnitGroupRolesAssigned("player")
	end
end

function _detalhes:InGroup()
	return _detalhes.in_group
end

function _detalhes.parser_functions:PARTY_MEMBERS_CHANGED(...)
	_detalhes.parser_functions:RAID_ROSTER_UPDATE(...)
end

--> Getting up after a death. While dead the client sees none of the group, so
--> UnitGUID("raid"..i) answers nil and the member cache built at the pull is
--> incomplete: actors first hitting after our death fail the IsInCache() test,
--> are not marked as group members and vanish from Damage Done. Everybody is
--> visible again now, so rebuild the cache in place, keeping the fight running.
local function rebuildRaidCacheAfterDeath()
	if not _detalhes.tabela_vigente then
		return
	end

	--> only the guid cache is refreshed; the roster table is additive, so
	--> members already recorded for this fight stay recorded
	_detalhes:UptadeRaidMembersCache()
end

function _detalhes.parser_functions:PLAYER_ALIVE()
	rebuildRaidCacheAfterDeath()
end

function _detalhes.parser_functions:PLAYER_UNGHOST()
	rebuildRaidCacheAfterDeath()
end

--> A phase that splits the raid (Kalecgos' Spectral Realm) hides one half of
--> the group from the other with no death and no roster event, so the two
--> rebuild hooks above never fire and the half built at the pull stays half
--> built. Poll while the cache is known to be incomplete: each pass picks up
--> whoever became visible, and raid_members_seen keeps the rest.
local raidCachePoller = CreateFrame("Frame")
local raidCachePollElapsed = 0
raidCachePoller:SetScript("OnUpdate", function(self, elapsed)
	raidCachePollElapsed = raidCachePollElapsed + elapsed
	if raidCachePollElapsed < 2 then
		return
	end
	raidCachePollElapsed = 0

	if _detalhes.raid_cache_incomplete and _detalhes.tabela_vigente then
		_detalhes:UptadeRaidMembersCache()
	end
end)

function _detalhes.parser_functions:RAID_ROSTER_UPDATE(...)
	if not _detalhes.in_group then
		_detalhes.in_group = IsInGroup() or IsInRaid()

		if _detalhes.in_group then
			--> entrou num grupo
			_detalhes:IniciarColetaDeLixo(true)
			_detalhes:WipePets()
			_detalhes:SchedulePetUpdate(1)
			_detalhes:InstanceCall(_detalhes.SetCombatAlpha, nil, nil, true)
			_detalhes:CheckSwitchOnLogon()
			_detalhes:CheckVersion()
			_detalhes:SendEvent("GROUP_ONENTER")

			_detalhes:DispatchAutoRunCode("on_groupchange")

			wipe(_detalhes.trusted_characters)
			C_Timer.After(5, _detalhes.ScheduleSyncPlayerActorData)
		end

	else
		_detalhes.in_group = IsInGroup() or IsInRaid()

		if not _detalhes.in_group then
			--> saiu do grupo
			_detalhes:IniciarColetaDeLixo(true)
			_detalhes:WipePets()
			_detalhes:SchedulePetUpdate(1)
			_table_wipe(_detalhes.details_users)
			_detalhes:InstanceCall(_detalhes.SetCombatAlpha, nil, nil, true)
			_detalhes:CheckSwitchOnLogon()
			_detalhes:SendEvent("GROUP_ONLEAVE")

			_detalhes:DispatchAutoRunCode("on_groupchange")

			wipe(_detalhes.trusted_characters)
		else
			--> ainda esta no grupo
			_detalhes:SchedulePetUpdate(2)

			--> send char data
			if _detalhes.SendCharDataOnGroupChange and not _detalhes.SendCharDataOnGroupChange._cancelled then
				return
			end
			_detalhes.SendCharDataOnGroupChange = C_Timer.NewTicker(11, function()
				_detalhes:SendCharacterData()
				_detalhes.SendCharDataOnGroupChange = nil
			end, 1)
		end
	end

	_detalhes:SchedulePetUpdate(6)
end

function _detalhes.parser_functions:CHAT_MSG_BG_SYSTEM_NEUTRAL(msg)
	if not msg then return end

	local timerType, timeSeconds, totalTime = GetStartTimeData(msg)
	if not timerType and not timeSeconds and not totalTime then return end

	if _detalhes.debug then
		_detalhes:Msg("(debug) found a timer.")
	end

	if _detalhes.is_in_arena then
		if _detalhes.debug then
			_detalhes:Msg("(debug) timer is an arena countdown.")
		end

		_detalhes:StartArenaSegment(timerType, timeSeconds, totalTime)
	elseif _detalhes.is_in_battleground then
		if _detalhes.debug then
			_detalhes:Msg("(debug) timer is a battleground countdown.")
		end

		if _detalhes.start_battleground then
			_detalhes:CancelTimer(_detalhes.start_battleground, true)
		end

		_detalhes.start_battleground = _detalhes:ScheduleTimer("CreateBattlegroundSegment", timeSeconds)
	end
end

function _detalhes:CreateBattlegroundSegment()
	if _in_combat then
		_detalhes.tabela_vigente.discard_segment = true
		_detalhes:SairDoCombate()
	end

	_detalhes:EntrarEmCombate()
end

-- ~load
local start_details = function()
	if not _detalhes.gump then
		--> failed to load the framework.
		if not _detalhes.instance_load_failed then
			_detalhes:CreatePanicWarning()
		end

		_detalhes.instance_load_failed.text:SetText("Framework for Details! isn't loaded.\nIf you just updated the addon, please reboot the game client.\nWe apologize for the inconvenience and thank you for your comprehension.")
		return
	end

	--> cooltip
	if not _G.GameCooltip then
		_detalhes.popup = _G.GameCooltip
	else
		_detalhes.popup = _G.GameCooltip
	end

	--> check group
	_detalhes.in_group = IsInGroup() or IsInRaid()

	--> write into details object all basic keys and default profile
	_detalhes:ApplyBasicKeys()
	--> check if is first run, update keys for character and global data
	_detalhes:LoadGlobalAndCharacterData()

	--> details updated and not reopened the game client
	if _detalhes.FILEBROKEN then
		return
	end

	--> load all the saved combats
	_detalhes:LoadCombatTables()
	--> load the profiles
	_detalhes:LoadConfig()

	_detalhes:UpdateParserGears()
--	_detalhes:Start()
end

function _detalhes.parser_functions:ADDON_LOADED(addon_name)
	if addon_name == "Details" then
		start_details()
	end
end

local playerLogin = CreateFrame("Frame")
playerLogin:RegisterEvent("PLAYER_LOGIN")
playerLogin:SetScript("OnEvent", function()
	Details:Start()
end)

function _detalhes.parser_functions:UNIT_NAME_UPDATE(...)
	_detalhes:SchedulePetUpdate(5)
end

local parser_functions = _detalhes.parser_functions

function _detalhes:OnEvent(event, ...)
	local func = parser_functions[event]
	if func then
		return func(nil, ...)
	end
end

_detalhes.listener:SetScript("OnEvent", _detalhes.OnEvent)

--> logout function ~save ~logout
local saver = CreateFrame("Frame", nil, UIParent)
saver:RegisterEvent("PLAYER_LOGOUT")
saver:SetScript("OnEvent", function(...)
	if not _detalhes.gump then
		--> failed to load the framework.
		return
	end

	local saver_error = function(errortext)
		_detalhes_global = _detalhes_global or {}
		_detalhes_global.exit_errors = _detalhes_global.exit_errors or {}

		tinsert(_detalhes_global.exit_errors, 1, _detalhes.userversion.." "..errortext)
		tremove(_detalhes_global.exit_errors, 6)
	end

	_detalhes_global.exit_log = {}

	_detalhes.saver_error_func = saver_error

	_detalhes.logoff_saving_data = true

	--> close info window
	if _detalhes.FechaJanelaInfo then
		tinsert(_detalhes_global.exit_log, "1 - Closing Janela Info.")
		xpcall(_detalhes.FechaJanelaInfo, saver_error)
	end

	--> do not save window pos
	if _detalhes.tabela_instancias then
		tinsert(_detalhes_global.exit_log, "2 - Clearing user place from instances.")
		for id, instance in _detalhes:ListInstances() do
			if instance.baseframe then
				instance.baseframe:SetUserPlaced(false)
				--instance.baseframe:SetDontSavePosition(true)
			end
		end
	end

	--> leave combat start save tables
	if _detalhes.in_combat and _detalhes.tabela_vigente then
		tinsert(_detalhes_global.exit_log, "3 - Leaving current combat.")
		xpcall(_detalhes.SairDoCombate, saver_error)
		_detalhes.can_panic_mode = true
	end

	if _detalhes.CheckSwitchOnLogon and _detalhes.tabela_instancias[1] and _detalhes.tabela_instancias and getmetatable(_detalhes.tabela_instancias[1]) then
		tinsert(_detalhes_global.exit_log, "4 - Reversing switches.")
		xpcall(_detalhes.CheckSwitchOnLogon, saver_error)
	end

	if _detalhes.wipe_full_config then
		tinsert(_detalhes_global.exit_log, "5 - Is a full config wipe.")
		_detalhes_global = nil
		_detalhes_database = nil
		return
	end

	--> save the config
	tinsert(_detalhes_global.exit_log, "6 - Saving Config.")
	xpcall(_detalhes.SaveConfig, saver_error)
	tinsert(_detalhes_global.exit_log, "7 - Saving Profiles.")
	xpcall(_detalhes.SaveProfile, saver_error)

	--> save the nicktag cache
	tinsert(_detalhes_global.exit_log, "8 - Saving nicktag cache.")
	_detalhes_database.nick_tag_cache = table_deepcopy(_detalhes_database.nick_tag_cache)
end)
--> end

-- ~parserstart ~startparser

function _detalhes.OnParserEvent(_, _, time, token, who_serial, who_name, who_flags, target_serial, target_name, target_flags, A1, A2, A3, A4, A5, A6, A7, A8, A9, A10, A11, A12)
	local funcao = token_list[token]
	if funcao then
		return funcao(nil, token, time, who_serial, who_name, who_flags, target_serial, target_name, target_flags, A1, A2, A3, A4, A5, A6, A7, A8, A9, A10, A11, A12)
	else
		return
	end
end

_detalhes.parser_frame:SetScript("OnEvent", _detalhes.OnParserEvent)

function _detalhes:UpdateParser()
	_tempo = _detalhes._tempo
end
function _detalhes:UpdatePetsOnParser()
	container_pets = _detalhes.tabela_pets.pets
end

function _detalhes:PrintParserCacheIndexes()
	local amount = 0
	for n, nn in pairs(damage_cache) do
		amount = amount + 1
	end
	print("parser damage_cache", amount)

	amount = 0
	for n, nn in pairs(damage_cache_pets) do
		amount = amount + 1
	end
	print("parser damage_cache_pets", amount)

	amount = 0
	for n, nn in pairs(damage_cache_petsOwners) do
		amount = amount + 1
	end
	print("parser damage_cache_petsOwners", amount)

	amount = 0
	for n, nn in pairs(healing_cache) do
		amount = amount + 1
	end
	print("parser healing_cache", amount)

	amount = 0
	for n, nn in pairs(energy_cache) do
		amount = amount + 1
	end
	print("parser energy_cache", amount)

	amount = 0
	for n, nn in pairs(misc_cache) do
		amount = amount + 1
	end
	print("parser misc_cache", amount)
	print("group damage", #_detalhes.cache_damage_group)
	print("group damage", #_detalhes.cache_healing_group)
end

function _detalhes:GetActorsOnDamageCache()
	return _detalhes.cache_damage_group
end
function _detalhes:GetActorsOnHealingCache()
	return _detalhes.cache_healing_group
end

function _detalhes:ClearParserCache()
	_table_wipe(_detalhes.enemy_casting)
	_table_wipe(_detalhes.recent_class_crits)
	_table_wipe(damage_cache)
	_table_wipe(damage_cache_pets)
	_table_wipe(damage_cache_petsOwners)
	_table_wipe(healing_cache)
	_detalhes:ClearOverhealPending()
	_table_wipe(energy_cache)
	_table_wipe(misc_cache)
	_table_wipe(misc_cache_pets)
	_table_wipe(misc_cache_petsOwners)
	_table_wipe(npcid_cache)

	_table_wipe(ignore_death)
	_table_wipe(reflection_damage)
	_table_wipe(reflection_debuffs)
	_table_wipe(reflection_events)
	_table_wipe(reflection_auras)
	_table_wipe(reflection_dispels)

	damage_cache = setmetatable({}, _detalhes.weaktable)
	damage_cache_pets = setmetatable({}, _detalhes.weaktable)
	damage_cache_petsOwners = setmetatable({}, _detalhes.weaktable)

	healing_cache = setmetatable({}, _detalhes.weaktable)

	energy_cache = setmetatable({}, _detalhes.weaktable)

	misc_cache = setmetatable({}, _detalhes.weaktable)
	misc_cache_pets = setmetatable({}, _detalhes.weaktable)
	misc_cache_petsOwners = setmetatable({}, _detalhes.weaktable)
end

function parser:RevomeActorFromCache(actor_serial, actor_name)
	if actor_name then
		damage_cache[actor_name] = nil
		damage_cache_pets[actor_name] = nil
		damage_cache_petsOwners[actor_name] = nil
		healing_cache[actor_serial] = nil
		energy_cache[actor_name] = nil
		misc_cache[actor_name] = nil
		misc_cache_pets[actor_name] = nil
		misc_cache_petsOwners[actor_name] = nil
	end

	if actor_serial then
		damage_cache[actor_serial] = nil
		damage_cache_pets[actor_serial] = nil
		damage_cache_petsOwners[actor_serial] = nil
		healing_cache[actor_serial] = nil
		energy_cache[actor_serial] = nil
		misc_cache[actor_serial] = nil
		misc_cache_pets[actor_serial] = nil
		misc_cache_petsOwners[actor_serial] = nil
	end
end

--> guids of group members seen at any point this fight. A member the client
--> cannot see right now (out of range, dead, or in a separate phase such as
--> Kalecgos' Spectral Realm) yields no unit token, so a plain rebuild would
--> drop them and they would stop counting as group -> gone from Damage Done.
local raid_members_seen = {}

--> adds one group member to the caches, tolerating the api returning nothing.
--> On 2.4.3 UnitGUID / GetUnitName give nil for a member the client cannot see
--> (out of range, and every member while the player lies dead as a ghost). An
--> unguarded raid_members_cache[nil] = true raises "table index is nil" and
--> aborts the whole function, so the cache stays half built and everything
--> after the call in StartCombat is skipped.
local function cacheGroupMember(roster, unit)
	local guid = _UnitGUID(unit)
	if guid then
		raid_members_cache[guid] = true
		raid_members_seen[guid] = true
	end

	local name = _GetUnitName(unit, true)
	if name then
		roster[name] = true
	end

	return guid ~= nil
end

--> true when the last cache rebuild could not see every group member, so the
--> cache is incomplete and wants rebuilding once they come back into range
_detalhes.raid_cache_incomplete = false

function _detalhes:UptadeRaidMembersCache()
	_table_wipe(raid_members_cache)
	_table_wipe(ignore_actors)

	--> bitfield_swap_cache is deliberately NOT wiped here. It tracks who is
	--> currently faction-swapped (Spectral Realm), which is exactly the state
	--> that makes this rebuild run in the first place: the poller below calls
	--> us every couple of seconds while the group is split, and wiping would
	--> drop the swap marks that the friendly-fire test depends on. The marks
	--> are cleared per player when the debuff falls off, and wholesale at
	--> combat start.
	--> carry over everyone already known for this fight before re-scanning
	for guid in _pairs(raid_members_seen) do
		raid_members_cache[guid] = true
	end

	local roster = _detalhes.tabela_vigente.raid_roster
	local complete = true

	--> ~spectralroster
	--> Fill the name roster from GetRaidRosterInfo before touching the unit
	--> tokens. UnitGUID/GetUnitName answer only for a unit the client can see,
	--> so a member phased out (Kalecgos' Spectral Realm), out of range, or
	--> invisible contributes nothing below and drops out of the roster - which
	--> is what stops his damage being attributed to the group. The raid frame
	--> data behind GetRaidRosterInfo has no such limit; it gives no guid, but
	--> the name is enough for every roster-keyed test.
	if _IsInRaid() and GetRaidRosterInfo then
		for i = 1, _GetNumGroupMembers() do
			local unitName = GetRaidRosterInfo(i)
			if unitName and unitName ~= "" then
				roster[unitName] = true
			end
		end
	end

	if _IsInRaid() then
		for i = 1, _GetNumGroupMembers() do
			if not cacheGroupMember(roster, "raid"..i) then
				complete = false
			end
		end

		--> the player is one of the raid units above, but that lookup fails too
		--> while dead; "player" always resolves, so cache it unconditionally
		cacheGroupMember(roster, "player")

	elseif _IsInGroup() then
		--party
		for i = 1, _GetNumGroupMembers() do
			if not cacheGroupMember(roster, "party"..i) then
				complete = false
			end
		end

		--player
		cacheGroupMember(roster, "player")
	else
		cacheGroupMember(roster, "player")
	end

	_detalhes.raid_cache_incomplete = not complete
end

--> forget the members carried over from the previous fight; called at combat
--> start, right before the first cache build of the new segment
function _detalhes:ResetRaidMembersSeen()
	_table_wipe(raid_members_seen)
end

function _detalhes:IsInCache(playerguid)
	return raid_members_cache[playerguid]
end
--> read-only view of the faction-swap marks, for the Spectral Realm probe
function _detalhes:GetBitfieldSwapCache()
	return bitfield_swap_cache
end

function _detalhes:GetParserPlayerCache()
	return raid_members_cache
end

--serach key: ~cache
function _detalhes:UpdateParserGears()
	--> refresh combat tables
	_current_combat = _detalhes.tabela_vigente
	_current_combat_cleu_events = _current_combat and _current_combat.cleu_events

	--> last events pointer
	last_events_cache = _current_combat.player_last_events
	_death_event_amt = _detalhes.deadlog_events

	--> refresh total containers
	_current_total = _current_combat.totals
	_current_gtotal = _current_combat.totals_grupo

	--> refresh actors containers
	_current_damage_container = _current_combat[1]

	_current_heal_container = _current_combat[2]
	_current_energy_container = _current_combat[3]
	_current_misc_container = _current_combat[4]

	--> refresh data capture options
	_recording_self_buffs = _detalhes.RecordPlayerSelfBuffs
	--_recording_healing = _detalhes.RecordHealingDone
	--_recording_took_damage = _detalhes.RecordRealTimeTookDamage
	_recording_ability_with_buffs = _detalhes.RecordPlayerAbilityWithBuffs
	_in_combat = _detalhes.in_combat

	--> grab the ignored npcid directly from the user profile
	ignored_npcids = _detalhes.npcid_ignored

	if _detalhes.hooks["HOOK_COOLDOWN"].enabled then
		_hook_cooldowns = true
	else
		_hook_cooldowns = false
	end

	if _detalhes.hooks["HOOK_DEATH"].enabled then
		_hook_deaths = true
	else
		_hook_deaths = false
	end

	if _detalhes.hooks["HOOK_BATTLERESS"].enabled then
		_hook_battleress = true
	else
		_hook_battleress = false
	end

	if _detalhes.hooks["HOOK_INTERRUPT"].enabled then
		_hook_interrupt = true
	else
		_hook_interrupt = false
	end

	is_using_spellId_override = _detalhes.override_spellids

	return _detalhes:ClearParserCache()
end

--serach key: ~api
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> details api functions

--> number of combat
function  _detalhes:GetCombatId()
	return _detalhes.combat_id
end

--> if in combat
function _detalhes:IsInCombat()
	return _in_combat
end

function _detalhes:IsInEncounter()
	return _detalhes.encounter_table.id and true or false
end

--> get combat
function _detalhes:GetCombat(_combat)
	if not _combat then
		return _current_combat
	elseif _type(_combat) == "number" then
		if _combat == -1 then --> overall
			return _detalhes.tabela_overall
		elseif _combat == 0 then --> current
			return _current_combat
		else
			return _detalhes.tabela_historico.tabelas[_combat]
		end
	elseif _type(_combat) == "string" then
		if _combat == "overall" then
			return _detalhes.tabela_overall
		elseif _combat == "current" then
			return _current_combat
		end
	end

	return nil
end

function _detalhes:GetAllActors(_combat, _actorname)
	return _detalhes:GetActor(_combat, 1, _actorname), _detalhes:GetActor(_combat, 2, _actorname), _detalhes:GetActor(_combat, 3, _actorname), _detalhes:GetActor(_combat, 4, _actorname)
end

--> get player
function _detalhes:GetPlayer(_actorname, _combat, _attribute)
	return _detalhes:GetActor(_combat, _attribute, _actorname)
end

--> get an actor
function _detalhes:GetActor(_combat, _attribute, _actorname)
	if not _combat then
		_combat = "current" --> current combat
	end

	if not _attribute then
		_attribute = 1 --> damage
	end

	if not _actorname then
		_actorname = _detalhes.playername
	end

	if _combat == 0 or _combat == "current" then
		local actor = _detalhes.tabela_vigente(_attribute, _actorname)
		if actor then
			return actor
		else
			return nil --_detalhes:NewError("Current combat doesn't have an actor called ".. _actorname)
		end
	elseif _combat == -1 or _combat == "overall" then
		local actor = _detalhes.tabela_overall(_attribute, _actorname)
		if actor then
			return actor
		else
			return nil --_detalhes:NewError("Combat overall doesn't have an actor called ".. _actorname)
		end
	elseif type(_combat) == "number" then
		local _combatOnHistoryTables = _detalhes.tabela_historico.tabelas[_combat]
		if _combatOnHistoryTables then
			local actor = _combatOnHistoryTables(_attribute, _actorname)
			if actor then
				return actor
			else
				return nil --_detalhes:NewError("Combat ".. _combat .." doesn't have an actor called ".. _actorname)
			end
		else
			return nil --_detalhes:NewError("Combat ".._combat.." not found.")
		end
	else
		return nil --_detalhes:NewError("Couldn't find a combat object for passed parameters")
	end
end