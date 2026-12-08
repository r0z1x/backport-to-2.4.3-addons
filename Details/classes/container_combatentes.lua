-- actor container file

	local _detalhes = 		_G._detalhes
	local DF = DetailsFramework
	local _

	local CONST_CLIENT_LANGUAGE = DF.ClientLanguage

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers

	local _UnitClass = UnitClass --api local
	local _IsInInstance = IsInInstance --api local
	local _UnitGUID = UnitGUID --api local
	local strsplit = strsplit --api local

	local _setmetatable = setmetatable --lua local
	local _getmetatable = getmetatable --lua local
	local _bit_band = bit.band --lua local
	local _table_sort = table.sort --lua local
	local _table_wipe = wipe --lua local
	local _ipairs = ipairs --lua local
	local _pairs = pairs --lua local

	local AddUnique = DetailsFramework.table.addunique --framework
	local UnitGroupRolesAssigned = DetailsFramework.UnitGroupRolesAssigned --framework

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> name recovery for actors the combat log did not name
--
--> On 2.4.3 the combat log omits the source name for units outside the client's
--> visibility range, so several different players arrive with the same empty /
--> UNKNOWN name. Actors are looked up by NAME (_NameIndexTable), so every one of
--> them collapses into a single "Unknown" row and their damage is summed there.
--> The guid is still present, so it is resolved against the raid/party roster.
--> Only the name is recovered here; nothing else about the actor changes.

	local guidToName = nil --built lazily, dropped when the group changes

	--> class by guid, and name by guid, kept ACROSS roster rebuilds.
	--> UnitClass()/UnitName() only answer for a unit the client can currently
	--> see. While the player lies dead the group leaves visibility range, so an
	--> actor first seen after the death resolves to no class at all and stops
	--> counting as a group member (see PegarCombatente / read_actor_flag), which
	--> drops the player from Damage Done entirely. Both maps are therefore
	--> sticky: once a member's class is learned it is remembered for the
	--> session, and only ever overwritten by a fresh successful lookup.
	local guidToClassSticky = {}
	local guidToNameSticky = {}

	--> remembers whatever the api was willing to tell us about this unit
	local function learnUnit(unit)
		local guid = _UnitGUID(unit)
		if not guid then
			return nil
		end

		local unitName = UnitName(unit)
		if unitName and unitName ~= "" and unitName ~= UNKNOWN then
			guidToNameSticky[guid] = unitName
		end

		local _, engClass = _UnitClass(unit)
		if engClass and engClass ~= "" then
			guidToClassSticky[guid] = engClass
		end

		return guid, guidToNameSticky[guid]
	end

	--> class by NAME, learned from GetRaidRosterInfo. The sticky maps above are
	--> keyed by guid, which UnitGUID only gives for a unit the client can see -
	--> so a member who was never visible this session has no entry at all.
	--> GetRaidRosterInfo answers for every raid member regardless of visibility,
	--> phase or range (it reads the raid frame data, not the object manager),
	--> but it reports name and class WITHOUT a guid. Keyed by name, it is the
	--> only source that covers a player sitting in Kalecgos' Spectral Realm.
	local nameToClassRoster = {}

	--> true while the name belongs to the current raid/party, whatever the
	--> client can currently see. Read by the group test in PegarCombatente.
	local nameInGroupRoster = {}

	local function learnRoster()
		_table_wipe(nameToClassRoster)
		_table_wipe(nameInGroupRoster)

		local numRaid = GetNumRaidMembers and GetNumRaidMembers() or 0
		if numRaid > 0 then
			for i = 1, numRaid do
				--> name, rank, subgroup, level, class(localised), fileName(english)
				local unitName, _, _, _, _, fileName = GetRaidRosterInfo(i)
				if unitName and unitName ~= "" and unitName ~= UNKNOWN then
					nameInGroupRoster[unitName] = true
					if fileName and fileName ~= "" then
						nameToClassRoster[unitName] = fileName
					end
				end
			end
		end

		--> GetRaidRosterInfo covers raids only; party members and the player
		--> himself still come from the unit tokens, which resolve for them.
		local playerName = UnitName("player")
		if playerName then
			nameInGroupRoster[playerName] = true
			local _, playerClass = _UnitClass("player")
			if playerClass then
				nameToClassRoster[playerName] = playerClass
			end
		end
	end

	--> walks the whole group, refreshing what is visible right now
	local function learnGroup()
		local numRaid = GetNumRaidMembers and GetNumRaidMembers() or 0
		if numRaid > 0 then
			for i = 1, numRaid do
				learnUnit("raid" .. i)
			end
		else
			local numParty = GetNumPartyMembers and GetNumPartyMembers() or 0
			for i = 1, numParty do
				learnUnit("party" .. i)
			end
		end
		learnUnit("player")

		--> and the part the unit tokens cannot reach
		learnRoster()
	end

	--> english class for a player name, from the raid roster. Survives the
	--> player being invisible to the client, unlike UnitClass(name).
	local function getRosterClass(nome)
		if not nome or nome == "" then
			return nil
		end
		return nameToClassRoster[nome]
	end

	--> is this name a current group member, regardless of visibility?
	local function isNameInGroup(nome)
		if not nome or nome == "" then
			return false
		end
		return nameInGroupRoster[nome] and true or false
	end

	--> exported so the parser can apply the same visibility-independent test
	function _detalhes:IsNameInGroupRoster(nome)
		return isNameInGroup(nome)
	end

	--> english class token for a guid, or nil - survives the unit going out of
	--> range, unlike UnitClass(). Exported for the actor class lookup below.
	local function getCachedClass(serial)
		if not serial or serial == "" or serial == "ns" then
			return nil
		end
		return guidToClassSticky[serial]
	end

	local function buildGuidNameMap()
		guidToName = {}
		--> refresh the sticky maps first: anything visible right now is recorded
		learnGroup()

		local numRaid = GetNumRaidMembers and GetNumRaidMembers() or 0
		if numRaid > 0 then
			for i = 1, numRaid do
				local guid = _UnitGUID("raid" .. i)
				if guid then
					guidToName[guid] = guidToNameSticky[guid]
				end
			end
		else
			local numParty = GetNumPartyMembers and GetNumPartyMembers() or 0
			for i = 1, numParty do
				local guid = _UnitGUID("party" .. i)
				if guid then
					guidToName[guid] = guidToNameSticky[guid]
				end
			end
		end

		local playerGuid = _UnitGUID("player")
		if playerGuid then
			guidToName[playerGuid] = guidToNameSticky[playerGuid]
		end

		--> a member out of range has no unit token at all, so the loops above
		--> cannot reach them; fall back to everything ever learned this session
		for guid, unitName in _pairs(guidToNameSticky) do
			if not guidToName[guid] then
				guidToName[guid] = unitName
			end
		end
	end

	local rosterWatcher = CreateFrame("Frame")
	rosterWatcher:RegisterEvent("RAID_ROSTER_UPDATE")
	rosterWatcher:RegisterEvent("PARTY_MEMBERS_CHANGED")
	rosterWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	--> the group is visible again the moment we are alive and back on our feet;
	--> relearn then, so a death does not leave the maps stale for the fight
	rosterWatcher:RegisterEvent("PLAYER_ALIVE")
	rosterWatcher:RegisterEvent("PLAYER_UNGHOST")
	rosterWatcher:SetScript("OnEvent", function()
		guidToName = nil
		learnGroup()
	end)
	--> PLAYER_ENTERING_WORLD above does the first learn; calling it at file load
	--> would run before the unit api is ready and gain nothing.

	--> 0x400 is OBJECT_TYPE_PLAYER; the named constant is declared further down
	--> the file, after this block, so it cannot be used as an upvalue here.
	local FLAG_OBJECT_TYPE_PLAYER = 0x00000400

	--> true when the combat log gave us no usable name for a PLAYER. Npcs and
	--> mobs are deliberately excluded: an unnamed creature is normal (it is a
	--> nameless trash unit, an environmental source, and so on) and rewriting
	--> those names would split single mobs into many rows.
	local function isUnnamed(nome, flag)
		if not flag or _bit_band(flag, FLAG_OBJECT_TYPE_PLAYER) == 0 then
			return false
		end
		return nome == nil or nome == "" or nome == UNKNOWN or nome == "Unknown"
	end

	--> returns the real name for an unnamed actor, or nil to leave it alone
	local function recoverActorName(serial, nome)
		if not serial or serial == "" or serial == "ns" then
			return nil
		end
		if not guidToName then
			buildGuidNameMap()
		end
		local realName = guidToName[serial]
		if realName then
			return realName
		end
		--> not in the group: keep the actors apart instead of merging them all
		--> into one row, using a short tail of the guid as a discriminator.
		return (nome ~= "" and nome or UNKNOWN or "Unknown") .. "-" .. string.sub(serial, -6)
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

	local combatente =			_detalhes.combatente
	local container_combatentes =	_detalhes.container_combatentes
	local alvo_da_habilidade = 	_detalhes.alvo_da_habilidade
	local atributo_damage =		_detalhes.atributo_damage
	local atributo_heal =			_detalhes.atributo_heal
	local atributo_energy =		_detalhes.atributo_energy
	local atributo_misc =			_detalhes.atributo_misc

	local container_playernpc = 	_detalhes.container_type.CONTAINER_PLAYERNPC
	local container_damage =		_detalhes.container_type.CONTAINER_DAMAGE_CLASS
	local container_heal = 		_detalhes.container_type.CONTAINER_HEAL_CLASS
	local container_heal_target = 	_detalhes.container_type.CONTAINER_HEALTARGET_CLASS
	local container_friendlyfire =	_detalhes.container_type.CONTAINER_FRIENDLYFIRE
	local container_damage_target = _detalhes.container_type.CONTAINER_DAMAGETARGET_CLASS
	local container_energy = 		_detalhes.container_type.CONTAINER_ENERGY_CLASS
	local container_energy_target =	_detalhes.container_type.CONTAINER_ENERGYTARGET_CLASS
	local container_misc = 		_detalhes.container_type.CONTAINER_MISC_CLASS
	local container_misc_target = 	_detalhes.container_type.CONTAINER_MISCTARGET_CLASS
	local container_enemydebufftarget_target = _detalhes.container_type.CONTAINER_ENEMYDEBUFFTARGET_CLASS

	local container_pets = {}

	--> flags
	local REACTION_HOSTILE	=	0x00000040
	local IS_GROUP_OBJECT 	= 	0x00000007
	local REACTION_FRIENDLY	=	0x00000010
	local OBJECT_TYPE_MASK =	0x0000FC00
	local OBJECT_TYPE_OBJECT =	0x00004000
	local OBJECT_TYPE_PETGUARDIAN =	0x00003000
	local OBJECT_TYPE_GUARDIAN =	0x00002000
	local OBJECT_TYPE_PET =		0x00001000
	local OBJECT_TYPE_NPC =		0x00000800
	local OBJECT_TYPE_PLAYER =	0x00000400
	local OBJECT_TYPE_PETS = 	OBJECT_TYPE_PET + OBJECT_TYPE_GUARDIAN

	local KirinTor = GetFactionInfo (1090) or "1"
	local Valarjar = GetFactionInfo (1948) or "1"
	local HighmountainTribe = GetFactionInfo (1828) or "1"
	local CourtofFarondis = GetFactionInfo (1900) or "1"
	local Dreamweavers = GetFactionInfo (1883) or "1"
	local TheNightfallen = GetFactionInfo (1859) or "1"
	local TheWardens = GetFactionInfo (1894) or "1"

	local IsFactionNpc = {
		[KirinTor] = true,
		[Valarjar] = true,
		[HighmountainTribe] = true,
		[CourtofFarondis] = true,
		[Dreamweavers] = true,
		[TheNightfallen] = true,
		[TheWardens] = true,
	}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> api functions

	function container_combatentes:GetActor (actorName)
		local index = self._NameIndexTable [actorName]
		if (index) then
			return self._ActorTable [index]
		end
	end

	function container_combatentes:GetSpellSource (spellid)
		local t = self._ActorTable
		--print ("getting the source", spellid, #t)
		for i = 1, #t do
			if (t[i].spells._ActorTable [spellid]) then
				return t[i].nome
			end
		end
	end

	function container_combatentes:GetAmount (actorName, key)
		key = key or "total"
		local index = self._NameIndexTable [actorName]
		if (index) then
			return self._ActorTable [index] [key] or 0
		else
			return 0
		end
	end

	function container_combatentes:GetTotal (key)
		local total = 0
		key = key or "total"
		for _, actor in _ipairs (self._ActorTable) do
			total = total + (actor [key] or 0)
		end

		return total
	end

	function container_combatentes:GetTotalOnRaid (key, combat)
		local total = 0
		key = key or "total"
		local roster = combat.raid_roster
		for _, actor in _ipairs (self._ActorTable) do
			if (roster [actor.nome]) then
				total = total + (actor [key] or 0)
			end
		end

		return total
	end

	function container_combatentes:ListActors()
		return _ipairs (self._ActorTable)
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> internals

	--> build a new actor container
	function container_combatentes:NovoContainer (tipo_do_container, combat_table, combat_id)
		local _newContainer = {
			funcao_de_criacao = container_combatentes:FuncaoDeCriacao (tipo_do_container),

			tipo = tipo_do_container,

			combatId = combat_id,

			_ActorTable = {},
			_NameIndexTable = {}
		}

		_setmetatable (_newContainer, container_combatentes)

		return _newContainer
	end

	--> try to get the actor class from name
	local function get_actor_class (novo_objeto, nome, flag, serial)
		--> get spec
		if (_detalhes.track_specs) then
			local have_cached = _detalhes.cached_specs [serial]
			if (have_cached) then
				novo_objeto.spec = have_cached
				--> check is didn't changed the spec:
				if (_detalhes.streamer_config.quick_detection) then
					--> validate the spec more times if on quick detection
					_detalhes:ScheduleTimer ("ReGuessSpec", 2, {novo_objeto, self})
					_detalhes:ScheduleTimer ("ReGuessSpec", 4, {novo_objeto, self})
					_detalhes:ScheduleTimer ("ReGuessSpec", 6, {novo_objeto, self})
				end
				_detalhes:ScheduleTimer ("ReGuessSpec", 15, {novo_objeto, self})
				--print (nome, "spec em cache:", have_cached)
			else
				if (_detalhes.streamer_config.quick_detection) then
					--> shoot detection early if in quick detection
					_detalhes:ScheduleTimer ("GuessSpec", 1, {novo_objeto, self, 1})
				else
					_detalhes:ScheduleTimer ("GuessSpec", 3, {novo_objeto, self, 1})
				end
			end
		end

		local _, engClass = _UnitClass (nome or "")

		--> UnitClass() answers by name only while that player is visible to the
		--> client. Out of range - and that is the whole group while we lie dead -
		--> it returns nothing, the actor ends up as UNGROUPPLAYER and stops being
		--> treated as a group member, which drops them from Damage Done. Fall
		--> back to the class remembered from when they were last visible.
		if (not engClass) then
			engClass = getCachedClass (serial)
		end

		--> last resort, and the only one that covers a player the client has
		--> never seen this session: the raid roster, keyed by name. This is the
		--> Spectral Realm case on Kalecgos - a member phased out at the pull has
		--> no guid to look up, so both maps above miss and he would fall through
		--> to UNGROUPPLAYER and vanish from Damage Done.
		if (not engClass) then
			engClass = getRosterClass (nome)
		end

		if (engClass) then
			novo_objeto.classe = engClass
			return
		else
			if (flag) then
				--> conferir se o jogador � um player
				if (_bit_band (flag, OBJECT_TYPE_PLAYER) ~= 0) then
					novo_objeto.classe = "UNGROUPPLAYER"
					return
				elseif (_bit_band (flag, OBJECT_TYPE_PETGUARDIAN) ~= 0) then
					novo_objeto.classe = "PET"
					return
				end
			end

			novo_objeto.classe = "UNKNOW"
			return true
		end
	end

	--> read the actor flag
	local read_actor_flag = function (novo_objeto, dono_do_pet, serial, flag, nome, container_type)

		if (flag) then

			--> � um player
			if (_bit_band (flag, OBJECT_TYPE_PLAYER) ~= 0) then

				if (not _detalhes.ignore_nicktag) then
					novo_objeto.displayName = _detalhes:GetNickname (nome, false, true) --> serial, default, silent
				end
				if (not novo_objeto.displayName) then
					if (_detalhes.remove_realm_from_name) then
						novo_objeto.displayName = nome:gsub (("%-.*"), "")
					else
						novo_objeto.displayName = nome
					end
					--[=[

					if (_IsInInstance() and _detalhes.remove_realm_from_name) then
						novo_objeto.displayName = nome:gsub (("%-.*"), "")

					elseif (_detalhes.remove_realm_from_name) then
						novo_objeto.displayName = nome:gsub (("%-.*"), "%*") --nome = nil

					else
						novo_objeto.displayName = nome
					end
					--]=]
				end

				if (_detalhes.all_players_are_group or _detalhes.immersion_enabled) then
					novo_objeto.grupo = true
				end

				--> ~spectralgroup
				--> The flag test below reads IS_GROUP_OBJECT out of the combat
				--> log. On 2.4.3 the server does not send object flags at all -
				--> the client derives them from what it can currently see and
				--> from the unit's reaction. A player in Kalecgos' Spectral
				--> Realm carries Spectral Realm (44852), a FORCE_REACTION aura
				--> onto faction 960, plus an invisibility aura, so the client
				--> stops calling him friendly AND stops calling him group: the
				--> bit is clear, IsInCache misses him (no guid without
				--> visibility), and he ends up not grupo - which sends his
				--> damage down the friendly-fire branch in the parser instead
				--> of into Damage Done, in both directions across the split.
				--> The raid roster is visibility-independent, so trust it too.
				if ((_bit_band (flag, IS_GROUP_OBJECT) ~= 0 and novo_objeto.classe ~= "UNKNOW" and novo_objeto.classe ~= "UNGROUPPLAYER") or _detalhes:IsInCache (serial) or isNameInGroup (nome)) then
					novo_objeto.grupo = true
				else
					if (_detalhes.pvp_as_group and (_detalhes.tabela_vigente and _detalhes.tabela_vigente.is_pvp) and _detalhes.is_in_battleground) then
						novo_objeto.grupo = true
					end
				end

				--> pvp duel
				if (_detalhes.duel_candidates [serial]) then
					--> check if is recent
					if (_detalhes.duel_candidates [serial]+20 > GetTime()) then
						novo_objeto.grupo = true
						novo_objeto.enemy = true
					end
				end

				if (_detalhes.is_in_arena) then

					local my_team_color = 1

					if (novo_objeto.grupo) then --> is ally
						novo_objeto.arena_ally = true
						novo_objeto.arena_team = my_team_color
					else --> is enemy
						novo_objeto.enemy = true
						novo_objeto.arena_enemy = true
						novo_objeto.arena_team = 1 - my_team_color
					end

					local arena_props = _detalhes.arena_table [nome]

					if (arena_props) then
						novo_objeto.role = arena_props.role

						if (arena_props.role == "NONE") then
							local role = UnitGroupRolesAssigned (nome)
							if (role ~= "NONE") then
								novo_objeto.role = role
							end
						end
					else
					--[[
						local oponentes = GetNumArenaOpponentSpecs()
						local found = false
						for i = 1, oponentes do
							local name = GetUnitName ("arena" .. i, true)
							if (name == nome) then
								local spec = GetArenaOpponentSpec (i)
								if (spec) then
									local id, name, description, icon, role, class = DetailsFramework.GetSpecializationInfoByID (spec) --thanks pas06
									novo_objeto.role = role
									novo_objeto.classe = class
									novo_objeto.enemy = true
									novo_objeto.arena_enemy = true
									found = true
								end
							end
						end

						local role = UnitGroupRolesAssigned (nome)
						if (role ~= "NONE") then
							novo_objeto.role = role
							found = true
						end

						if (not found and nome == _detalhes.playername) then
							local role = UnitGroupRolesAssigned ("player")
							if (role ~= "NONE") then
								novo_objeto.role = role
							end
						end
						]]
					end

					novo_objeto.grupo = true
				end

			--> � um pet
			elseif (dono_do_pet) then
				novo_objeto.owner = dono_do_pet
				novo_objeto.ownerName = dono_do_pet.nome

				if (_IsInInstance() and _detalhes.remove_realm_from_name) then
					novo_objeto.displayName = nome:gsub (("%-.*"), ">")
				else
					novo_objeto.displayName = nome
				end

				--local pet_npc_template = _detalhes:GetNpcIdFromGuid (serial)
				--if (pet_npc_template == 86933) then --viviane
				--	novo_objeto.grupo = true
				--end

			else
				--> anything else that isn't a player or a pet
				novo_objeto.displayName = nome

				--[=[
				--Chromie - From 'The Deaths of Chromie'
				if (serial and type (serial) == "string") then
					if (serial:match ("^Creature%-0%-%d+%-%d+%-%d+%-122663%-%w+$")) then
						novo_objeto.grupo = true
					end
				end
				--]=]
			end

			--> check if is hostile
			if (_bit_band (flag, REACTION_HOSTILE) ~= 0) then

				if (_bit_band (flag, OBJECT_TYPE_PLAYER) == 0) then
					--> is hostile and isn't a player

					if (_bit_band (flag, OBJECT_TYPE_PETGUARDIAN) == 0) then
						--> isn't a pet or guardian
						novo_objeto.monster = true
					end

					if (serial and type (serial) == "string") then
						local npcID = _detalhes:GetNpcIdFromGuid (serial)
						if (npcID and not _detalhes.npcid_pool [npcID] and type (npcID) == "number") then
							_detalhes.npcid_pool [npcID] = nome
						end
					end

				end

			end
		end

	end

	local pet_blacklist = {}
	local pet_tooltip_frame = _G.DetailsPetOwnerFinder
	local pet_text_object = _G ["DetailsPetOwnerFinderTextLeft2"] --not in use
	local follower_text_object = _G ["DetailsPetOwnerFinderTextLeft3"] --not in use

	local find_pet_found_owner = function (ownerName, serial, nome, flag, self)
		local ownerGuid = _UnitGUID (ownerName)
		if (ownerGuid) then
			_detalhes.tabela_pets:Adicionar (serial, nome, flag, ownerGuid, ownerName, 0x00000417)
			local nome_dele, dono_nome, dono_serial, dono_flag = _detalhes.tabela_pets:PegaDono (serial, nome, flag)

			local dono_do_pet
			if (nome_dele and dono_nome) then
				nome = nome_dele
				dono_do_pet = self:PegarCombatente (dono_serial, dono_nome, dono_flag, true, nome)
			end

			return nome, dono_do_pet
		end
	end

	--> check pet owner name with correct declension for ruRU locale (from user 'denis-kam' on github)
	local has_declension_api = type (GetNumDeclensionSets) == "function" and type (DeclineName) == "function"
	local find_name_declension = function (petTooltip, playerName)
		--> the declension API came with Cataclysm; without it the caller falls back to a plain find
		if (not has_declension_api) then
			return false
		end
		--> 2 - male, 3 - female
		for gender = 2, 3 do
			for declensionSet = 1, GetNumDeclensionSets(playerName, gender) do
				--> check genitive case of player name
				local genitive = DeclineName(playerName, gender, declensionSet)
				if petTooltip:find(genitive) then
					return true
				end
			end
		end

		return false
	end

	--> search key: ~petowner
	--> The owner of an unknown pet/guardian is read from line 2/3 of its unit tooltip.
	--> The old test was a bare substring search for every raid member's name, so any
	--> tooltip line that merely contained a name ("Elf" in "Blood Elf", a boss whose
	--> title or description mentions it) made that unit the player's pet - and a boss
	--> filed as a pet moves the whole raid's damage on it into friendly fire.
	--> Now the line has to be an ownership title ("%s's Pet", "%s's Minion", ...) and
	--> the name is looked up inside the owner part only. A unit the log reports as
	--> hostile is never handed to a group member this way.
	local ownership_patterns
	local build_ownership_patterns = function()
		ownership_patterns = {}
		local titles = {
			UNITNAME_TITLE_PET, UNITNAME_TITLE_MINION, UNITNAME_TITLE_GUARDIAN,
			UNITNAME_TITLE_CREATION, UNITNAME_TITLE_COMPANION, UNITNAME_TITLE_CHARM,
			UNITNAME_SUMMON_TITLE1, UNITNAME_SUMMON_TITLE2, UNITNAME_SUMMON_TITLE3,
			UNITNAME_SUMMON_TITLE4, UNITNAME_SUMMON_TITLE5,
		}
		for i = 1, 11 do
			local title = titles [i]
			if (type (title) == "string" and title:find ("%%s")) then
				local pattern = title:gsub ("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
				pattern = pattern:gsub ("%%s", "(.+)")
				ownership_patterns [#ownership_patterns+1] = "^" .. pattern .. "$"
			end
		end
	end

	--> returns the owner part of an ownership title; the whole line when the client
	--> has none of the title strings (nothing to be strict about then)
	local get_owner_part = function (text)
		if (not ownership_patterns) then
			build_ownership_patterns()
		end
		if (#ownership_patterns == 0) then
			return text, true
		end
		for i = 1, #ownership_patterns do
			local owner = text:match (ownership_patterns [i])
			if (owner) then
				return owner
			end
		end
	end

	local find_owner_in_line = function (text, serial, nome, flag, self)
		if (not text or text == "") then
			return
		end
		local ownerPart, loose = get_owner_part (text)
		if (not ownerPart) then
			return
		end

		for playerName, _ in _pairs (_detalhes.tabela_vigente.raid_roster) do
			local pName = playerName
			playerName = playerName:gsub ("%-.*", "") --remove realm name

			--if the user client is in russian language
			--make an attempt to remove declensions from the character's name
			--this is equivalent to remove 's from the owner on enUS
			if (ownerPart == playerName
				or (loose and ownerPart:find (playerName, 1, true))
				or (CONST_CLIENT_LANGUAGE == "ruRU" and (find_name_declension (ownerPart, playerName) or ownerPart:find (playerName, 1, true)))) then
				return find_pet_found_owner (pName, serial, nome, flag, self)
			end
		end
	end

	local find_pet_owner = function (serial, nome, flag, self)
		if (not _detalhes.tabela_vigente) then
			return
		end

		--> hostile to us: not a group member's pet
		if (flag and _bit_band (flag, REACTION_HOSTILE) ~= 0) then
			return
		end

		pet_tooltip_frame:SetOwner (WorldFrame, "ANCHOR_NONE")
		pet_tooltip_frame:SetHyperlink ("unit:" .. (serial or ""))

		local line1 = _G ["DetailsPetOwnerFinderTextLeft2"]
		local found_name, found_owner = find_owner_in_line (line1 and line1:GetText(), serial, nome, flag, self)
		if (found_name) then
			return found_name, found_owner
		end

		local line2 = _G ["DetailsPetOwnerFinderTextLeft3"]
		return find_owner_in_line (line2 and line2:GetText(), serial, nome, flag, self)
	end

	function container_combatentes:PegarCombatente (serial, nome, flag, criar)

		--[[statistics]]-- _detalhes.statistics.container_calls = _detalhes.statistics.container_calls + 1

		--if (flag and nome:find ("Kastfall") and bit.band (flag, 0x2000) ~= 0) then
			--print ("PET:", nome, _detalhes.tabela_pets.pets [serial], container_pets [serial])
		--else
			--print (nome, flag)
		--end

		--> verifica se � um pet, se for confere se tem o nome do dono, se n�o tiver, precisa por
		local dono_do_pet
		serial = serial or "ns"

		if (container_pets [serial]) then --> � um pet reconhecido
			--[[statistics]]-- _detalhes.statistics.container_pet_calls = _detalhes.statistics.container_pet_calls + 1
			local nome_dele, dono_nome, dono_serial, dono_flag = _detalhes.tabela_pets:PegaDono (serial, nome, flag)
			if (nome_dele and dono_nome) then
				nome = nome_dele
				--> guard against self-referential / cyclic pet ownership (corrupt owner serial) to avoid stack overflow
				if (dono_serial and dono_serial ~= serial) then
					dono_do_pet = self:PegarCombatente (dono_serial, dono_nome, dono_flag, true)
				end
			end

		elseif (not pet_blacklist [serial]) then --> verifica se � um pet

			pet_blacklist [serial] = true

			--> try to find the owner
			if (flag and _bit_band (flag, OBJECT_TYPE_PETGUARDIAN) ~= 0) then

				--[[statistics]]-- _detalhes.statistics.container_unknow_pet = _detalhes.statistics.container_unknow_pet + 1
				local find_nome, find_owner = find_pet_owner (serial, nome, flag, self)
				if (find_nome and find_owner) then
					nome, dono_do_pet = find_nome, find_owner
				end
			end
		end

		--> the combat log may not have named this actor (see name recovery above).
		--> resolve it before the name lookup, otherwise every unnamed actor shares
		--> one row and their damage is summed together.
		if isUnnamed (nome, flag) then
			local recovered = recoverActorName (serial, nome)
			if recovered then
				nome = recovered
			end
		end

		--> pega o index no mapa
		local index = self._NameIndexTable [nome]
		--> retorna o actor
		if (index) then
			return self._ActorTable [index], dono_do_pet, nome

		--> n�o achou, criar
		elseif (criar) then

			local novo_objeto = self.funcao_de_criacao (_, serial, nome)
			novo_objeto.nome = nome
			novo_objeto.flag_original = flag
			novo_objeto.serial = serial

			--novo_objeto.grupo = true

			--> seta a classe default para desconhecido, assim nenhum objeto fica com classe nil
			novo_objeto.classe = "UNKNOW"

--8/11 00:57:49.096  SPELL_DAMAGE,
--Creature-0-2084-1220-24968-110715-00002BF677,"Archmage Modera",0x2111,0x0,
--Creature-0-2084-1220-24968-94688-00002BF6A7,"Diseased Grub",0x10a48,0x0,
--220128,"Frost Nova",0x10,Creature-0-2084-1220-24968-94688-00002BF6A7,0000000000000000,63802,311780,0,0,1,0,0,0,4319.26,4710.75,110,10271,-1,16,0,0,0,nil,nil,nil

		-- tipo do container
	------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

			if (self.tipo == container_damage) then --> CONTAINER DAMAGE

				local shouldScanOnce = get_actor_class (novo_objeto, nome, flag, serial)

				read_actor_flag (novo_objeto, dono_do_pet, serial, flag, nome, "damage")

				if (dono_do_pet) then
					AddUnique (dono_do_pet.pets, nome)
				end

				if (self.shadow) then
					if (novo_objeto.grupo and _detalhes.in_combat) then
						_detalhes.cache_damage_group [#_detalhes.cache_damage_group+1] = novo_objeto
					end
				end

				if (novo_objeto.classe == "UNGROUPPLAYER") then --> is a player
					if (_bit_band (flag, REACTION_HOSTILE ) ~= 0) then --> is hostile
						novo_objeto.enemy = true
					end

					--> try to guess his class
					if (self.shadow) then --> n�o executar 2x
						_detalhes:ScheduleTimer ("GuessClass", 1, {novo_objeto, self, 1})
					end

				elseif (shouldScanOnce) then


				end

				--> upstream only gave tanks an avoidance table, so a non-tank
				--> never accumulated dodge/parry/miss at all. The parser builds
				--> the table on demand now, but pre-creating it for every group
				--> member keeps the Avoidance tab from having to special-case a
				--> missing table for players who were never attacked.
				if (novo_objeto.isTank or novo_objeto.grupo) then
					novo_objeto.avoidance = _detalhes:CreateActorAvoidanceTable()
				end

			elseif (self.tipo == container_heal) then --> CONTAINER HEALING

				local shouldScanOnce = get_actor_class (novo_objeto, nome, flag, serial)
				read_actor_flag (novo_objeto, dono_do_pet, serial, flag, nome, "heal")

				if (dono_do_pet) then
					AddUnique (dono_do_pet.pets, nome)
				end

				if (self.shadow) then
					if (novo_objeto.grupo and _detalhes.in_combat) then
						_detalhes.cache_healing_group [#_detalhes.cache_healing_group+1] = novo_objeto
					end
				end

				if (novo_objeto.classe == "UNGROUPPLAYER") then --> is a player
					if (_bit_band (flag, REACTION_HOSTILE ) ~= 0) then --> is hostile
						novo_objeto.enemy = true --print (nome.." EH UM INIMIGO -> " .. engRace)
					end

					--> try to guess his class
					if (self.shadow) then --> n�o executar 2x
						_detalhes:ScheduleTimer ("GuessClass", 1, {novo_objeto, self, 1})
					end
				end


			elseif (self.tipo == container_energy) then --> CONTAINER ENERGY

				local shouldScanOnce = get_actor_class (novo_objeto, nome, flag, serial)
				read_actor_flag (novo_objeto, dono_do_pet, serial, flag, nome, "energy")

				if (dono_do_pet) then
					AddUnique (dono_do_pet.pets, nome)
				end

				if (novo_objeto.classe == "UNGROUPPLAYER") then --> is a player
					if (_bit_band (flag, REACTION_HOSTILE ) ~= 0) then --> is hostile
						novo_objeto.enemy = true
					end

					--> try to guess his class
					if (self.shadow) then --> n�o executar 2x
						_detalhes:ScheduleTimer ("GuessClass", 1, {novo_objeto, self, 1})
					end
				end

			elseif (self.tipo == container_misc) then --> CONTAINER MISC

				local shouldScanOnce = get_actor_class (novo_objeto, nome, flag, serial)
				read_actor_flag (novo_objeto, dono_do_pet, serial, flag, nome, "misc")

				if (dono_do_pet) then
					AddUnique (dono_do_pet.pets, nome)
				end

				if (novo_objeto.classe == "UNGROUPPLAYER") then --> is a player
					if (_bit_band (flag, REACTION_HOSTILE ) ~= 0) then --> is hostile
						novo_objeto.enemy = true
					end

					--> try to guess his class
					if (self.shadow) then --> n�o executar 2x
						_detalhes:ScheduleTimer ("GuessClass", 1, {novo_objeto, self, 1})
					end
				end

			elseif (self.tipo == container_damage_target) then --> CONTAINER ALVO DO DAMAGE

			elseif (self.tipo == container_energy_target) then --> CONTAINER ALVOS DO ENERGY

				novo_objeto.mana = 0
				novo_objeto.e_rage = 0
				novo_objeto.e_energy = 0
				novo_objeto.runepower = 0

			elseif (self.tipo == container_enemydebufftarget_target) then

				novo_objeto.uptime = 0
				novo_objeto.actived = false
				novo_objeto.activedamt = 0

			elseif (self.tipo == container_misc_target) then --> CONTAINER ALVOS DO MISC


			elseif (self.tipo == container_friendlyfire) then --> CONTAINER FRIENDLY FIRE

				--> upstream passed serial in the flag slot and left serial nil,
				--> so this container got neither a flag-based class nor a spec
				local shouldScanOnce = get_actor_class (novo_objeto, nome, flag, serial)

			end

	------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	-- grava o objeto no mapa do container
			local size = #self._ActorTable+1
			self._ActorTable [size] = novo_objeto --> grava na tabela de indexes
			self._NameIndexTable [nome] = size --> grava no hash map o index deste jogador

			if (_detalhes.is_in_battleground or _detalhes.is_in_arena) then
				novo_objeto.pvp = true
			end

			if (_detalhes.debug) then
				if (_detalhes.debug_chr and nome:find (_detalhes.debug_chr) and self.tipo == 1) then
					local logLine = ""
					local when = "[" .. date ("%H:%M:%S") .. format (".%4f", GetTime()-floor (GetTime())) .. "]"
					local log = "actor created - class: " .. (novo_objeto.classe or "noclass")
					local from = debugstack (2, 1, 0)
					logLine = logLine .. when .. " " .. log .. " " .. from .. "\n"

					_detalhes_global.debug_chr_log = _detalhes_global.debug_chr_log .. logLine
				end
			end

			return novo_objeto, dono_do_pet, nome
		else
			return nil, nil, nil
		end
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> core

	--_detalhes:AddToNpcIdCache (novo_objeto)
	function _detalhes:AddToNpcIdCache (actor)
		if (flag and serial) then
			if (_bit_band (flag, REACTION_HOSTILE) ~= 0 and _bit_band (flag, OBJECT_TYPE_NPC) ~= 0 and _bit_band (flag, OBJECT_TYPE_PETGUARDIAN) == 0) then
				local npc_id = _detalhes:GetNpcIdFromGuid (serial)
				if (npc_id) then
					_detalhes.cache_npc_ids [npc_id] = nome
				end
			end
		end
	end

	function _detalhes:UpdateContainerCombatentes()
		container_pets = _detalhes.tabela_pets.pets
		_detalhes:UpdatePetsOnParser()
	end
	function _detalhes:ClearCCPetsBlackList()
		table.wipe (pet_blacklist)
	end

	function container_combatentes:FuncaoDeCriacao (tipo)
		if (tipo == container_damage_target) then
			return alvo_da_habilidade.NovaTabela

		elseif (tipo == container_damage) then
			return atributo_damage.NovaTabela

		elseif (tipo == container_heal_target) then
			return alvo_da_habilidade.NovaTabela

		elseif (tipo == container_heal) then
			return atributo_heal.NovaTabela

		elseif (tipo == container_enemydebufftarget_target) then
			return alvo_da_habilidade.NovaTabela

		elseif (tipo == container_energy) then
			return atributo_energy.NovaTabela

		elseif (tipo == container_energy_target) then
			return alvo_da_habilidade.NovaTabela

		elseif (tipo == container_misc) then
			return atributo_misc.NovaTabela

		elseif (tipo == container_misc_target) then
			return alvo_da_habilidade.NovaTabela

		end
	end

	--> chama a fun��o para ser executada em todos os atores
	function container_combatentes:ActorCallFunction (funcao, ...)
		for index, actor in _ipairs (self._ActorTable) do
			funcao (nil, actor, ...)
		end
	end

	local bykey
	local sort = function (t1, t2)
		return (t1 [bykey] or 0) > (t2 [bykey] or 0)
	end

	function container_combatentes:SortByKey (key)
		assert (type (key) == "string", "Container:SortByKey() expects a keyname on parameter 1.")
		bykey = key
		_table_sort (self._ActorTable, sort)
		self:remapear()
	end

	function container_combatentes:Remap()
		return self:remapear()
	end

	function container_combatentes:remapear()
		local mapa = self._NameIndexTable
		local conteudo = self._ActorTable
		for i = 1, #conteudo do
			mapa [conteudo[i].nome] = i
		end
	end

	function _detalhes.refresh:r_container_combatentes (container, shadow)
		--> reconstr�i meta e indexes
			_setmetatable (container, _detalhes.container_combatentes)
			container.__index = _detalhes.container_combatentes
			container.funcao_de_criacao = container_combatentes:FuncaoDeCriacao (container.tipo)

		--> repara mapa
			local mapa = {}
			for i = 1, #container._ActorTable do
				mapa [container._ActorTable[i].nome] = i
			end
			container._NameIndexTable = mapa

		--> seta a shadow
			container.shadow = shadow
	end

	function _detalhes.clear:c_container_combatentes (container)
		container.__index = nil
		container.shadow = nil
		--container._NameIndexTable = nil
		container.need_refresh = nil
		container.funcao_de_criacao = nil
	end
	function _detalhes.clear:c_container_combatentes_index (container)
		container._NameIndexTable = nil
	end
