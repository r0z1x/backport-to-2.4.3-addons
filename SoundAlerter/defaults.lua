--[[ SoundAlerter defaults (TBC 2.4.3).

	Per-alert toggles are NOT listed here -- OnInitialize walks the spell
	tables and seeds one default (true) per sound name, so adding a spell to
	spellist.lua automatically gets a working option. Only settings that are
	not derived from the spell tables live below.
]]

dbDefaults = {
	profile = {
		-- Where alerts are active
		all = false,
		arena = true,
		battleground = true,
		field = true,
		myself = true,
		enemyinrange = false,
		mouseovername = false,
		sapath = SA_LOCALEPATH[GetLocale()] or "Interface\\Addons\\SoundAlerter\\voice\\",
		debugmode = false,

		-- Category disables (checked = that whole category is silent)
		aruaApplied = false,
		auraRemoved = false,
		castStart = false,
		castSuccess = false,
		interrupt = false,
		chatalerts = false,
		enemydebuff = false,
		enemydebuffdown = false,
		ArenaPartner = false,

		-- Standalone alerts
		-- naturesSwiftness2 is the shaman voice file for a name the druid
		-- shares, reached via SOUND_BY_ID rather than a spellist value, so it
		-- needs its default spelled out here.
		naturesSwiftness2 = true,
		trinket = true,
		drinking = true,
		class = true,
		bigHeal = true,
		resurrection = true,
		sayspell = true,
		enemyinterrupts = true,

		-- Noisy by default on 2.4.3 -- off unless the user asks for them
		starfire = false,
		PresenceofMind = false,
		battlestance = false,
		defensestance = false,
		berserkerstance = false,
		MortalStrike = false,

		-- Chat alerts
		bubblealert = true,
		bubblealerttext = "Bubbled!",
		stealthalert = true,
		vanishalert = true,
		trinketalert = true,
		interruptalert = true,
		sapalert = true,
		blindonenemychat = true,
		blindonselfchat = true,

		-- Chat channels
		party = false,
		say = false,
		clientonly = true,
		bgchat = false,

		-- Chat text
		InterruptText = "INTERRUPTED:",
		spelltext = "Casted",
		saptext = "I'm Sapped!",
		saptextfriend = "is Sapped!",
	}
}
