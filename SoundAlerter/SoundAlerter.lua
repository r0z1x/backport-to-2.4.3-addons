--[[ SoundAlerter -- voice alerts for enemy spells.

	Backported to TBC 2.4.3 (client build 8606).

	What the backport had to change
	-------------------------------
	* Combat log layout. 2.4.3 has no hideCaster and no raid-flag columns, and
	  -- the part that actually breaks code -- SPELL_CAST_START carries NO
	  destination columns at all:

	      normal:           timestamp, event, sourceGUID, sourceName,
	                        sourceFlags, destGUID, destName, destFlags,
	                        spellID, spellName, spellSchool, ...
	      SPELL_CAST_START: timestamp, event, sourceGUID, sourceName,
	                        sourceFlags, spellID, spellName, spellSchool
	      SPELL_INTERRUPT:  ... spellID, spellName, spellSchool,
	                        extraSpellName, extraSpellSchool
	                        (no extraSpellID on this client)

	  The original read destName out of a CAST_START event, which on 2.4.3
	  silently yields the spell id. All parsing now goes through ParseCombatLog.

	* arena1..arena5 units do not exist before 3.0. Enemy identity in an arena
	  is tracked by watching the combat log for hostile players and caching
	  GUID -> name/class (see the ArenaRoster section). Party members are still
	  party1..party4.

	* Spells are matched by name instead of rank id -- see spellist.lua.

	* UNIT_AURA on 2.4.3 does not pass the aura, and UnitAura(unit, name) is a
	  3.x signature. Drink detection scans UnitBuff by index.
]]

SoundAlerter = LibStub("AceAddon-3.0"):NewAddon("SoundAlerter", "AceEvent-3.0", "AceConsole-3.0", "AceTimer-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceConfig = LibStub("AceConfig-3.0")
local self, SoundAlerter = SoundAlerter, SoundAlerter
local sadb
local playerName = UnitName("player")
local icondir = "\124TInterface\\Icons\\"
local icondir2 = ".blp:24\124t"

-- Party roster, refreshed on PARTY_MEMBERS_CHANGED.
local partyNames = {}
local isinparty = 0

SA_LOCALEPATH = {
	enUS = "Interface\\Addons\\SoundAlerter\\voice\\",
	esES = "Interface\\Addons\\SoundAlerter\\voice_ES\\",
}
self.SA_LOCALEPATH = SA_LOCALEPATH
SA_LANGUAGE = {
	["Interface\\Addons\\SoundAlerter\\Voice_ES\\"] = "Spanish (Limited)",
	["Interface\\Addons\\SoundAlerter\\Voice\\"] = "English",
}

--------------------------------------------------------------------------------
-- Combat log parsing
--------------------------------------------------------------------------------
-- Returns a flat set of fields for every subevent we care about, hiding the
-- 2.4.3 column layout (and its SPELL_CAST_START special case) from the rest of
-- the addon. Returns nil for subevents with no spell columns (swings, etc).
local function ParseCombatLog(...)
	local event = select(2, ...)
	if type(event) ~= "string" then return nil end

	local sourceGUID, sourceName, sourceFlags = select(3, ...)

	if event == "SPELL_CAST_START" then
		-- No destination columns on this client.
		local spellID, spellName = select(6, ...)
		return event, sourceGUID, sourceName, sourceFlags, nil, nil, nil, spellID, spellName
	end

	local destGUID, destName, destFlags, spellID, spellName = select(6, ...)
	if type(spellID) ~= "number" then return nil end

	-- SPELL_INTERRUPT: extraSpellName sits right after spellSchool, because
	-- 2.4.3 does not report an extraSpellID.
	local extraSpellName
	if event == "SPELL_INTERRUPT" or event == "SPELL_DISPEL" or event == "SPELL_STOLEN"
		or event == "SPELL_DISPEL_FAILED" or event == "SPELL_AURA_BROKEN_SPELL" then
		extraSpellName = select(12, ...)
	end

	return event, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags,
		spellID, spellName, extraSpellName
end

--------------------------------------------------------------------------------
-- Arena roster (replacement for the 3.x arena1..arena5 units)
--------------------------------------------------------------------------------
-- 2.4.3 exposes no unit tokens for arena opponents, so the enemy team is
-- discovered from the combat log: any hostile player GUID we see acting (or
-- being acted upon) is remembered. The class is filled in whenever that GUID
-- happens to be our target/focus/mouseover, which is when UnitClass can answer.
-- Used for the "call the class that trinketted" alert.
local arenaRoster = {}      -- guid -> { name = , class = }

local function RememberUnit(guid, name)
	if not guid or guid == "0x0000000000000000" or not name then return end
	local entry = arenaRoster[guid]
	if not entry then
		entry = { name = name }
		arenaRoster[guid] = entry
	else
		entry.name = name
	end
	return entry
end

-- Fill in classes for whichever enemies we can currently inspect.
local function RefreshArenaClasses()
	local units = { "target", "focus", "mouseover", "targettarget", "focustarget" }
	for i = 1, #units do
		local unit = units[i]
		if UnitExists(unit) and UnitIsPlayer(unit) and UnitIsEnemy("player", unit) then
			local guid = UnitGUID(unit)
			local entry = RememberUnit(guid, UnitName(unit))
			if entry and not entry.class then
				entry.class = select(2, UnitClass(unit))
			end
		end
	end
end

-- UnitClass's second return is upper case ("ROGUE"), but the voice files are
-- named Rogue.mp3 / Warlock.mp3, so normalise to Titlecase.
function SoundAlerter:ArenaClass(guid)
	RefreshArenaClasses()
	local entry = arenaRoster[guid]
	local class = entry and entry.class
	if not class then return nil end
	return class:sub(1, 1):upper() .. class:sub(2):lower()
end

local function WipeArenaRoster()
	for k in pairs(arenaRoster) do arenaRoster[k] = nil end
end

--------------------------------------------------------------------------------
-- Zone / party helpers
--------------------------------------------------------------------------------
local function InArena()
	local _, instanceType = IsInInstance()
	local pvpType = GetZonePVPInfo()
	return instanceType == "arena" or pvpType == "arena"
end

local function IsPartyMember(name)
	return name ~= nil and partyNames[name] == true
end

--------------------------------------------------------------------------------
-- Addon lifecycle
--------------------------------------------------------------------------------
function SoundAlerter:OnInitialize()
	if not self.spellList then
		self.spellList = self:GetSpellList()
	end
	-- Every alert name doubles as a saved-variable key, so seed a default for
	-- each one (they are on unless the profile says otherwise).
	for _, list in pairs(self.spellList) do
		for _, soundName in pairs(list) do
			if dbDefaults.profile[soundName] == nil then
				dbDefaults.profile[soundName] = true
			end
		end
	end

	self.db1 = LibStub("AceDB-3.0"):New("sadb", dbDefaults, "Default")
	DEFAULT_CHAT_FRAME:AddMessage("|cffFF7D0ASoundAlerter|r loaded (TBC 2.4.3) -- /soundalerter")
	self.db1.RegisterCallback(self, "OnProfileChanged", "ChangeProfile")
	self.db1.RegisterCallback(self, "OnProfileCopied", "ChangeProfile")
	self.db1.RegisterCallback(self, "OnProfileReset", "ChangeProfile")
	sadb = self.db1.profile

	SoundAlerter.options = {
		name = "SoundAlerter",
		desc = "Voice prompts from enemy used spells",
		type = 'group',
		icon = [[Interface\Icons\Spell_Nature_ForceOfNature]],
		args = {},
	}

	local bliz_options = CopyTable(SoundAlerter.options)
	bliz_options.args.load = {
		name = "Load configuration",
		desc = "Load configuration options",
		type = 'execute',
		func = "ShowConfig",
		handler = SoundAlerter,
	}

	AceConfig:RegisterOptionsTable("SoundAlerter_bliz", bliz_options)
	AceConfigDialog:AddToBlizOptions("SoundAlerter_bliz", "SoundAlerter")
end

function SoundAlerter:OnEnable()
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	self:RegisterEvent("UNIT_AURA")
	self:RegisterEvent("PARTY_MEMBERS_CHANGED")
	self:RegisterEvent("UPDATE_MOUSEOVER_UNIT", "InspectUnitEvent")
	self:RegisterEvent("PLAYER_TARGET_CHANGED", "InspectUnitEvent")
	self:RegisterEvent("PLAYER_FOCUS_CHANGED", "InspectUnitEvent")
	self:PARTY_MEMBERS_CHANGED()
end

function SoundAlerter:OnDisable()
end

-- Cheap hook to keep the arena roster's class column filled.
function SoundAlerter:InspectUnitEvent()
	RefreshArenaClasses()
end

function SoundAlerter:PARTY_MEMBERS_CHANGED()
	for k in pairs(partyNames) do partyNames[k] = nil end
	local size = GetNumPartyMembers()
	isinparty = (size and size > 0) and 1 or 0
	for i = 1, 4 do
		local name = UnitName("party" .. i)
		if name and name ~= UNKNOWNOBJECT then
			partyNames[name] = true
		end
	end
end

function SoundAlerter:PLAYER_ENTERING_WORLD()
	CombatLogClearEntries()
	WipeArenaRoster()
	self:PARTY_MEMBERS_CHANGED()

	if IsAddOnLoaded("SpellAlerter") or IsAddOnLoaded("SunnArt") then
		print("|cffFF7D0ASoundAlerter|r detected SpellAlerter or SunnArt. Use /soundalerter or /salerter instead of /sa")
		self:RegisterChatCommand("SoundAlerter", "ShowConfig")
		self:RegisterChatCommand("SALERTER", "ShowConfig")
	else
		self:RegisterChatCommand("SoundAlerter", "ShowConfig")
		self:RegisterChatCommand("SALERTER", "ShowConfig")
		self:RegisterChatCommand("sa", "ShowConfig")
	end
end

local function initOptions()
	if SoundAlerter.options.args.general then
		return
	end
	SoundAlerter:OnOptionsCreate()
	for _, v in SoundAlerter:IterateModules() do
		if type(v.OnOptionsCreate) == "function" then
			v:OnOptionsCreate()
		end
	end
	AceConfig:RegisterOptionsTable("SoundAlerter", SoundAlerter.options)
end

function SoundAlerter:ShowConfig()
	initOptions()
	AceConfigDialog:Open("SoundAlerter")
end

function SoundAlerter:ChangeProfile()
	sadb = self.db1.profile
	for _, v in SoundAlerter:IterateModules() do
		if type(v.ChangeProfile) == 'function' then
			v:ChangeProfile()
		end
	end
end

function SoundAlerter:AddOption(key, tbl)
	self.options.args[key] = tbl
end

--------------------------------------------------------------------------------
-- Sound playback
--------------------------------------------------------------------------------
function SoundAlerter:PlayFile(soundName)
	if not soundName then return end
	PlaySoundFile(sadb.sapath .. soundName .. ".mp3")
	if sadb.debugmode then
		print("<SA> DEBUG: playing " .. soundName .. ".mp3")
	end
end

function SoundAlerter:PlayTrinket()
	self:PlayFile("Trinket")
end

function SoundAlerter:Interrupted()
	self:PlayFile("Interrupted")
end

-- Look a spell up by name in one of the spellist tables and play its sound,
-- unless the user switched that particular alert off. spellID is optional and
-- only consulted for the few names two classes share (see SOUND_BY_ID).
function SoundAlerter:PlaySpell(list, spellName, spellID)
	if not list or not spellName then return end
	local soundName = list[spellName]
	if not soundName then return end
	-- Same name, different class: pick the class-specific voice file, but only
	-- when this list actually carries that spell.
	local byID = spellID and SoundAlerter.SOUND_BY_ID[spellID]
	if byID then soundName = byID end
	if not sadb[soundName] then return end
	self:PlayFile(soundName)
end

--------------------------------------------------------------------------------
-- Options
--------------------------------------------------------------------------------
local function setOption(info, value)
	local name = info[#info]
	sadb[name] = value
	if value then
		PlaySoundFile(sadb.sapath .. name .. ".mp3")
	end
end

local function getOption(info)
	return sadb[info[#info]]
end

-- SA_sponsors mixes two kinds of entries: the type legend ("A" -> "Official
-- Developer of ...", a plain string) and the player rows (a table). Indexing a
-- legend entry with ["Realm"] errors, so check the type before reading it.
GameTooltip:HookScript("OnTooltipSetUnit", function(tip)
	local name = tip:GetUnit()
	if not name or type(SA_sponsors) ~= "table" then return end
	local entry = SA_sponsors[name]
	if type(entry) ~= "table" then return end
	if entry.Realm == GetRealmName() then
		tip:AddLine(SA_sponsors[entry.Type], 1, 0, 0)
	end
end)

-- Build one toggle per alert. Alerts are keyed by their sound-file name (which
-- is also the saved-variable key); the label is the readable spell name from
-- the spell table, so no GetSpellInfo lookup by id is needed -- that API does
-- not resolve arbitrary ids on 2.4.3.
local function toggleFor(order, label, soundName, icon)
	return {
		type = 'toggle',
		name = icon and (icondir .. icon .. icondir2 .. label) or label,
		desc = "Alert: " .. label,
		order = order,
	}
end

-- spellNames: ordered array of spell names to expose from `listType`.
local function listOptions(spellNames, listType, icons)
	local args = {}
	local list = SoundAlerter.spellList[listType]
	for i = 1, #spellNames do
		local spellName = spellNames[i]
		local soundName = list and list[spellName]
		if soundName then
			args[soundName] = toggleFor(i, spellName, soundName, icons and icons[spellName])
		end
	end
	return args
end

function SoundAlerter:OnOptionsCreate()
	self:AddOption("profiles", LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db1))
	self.options.args.profiles.order = -1

	self:AddOption('General', {
		type = 'group',
		name = "General",
		desc = "General Options",
		order = 1,
		args = {
			enableArea = {
				type = 'group',
				inline = true,
				name = "General options",
				set = setOption,
				get = getOption,
				args = {
					all = {
						type = 'toggle',
						name = "Enable Everything",
						desc = "Enables Sound Alerter for BGs, world and arena",
						order = 1,
					},
					arena = {
						type = 'toggle',
						name = "Arena",
						desc = "Enabled in the arena",
						disabled = function() return sadb.all end,
						order = 2,
					},
					battleground = {
						type = 'toggle',
						name = "Battleground",
						desc = "Enable Battleground",
						disabled = function() return sadb.all end,
						order = 3,
					},
					field = {
						type = 'toggle',
						name = "World",
						desc = "Enabled outside Battlegrounds and arenas",
						disabled = function() return sadb.all end,
						order = 4,
					},
					AlertConditions = {
						type = 'group',
						inline = true,
						order = 9,
						name = "Alert Conditions",
						args = {
							myself = {
								type = 'toggle',
								name = "Target and Focus only",
								disabled = function() return sadb.enemyinrange end,
								desc = "Alert works only when your current target casts a spell, or an enemy casts a spell on you",
								order = 5,
							},
							enemyinrange = {
								type = 'toggle',
								name = "All Enemies in Range",
								desc = "Alerts are enabled for all enemies in range",
								disabled = function() return sadb.myself end,
								order = 6,
							},
						},
					},
					mouseovername = {
						type = 'toggle',
						name = "Mouseover alerts",
						desc = "Voice Alerts are enabled for enemies on mouse over",
						disabled = function() return sadb.enemyinrange end,
						order = 7,
					},
					sapath = {
						type = 'select',
						name = "Language",
						desc = "Language of Sounds",
						values = SA_LANGUAGE,
						order = 9,
					},
					debugmode = {
						type = 'toggle',
						name = "Debug Mode",
						desc = "Enable Debugging",
						order = 11,
					},
					volumecontrol = {
						type = 'group',
						inline = true,
						order = 10,
						name = "Volume Control",
						args = {
							volumn = {
								type = 'range',
								max = 1,
								min = 0,
								isPercent = true,
								step = 0.1,
								name = "Master Volume",
								desc = "Sets the master volume so sound alerts can be louder/softer",
								set = function(info, value) SetCVar("Sound_MasterVolume", tostring(value)) end,
								get = function() return tonumber(GetCVar("Sound_MasterVolume")) end,
								order = 1,
							},
							volumn2 = {
								type = 'execute',
								width = 'normal',
								name = "Addon sounds only",
								desc = "Sets other sounds to minimum, only hearing the addon sounds",
								func = function()
									SetCVar("Sound_AmbienceVolume", "0")
									SetCVar("Sound_SFXVolume", "0")
									SetCVar("Sound_MusicVolume", "0")
									print("|cffFF7D0ASoundAlerter|r: only addon sounds will be heard. Undo with 'Reset volume options'.")
								end,
								order = 2,
							},
							volumn3 = {
								type = 'execute',
								width = 'normal',
								name = "Reset volume options",
								desc = "Resets sound options",
								func = function()
									SetCVar("Sound_MasterVolume", "1")
									SetCVar("Sound_AmbienceVolume", "1")
									SetCVar("Sound_SFXVolume", "1")
									SetCVar("Sound_MusicVolume", "1")
									print("|cffFF7D0ASoundAlerter|r: Sound options reset.")
								end,
								order = 3,
							},
						},
					},
				},
			},
		}
	})

	self:AddOption('Skill', {
		type = 'group',
		name = "Spells",
		desc = "Spell Options",
		order = 1,
		args = {
			spellGeneral = {
				type = 'group',
				name = "Spell Disables",
				desc = "Enable certain spell types",
				inline = true,
				set = setOption,
				get = getOption,
				order = -1,
				args = {
					aruaApplied = {
						type = 'toggle',
						name = "Disable buff applied",
						desc = "Disables sound notifications of buffs applied",
						order = 1,
					},
					auraRemoved = {
						type = 'toggle',
						name = "Disable Buff down",
						desc = "Disables sound notifications of buffs down",
						order = 2,
					},
					castStart = {
						type = 'toggle',
						name = "Disable spell casting",
						desc = "Disables spell casting notifications",
						order = 3,
					},
					castSuccess = {
						type = 'toggle',
						name = "Disable enemy cooldown abilities",
						desc = "Disables sound notifications of cooldown abilities",
						order = 4,
					},
					chatalerts = {
						type = 'toggle',
						name = "Disable Chat Alerts",
						desc = "Disables chat notifications of special abilities",
						order = 5,
					},
					interrupt = {
						type = 'toggle',
						name = "Disable Interrupted Spells",
						desc = "Check this option to disable notifications of friendly interrupted spells",
						order = 6,
					},
					ArenaPartner = {
						type = 'toggle',
						name = "Disable Arena Partner debuff/CC alerts",
						desc = "Check this option to disable notifications of arena partner debuff/CC alerts",
						order = 7,
					},
				},
			},
			spellAuraApplied = {
				type = 'group',
				name = "Enemy Buffs",
				desc = "Alerts you when your enemy gains a buff, or uses a cooldown",
				set = setOption,
				get = getOption,
				disabled = function() return sadb.aruaApplied end,
				order = 1,
				args = {
					class = {
						type = 'toggle',
						name = "Call the class that trinketted in Arena",
						desc = "Alert when an enemy class trinkets in arena (class is resolved from enemies you have targeted or moused over)",
						order = 2,
					},
					drinking = {
						type = 'toggle',
						name = "Alert Drinking in Arena",
						desc = "Alert when an enemy drinks in arena",
						order = 3,
					},
					general = {
						type = 'group',
						inline = true,
						name = "General spells",
						order = 4,
						args = {
							trinket = {
								type = 'toggle',
								name = icondir .. "spell_shadow_charm" .. icondir2 .. "PvP Trinket",
								desc = "Medallion of the Alliance / Horde",
								order = 1,
							},
						},
					},
					druid = {
						type = 'group',
						inline = true,
						name = "|cffFF7D0ADruid|r",
						order = 5,
						args = listOptions({ "Innervate", "Barkskin", "Nature's Swiftness", "Nature's Grasp", "Frenzied Regeneration", "Dash" }, "auraApplied"),
					},
					paladin = {
						type = 'group',
						inline = true,
						name = "|cffF58CBAPaladin|r",
						order = 6,
						args = listOptions({ "Aura Mastery", "Blessing of Protection", "Blessing of Freedom", "Blessing of Sacrifice", "Divine Shield", "Divine Favor", "Avenging Wrath" }, "auraApplied"),
					},
					rogue = {
						type = 'group',
						inline = true,
						name = "|cffFFF569Rogue|r",
						order = 7,
						args = listOptions({ "Sprint", "Cloak of Shadows", "Adrenaline Rush", "Evasion", "Cold Blood", "Blade Flurry" }, "auraApplied"),
					},
					warrior = {
						type = 'group',
						inline = true,
						name = "|cffC79C6EWarrior|r",
						order = 8,
						args = listOptions({ "Recklessness", "Shield Wall", "Last Stand", "Berserker Rage", "Retaliation", "Spell Reflection", "Sweeping Strikes", "Death Wish" }, "auraApplied"),
					},
					priest = {
						type = 'group',
						inline = true,
						name = "|cffFFFFFFPriest|r",
						order = 9,
						args = listOptions({ "Pain Suppression", "Power Infusion", "Fear Ward", "Inner Focus" }, "auraApplied"),
					},
					shaman = {
						type = 'group',
						inline = true,
						name = "|cff0070DEShaman|r",
						order = 10,
						args = listOptions({ "Shamanistic Rage", "Earth Shield", "Water Shield", "Elemental Mastery" }, "auraApplied"),
					},
					mage = {
						type = 'group',
						inline = true,
						name = "|cff69CCF0Mage|r",
						order = 11,
						args = listOptions({ "Ice Block", "Arcane Power", "Icy Veins", "Presence of Mind", "Combustion" }, "auraApplied"),
					},
					hunter = {
						type = 'group',
						inline = true,
						name = "|cffABD473Hunter|r",
						order = 12,
						args = listOptions({ "The Beast Within", "Deterrence", "Rapid Fire", "Feign Death" }, "auraApplied"),
					},
					warlock = {
						type = 'group',
						inline = true,
						name = "|cff9482C9Warlock|r",
						order = 13,
						args = listOptions({ "Shadow Trance" }, "auraApplied"),
					},
					races = {
						type = 'group',
						inline = true,
						name = "|cffFFFFFFRacials|r",
						order = 14,
						args = listOptions({ "Will of the Forsaken", "Blood Fury", "Berserking", "Stoneform", "Gift of the Naaru", "Shadowmeld" }, "auraApplied"),
					},
				},
			},
			spellAuraRemoved = {
				type = 'group',
				name = "Enemy Buff Down",
				desc = "Alerts you when enemy buffs or used cooldowns are off the enemy",
				set = setOption,
				get = getOption,
				disabled = function() return sadb.auraRemoved end,
				order = 2,
				args = {
					warrior = {
						type = 'group',
						inline = true,
						name = "|cffC79C6EWarrior|r",
						order = 1,
						args = listOptions({ "Recklessness", "Shield Wall", "Death Wish" }, "auraRemoved"),
					},
					paladin = {
						type = 'group',
						inline = true,
						name = "|cffF58CBAPaladin|r",
						order = 2,
						args = listOptions({ "Blessing of Protection", "Divine Shield" }, "auraRemoved"),
					},
					rogue = {
						type = 'group',
						inline = true,
						name = "|cffFFF569Rogue|r",
						order = 3,
						args = listOptions({ "Cloak of Shadows", "Evasion" }, "auraRemoved"),
					},
					priest = {
						type = 'group',
						inline = true,
						name = "|cffFFFFFFPriest|r",
						order = 4,
						args = listOptions({ "Pain Suppression" }, "auraRemoved"),
					},
					mage = {
						type = 'group',
						inline = true,
						name = "|cff69CCF0Mage|r",
						order = 5,
						args = listOptions({ "Ice Block" }, "auraRemoved"),
					},
					hunter = {
						type = 'group',
						inline = true,
						name = "|cffABD473Hunter|r",
						order = 6,
						args = listOptions({ "Deterrence", "The Beast Within" }, "auraRemoved"),
					},
				},
			},
			spellCastStart = {
				type = 'group',
				name = "Enemy Spell Casting",
				desc = "Alerts you when an enemy is attempting to cast a spell",
				disabled = function() return sadb.castStart end,
				set = setOption,
				get = getOption,
				order = 3,
				args = {
					general = {
						type = 'group',
						inline = true,
						name = "General Spells",
						order = 1,
						args = {
							bigHeal = {
								type = 'toggle',
								name = icondir .. "Spell_Holy_HolyBolt" .. icondir2 .. "Big Heals",
								desc = "Greater Heal, Holy Light, Healing Wave, Healing Touch, Chain Heal",
								order = 1,
							},
							resurrection = {
								type = 'toggle',
								name = icondir .. "Spell_Nature_Regenerate" .. icondir2 .. "Resurrection spells",
								desc = "Resurrection, Redemption, Ancestral Spirit, Rebirth",
								order = 2,
							},
						},
					},
					druid = {
						type = 'group',
						inline = true,
						name = "|cffFF7D0ADruid|r",
						order = 2,
						args = listOptions({ "Hibernate", "Cyclone", "Starfire", "Tranquility" }, "castStart"),
					},
					priest = {
						type = 'group',
						inline = true,
						name = "|cffFFFFFFPriest|r",
						order = 3,
						args = listOptions({ "Mana Burn", "Shackle Undead", "Mind Control" }, "castStart"),
					},
					mage = {
						type = 'group',
						inline = true,
						name = "|cff69CCF0Mage|r",
						order = 4,
						args = listOptions({ "Polymorph" }, "castStart"),
					},
					hunter = {
						type = 'group',
						inline = true,
						name = "|cffABD473Hunter|r",
						order = 5,
						args = listOptions({ "Revive Pet", "Scare Beast" }, "castStart"),
					},
					warlock = {
						type = 'group',
						inline = true,
						name = "|cff9482C9Warlock|r",
						order = 6,
						args = listOptions({ "Fear", "Howl of Terror", "Banish", "Summon Imp" }, "castStart"),
					},
				},
			},
			spellCastSuccess = {
				type = 'group',
				name = "Enemy Cooldown Abilities",
				desc = "Alerts you when enemies have used cooldowns",
				disabled = function() return sadb.castSuccess end,
				set = setOption,
				get = getOption,
				order = 4,
				args = {
					rogue = {
						type = 'group',
						inline = true,
						name = "|cffFFF569Rogue|r",
						order = 1,
						args = listOptions({ "Sap", "Blind", "Kick", "Preparation", "Vanish", "Blade Flurry", "Stealth" }, "castSuccess"),
					},
					warrior = {
						type = 'group',
						inline = true,
						name = "|cffC79C6EWarrior|r",
						order = 2,
						args = listOptions({ "Battle Stance", "Defensive Stance", "Berserker Stance", "Disarm", "Intimidating Shout", "Pummel", "Shield Bash", "Mortal Strike" }, "castSuccess"),
					},
					priest = {
						type = 'group',
						inline = true,
						name = "|cffFFFFFFPriest|r",
						order = 3,
						args = listOptions({ "Psychic Scream", "Shadowfiend", "Desperate Prayer", "Silence" }, "castSuccess"),
					},
					shaman = {
						type = 'group',
						inline = true,
						name = "|cff0070DEShaman|r",
						order = 4,
						args = listOptions({ "Bloodlust", "Heroism", "Tremor Totem", "Mana Tide Totem", "Earthbind Totem", "Grounding Totem" }, "castSuccess"),
					},
					mage = {
						type = 'group',
						inline = true,
						name = "|cff69CCF0Mage|r",
						order = 5,
						args = listOptions({ "Counterspell", "Evocation", "Cold Snap", "Invisibility" }, "castSuccess"),
					},
					hunter = {
						type = 'group',
						inline = true,
						name = "|cffABD473Hunter|r",
						order = 6,
						args = listOptions({ "Readiness", "Wyvern Sting", "Silencing Shot", "Scatter Shot", "Aimed Shot", "Freezing Trap", "Frost Trap" }, "castSuccess"),
					},
					warlock = {
						type = 'group',
						inline = true,
						name = "|cff9482C9Warlock|r",
						order = 7,
						args = listOptions({ "Spell Lock", "Death Coil", "Seduction", "Howl of Terror" }, "castSuccess"),
					},
					paladin = {
						type = 'group',
						inline = true,
						name = "|cffF58CBAPaladin|r",
						order = 8,
						args = listOptions({ "Repentance", "Hammer of Justice", "Avenging Wrath" }, "castSuccess"),
					},
				},
			},
			enemydebuff = {
				type = 'group',
				name = "Enemy Debuff",
				desc = "Alerts you when you (or your arena partner) have cast a CC on an enemy",
				disabled = function() return sadb.enemydebuff end,
				set = setOption,
				get = getOption,
				order = 5,
				args = {
					fromself = {
						type = 'group',
						inline = true,
						name = "|cffFFF569From Self|r",
						order = 1,
						args = listOptions({ "Blind", "Sap", "Polymorph", "Cyclone" }, "enemyDebuffs"),
					},
					fromarenapartner = {
						type = 'group',
						inline = true,
						name = "|cffFFF569From Arena Partner or affecting your Target|r",
						order = 2,
						args = listOptions({ "Blind", "Sap", "Polymorph", "Cyclone" }, "friendCCenemy"),
					},
				},
			},
			enemydebuffdown = {
				type = 'group',
				name = "Enemy Debuff Down",
				desc = "Alerts you when a CC you (or your arena partner) cast on an enemy is down",
				disabled = function() return sadb.enemydebuffdown end,
				set = setOption,
				get = getOption,
				order = 6,
				args = {
					fromself = {
						type = 'group',
						inline = true,
						name = "|cffFFF569From Self|r",
						order = 1,
						args = listOptions({ "Blind", "Sap", "Polymorph", "Cyclone" }, "enemyDebuffdown"),
					},
					fromarenapartner = {
						type = 'group',
						inline = true,
						name = "|cffFFF569From Arena Partner or affecting your Target|r",
						order = 2,
						args = listOptions({ "Blind", "Sap", "Polymorph", "Cyclone" }, "friendCCenemyDown"),
					},
				},
			},
			chatalerter = {
				type = 'group',
				name = "Chat Alerts",
				desc = "Alerts you and others via sending a chat message",
				disabled = function() return sadb.chatalerts end,
				set = setOption,
				get = getOption,
				order = 7,
				args = {
					party = {
						type = 'toggle',
						name = "Alert in Party Chat",
						desc = "Chat message alerts are shown in party chat",
						order = 1,
					},
					say = {
						type = 'toggle',
						name = "Alert in Say Chat",
						desc = "Chat message alerts are shown in say chat",
						order = 2,
					},
					clientonly = {
						type = 'toggle',
						name = "Alert in Client",
						desc = "Chat message alerts are only visible to yourself",
						order = 3,
					},
					bgchat = {
						type = 'toggle',
						name = "Alert in BGs",
						desc = "Chat message alerts are shown in BG chat",
						order = 4,
					},
					rogue = {
						type = 'group',
						inline = true,
						name = "|cffFFF569Rogue|r",
						order = 5,
						args = {
							stealthalert = {
								type = 'toggle',
								name = icondir .. "Ability_Stealth" .. icondir2 .. "Stealth",
								desc = "Announce enemy Stealth",
								order = 1,
							},
							vanishalert = {
								type = 'toggle',
								name = icondir .. "Ability_Vanish" .. icondir2 .. "Vanish",
								desc = "Announce enemy Vanish",
								order = 2,
							},
							blindonenemychat = {
								type = 'toggle',
								name = icondir .. "Spell_Shadow_MindSteal" .. icondir2 .. "Blind on Enemy",
								desc = "Announce enemies that have been blinded",
								order = 3,
							},
							blindonselfchat = {
								type = 'toggle',
								name = icondir .. "Spell_Shadow_MindSteal" .. icondir2 .. "Blind on Self",
								desc = "Announce enemies that have blinded you",
								order = 4,
							},
							sapalert = {
								type = 'toggle',
								name = icondir .. "ability_sap" .. icondir2 .. "Sap on Self or Friend",
								desc = "Announce Sap on you or a party member",
								order = 5,
							},
						},
					},
					paladin = {
						type = 'group',
						inline = true,
						name = "|cffF58CBAPaladin|r",
						order = 6,
						args = {
							bubblealert = {
								type = 'toggle',
								name = icondir .. "Spell_Holy_DivineIntervention" .. icondir2 .. "Divine Shield",
								desc = "Announce enemies that have cast Divine Shield",
								order = 1,
							},
							bubblealerttext = {
								type = 'input',
								name = icondir .. "Spell_Holy_DivineIntervention" .. icondir2 .. "Divine Shield Text",
								desc = "Example: [PlayerName]: Bubbled!",
								order = 2,
							},
						},
					},
					general = {
						type = 'group',
						inline = true,
						name = "|cffFFFFFFGeneral|r",
						order = 7,
						args = {
							trinketalert = {
								type = 'toggle',
								name = "PvP Trinket",
								desc = "Announce enemy PvP trinket use",
								order = 1,
							},
							interruptalert = {
								type = 'toggle',
								name = "Interrupts on Target",
								desc = "Announce when you interrupt an enemy's spell",
								order = 2,
							},
						},
					},
					InterruptText = {
						type = "input",
						name = "Interrupt Text",
						desc = "Example: INTERRUPTED:",
						order = 8,
						width = "full",
					},
					spelltext = {
						type = "input",
						name = "Vanish/Stealth Casting Text",
						desc = "Example: Casted",
						order = 9,
						width = "full",
					},
					saptext = {
						type = "input",
						name = "Sap text - if you're sapped",
						order = 10,
						width = "full",
					},
					saptextfriend = {
						type = "input",
						name = "Sap text - if your arena partner is sapped",
						desc = "Example: is sapped!",
						order = 11,
						width = "full",
					},
				},
			},
			spellInterrupt = {
				type = 'group',
				name = "Interrupts",
				desc = "Alerts you when you get interrupted, or interrupt someone",
				disabled = function() return sadb.interrupt end,
				set = setOption,
				get = getOption,
				order = 8,
				args = {
					sayspell = {
						type = 'toggle',
						name = "Announce Interrupts",
						desc = "Play a sound when a spell gets interrupted",
						order = 1,
					},
					enemyinterrupts = {
						type = 'toggle',
						name = "Enemy Interrupts",
						desc = "Play this sound when you interrupt an enemy",
						order = 2,
					},
				},
			},
			FriendDebuff = {
				type = 'group',
				name = "Arena partner Enemy Spell Casting",
				desc = "Alerts you when an enemy is casting a spell targeted at your arena partner",
				disabled = function() return sadb.ArenaPartner end,
				set = setOption,
				get = getOption,
				order = 9,
				args = listOptions({ "Cyclone", "Polymorph", "Fear" }, "friendCCs"),
			},
			FriendDebuffSuccess = {
				type = 'group',
				name = "Arena partner CCs/Debuffs",
				desc = "Alerts you when your arena partner gets CC'd",
				disabled = function() return sadb.ArenaPartner end,
				set = setOption,
				get = getOption,
				order = 10,
				args = listOptions({ "Freezing Trap Effect", "Blind", "Intimidating Shout", "Sap", "Cyclone", "Hammer of Justice", "Counterspell", "Polymorph", "Fear", "Psychic Scream" }, "friendCCSuccess"),
			},
		}
	})
end

--------------------------------------------------------------------------------
-- Chat announcements
--------------------------------------------------------------------------------
local function SpellLink(spellID, spellName)
	return "\124cff71d5ff\124Hspell:" .. spellID .. "\124h[" .. spellName .. "]\124h\124r"
end

-- Combat log names can be nil on 2.4.3 (e.g. SPELL_AURA_APPLIED carries no
-- source), so never concatenate them directly.
local function NameOf(name)
	return name or "Unknown"
end

-- Route one message to whichever channels the user enabled.
local function Announce(msg)
	if sadb.chatalerts then return end
	if sadb.clientonly then
		DEFAULT_CHAT_FRAME:AddMessage(msg, 1.0, 0.25, 0.25)
	end
	if sadb.party and isinparty == 1 then
		SendChatMessage(msg, "PARTY")
	end
	if sadb.say then
		SendChatMessage(msg, "SAY")
	end
	if sadb.bgchat then
		local _, instanceType = IsInInstance()
		if instanceType == "pvp" then
			SendChatMessage(msg, "BATTLEGROUND")
		end
	end
end

--------------------------------------------------------------------------------
-- Combat log handler
--------------------------------------------------------------------------------
function SoundAlerter:COMBAT_LOG_EVENT_UNFILTERED(_, ...)
	local _, currentZoneType = IsInInstance()
	local pvpType = GetZonePVPInfo()

	-- Zone gate.
	if not (sadb.all
		or (sadb.field and (pvpType == "contested" or pvpType == "hostile" or pvpType == "friendly"))
		or (sadb.battleground and currentZoneType == "pvp")
		or (sadb.arena and (currentZoneType == "arena" or pvpType == "arena"))) then
		return
	end

	local event, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags,
		spellID, spellName = ParseCombatLog(...)
	if not event or not spellName then return end

	local inArena = (currentZoneType == "arena") or (pvpType == "arena")

	-- Source/destination classification.
	local fromEnemy, fromTarget, fromFocus = false, false, false
	if sourceName and not CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_NONE) then
		fromEnemy = CombatLog_Object_IsA(sourceFlags, COMBATLOG_FILTER_HOSTILE_PLAYERS)
		fromTarget = CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_TARGET)
		fromFocus = CombatLog_Object_IsA(sourceFlags, COMBATLOG_OBJECT_FOCUS)
	end

	local toEnemy, toSelf, toFriend, toTarget, toFocus = false, false, false, false, false
	if destName and destFlags and not CombatLog_Object_IsA(destFlags, COMBATLOG_OBJECT_NONE) then
		toEnemy = CombatLog_Object_IsA(destFlags, COMBATLOG_FILTER_HOSTILE_PLAYERS)
		toSelf = CombatLog_Object_IsA(destFlags, COMBATLOG_FILTER_MINE)
		toFriend = CombatLog_Object_IsA(destFlags, COMBATLOG_FILTER_FRIENDLY_UNITS)
		toFocus = CombatLog_Object_IsA(destFlags, COMBATLOG_OBJECT_FOCUS)
		toTarget = (UnitGUID("target") == destGUID)
	end

	-- Keep the arena roster fed from anything a hostile player does.
	if fromEnemy then RememberUnit(sourceGUID, sourceName) end
	if toEnemy then RememberUnit(destGUID, destName) end

	local myTarget = UnitName("target")
	local myFocus = UnitName("focus")
	local mouseover = UnitName("mouseover")

	-- "Do I care about this caster?" -- the target/focus vs. everything-in-range
	-- choice the user made in the options.
	local watchSource =
		(sadb.enemyinrange)
		or (sadb.myself and (fromTarget or fromFocus or sourceName == myTarget or sourceName == myFocus))
		or (sadb.mouseovername and mouseover == sourceName)

	-- Same question about the destination. Aura events carry no source on
	-- 2.4.3 (see SPELL_AURA_APPLIED below), so buff alerts watch whoever
	-- gained or lost the aura instead.
	local watchDest =
		(sadb.enemyinrange)
		or (sadb.myself and (toTarget or toFocus or destName == myTarget or destName == myFocus))
		or (sadb.mouseovername and mouseover == destName)

	----------------------------------------------------------------------------
	-- Enemy gained a buff / a CC landed
	----------------------------------------------------------------------------
	if event == "SPELL_AURA_APPLIED" then
		-- A CC we (or a partner) landed on an enemy.
		if toEnemy and not sadb.enemydebuff then
			if sadb.enemyinrange or (sadb.myself and (toTarget or toFocus)) then
				if sourceName == playerName then
					self:PlaySpell(self.spellList.enemyDebuffs, spellName)
				elseif myTarget == destName then
					self:PlaySpell(self.spellList.friendCCenemy, spellName)
				end
			end
		end

		-- A CC that landed on us.
		if toSelf and destName == playerName and not sadb.castSuccess then
			self:PlaySpell(self.spellList.castSuccess, spellName)
			self:PlaySpell(self.spellList.castStart, spellName)
		end

		-- A CC that landed on a party member.
		if fromEnemy and toFriend and destName ~= playerName and not sadb.ArenaPartner then
			if IsPartyMember(destName) or myTarget == destName or myFocus == destName then
				self:PlaySpell(self.spellList.friendCCSuccess, spellName)
			end
		end

		-- Enemy defensive buff / cooldown. On 2.4.3 the server tells only the
		-- caster who owns an aura, so for everyone else SPELL_AURA_APPLIED
		-- arrives with an empty source -- the enemy who gained the buff is the
		-- DESTINATION, and that is what gets matched against target/focus.
		-- Names also present in castSuccess are voiced from their (sourced)
		-- SPELL_CAST_SUCCESS instead, so they don't play twice. spellID is
		-- passed so the shared "Nature's Swiftness" name resolves to the right
		-- class voice file.
		if toEnemy and watchDest and not sadb.aruaApplied
			and not self.spellList.castSuccess[spellName] then
			self:PlaySpell(self.spellList.auraApplied, spellName, spellID)
		end

		-- Sap chat alert.
		if sadb.sapalert and self.spellList.castSuccess[spellName] == "sap" then
			if toSelf then
				Announce(sadb.saptext)
			elseif toFriend and destName ~= playerName and inArena and sourceName ~= playerName then
				Announce(NameOf(destName) .. " " .. sadb.saptextfriend)
			end
		end

		-- Blind chat alert.
		if sadb.blindonenemychat and self.spellList.castSuccess[spellName] == "blind" then
			if toSelf then
				Announce("[" .. NameOf(sourceName) .. "]: Blinded me!")
			elseif sourceName == playerName or IsPartyMember(sourceName) then
				Announce(SpellLink(spellID, spellName) .. " up on [" .. NameOf(destName) .. "]")
			elseif fromEnemy and inArena and destName ~= playerName then
				Announce("[" .. NameOf(sourceName) .. "]: has cast " .. SpellLink(spellID, spellName) .. " on [" .. NameOf(destName) .. "]")
			end
		end
	end

	----------------------------------------------------------------------------
	-- Buffs / debuffs falling off
	----------------------------------------------------------------------------
	if event == "SPELL_AURA_REMOVED" then
		if toEnemy and not sadb.auraRemoved and watchDest then
			self:PlaySpell(self.spellList.auraRemoved, spellName)
		end

		if toEnemy and not sadb.enemydebuff then
			if sourceName == playerName then
				self:PlaySpell(self.spellList.enemyDebuffdown, spellName)
			elseif myTarget == destName then
				self:PlaySpell(self.spellList.friendCCenemyDown, spellName)
			end
		end

		if sadb.blindonenemychat and sourceName == playerName
			and self.spellList.castSuccess[spellName] == "blind" then
			Announce(SpellLink(spellID, spellName) .. " down on [" .. NameOf(destName) .. "]")
		end
	end

	----------------------------------------------------------------------------
	-- Enemy started casting
	----------------------------------------------------------------------------
	-- NOTE: no destination info exists for this subevent on 2.4.3, so "is he
	-- casting it at my partner?" can only be answered via UnitCastingInfo on a
	-- unit we can see. We alert on the cast itself and let the player look.
	if event == "SPELL_CAST_START" and fromEnemy and not sadb.castStart and watchSource then
		local soundName = self.spellList.castStart[spellName]
		if soundName == "bigHeal" then
			if sadb.bigHeal then self:PlayFile("bigHeal") end
		elseif soundName == "resurrection" then
			if sadb.resurrection then self:PlayFile("resurrection") end
		else
			self:PlaySpell(self.spellList.castStart, spellName)
		end

		-- Arena partner is the one being targeted, as far as we can tell.
		if inArena and not sadb.ArenaPartner and isinparty == 1 then
			local victim = UnitName(sourceName == myTarget and "targettarget" or "mouseovertarget")
			if victim and victim ~= playerName and IsPartyMember(victim) then
				self:PlaySpell(self.spellList.friendCCs, spellName)
			end
		end
	end

	----------------------------------------------------------------------------
	-- Enemy used a cooldown
	----------------------------------------------------------------------------
	if event == "SPELL_CAST_SUCCESS" and not sadb.castSuccess then
		if fromEnemy and watchSource then
			self:PlaySpell(self.spellList.castSuccess, spellName)
		end

		-- PvP trinket.
		if fromEnemy and SoundAlerter.SPELL_IDS.pvpTrinket[spellID] then
			if sadb.trinket then
				if sadb.class and inArena then
					local class = self:ArenaClass(sourceGUID)
					if class then
						PlaySoundFile(sadb.sapath .. class .. ".mp3")
						self:ScheduleTimer("PlayTrinket", 0.4)
					else
						self:PlayTrinket()
					end
				else
					self:PlayTrinket()
				end
			end
			if sadb.trinketalert then
				Announce("[" .. NameOf(sourceName) .. "]: Trinketted")
			end
		end

		-- Divine Shield / Vanish / Stealth chat alerts.
		if fromEnemy then
			if sadb.bubblealert and spellName == "Divine Shield" then
				Announce("[" .. NameOf(sourceName) .. "]: " .. (sadb.bubblealerttext or "Bubbled!"))
			end
			if sadb.vanishalert and spellName == "Vanish" then
				Announce("[" .. NameOf(sourceName) .. "]: " .. (sadb.spelltext or "Casted") .. " " .. SpellLink(spellID, spellName))
			end
			if sadb.stealthalert and spellName == "Stealth" then
				Announce("[" .. NameOf(sourceName) .. "]: " .. (sadb.spelltext or "Casted") .. " " .. SpellLink(spellID, spellName))
			end
		end
	end

	----------------------------------------------------------------------------
	-- Interrupts
	----------------------------------------------------------------------------
	if event == "SPELL_INTERRUPT" and not sadb.interrupt then
		if sadb.sayspell then
			if toSelf then
				self:ScheduleTimer("Interrupted", 0.4)
			elseif fromEnemy and toFriend and not sadb.ArenaPartner then
				self:PlaySpell(self.spellList.interruptFriend, spellName)
			end
			if sadb.enemyinterrupts and sourceName == playerName then
				self:PlayFile("Lockout")
			end
		end

		if sadb.interruptalert then
			local text = sadb.InterruptText or "INTERRUPTED:"
			if sourceName == playerName then
				Announce(text .. " [" .. NameOf(destName) .. "]: with " .. SpellLink(spellID, spellName))
			elseif toSelf then
				Announce("[" .. NameOf(sourceName) .. "]: " .. text .. " me with " .. SpellLink(spellID, spellName))
			elseif inArena and destName ~= playerName then
				Announce("[" .. NameOf(sourceName) .. "]: " .. text .. " [" .. NameOf(destName) .. "]: with " .. SpellLink(spellID, spellName))
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Drinking in arenas
--------------------------------------------------------------------------------
-- 2.4.3 fires UNIT_AURA with just the unit, and UnitAura(unit, name) is a 3.x
-- signature the compat shim turns into an index lookup -- so scan by index.
-- Negative, not 0: GetTime() counts client uptime, so right after a login the
-- first few seconds would otherwise fall inside the throttle window.
local lastDrinkAlert = -math.huge

function SoundAlerter:UNIT_AURA(_, unit)
	if not sadb.drinking or not InArena() then return end
	if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
	if not UnitIsEnemy("player", unit) then return end

	local now = GetTime()
	if now - lastDrinkAlert < 3 then return end

	for i = 1, 40 do
		local name = UnitBuff(unit, i)
		if not name then break end
		if name == SoundAlerter.DRINK_AURA_NAME then
			lastDrinkAlert = now
			self:PlayFile("drinking")
			return
		end
	end
end
