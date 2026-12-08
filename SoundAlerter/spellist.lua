--[[ SoundAlerter -- TBC 2.4.3 (build 8606) spell tables.

	Backported from the 3.3.5a original. Two things changed:

	1) Every WotLK-only entry is gone (whole Death Knight class, Starfall,
	   Hex, Dispersion, Bladestorm, Guardian Spirit, Divine Sacrifice, the
	   3.x Polymorph variants, ...). Those ids either don't exist on 2.4.3
	   or belong to a completely different spell -- e.g. 54428 is Frost
	   Armor here, not Divine Plea, and 55233 is a GM morph shirt.

	2) Matching is by spell NAME, not by rank id. The combat log reports the
	   exact rank the enemy cast (Polymorph Rank 1 is 118, Rank 4 is 12826),
	   so an id list would have to enumerate every rank of every spell and
	   would still miss ranks we forgot. Names are rank-independent, which is
	   what an alert cares about -- "he's casting Fear", not "he's casting
	   Fear Rank 2". Names come from the combat log itself, so they are
	   already in the client's locale.

	`ids` sub-tables are kept only where the id genuinely carries meaning the
	name does not: PvP trinket (two different items share no name pattern),
	and the Drink aura.
]]

function SoundAlerter:GetSpellList()
	return {
		-- Enemy gained a buff / used a defensive cooldown.
		auraApplied = {
			-- Races
			["Will of the Forsaken"] = "WillOfTheForsaken",
			["Blood Fury"] = "BloodFury",
			["Berserking"] = "Berserking",
			["Stoneform"] = "stoneform",
			["Gift of the Naaru"] = "giftofthenaaru",
			["Shadowmeld"] = "Shadowmeld",
			-- Druid
			["Innervate"] = "innervate",
			["Barkskin"] = "barkskin",
			["Nature's Swiftness"] = "naturesSwiftness",
			["Nature's Grasp"] = "naturesGrasp",
			["Frenzied Regeneration"] = "frenziedRegeneration",
			["Dash"] = "dash",
			-- Paladin
			["Aura Mastery"] = "auraMastery",
			["Blessing of Protection"] = "handOfProtection",
			["Blessing of Freedom"] = "handOfFreedom",
			["Blessing of Sacrifice"] = "handofsacrifice",
			["Divine Shield"] = "divineShield",
			["Divine Favor"] = "innerfocus",
			["Avenging Wrath"] = "AvengingWrath",
			-- Rogue
			["Sprint"] = "sprint",
			["Cloak of Shadows"] = "cloakOfShadows",
			["Adrenaline Rush"] = "adrenalineRush",
			["Evasion"] = "evasion",
			["Cold Blood"] = "coldBlood",
			["Blade Flurry"] = "bladeflurry",
			-- Warrior
			["Recklessness"] = "Recklessness",
			["Shield Wall"] = "shieldWall",
			["Last Stand"] = "lastStand",
			["Berserker Rage"] = "berserkerRage",
			["Retaliation"] = "Retaliation",
			["Spell Reflection"] = "spellReflection",
			["Sweeping Strikes"] = "sweepingStrikes",
			["Death Wish"] = "deathWish",
			-- Priest
			["Pain Suppression"] = "painSuppression",
			["Power Infusion"] = "powerInfusion",
			["Fear Ward"] = "fearWard",
			["Inner Focus"] = "innerfocus",
			-- Shaman
			["Shamanistic Rage"] = "shamanisticRage",
			["Earth Shield"] = "earthShield",
			["Water Shield"] = "waterShield",
			["Elemental Mastery"] = "ElementalMastery",
			-- Mage
			["Ice Block"] = "iceBlock",
			["Arcane Power"] = "arcanePower",
			["Icy Veins"] = "icyveins",
			["Presence of Mind"] = "PresenceofMind",
			["Combustion"] = "combustion",
			-- Hunter
			["The Beast Within"] = "theBeastWithin",
			["Deterrence"] = "deterrence",
			["Rapid Fire"] = "RapidFire",
			["Feign Death"] = "feigndeath",
			-- Warlock
			["Shadow Trance"] = "shadowtrance",
		},
		-- The same buff dropped off the enemy.
		auraRemoved = {
			-- Warrior
			["Recklessness"] = "RecklessnessDown",
			["Shield Wall"] = "shieldWallDown",
			["Death Wish"] = "deathWishdown",
			-- Paladin
			["Blessing of Protection"] = "protectionDown",
			["Divine Shield"] = "bubbleDown",
			-- Rogue
			["Cloak of Shadows"] = "cloakDown",
			["Evasion"] = "evasionDown",
			-- Priest
			["Pain Suppression"] = "PSDown",
			-- Mage
			["Ice Block"] = "iceBlockDown",
			-- Hunter
			["Deterrence"] = "Deterrencedown",
			["The Beast Within"] = "beastwithindown",
		},
		-- Enemy started casting something worth hearing about.
		castStart = {
			-- General (gated behind the bigHeal / resurrection toggles)
			["Greater Heal"] = "bigHeal",
			["Holy Light"] = "bigHeal",
			["Healing Wave"] = "bigHeal",
			["Healing Touch"] = "bigHeal",
			["Chain Heal"] = "bigHeal",
			["Resurrection"] = "resurrection",
			["Redemption"] = "resurrection",
			["Ancestral Spirit"] = "resurrection",
			["Rebirth"] = "resurrection",
			-- Druid
			["Hibernate"] = "hibernate",
			["Cyclone"] = "cyclone",
			["Starfire"] = "starfire",
			["Tranquility"] = "Tranquility",
			-- Priest
			["Mana Burn"] = "manaBurn",
			["Shackle Undead"] = "shackleUndead",
			["Mind Control"] = "mindControl",
			-- Mage
			["Polymorph"] = "polymorph",
			-- Hunter
			["Revive Pet"] = "revivePet",
			["Scare Beast"] = "scareBeast",
			-- Warlock
			["Fear"] = "fear",
			["Howl of Terror"] = "fear2",
			["Banish"] = "banish",
			["Summon Imp"] = "summonpet",
			["Summon Voidwalker"] = "summonpet",
			["Summon Succubus"] = "summonpet",
			["Summon Felhunter"] = "summonpet",
			["Summon Felguard"] = "summonpet",
		},
		-- Enemy successfully used an offensive cooldown / CC.
		castSuccess = {
			-- Mage
			["Evocation"] = "evocation",
			["Cold Snap"] = "coldSnap",
			["Counterspell"] = "counterspell",
			["Invisibility"] = "invisibility",
			-- Hunter
			["Readiness"] = "readiness",
			["Wyvern Sting"] = "wyvernSting",
			["Silencing Shot"] = "silencingshot",
			["Scatter Shot"] = "scattershot",
			["Aimed Shot"] = "aimedshot",
			["Freezing Trap"] = "freezingtrap",
			["Freezing Trap Effect"] = "freezingtrap",
			["Frost Trap"] = "frosttrap",
			["Frost Trap Aura"] = "frosttrap",
			-- Warlock
			["Spell Lock"] = "spellLock",
			["Death Coil"] = "deathcoil",
			["Seduction"] = "Seduction",
			["Howl of Terror"] = "fear2",
			-- Paladin
			["Repentance"] = "repentance",
			["Hammer of Justice"] = "hammerofjustice",
			["Avenging Wrath"] = "avengingWrath",
			-- Rogue
			["Sap"] = "sap",
			["Blind"] = "blind",
			["Kick"] = "kick",
			["Preparation"] = "preparation",
			["Vanish"] = "vanish",
			["Blade Flurry"] = "bladeflurry",
			["Stealth"] = "stealth",
			-- Shaman
			["Bloodlust"] = "bloodlust",
			["Heroism"] = "heroism",
			["Tremor Totem"] = "tremorTotem",
			["Mana Tide Totem"] = "manaTide",
			["Earthbind Totem"] = "earthbind",
			["Grounding Totem"] = "grounding",
			-- Warrior
			["Battle Stance"] = "battlestance",
			["Defensive Stance"] = "defensestance",
			["Berserker Stance"] = "berserkerstance",
			["Disarm"] = "disarm",
			["Intimidating Shout"] = "fear3",
			["Pummel"] = "pummel",
			["Shield Bash"] = "shieldBash",
			["Mortal Strike"] = "MortalStrike",
			-- Priest
			["Psychic Scream"] = "fear4",
			["Shadowfiend"] = "shadowFiend",
			["Desperate Prayer"] = "desperatePrayer",
			["Silence"] = "silence",
		},
		-- A CC *you* landed on an enemy.
		enemyDebuffs = {
			["Blind"] = "Enemyblinded",
			["Sap"] = "Enemysapped",
			["Polymorph"] = "EnemyPollied",
			["Cyclone"] = "EnemyCycloned",
		},
		-- ... and when it fell off.
		enemyDebuffdown = {
			["Blind"] = "blinddown",
			["Sap"] = "sapdown",
			["Polymorph"] = "polydown",
			["Cyclone"] = "cyclonedown",
		},
		-- A friendly cast got interrupted.
		interruptFriend = {
			["Counterspell"] = "friendcountered",
			["Kick"] = "friendcountered",
			["Shield Bash"] = "friendcountered",
			["Pummel"] = "friendcountered",
			["Spell Lock"] = "friendcountered",
			["Silencing Shot"] = "friendcountered",
			["Earth Shock"] = "friendcountered",
		},
		-- Enemy is casting CC at a party member.
		friendCCs = {
			["Cyclone"] = "cyclonefriend",
			["Polymorph"] = "polyfriend",
			["Fear"] = "fearfriend",
		},
		-- A party member got CC'd.
		friendCCSuccess = {
			["Freezing Trap Effect"] = "friendfrozen",
			["Blind"] = "blindfriend",
			["Intimidating Shout"] = "friendfeared",
			["Sap"] = "friendsapped",
			["Cyclone"] = "friendcycloned",
			["Hammer of Justice"] = "friendstunned",
			["Counterspell"] = "friendcountered",
			["Polymorph"] = "friendpoly",
			["Fear"] = "friendfeared",
			["Psychic Scream"] = "friendfeared",
			["Howl of Terror"] = "friendfeared",
		},
		-- A party member landed CC on an enemy.
		friendCCenemy = {
			["Blind"] = "enemyblinded",
			["Sap"] = "enemysapped",
			["Polymorph"] = "enemypollied",
			["Cyclone"] = "enemycycloned",
		},
		friendCCenemyDown = {
			["Blind"] = "Blinddown",
			["Sap"] = "Sapdown",
			["Polymorph"] = "Polydown",
			["Cyclone"] = "CycloneDown",
		},
	}
end

-- Spells still addressed by id, because the name alone isn't enough.
SoundAlerter.SPELL_IDS = {
	-- Every Man for Himself does not exist on 2.4.3; the two PvP trinkets
	-- (Medallion of the Alliance / Horde line) all cast 42292.
	pvpTrinket = { [42292] = true },
}

-- A handful of spells share one name across two classes, and the voice pack
-- has a separate file for each. Resolved by id before the name lookup runs.
-- Druid Nature's Swiftness is 17116, the shaman's is 16188.
SoundAlerter.SOUND_BY_ID = {
	[16188] = "naturesSwiftness2",   -- Shaman
	[17116] = "naturesSwiftness",    -- Druid
}

-- Drink: the aura is named "Drink" for every water item. Matched by name in
-- UNIT_AURA, so no id list is needed -- kept here as documentation of intent.
SoundAlerter.DRINK_AURA_NAME = "Drink"
