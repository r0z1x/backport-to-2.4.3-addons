-- BisTooltipNG — TalentFrame.lua v1.5.0
-- Icônes : chemins TBC depuis Talent/Spell/SpellIcon.dbc du client

local TalentIcons = {}
TalentIcons["druid"] = {
  [1]={bg="DruidBalance",treeName="Balance",talents={
    {name="Starlight Wrath",icon="Interface\\Icons\\Spell_Nature_AbolishMagic",ranks=5,row=1,col=1},
    {name="Nature's Grasp",icon="Interface\\Icons\\Spell_Nature_NaturesWrath",ranks=1,row=1,col=2},
    {name="Improved Nature's Grasp",icon="Interface\\Icons\\Spell_Nature_NaturesWrath",ranks=4,row=1,col=3},
    {name="Control of Nature",icon="Interface\\Icons\\Spell_Nature_StrangleVines",ranks=3,row=2,col=1},
    {name="Focused Starlight",icon="Interface\\Icons\\INV_Staff_01",ranks=2,row=2,col=2},
    {name="Improved Moonfire",icon="Interface\\Icons\\Spell_Nature_StarFall",ranks=2,row=2,col=3},
    {name="Brambles",icon="Interface\\Icons\\Spell_Nature_Thorns",ranks=3,row=3,col=1},
    {name="Insect Swarm",icon="Interface\\Icons\\Spell_Nature_InsectSwarm",ranks=1,row=3,col=3},
    {name="Nature's Reach",icon="Interface\\Icons\\Spell_Nature_NatureTouchGrow",ranks=2,row=3,col=4},
    {name="Vengeance",icon="Interface\\Icons\\Spell_Nature_Purge",ranks=5,row=4,col=2},
    {name="Celestial Focus",icon="Interface\\Icons\\Spell_Arcane_StarFire",ranks=3,row=4,col=3},
    {name="Lunar Guidance",icon="Interface\\Icons\\Ability_Druid_LunarGuidance",ranks=3,row=5,col=1},
    {name="Nature's Grace",icon="Interface\\Icons\\Spell_Nature_NaturesBlessing",ranks=1,row=5,col=2},
    {name="Moonglow",icon="Interface\\Icons\\Spell_Nature_Sentinal",ranks=3,row=5,col=3},
    {name="Moonfury",icon="Interface\\Icons\\Spell_Nature_MoonGlow",ranks=5,row=6,col=2},
    {name="Balance of Power",icon="Interface\\Icons\\Ability_Druid_BalanceofPower",ranks=2,row=6,col=3},
    {name="Dreamstate",icon="Interface\\Icons\\Ability_Druid_Dreamstate",ranks=3,row=7,col=1},
    {name="Moonkin Form",icon="Interface\\Icons\\Spell_Nature_ForceOfNature",ranks=1,row=7,col=2},
    {name="Improved Faerie Fire",icon="Interface\\Icons\\Spell_Nature_FaerieFire",ranks=3,row=7,col=3},
    {name="Wrath of Cenarius",icon="Interface\\Icons\\Ability_Druid_TwilightsWrath",ranks=5,row=8,col=2},
    {name="Force of Nature",icon="Interface\\Icons\\Ability_Druid_ForceofNature",ranks=1,row=9,col=2},
  }},
  [2]={bg="DruidFeralCombat",treeName="Feral Combat",talents={
    {name="Ferocity",icon="Interface\\Icons\\Ability_Hunter_Pet_Hyena",ranks=5,row=1,col=2},
    {name="Feral Aggression",icon="Interface\\Icons\\Ability_Druid_DemoralizingRoar",ranks=5,row=1,col=3},
    {name="Feral Instinct",icon="Interface\\Icons\\Ability_Ambush",ranks=3,row=2,col=1},
    {name="Brutal Impact",icon="Interface\\Icons\\Ability_Druid_Bash",ranks=2,row=2,col=2},
    {name="Thick Hide",icon="Interface\\Icons\\INV_Misc_Pelt_Bear_03",ranks=3,row=2,col=3},
    {name="Feral Swiftness",icon="Interface\\Icons\\Spell_Nature_SpiritWolf",ranks=2,row=3,col=1},
    {name="Feral Charge",icon="Interface\\Icons\\Ability_Hunter_Pet_Bear",ranks=1,row=3,col=2},
    {name="Sharpened Claws",icon="Interface\\Icons\\INV_Misc_MonsterClaw_04",ranks=3,row=3,col=3},
    {name="Shredding Attacks",icon="Interface\\Icons\\Spell_Shadow_VampiricAura",ranks=2,row=4,col=1},
    {name="Predatory Strikes",icon="Interface\\Icons\\Ability_Hunter_Pet_Cat",ranks=3,row=4,col=2},
    {name="Primal Fury",icon="Interface\\Icons\\Ability_Racial_Cannibalize",ranks=2,row=4,col=3},
    {name="Savage Fury",icon="Interface\\Icons\\Ability_Druid_Ravage",ranks=2,row=5,col=1},
    {name="Faerie Fire (Feral)",icon="Interface\\Icons\\Spell_Nature_FaerieFire",ranks=1,row=5,col=3},
    {name="Nurturing Instinct",icon="Interface\\Icons\\Ability_Druid_HealingInstincts",ranks=2,row=5,col=4},
    {name="Heart of the Wild",icon="Interface\\Icons\\Spell_Holy_BlessingOfAgility",ranks=5,row=6,col=2},
    {name="Survival of the Fittest",icon="Interface\\Icons\\Ability_Druid_Enrage",ranks=3,row=6,col=3},
    {name="Primal Tenacity",icon="Interface\\Icons\\Ability_Druid_PrimalTenacity",ranks=3,row=7,col=1},
    {name="Leader of the Pack",icon="Interface\\Icons\\Spell_Nature_UnyeildingStamina",ranks=1,row=7,col=2},
    {name="Improved Leader of the Pack",icon="Interface\\Icons\\Spell_Nature_UnyeildingStamina",ranks=2,row=7,col=3},
    {name="Predatory Instincts",icon="Interface\\Icons\\Ability_Druid_PredatoryInstincts",ranks=5,row=8,col=3},
    {name="Mangle",icon="Interface\\Icons\\Ability_Druid_Mangle2",ranks=1,row=9,col=2},
  }},
  [3]={bg="DruidRestoration",treeName="Restoration",talents={
    {name="Improved Mark of the Wild",icon="Interface\\Icons\\Spell_Nature_Regeneration",ranks=5,row=1,col=2},
    {name="Furor",icon="Interface\\Icons\\Spell_Holy_BlessingOfStamina",ranks=5,row=1,col=3},
    {name="Naturalist",icon="Interface\\Icons\\Spell_Nature_HealingTouch",ranks=5,row=2,col=1},
    {name="Nature's Focus",icon="Interface\\Icons\\Spell_Nature_HealingWaveGreater",ranks=5,row=2,col=2},
    {name="Natural Shapeshifter",icon="Interface\\Icons\\Spell_Nature_WispSplode",ranks=3,row=2,col=3},
    {name="Intensity",icon="Interface\\Icons\\Spell_Frost_WindWalkOn",ranks=3,row=3,col=1},
    {name="Subtlety",icon="Interface\\Icons\\Ability_EyeOfTheOwl",ranks=5,row=3,col=2},
    {name="Omen of Clarity",icon="Interface\\Icons\\Spell_Nature_CrystalBall",ranks=1,row=3,col=3},
    {name="Tranquil Spirit",icon="Interface\\Icons\\Spell_Holy_ElunesGrace",ranks=5,row=4,col=2},
    {name="Improved Rejuvenation",icon="Interface\\Icons\\Spell_Nature_Rejuvenation",ranks=3,row=4,col=3},
    {name="Nature's Swiftness",icon="Interface\\Icons\\Spell_Nature_RavenForm",ranks=1,row=5,col=1},
    {name="Gift of Nature",icon="Interface\\Icons\\Spell_Nature_ProtectionformNature",ranks=5,row=5,col=2},
    {name="Improved Tranquility",icon="Interface\\Icons\\Spell_Nature_Tranquility",ranks=2,row=5,col=4},
    {name="Empowered Touch",icon="Interface\\Icons\\Ability_Druid_EmpoweredTouch",ranks=2,row=6,col=1},
    {name="Improved Regrowth",icon="Interface\\Icons\\Spell_Nature_ResistNature",ranks=5,row=6,col=3},
    {name="Living Spirit",icon="Interface\\Icons\\Spell_Nature_GiftoftheWaterSpirit",ranks=3,row=7,col=1},
    {name="Swiftmend",icon="Interface\\Icons\\INV_Relics_IdolofRejuvenation",ranks=1,row=7,col=2},
    {name="Natural Perfection",icon="Interface\\Icons\\Ability_Druid_NaturalPerfection",ranks=3,row=7,col=3},
    {name="Empowered Rejuvenation",icon="Interface\\Icons\\Ability_Druid_EmpoweredRejuvination",ranks=5,row=8,col=2},
    {name="Tree of Life",icon="Interface\\Icons\\Ability_Druid_TreeofLife",ranks=1,row=9,col=2},
  }},
}

TalentIcons["hunter"] = {
  [1]={bg="HunterBeastMastery",treeName="Beast Mastery",talents={
    {name="Improved Aspect of the Hawk",icon="Interface\\Icons\\Spell_Nature_RavenForm",ranks=5,row=1,col=2},
    {name="Endurance Training",icon="Interface\\Icons\\Spell_Nature_Reincarnation",ranks=5,row=1,col=3},
    {name="Focused Fire",icon="Interface\\Icons\\Ability_Hunter_SilentHunter",ranks=2,row=2,col=1},
    {name="Improved Aspect of the Monkey",icon="Interface\\Icons\\Ability_Hunter_AspectOfTheMonkey",ranks=3,row=2,col=2},
    {name="Thick Hide",icon="Interface\\Icons\\INV_Misc_Pelt_Bear_03",ranks=3,row=2,col=3},
    {name="Improved Revive Pet",icon="Interface\\Icons\\Ability_Hunter_BeastSoothe",ranks=2,row=2,col=4},
    {name="Pathfinding",icon="Interface\\Icons\\Ability_Mount_JungleTiger",ranks=2,row=3,col=1},
    {name="Bestial Swiftness",icon="Interface\\Icons\\Ability_Druid_Dash",ranks=1,row=3,col=2},
    {name="Unleashed Fury",icon="Interface\\Icons\\Ability_BullRush",ranks=5,row=3,col=3},
    {name="Improved Mend Pet",icon="Interface\\Icons\\Ability_Hunter_MendPet",ranks=2,row=4,col=2},
    {name="Ferocity",icon="Interface\\Icons\\INV_Misc_MonsterClaw_04",ranks=5,row=4,col=3},
    {name="Spirit Bond",icon="Interface\\Icons\\Ability_Druid_DemoralizingRoar",ranks=2,row=5,col=1},
    {name="Intimidation",icon="Interface\\Icons\\Ability_Devour",ranks=1,row=5,col=2},
    {name="Bestial Discipline",icon="Interface\\Icons\\Spell_Nature_AbolishMagic",ranks=2,row=5,col=4},
    {name="Animal Handler",icon="Interface\\Icons\\Ability_Hunter_AnimalHandler",ranks=2,row=6,col=1},
    {name="Frenzy",icon="Interface\\Icons\\INV_Misc_MonsterClaw_03",ranks=5,row=6,col=3},
    {name="Ferocious Inspiration",icon="Interface\\Icons\\Ability_Hunter_FerociousInspiration",ranks=3,row=7,col=1},
    {name="Bestial Wrath",icon="Interface\\Icons\\Ability_Druid_FerociousBite",ranks=1,row=7,col=2},
    {name="Catlike Reflexes",icon="Interface\\Icons\\Ability_Hunter_CatlikeReflexes",ranks=3,row=7,col=3},
    {name="Serpent's Swiftness",icon="Interface\\Icons\\Ability_Hunter_SerpentSwiftness",ranks=5,row=8,col=3},
    {name="The Beast Within",icon="Interface\\Icons\\Ability_Hunter_BeastWithin",ranks=1,row=9,col=2},
  }},
  [2]={bg="HunterMarksmanship",treeName="Marksmanship",talents={
    {name="Improved Concussive Shot",icon="Interface\\Icons\\Spell_Frost_Stun",ranks=5,row=1,col=2},
    {name="Lethal Shots",icon="Interface\\Icons\\Ability_SearingArrow",ranks=5,row=1,col=3},
    {name="Improved Hunter's Mark",icon="Interface\\Icons\\Ability_Hunter_SniperShot",ranks=5,row=2,col=2},
    {name="Efficiency",icon="Interface\\Icons\\Spell_Frost_WizardMark",ranks=5,row=2,col=3},
    {name="Go for the Throat",icon="Interface\\Icons\\Ability_Hunter_GoForTheThroat",ranks=2,row=3,col=1},
    {name="Improved Arcane Shot",icon="Interface\\Icons\\Ability_ImpalingBolt",ranks=5,row=3,col=2},
    {name="Aimed Shot",icon="Interface\\Icons\\INV_Spear_07",ranks=1,row=3,col=3},
    {name="Rapid Killing",icon="Interface\\Icons\\Ability_Hunter_RapidKilling",ranks=2,row=3,col=4},
    {name="Improved Stings",icon="Interface\\Icons\\Ability_Hunter_Quickshot",ranks=5,row=4,col=2},
    {name="Mortal Shots",icon="Interface\\Icons\\Ability_PierceDamage",ranks=5,row=4,col=3},
    {name="Concussive Barrage",icon="Interface\\Icons\\Spell_Arcane_StarFire",ranks=3,row=5,col=1},
    {name="Scatter Shot",icon="Interface\\Icons\\Ability_GolemStormBolt",ranks=1,row=5,col=2},
    {name="Barrage",icon="Interface\\Icons\\Ability_UpgradeMoonGlaive",ranks=3,row=5,col=3},
    {name="Combat Experience",icon="Interface\\Icons\\Ability_Hunter_CombatExperience",ranks=2,row=6,col=1},
    {name="Ranged Weapon Specialization",icon="Interface\\Icons\\INV_Weapon_Rifle_06",ranks=5,row=6,col=4},
    {name="Careful Aim",icon="Interface\\Icons\\Ability_Hunter_ZenArchery",ranks=3,row=7,col=1},
    {name="Trueshot Aura",icon="Interface\\Icons\\Ability_TrueShot",ranks=1,row=7,col=2},
    {name="Improved Barrage",icon="Interface\\Icons\\Ability_UpgradeMoonGlaive",ranks=3,row=7,col=3},
    {name="Master Marksman",icon="Interface\\Icons\\Ability_Hunter_MasterMarksman",ranks=5,row=8,col=2},
    {name="Silencing Shot",icon="Interface\\Icons\\Ability_TheBlackArrow",ranks=1,row=9,col=2},
  }},
  [3]={bg="HunterSurvival",treeName="Survival",talents={
    {name="Monster Slaying",icon="Interface\\Icons\\INV_Misc_Head_Dragon_Black",ranks=3,row=1,col=1},
    {name="Humanoid Slaying",icon="Interface\\Icons\\Spell_Holy_PrayerOfHealing",ranks=3,row=1,col=2},
    {name="Hawk Eye",icon="Interface\\Icons\\Ability_TownWatch",ranks=3,row=1,col=3},
    {name="Savage Strikes",icon="Interface\\Icons\\Ability_Racial_BloodRage",ranks=2,row=1,col=4},
    {name="Entrapment",icon="Interface\\Icons\\Spell_Nature_StrangleVines",ranks=3,row=2,col=1},
    {name="Deflection",icon="Interface\\Icons\\Ability_Parry",ranks=5,row=2,col=2},
    {name="Improved Wing Clip",icon="Interface\\Icons\\Ability_Rogue_Trip",ranks=3,row=2,col=3},
    {name="Clever Traps",icon="Interface\\Icons\\Spell_Nature_TimeStop",ranks=2,row=3,col=1},
    {name="Survivalist",icon="Interface\\Icons\\Spell_Shadow_Twilight",ranks=5,row=3,col=2},
    {name="Deterrence",icon="Interface\\Icons\\Ability_Whirlwind",ranks=1,row=3,col=3},
    {name="Trap Mastery",icon="Interface\\Icons\\Ability_Ensnare",ranks=2,row=4,col=1},
    {name="Surefooted",icon="Interface\\Icons\\Ability_Kick",ranks=3,row=4,col=2},
    {name="Improved Feign Death",icon="Interface\\Icons\\Ability_Rogue_FeignDeath",ranks=2,row=4,col=4},
    {name="Survival Instincts",icon="Interface\\Icons\\Ability_Hunter_SurvivalInstincts",ranks=2,row=5,col=1},
    {name="Killer Instinct",icon="Interface\\Icons\\Spell_Holy_BlessingOfStamina",ranks=3,row=5,col=2},
    {name="Counterattack",icon="Interface\\Icons\\Ability_Warrior_Challange",ranks=1,row=5,col=3},
    {name="Resourcefulness",icon="Interface\\Icons\\Ability_Hunter_Resourcefulness",ranks=3,row=6,col=1},
    {name="Lightning Reflexes",icon="Interface\\Icons\\Spell_Nature_Invisibilty",ranks=5,row=6,col=3},
    {name="Thrill of the Hunt",icon="Interface\\Icons\\Ability_Hunter_ThrilloftheHunt",ranks=3,row=7,col=1},
    {name="Wyvern Sting",icon="Interface\\Icons\\INV_Spear_02",ranks=1,row=7,col=2},
    {name="Expose Weakness",icon="Interface\\Icons\\Ability_Rogue_FindWeakness",ranks=3,row=7,col=3},
    {name="Master Tactician",icon="Interface\\Icons\\Ability_Hunter_MasterTactitian",ranks=5,row=8,col=2},
    {name="Readiness",icon="Interface\\Icons\\Ability_Hunter_Readiness",ranks=1,row=9,col=2},
  }},
}

TalentIcons["mage"] = {
  [1]={bg="MageArcane",treeName="Arcane",talents={
    {name="Arcane Subtlety",icon="Interface\\Icons\\Spell_Holy_DispelMagic",ranks=2,row=1,col=1},
    {name="Arcane Focus",icon="Interface\\Icons\\Spell_Holy_Devotion",ranks=5,row=1,col=2},
    {name="Improved Arcane Missiles",icon="Interface\\Icons\\Spell_Nature_StarFall",ranks=5,row=1,col=3},
    {name="Wand Specialization",icon="Interface\\Icons\\INV_Wand_01",ranks=2,row=2,col=1},
    {name="Magic Absorption",icon="Interface\\Icons\\Spell_Nature_AstralRecalGroup",ranks=5,row=2,col=2},
    {name="Arcane Concentration",icon="Interface\\Icons\\Spell_Shadow_ManaBurn",ranks=5,row=2,col=3},
    {name="Magic Attunement",icon="Interface\\Icons\\Spell_Nature_AbolishMagic",ranks=2,row=3,col=1},
    {name="Arcane Impact",icon="Interface\\Icons\\Spell_Nature_WispSplode",ranks=3,row=3,col=2},
    {name="Arcane Fortitude",icon="Interface\\Icons\\Spell_Arcane_ArcaneResilience",ranks=1,row=3,col=4},
    {name="Improved Mana Shield",icon="Interface\\Icons\\Spell_Shadow_DetectLesserInvisibility",ranks=2,row=4,col=1},
    {name="Improved Counterspell",icon="Interface\\Icons\\Spell_Frost_IceShock",ranks=2,row=4,col=2},
    {name="Arcane Meditation",icon="Interface\\Icons\\Spell_Shadow_SiphonMana",ranks=3,row=4,col=4},
    {name="Improved Blink",icon="Interface\\Icons\\Spell_Arcane_Blink",ranks=2,row=5,col=1},
    {name="Presence of Mind",icon="Interface\\Icons\\Spell_Nature_EnchantArmor",ranks=1,row=5,col=2},
    {name="Arcane Mind",icon="Interface\\Icons\\Spell_Shadow_Charm",ranks=5,row=5,col=4},
    {name="Prismatic Cloak",icon="Interface\\Icons\\Spell_Arcane_PrismaticCloak",ranks=2,row=6,col=1},
    {name="Arcane Instability",icon="Interface\\Icons\\Spell_Shadow_Teleport",ranks=3,row=6,col=2},
    {name="Arcane Potency",icon="Interface\\Icons\\Spell_Arcane_ArcanePotency",ranks=3,row=6,col=3},
    {name="Empowered Arcane Missiles",icon="Interface\\Icons\\Spell_Nature_StarFall",ranks=3,row=7,col=1},
    {name="Arcane Power",icon="Interface\\Icons\\Spell_Nature_Lightning",ranks=1,row=7,col=2},
    {name="Spell Power",icon="Interface\\Icons\\Spell_Arcane_ArcaneTorrent",ranks=2,row=7,col=3},
    {name="Mind Mastery",icon="Interface\\Icons\\Spell_Arcane_MindMastery",ranks=5,row=8,col=2},
    {name="Slow",icon="Interface\\Icons\\Spell_Nature_Slow",ranks=1,row=9,col=2},
  }},
  [2]={bg="MageFire",treeName="Fire",talents={
    {name="Improved Fireball",icon="Interface\\Icons\\Spell_Fire_FlameBolt",ranks=5,row=1,col=2},
    {name="Impact",icon="Interface\\Icons\\Spell_Fire_MeteorStorm",ranks=5,row=1,col=3},
    {name="Ignite",icon="Interface\\Icons\\Spell_Fire_Incinerate",ranks=5,row=2,col=1},
    {name="Flame Throwing",icon="Interface\\Icons\\Spell_Fire_Flare",ranks=2,row=2,col=2},
    {name="Improved Fire Blast",icon="Interface\\Icons\\Spell_Fire_Fireball",ranks=3,row=2,col=3},
    {name="Incinerate",icon="Interface\\Icons\\Spell_Fire_FlameShock",ranks=2,row=3,col=1},
    {name="Improved Flamestrike",icon="Interface\\Icons\\Spell_Fire_SelfDestruct",ranks=3,row=3,col=2},
    {name="Pyroblast",icon="Interface\\Icons\\Spell_Fire_Fireball02",ranks=1,row=3,col=3},
    {name="Burning Soul",icon="Interface\\Icons\\Spell_Fire_Fire",ranks=2,row=3,col=4},
    {name="Improved Scorch",icon="Interface\\Icons\\Spell_Fire_SoulBurn",ranks=3,row=4,col=1},
    {name="Molten Shields",icon="Interface\\Icons\\Spell_Fire_FireArmor",ranks=2,row=4,col=2},
    {name="Master of Elements",icon="Interface\\Icons\\Spell_Fire_MasterOfElements",ranks=3,row=4,col=4},
    {name="Playing with Fire",icon="Interface\\Icons\\Spell_Fire_PlayingWithFire",ranks=3,row=5,col=1},
    {name="Critical Mass",icon="Interface\\Icons\\Spell_Nature_WispHeal",ranks=3,row=5,col=2},
    {name="Blast Wave",icon="Interface\\Icons\\Spell_Holy_Excorcism_02",ranks=1,row=5,col=3},
    {name="Blazing Speed",icon="Interface\\Icons\\Spell_Fire_BurningSpeed",ranks=2,row=6,col=1},
    {name="Fire Power",icon="Interface\\Icons\\Spell_Fire_Immolation",ranks=5,row=6,col=3},
    {name="Pyromaniac",icon="Interface\\Icons\\Spell_Fire_Burnout",ranks=3,row=7,col=1},
    {name="Combustion",icon="Interface\\Icons\\Spell_Fire_SealOfFire",ranks=1,row=7,col=2},
    {name="Molten Fury",icon="Interface\\Icons\\Spell_Fire_MoltenBlood",ranks=2,row=7,col=3},
    {name="Empowered Fireball",icon="Interface\\Icons\\Spell_Fire_FlameBolt",ranks=5,row=8,col=3},
    {name="Dragon's Breath",icon="Interface\\Icons\\INV_Misc_Head_Dragon_01",ranks=1,row=9,col=2},
  }},
  [3]={bg="MageFrost",treeName="Frost",talents={
    {name="Frost Warding",icon="Interface\\Icons\\Spell_Frost_FrostWard",ranks=2,row=1,col=1},
    {name="Improved Frostbolt",icon="Interface\\Icons\\Spell_Frost_FrostBolt02",ranks=5,row=1,col=2},
    {name="Elemental Precision",icon="Interface\\Icons\\Spell_Ice_MagicDamage",ranks=3,row=1,col=3},
    {name="Ice Shards",icon="Interface\\Icons\\Spell_Frost_IceShard",ranks=5,row=2,col=1},
    {name="Frostbite",icon="Interface\\Icons\\Spell_Frost_FrostArmor",ranks=3,row=2,col=2},
    {name="Improved Frost Nova",icon="Interface\\Icons\\Spell_Frost_FreezingBreath",ranks=2,row=2,col=3},
    {name="Permafrost",icon="Interface\\Icons\\Spell_Frost_Wisp",ranks=3,row=2,col=4},
    {name="Piercing Ice",icon="Interface\\Icons\\Spell_Frost_Frostbolt",ranks=3,row=3,col=1},
    {name="Icy Veins",icon="Interface\\Icons\\Spell_Frost_ColdHearted",ranks=1,row=3,col=2},
    {name="Improved Blizzard",icon="Interface\\Icons\\Spell_Frost_IceStorm",ranks=3,row=3,col=4},
    {name="Arctic Reach",icon="Interface\\Icons\\Spell_Shadow_DarkRitual",ranks=2,row=4,col=1},
    {name="Frost Channeling",icon="Interface\\Icons\\Spell_Frost_Stun",ranks=3,row=4,col=2},
    {name="Shatter",icon="Interface\\Icons\\Spell_Frost_FrostShock",ranks=5,row=4,col=3},
    {name="Frozen Core",icon="Interface\\Icons\\Spell_Frost_FrozenCore",ranks=3,row=5,col=1},
    {name="Cold Snap",icon="Interface\\Icons\\Spell_Frost_WizardMark",ranks=1,row=5,col=2},
    {name="Improved Cone of Cold",icon="Interface\\Icons\\Spell_Frost_Glacier",ranks=3,row=5,col=3},
    {name="Ice Floes",icon="Interface\\Icons\\Spell_Frost_IceFloes",ranks=2,row=6,col=1},
    {name="Winter's Chill",icon="Interface\\Icons\\Spell_Frost_ChillingBlast",ranks=5,row=6,col=3},
    {name="Ice Barrier",icon="Interface\\Icons\\Spell_Ice_Lament",ranks=1,row=7,col=2},
    {name="Arctic Winds",icon="Interface\\Icons\\Spell_Frost_ArcticWinds",ranks=5,row=7,col=3},
    {name="Empowered Frostbolt",icon="Interface\\Icons\\Spell_Frost_FrostBolt02",ranks=5,row=8,col=2},
    {name="Summon Water Elemental",icon="Interface\\Icons\\Spell_Frost_SummonWaterElemental_2",ranks=1,row=9,col=2},
  }},
}

TalentIcons["paladin"] = {
  [1]={bg="PaladinHoly",treeName="Holy",talents={
    {name="Divine Strength",icon="Interface\\Icons\\Ability_GolemThunderClap",ranks=5,row=1,col=2},
    {name="Divine Intellect",icon="Interface\\Icons\\Spell_Nature_Sleep",ranks=5,row=1,col=3},
    {name="Spiritual Focus",icon="Interface\\Icons\\Spell_Arcane_Blink",ranks=5,row=2,col=2},
    {name="Improved Seal of Righteousness",icon="Interface\\Icons\\Ability_ThunderBolt",ranks=5,row=2,col=3},
    {name="Healing Light",icon="Interface\\Icons\\Spell_Holy_HolyBolt",ranks=3,row=3,col=1},
    {name="Aura Mastery",icon="Interface\\Icons\\Spell_Holy_AuraMastery",ranks=1,row=3,col=2},
    {name="Improved Lay on Hands",icon="Interface\\Icons\\Spell_Holy_LayOnHands",ranks=2,row=3,col=3},
    {name="Unyielding Faith",icon="Interface\\Icons\\Spell_Holy_UnyieldingFaith",ranks=2,row=3,col=4},
    {name="Illumination",icon="Interface\\Icons\\Spell_Holy_GreaterHeal",ranks=5,row=4,col=2},
    {name="Improved Blessing of Wisdom",icon="Interface\\Icons\\Spell_Holy_SealOfWisdom",ranks=2,row=4,col=3},
    {name="Pure of Heart",icon="Interface\\Icons\\Spell_Holy_PureOfHeart",ranks=3,row=5,col=1},
    {name="Divine Favor",icon="Interface\\Icons\\Spell_Holy_Heal",ranks=1,row=5,col=2},
    {name="Sanctified Light",icon="Interface\\Icons\\Spell_Holy_HealingAura",ranks=3,row=5,col=3},
    {name="Purifying Power",icon="Interface\\Icons\\Spell_Holy_PurifyingPower",ranks=2,row=6,col=1},
    {name="Holy Power",icon="Interface\\Icons\\Spell_Holy_Power",ranks=5,row=6,col=3},
    {name="Light's Grace",icon="Interface\\Icons\\Spell_Holy_LightsGrace",ranks=3,row=7,col=1},
    {name="Holy Shock",icon="Interface\\Icons\\Spell_Holy_SearingLight",ranks=1,row=7,col=2},
    {name="Blessed Life",icon="Interface\\Icons\\Spell_Holy_BlessedLife",ranks=3,row=7,col=3},
    {name="Holy Guidance",icon="Interface\\Icons\\Spell_Holy_HolyGuidance",ranks=5,row=8,col=2},
    {name="Divine Illumination",icon="Interface\\Icons\\Spell_Holy_DivineIllumination",ranks=1,row=9,col=2},
  }},
  [2]={bg="PaladinProtection",treeName="Protection",talents={
    {name="Improved Devotion Aura",icon="Interface\\Icons\\Spell_Holy_DevotionAura",ranks=5,row=1,col=2},
    {name="Redoubt",icon="Interface\\Icons\\Ability_Defend",ranks=5,row=1,col=3},
    {name="Precision",icon="Interface\\Icons\\Ability_Rogue_Ambush",ranks=3,row=2,col=1},
    {name="Guardian's Favor",icon="Interface\\Icons\\Spell_Holy_SealOfProtection",ranks=2,row=2,col=2},
    {name="Toughness",icon="Interface\\Icons\\Spell_Holy_Devotion",ranks=5,row=2,col=4},
    {name="Blessing of Kings",icon="Interface\\Icons\\Spell_Magic_MageArmor",ranks=1,row=3,col=1},
    {name="Improved Righteous Fury",icon="Interface\\Icons\\Spell_Holy_SealOfFury",ranks=3,row=3,col=2},
    {name="Shield Specialization",icon="Interface\\Icons\\INV_Shield_06",ranks=3,row=3,col=3},
    {name="Anticipation",icon="Interface\\Icons\\Spell_Magic_LesserInvisibilty",ranks=5,row=3,col=4},
    {name="Stoicism",icon="Interface\\Icons\\Spell_Holy_Stoicism",ranks=2,row=4,col=1},
    {name="Improved Hammer of Justice",icon="Interface\\Icons\\Spell_Holy_SealOfMight",ranks=3,row=4,col=2},
    {name="Improved Concentration Aura",icon="Interface\\Icons\\Spell_Holy_MindSooth",ranks=3,row=4,col=3},
    {name="Spell Warding",icon="Interface\\Icons\\Spell_Holy_ImprovedResistanceAuras",ranks=2,row=5,col=1},
    {name="Blessing of Sanctuary",icon="Interface\\Icons\\Spell_Nature_LightningShield",ranks=1,row=5,col=2},
    {name="Reckoning",icon="Interface\\Icons\\Spell_Holy_BlessingOfStrength",ranks=5,row=5,col=3},
    {name="Sacred Duty",icon="Interface\\Icons\\Spell_Holy_DivineIntervention",ranks=2,row=6,col=1},
    {name="One-Handed Weapon Specialization",icon="Interface\\Icons\\INV_Sword_20",ranks=5,row=6,col=3},
    {name="Improved Holy Shield",icon="Interface\\Icons\\Spell_Holy_BlessingOfProtection",ranks=2,row=7,col=1},
    {name="Holy Shield",icon="Interface\\Icons\\Spell_Holy_BlessingOfProtection",ranks=1,row=7,col=2},
    {name="Ardent Defender",icon="Interface\\Icons\\Spell_Holy_ArdentDefender",ranks=5,row=7,col=3},
    {name="Combat Expertise",icon="Interface\\Icons\\Spell_Holy_WeaponMastery",ranks=5,row=8,col=3},
    {name="Avenger's Shield",icon="Interface\\Icons\\Spell_Holy_AvengersShield",ranks=1,row=9,col=2},
  }},
  [3]={bg="PaladinCombat",treeName="Retribution",talents={
    {name="Improved Blessing of Might",icon="Interface\\Icons\\Spell_Holy_FistOfJustice",ranks=5,row=1,col=2},
    {name="Benediction",icon="Interface\\Icons\\Spell_Frost_WindWalkOn",ranks=5,row=1,col=3},
    {name="Improved Judgement",icon="Interface\\Icons\\Spell_Holy_RighteousFury",ranks=2,row=2,col=1},
    {name="Improved Seal of the Crusader",icon="Interface\\Icons\\Spell_Holy_HolySmite",ranks=3,row=2,col=2},
    {name="Deflection",icon="Interface\\Icons\\Ability_Parry",ranks=5,row=2,col=3},
    {name="Vindication",icon="Interface\\Icons\\Spell_Holy_Vindication",ranks=3,row=3,col=1},
    {name="Conviction",icon="Interface\\Icons\\Spell_Holy_RetributionAura",ranks=5,row=3,col=2},
    {name="Seal of Command",icon="Interface\\Icons\\Ability_Warrior_InnerRage",ranks=1,row=3,col=3},
    {name="Pursuit of Justice",icon="Interface\\Icons\\Spell_Holy_PersuitofJustice",ranks=3,row=3,col=4},
    {name="Eye for an Eye",icon="Interface\\Icons\\Spell_Holy_EyeforanEye",ranks=2,row=4,col=1},
    {name="Improved Retribution Aura",icon="Interface\\Icons\\Spell_Holy_AuraOfLight",ranks=2,row=4,col=3},
    {name="Crusade",icon="Interface\\Icons\\Spell_Holy_Crusade",ranks=3,row=4,col=4},
    {name="Two-Handed Weapon Specialization",icon="Interface\\Icons\\INV_Hammer_04",ranks=3,row=5,col=1},
    {name="Sanctity Aura",icon="Interface\\Icons\\Spell_Holy_MindVision",ranks=1,row=5,col=3},
    {name="Improved Sanctity Aura",icon="Interface\\Icons\\Spell_Holy_MindVision",ranks=2,row=5,col=4},
    {name="Vengeance",icon="Interface\\Icons\\Ability_Racial_Avatar",ranks=5,row=6,col=2},
    {name="Sanctified Judgement",icon="Interface\\Icons\\Spell_Holy_RighteousFury",ranks=3,row=6,col=3},
    {name="Sanctified Seals",icon="Interface\\Icons\\Spell_Holy_HolySmite",ranks=3,row=7,col=1},
    {name="Repentance",icon="Interface\\Icons\\Spell_Holy_PrayerOfHealing",ranks=1,row=7,col=2},
    {name="Divine Purpose",icon="Interface\\Icons\\Spell_Holy_DivinePurpose",ranks=3,row=7,col=3},
    {name="Fanaticism",icon="Interface\\Icons\\Spell_Holy_Fanaticism",ranks=5,row=8,col=2},
    {name="Crusader Strike",icon="Interface\\Icons\\Spell_Holy_CrusaderStrike",ranks=1,row=9,col=2},
  }},
}

TalentIcons["priest"] = {
  [1]={bg="PriestDiscipline",treeName="Discipline",talents={
    {name="Unbreakable Will",icon="Interface\\Icons\\Spell_Magic_MageArmor",ranks=5,row=1,col=2},
    {name="Wand Specialization",icon="Interface\\Icons\\INV_Wand_01",ranks=5,row=1,col=3},
    {name="Silent Resolve",icon="Interface\\Icons\\Spell_Nature_ManaRegenTotem",ranks=5,row=2,col=1},
    {name="Improved Power Word: Fortitude",icon="Interface\\Icons\\Spell_Holy_WordFortitude",ranks=2,row=2,col=2},
    {name="Improved Power Word: Shield",icon="Interface\\Icons\\Spell_Holy_PowerWordShield",ranks=3,row=2,col=3},
    {name="Martyrdom",icon="Interface\\Icons\\Spell_Nature_Tranquility",ranks=2,row=2,col=4},
    {name="Absolution",icon="Interface\\Icons\\Spell_Holy_Absolution",ranks=3,row=3,col=1},
    {name="Inner Focus",icon="Interface\\Icons\\Spell_Frost_WindWalkOn",ranks=1,row=3,col=2},
    {name="Meditation",icon="Interface\\Icons\\Spell_Nature_Sleep",ranks=3,row=3,col=3},
    {name="Improved Inner Fire",icon="Interface\\Icons\\Spell_Holy_InnerFire",ranks=3,row=4,col=1},
    {name="Mental Agility",icon="Interface\\Icons\\Ability_Hibernation",ranks=5,row=4,col=2},
    {name="Improved Mana Burn",icon="Interface\\Icons\\Spell_Shadow_ManaBurn",ranks=2,row=4,col=4},
    {name="Mental Strength",icon="Interface\\Icons\\Spell_Nature_EnchantArmor",ranks=5,row=5,col=2},
    {name="Divine Spirit",icon="Interface\\Icons\\Spell_Holy_DivineSpirit",ranks=1,row=5,col=3},
    {name="Improved Divine Spirit",icon="Interface\\Icons\\Spell_Holy_DivineSpirit",ranks=2,row=5,col=4},
    {name="Focused Power",icon="Interface\\Icons\\Spell_Shadow_FocusedPower",ranks=2,row=6,col=1},
    {name="Force of Will",icon="Interface\\Icons\\Spell_Nature_SlowingTotem",ranks=5,row=6,col=3},
    {name="Focused Will",icon="Interface\\Icons\\Spell_Arcane_FocusedPower",ranks=3,row=7,col=1},
    {name="Power Infusion",icon="Interface\\Icons\\Spell_Holy_PowerInfusion",ranks=1,row=7,col=2},
    {name="Reflective Shield",icon="Interface\\Icons\\Spell_Holy_PowerWordShield",ranks=5,row=7,col=3},
    {name="Enlightenment",icon="Interface\\Icons\\Spell_Arcane_MindMastery",ranks=5,row=8,col=2},
    {name="Pain Suppression",icon="Interface\\Icons\\Spell_Holy_PainSupression",ranks=1,row=9,col=2},
  }},
  [2]={bg="PriestHoly",treeName="Holy",talents={
    {name="Healing Focus",icon="Interface\\Icons\\Spell_Holy_HealingFocus",ranks=2,row=1,col=1},
    {name="Improved Renew",icon="Interface\\Icons\\Spell_Holy_Renew",ranks=3,row=1,col=2},
    {name="Holy Specialization",icon="Interface\\Icons\\Spell_Holy_SealOfSalvation",ranks=5,row=1,col=3},
    {name="Spell Warding",icon="Interface\\Icons\\Spell_Holy_SpellWarding",ranks=5,row=2,col=2},
    {name="Divine Fury",icon="Interface\\Icons\\Spell_Holy_SealOfWrath",ranks=5,row=2,col=3},
    {name="Holy Nova",icon="Interface\\Icons\\Spell_Holy_HolyNova",ranks=1,row=3,col=1},
    {name="Blessed Recovery",icon="Interface\\Icons\\Spell_Holy_BlessedRecovery",ranks=3,row=3,col=2},
    {name="Inspiration",icon="Interface\\Icons\\Spell_Holy_LayOnHands",ranks=3,row=3,col=4},
    {name="Holy Reach",icon="Interface\\Icons\\Spell_Holy_Purify",ranks=2,row=4,col=1},
    {name="Improved Healing",icon="Interface\\Icons\\Spell_Holy_Heal02",ranks=3,row=4,col=2},
    {name="Searing Light",icon="Interface\\Icons\\Spell_Holy_SearingLightPriest",ranks=2,row=4,col=3},
    {name="Healing Prayers",icon="Interface\\Icons\\Spell_Holy_PrayerOfHealing02",ranks=2,row=5,col=1},
    {name="Spirit of Redemption",icon="Interface\\Icons\\INV_Enchant_EssenceEternalLarge",ranks=1,row=5,col=2},
    {name="Spiritual Guidance",icon="Interface\\Icons\\Spell_Holy_SpiritualGuidence",ranks=5,row=5,col=3},
    {name="Surge of Light",icon="Interface\\Icons\\Spell_Holy_SurgeOfLight",ranks=2,row=6,col=1},
    {name="Spiritual Healing",icon="Interface\\Icons\\Spell_Nature_MoonGlow",ranks=5,row=6,col=3},
    {name="Holy Concentration",icon="Interface\\Icons\\Spell_Holy_Fanaticism",ranks=3,row=7,col=1},
    {name="Lightwell",icon="Interface\\Icons\\Spell_Holy_SummonLightwell",ranks=1,row=7,col=2},
    {name="Blessed Resilience",icon="Interface\\Icons\\Spell_Holy_BlessedResillience",ranks=3,row=7,col=3},
    {name="Empowered Healing",icon="Interface\\Icons\\Spell_Holy_GreaterHeal",ranks=5,row=8,col=2},
    {name="Circle of Healing",icon="Interface\\Icons\\Spell_Holy_CircleOfRenewal",ranks=1,row=9,col=2},
  }},
  [3]={bg="PriestShadow",treeName="Shadow",talents={
    {name="Spirit Tap",icon="Interface\\Icons\\Spell_Shadow_Requiem",ranks=5,row=1,col=2},
    {name="Blackout",icon="Interface\\Icons\\Spell_Shadow_GatherShadows",ranks=5,row=1,col=3},
    {name="Shadow Affinity",icon="Interface\\Icons\\Spell_Shadow_ShadowWard",ranks=3,row=2,col=1},
    {name="Improved Shadow Word: Pain",icon="Interface\\Icons\\Spell_Shadow_ShadowWordPain",ranks=2,row=2,col=2},
    {name="Shadow Focus",icon="Interface\\Icons\\Spell_Shadow_BurningSpirit",ranks=5,row=2,col=3},
    {name="Improved Psychic Scream",icon="Interface\\Icons\\Spell_Shadow_PsychicScream",ranks=2,row=3,col=1},
    {name="Improved Mind Blast",icon="Interface\\Icons\\Spell_Shadow_UnholyFrenzy",ranks=5,row=3,col=2},
    {name="Mind Flay",icon="Interface\\Icons\\Spell_Shadow_SiphonMana",ranks=1,row=3,col=3},
    {name="Improved Fade",icon="Interface\\Icons\\Spell_Magic_LesserInvisibilty",ranks=2,row=4,col=2},
    {name="Shadow Reach",icon="Interface\\Icons\\Spell_Shadow_ChillTouch",ranks=2,row=4,col=3},
    {name="Shadow Weaving",icon="Interface\\Icons\\Spell_Shadow_BlackPlague",ranks=5,row=4,col=4},
    {name="Silence",icon="Interface\\Icons\\Spell_Shadow_ImpPhaseShift",ranks=1,row=5,col=1},
    {name="Vampiric Embrace",icon="Interface\\Icons\\Spell_Shadow_UnsummonBuilding",ranks=1,row=5,col=2},
    {name="Improved Vampiric Embrace",icon="Interface\\Icons\\Spell_Shadow_ImprovedVampiricEmbrace",ranks=2,row=5,col=3},
    {name="Focused Mind",icon="Interface\\Icons\\Spell_Nature_FocusedMind",ranks=3,row=5,col=4},
    {name="Shadow Resilience",icon="Interface\\Icons\\Spell_Shadow_GrimWard",ranks=2,row=6,col=1},
    {name="Darkness",icon="Interface\\Icons\\Spell_Shadow_Twilight",ranks=5,row=6,col=3},
    {name="Shadowform",icon="Interface\\Icons\\Spell_Shadow_Shadowform",ranks=1,row=7,col=2},
    {name="Shadow Power",icon="Interface\\Icons\\Spell_Shadow_ShadowPower",ranks=5,row=7,col=3},
    {name="Misery",icon="Interface\\Icons\\Spell_Shadow_Misery",ranks=5,row=8,col=3},
    {name="Vampiric Touch",icon="Interface\\Icons\\Spell_Holy_Stoicism",ranks=1,row=9,col=2},
  }},
}

TalentIcons["rogue"] = {
  [1]={bg="RogueAssassination",treeName="Assassination",talents={
    {name="Improved Eviscerate",icon="Interface\\Icons\\Ability_Rogue_Eviscerate",ranks=3,row=1,col=1},
    {name="Remorseless Attacks",icon="Interface\\Icons\\Ability_FiegnDead",ranks=2,row=1,col=2},
    {name="Malice",icon="Interface\\Icons\\Ability_Racial_BloodRage",ranks=5,row=1,col=3},
    {name="Ruthlessness",icon="Interface\\Icons\\Ability_Druid_Disembowel",ranks=3,row=2,col=1},
    {name="Murder",icon="Interface\\Icons\\Spell_Shadow_DeathScream",ranks=2,row=2,col=2},
    {name="Puncturing Wounds",icon="Interface\\Icons\\Ability_BackStab",ranks=3,row=2,col=4},
    {name="Relentless Strikes",icon="Interface\\Icons\\Ability_Warrior_DecisiveStrike",ranks=1,row=3,col=1},
    {name="Improved Expose Armor",icon="Interface\\Icons\\Ability_Warrior_Riposte",ranks=2,row=3,col=2},
    {name="Lethality",icon="Interface\\Icons\\Ability_CriticalStrike",ranks=5,row=3,col=3},
    {name="Vile Poisons",icon="Interface\\Icons\\Ability_Rogue_FeignDeath",ranks=5,row=4,col=2},
    {name="Improved Poisons",icon="Interface\\Icons\\Ability_Poisons",ranks=5,row=4,col=3},
    {name="Fleet Footed",icon="Interface\\Icons\\Ability_Rogue_FleetFooted",ranks=2,row=5,col=1},
    {name="Cold Blood",icon="Interface\\Icons\\Spell_Ice_Lament",ranks=1,row=5,col=2},
    {name="Improved Kidney Shot",icon="Interface\\Icons\\Ability_Rogue_KidneyShot",ranks=3,row=5,col=3},
    {name="Quick Recovery",icon="Interface\\Icons\\Ability_Rogue_QuickRecovery",ranks=2,row=5,col=4},
    {name="Seal Fate",icon="Interface\\Icons\\Spell_Shadow_ChillTouch",ranks=5,row=6,col=2},
    {name="Master Poisoner",icon="Interface\\Icons\\Ability_Creature_Poison_06",ranks=2,row=6,col=3},
    {name="Vigor",icon="Interface\\Icons\\Spell_Nature_EarthBindTotem",ranks=1,row=7,col=2},
    {name="Deadened Nerves",icon="Interface\\Icons\\Ability_Rogue_DeadenedNerves",ranks=5,row=7,col=3},
    {name="Find Weakness",icon="Interface\\Icons\\Ability_Rogue_FindWeakness",ranks=5,row=8,col=3},
    {name="Mutilate",icon="Interface\\Icons\\Ability_Rogue_ShadowStrikes",ranks=1,row=9,col=2},
  }},
  [2]={bg="RogueCombat",treeName="Combat",talents={
    {name="Improved Gouge",icon="Interface\\Icons\\Ability_Gouge",ranks=3,row=1,col=1},
    {name="Improved Sinister Strike",icon="Interface\\Icons\\Spell_Shadow_RitualOfSacrifice",ranks=2,row=1,col=2},
    {name="Lightning Reflexes",icon="Interface\\Icons\\Spell_Nature_Invisibilty",ranks=5,row=1,col=3},
    {name="Improved Slice and Dice",icon="Interface\\Icons\\Ability_Rogue_SliceDice",ranks=3,row=2,col=1},
    {name="Deflection",icon="Interface\\Icons\\Ability_Parry",ranks=5,row=2,col=2},
    {name="Precision",icon="Interface\\Icons\\Ability_Marksmanship",ranks=5,row=2,col=3},
    {name="Endurance",icon="Interface\\Icons\\Spell_Shadow_ShadowWard",ranks=2,row=3,col=1},
    {name="Riposte",icon="Interface\\Icons\\Ability_Warrior_Challange",ranks=1,row=3,col=2},
    {name="Improved Sprint",icon="Interface\\Icons\\Ability_Rogue_Sprint",ranks=2,row=3,col=4},
    {name="Improved Kick",icon="Interface\\Icons\\Ability_Kick",ranks=2,row=4,col=1},
    {name="Dagger Specialization",icon="Interface\\Icons\\INV_Weapon_ShortBlade_05",ranks=5,row=4,col=2},
    {name="Dual Wield Specialization",icon="Interface\\Icons\\Ability_DualWield",ranks=5,row=4,col=3},
    {name="Mace Specialization",icon="Interface\\Icons\\INV_Mace_01",ranks=5,row=5,col=1},
    {name="Blade Flurry",icon="Interface\\Icons\\Ability_Warrior_PunishingBlow",ranks=1,row=5,col=2},
    {name="Sword Specialization",icon="Interface\\Icons\\INV_Sword_27",ranks=5,row=5,col=3},
    {name="Fist Weapon Specialization",icon="Interface\\Icons\\INV_Gauntlets_04",ranks=5,row=5,col=4},
    {name="Blade Twisting",icon="Interface\\Icons\\Ability_Rogue_BladeTwisting",ranks=2,row=6,col=1},
    {name="Weapon Expertise",icon="Interface\\Icons\\Spell_Holy_BlessingOfStrength",ranks=2,row=6,col=2},
    {name="Aggression",icon="Interface\\Icons\\Ability_Racial_Avatar",ranks=3,row=6,col=3},
    {name="Vitality",icon="Interface\\Icons\\Ability_Warrior_Revenge",ranks=2,row=7,col=1},
    {name="Adrenaline Rush",icon="Interface\\Icons\\Spell_Shadow_ShadowWordDominate",ranks=1,row=7,col=2},
    {name="Nerves of Steel",icon="Interface\\Icons\\Ability_Rogue_NervesOfSteel",ranks=2,row=7,col=3},
    {name="Combat Potency",icon="Interface\\Icons\\INV_Weapon_Shortblade_38",ranks=5,row=8,col=3},
    {name="Surprise Attacks",icon="Interface\\Icons\\Ability_Rogue_SurpriseAttack",ranks=1,row=9,col=2},
  }},
  [3]={bg="RogueSubtlety",treeName="Subtlety",talents={
    {name="Master of Deception",icon="Interface\\Icons\\Spell_Shadow_Charm",ranks=5,row=1,col=2},
    {name="Opportunity",icon="Interface\\Icons\\Ability_Warrior_WarCry",ranks=5,row=1,col=3},
    {name="Sleight of Hand",icon="Interface\\Icons\\Ability_Rogue_Feint",ranks=2,row=2,col=1},
    {name="Dirty Tricks",icon="Interface\\Icons\\Ability_Sap",ranks=2,row=2,col=2},
    {name="Camouflage",icon="Interface\\Icons\\Ability_Stealth",ranks=5,row=2,col=3},
    {name="Initiative",icon="Interface\\Icons\\Spell_Shadow_Fumble",ranks=3,row=3,col=1},
    {name="Ghostly Strike",icon="Interface\\Icons\\Spell_Shadow_Curse",ranks=1,row=3,col=2},
    {name="Improved Ambush",icon="Interface\\Icons\\Ability_Rogue_Ambush",ranks=3,row=3,col=3},
    {name="Setup",icon="Interface\\Icons\\Spell_Nature_MirrorImage",ranks=3,row=4,col=1},
    {name="Elusiveness",icon="Interface\\Icons\\Spell_Magic_LesserInvisibilty",ranks=2,row=4,col=2},
    {name="Serrated Blades",icon="Interface\\Icons\\INV_Sword_17",ranks=3,row=4,col=3},
    {name="Heightened Senses",icon="Interface\\Icons\\Ability_Ambush",ranks=2,row=5,col=1},
    {name="Preparation",icon="Interface\\Icons\\Spell_Shadow_AntiShadow",ranks=1,row=5,col=2},
    {name="Dirty Deeds",icon="Interface\\Icons\\Spell_Shadow_SummonSuccubus",ranks=2,row=5,col=3},
    {name="Hemorrhage",icon="Interface\\Icons\\Spell_Shadow_LifeDrain",ranks=1,row=5,col=4},
    {name="Master of Subtlety",icon="Interface\\Icons\\Ability_Rogue_MasterOfSubtlety",ranks=3,row=6,col=1},
    {name="Deadliness",icon="Interface\\Icons\\INV_Weapon_Crossbow_11",ranks=5,row=6,col=3},
    {name="Enveloping Shadows",icon="Interface\\Icons\\Ability_Rogue_EnvelopingShadows",ranks=3,row=7,col=1},
    {name="Premeditation",icon="Interface\\Icons\\Spell_Shadow_Possession",ranks=1,row=7,col=2},
    {name="Cheat Death",icon="Interface\\Icons\\Ability_Rogue_CheatDeath",ranks=3,row=7,col=3},
    {name="Sinister Calling",icon="Interface\\Icons\\Ability_Rogue_SinisterCalling",ranks=5,row=8,col=2},
    {name="Shadowstep",icon="Interface\\Icons\\Ability_Rogue_Shadowstep",ranks=1,row=9,col=2},
  }},
}

TalentIcons["shaman"] = {
  [1]={bg="ShamanElementalCombat",treeName="Elemental",talents={
    {name="Convection",icon="Interface\\Icons\\Spell_Nature_WispSplode",ranks=5,row=1,col=2},
    {name="Concussion",icon="Interface\\Icons\\Spell_Fire_Fireball",ranks=5,row=1,col=3},
    {name="Earth's Grasp",icon="Interface\\Icons\\Spell_Nature_StoneClawTotem",ranks=2,row=2,col=1},
    {name="Elemental Warding",icon="Interface\\Icons\\Spell_Nature_SpiritArmor",ranks=3,row=2,col=2},
    {name="Call of Flame",icon="Interface\\Icons\\Spell_Fire_Immolation",ranks=3,row=2,col=3},
    {name="Elemental Focus",icon="Interface\\Icons\\Spell_Shadow_ManaBurn",ranks=1,row=3,col=1},
    {name="Reverberation",icon="Interface\\Icons\\Spell_Frost_FrostWard",ranks=5,row=3,col=2},
    {name="Call of Thunder",icon="Interface\\Icons\\Spell_Nature_CallStorm",ranks=5,row=3,col=3},
    {name="Improved Fire Nova Totem",icon="Interface\\Icons\\Spell_Fire_SealOfFire",ranks=2,row=4,col=1},
    {name="Eye of the Storm",icon="Interface\\Icons\\Spell_Shadow_SoulLeech_2",ranks=3,row=4,col=2},
    {name="Elemental Devastation",icon="Interface\\Icons\\Spell_Fire_ElementalDevastation",ranks=3,row=4,col=4},
    {name="Storm Reach",icon="Interface\\Icons\\Spell_Nature_StormReach",ranks=2,row=5,col=1},
    {name="Elemental Fury",icon="Interface\\Icons\\Spell_Fire_Volcano",ranks=1,row=5,col=2},
    {name="Unrelenting Storm",icon="Interface\\Icons\\Spell_Nature_UnrelentingStorm",ranks=5,row=5,col=4},
    {name="Elemental Precision",icon="Interface\\Icons\\Spell_Nature_ElementalPrecision_1",ranks=3,row=6,col=1},
    {name="Lightning Mastery",icon="Interface\\Icons\\Spell_Lightning_LightningBolt01",ranks=5,row=6,col=3},
    {name="Elemental Mastery",icon="Interface\\Icons\\Spell_Nature_WispHeal",ranks=1,row=7,col=2},
    {name="Elemental Shields",icon="Interface\\Icons\\Spell_Nature_ElementalShields",ranks=3,row=7,col=3},
    {name="Lightning Overload",icon="Interface\\Icons\\Spell_Nature_LightningOverload",ranks=5,row=8,col=2},
    {name="Totem of Wrath",icon="Interface\\Icons\\Spell_Fire_TotemOfWrath",ranks=1,row=9,col=2},
  }},
  [2]={bg="ShamanEnhancement",treeName="Enhancement",talents={
    {name="Ancestral Knowledge",icon="Interface\\Icons\\Spell_Shadow_GrimWard",ranks=5,row=1,col=2},
    {name="Shield Specialization",icon="Interface\\Icons\\INV_Shield_06",ranks=5,row=1,col=3},
    {name="Guardian Totems",icon="Interface\\Icons\\Spell_Nature_StoneSkinTotem",ranks=2,row=2,col=1},
    {name="Thundering Strikes",icon="Interface\\Icons\\Ability_ThunderBolt",ranks=5,row=2,col=2},
    {name="Improved Ghost Wolf",icon="Interface\\Icons\\Spell_Nature_SpiritWolf",ranks=2,row=2,col=3},
    {name="Improved Lightning Shield",icon="Interface\\Icons\\Spell_Nature_LightningShield",ranks=3,row=2,col=4},
    {name="Enhancing Totems",icon="Interface\\Icons\\Spell_Nature_EarthBindTotem",ranks=2,row=3,col=1},
    {name="Shamanistic Focus",icon="Interface\\Icons\\Spell_Nature_ElementalAbsorption",ranks=1,row=3,col=3},
    {name="Anticipation",icon="Interface\\Icons\\Spell_Nature_MirrorImage",ranks=5,row=3,col=4},
    {name="Flurry",icon="Interface\\Icons\\Ability_GhoulFrenzy",ranks=5,row=4,col=2},
    {name="Toughness",icon="Interface\\Icons\\Spell_Holy_Devotion",ranks=5,row=4,col=3},
    {name="Improved Weapon Totems",icon="Interface\\Icons\\Spell_Fire_EnchantWeapon",ranks=2,row=5,col=1},
    {name="Spirit Weapons",icon="Interface\\Icons\\Ability_Parry",ranks=1,row=5,col=2},
    {name="Elemental Weapons",icon="Interface\\Icons\\Spell_Fire_FlameTounge",ranks=3,row=5,col=3},
    {name="Mental Quickness",icon="Interface\\Icons\\Spell_Nature_MentalQuickness",ranks=3,row=6,col=1},
    {name="Weapon Mastery",icon="Interface\\Icons\\Ability_Hunter_SwiftStrike",ranks=5,row=6,col=4},
    {name="Dual Wield Specialization",icon="Interface\\Icons\\Ability_DualWieldSpecialization",ranks=3,row=7,col=1},
    {name="Dual Wield",icon="Interface\\Icons\\Ability_DualWield",ranks=1,row=7,col=2},
    {name="Stormstrike",icon="Interface\\Icons\\Ability_Shaman_Stormstrike",ranks=1,row=7,col=3},
    {name="Unleashed Rage",icon="Interface\\Icons\\Spell_Nature_UnleashedRage",ranks=5,row=8,col=2},
    {name="Shamanistic Rage",icon="Interface\\Icons\\Spell_Nature_ShamanRage",ranks=1,row=9,col=2},
  }},
  [3]={bg="ShamanRestoration",treeName="Restoration",talents={
    {name="Improved Healing Wave",icon="Interface\\Icons\\Spell_Nature_MagicImmunity",ranks=5,row=1,col=2},
    {name="Tidal Focus",icon="Interface\\Icons\\Spell_Frost_ManaRecharge",ranks=5,row=1,col=3},
    {name="Improved Reincarnation",icon="Interface\\Icons\\Spell_Nature_Reincarnation",ranks=2,row=2,col=1},
    {name="Ancestral Healing",icon="Interface\\Icons\\Spell_Nature_UndyingStrength",ranks=3,row=2,col=2},
    {name="Totemic Focus",icon="Interface\\Icons\\Spell_Nature_MoonGlow",ranks=5,row=2,col=3},
    {name="Nature's Guidance",icon="Interface\\Icons\\Spell_Frost_Stun",ranks=3,row=3,col=1},
    {name="Healing Focus",icon="Interface\\Icons\\Spell_Nature_HealingWaveLesser",ranks=5,row=3,col=2},
    {name="Totemic Mastery",icon="Interface\\Icons\\Spell_Nature_NullWard",ranks=1,row=3,col=3},
    {name="Healing Grace",icon="Interface\\Icons\\Spell_Nature_HealingTouch",ranks=3,row=3,col=4},
    {name="Restorative Totems",icon="Interface\\Icons\\Spell_Nature_ManaRegenTotem",ranks=5,row=4,col=2},
    {name="Tidal Mastery",icon="Interface\\Icons\\Spell_Nature_Tranquility",ranks=5,row=4,col=3},
    {name="Healing Way",icon="Interface\\Icons\\Spell_Nature_HealingWay",ranks=3,row=5,col=1},
    {name="Nature's Swiftness",icon="Interface\\Icons\\Spell_Nature_RavenForm",ranks=1,row=5,col=3},
    {name="Focused Mind",icon="Interface\\Icons\\Spell_Nature_FocusedMind",ranks=3,row=5,col=4},
    {name="Purification",icon="Interface\\Icons\\Spell_Frost_WizardMark",ranks=5,row=6,col=3},
    {name="Mana Tide Totem",icon="Interface\\Icons\\Spell_Frost_SummonWaterElemental",ranks=1,row=7,col=2},
    {name="Nature's Guardian",icon="Interface\\Icons\\Spell_Nature_NatureGuardian",ranks=5,row=7,col=3},
    {name="Nature's Blessing",icon="Interface\\Icons\\Spell_Nature_NatureBlessing",ranks=3,row=8,col=2},
    {name="Improved Chain Heal",icon="Interface\\Icons\\Spell_Nature_HealingWaveGreater",ranks=2,row=8,col=3},
    {name="Earth Shield",icon="Interface\\Icons\\Spell_Nature_SkinofEarth",ranks=1,row=9,col=2},
  }},
}

TalentIcons["warlock"] = {
  [1]={bg="WarlockCurses",treeName="Affliction",talents={
    {name="Suppression",icon="Interface\\Icons\\Spell_Shadow_UnsummonBuilding",ranks=5,row=1,col=2},
    {name="Improved Corruption",icon="Interface\\Icons\\Spell_Shadow_AbominationExplosion",ranks=5,row=1,col=3},
    {name="Improved Curse of Weakness",icon="Interface\\Icons\\Spell_Shadow_CurseOfMannoroth",ranks=2,row=2,col=1},
    {name="Improved Drain Soul",icon="Interface\\Icons\\Spell_Shadow_Haunting",ranks=2,row=2,col=2},
    {name="Improved Life Tap",icon="Interface\\Icons\\Spell_Shadow_BurningSpirit",ranks=2,row=2,col=3},
    {name="Soul Siphon",icon="Interface\\Icons\\Spell_Shadow_LifeDrain02",ranks=2,row=2,col=4},
    {name="Improved Curse of Agony",icon="Interface\\Icons\\Spell_Shadow_CurseOfSargeras",ranks=2,row=3,col=1},
    {name="Fel Concentration",icon="Interface\\Icons\\Spell_Shadow_FingerOfDeath",ranks=5,row=3,col=2},
    {name="Amplify Curse",icon="Interface\\Icons\\Spell_Shadow_Contagion",ranks=1,row=3,col=3},
    {name="Grim Reach",icon="Interface\\Icons\\Spell_Shadow_CallofBone",ranks=2,row=4,col=1},
    {name="Nightfall",icon="Interface\\Icons\\Spell_Shadow_Twilight",ranks=2,row=4,col=2},
    {name="Empowered Corruption",icon="Interface\\Icons\\Spell_Shadow_AbominationExplosion",ranks=3,row=4,col=4},
    {name="Shadow Embrace",icon="Interface\\Icons\\Spell_Shadow_ShadowEmbrace",ranks=5,row=5,col=1},
    {name="Siphon Life",icon="Interface\\Icons\\Spell_Shadow_Requiem",ranks=1,row=5,col=2},
    {name="Curse of Exhaustion",icon="Interface\\Icons\\Spell_Shadow_GrimWard",ranks=1,row=5,col=3},
    {name="Shadow Mastery",icon="Interface\\Icons\\Spell_Shadow_ShadeTrueSight",ranks=5,row=6,col=2},
    {name="Contagion",icon="Interface\\Icons\\Spell_Shadow_PainfulAfflictions",ranks=5,row=7,col=2},
    {name="Dark Pact",icon="Interface\\Icons\\Spell_Shadow_DarkRitual",ranks=1,row=7,col=3},
    {name="Improved Howl of Terror",icon="Interface\\Icons\\Spell_Shadow_DeathScream",ranks=2,row=8,col=1},
    {name="Malediction",icon="Interface\\Icons\\Spell_Shadow_CurseOfAchimonde",ranks=3,row=8,col=3},
    {name="Unstable Affliction",icon="Interface\\Icons\\Spell_Shadow_UnstableAffliction_3",ranks=1,row=9,col=2},
  }},
  [2]={bg="WarlockSummoning",treeName="Demonology",talents={
    {name="Improved Healthstone",icon="Interface\\Icons\\INV_Stone_04",ranks=2,row=1,col=1},
    {name="Improved Imp",icon="Interface\\Icons\\Spell_Shadow_SummonImp",ranks=3,row=1,col=2},
    {name="Demonic Embrace",icon="Interface\\Icons\\Spell_Shadow_Metamorphosis",ranks=5,row=1,col=3},
    {name="Improved Health Funnel",icon="Interface\\Icons\\Spell_Shadow_LifeDrain",ranks=2,row=2,col=1},
    {name="Improved Voidwalker",icon="Interface\\Icons\\Spell_Shadow_SummonVoidWalker",ranks=3,row=2,col=2},
    {name="Fel Intellect",icon="Interface\\Icons\\Spell_Holy_MagicalSentry",ranks=3,row=2,col=3},
    {name="Improved Succubus",icon="Interface\\Icons\\Spell_Shadow_SummonSuccubus",ranks=3,row=3,col=1},
    {name="Fel Domination",icon="Interface\\Icons\\Spell_Nature_RemoveCurse",ranks=1,row=3,col=2},
    {name="Fel Stamina",icon="Interface\\Icons\\Spell_Shadow_AntiShadow",ranks=3,row=3,col=3},
    {name="Demonic Aegis",icon="Interface\\Icons\\Spell_Shadow_RagingScream",ranks=3,row=3,col=4},
    {name="Master Summoner",icon="Interface\\Icons\\Spell_Shadow_ImpPhaseShift",ranks=2,row=4,col=2},
    {name="Unholy Power",icon="Interface\\Icons\\Spell_Shadow_ShadowWordDominate",ranks=5,row=4,col=3},
    {name="Improved Enslave Demon",icon="Interface\\Icons\\Spell_Shadow_EnslaveDemon",ranks=2,row=5,col=1},
    {name="Demonic Sacrifice",icon="Interface\\Icons\\Spell_Shadow_PsychicScream",ranks=1,row=5,col=2},
    {name="Master Conjuror",icon="Interface\\Icons\\INV_Ammo_FireTar",ranks=2,row=5,col=4},
    {name="Mana Feed",icon="Interface\\Icons\\Spell_Shadow_ManaFeed",ranks=3,row=6,col=1},
    {name="Master Demonologist",icon="Interface\\Icons\\Spell_Shadow_ShadowPact",ranks=5,row=6,col=3},
    {name="Demonic Resilience",icon="Interface\\Icons\\Spell_Shadow_DemonicFortitude",ranks=3,row=7,col=1},
    {name="Soul Link",icon="Interface\\Icons\\Spell_Shadow_GatherShadows",ranks=1,row=7,col=2},
    {name="Demonic Knowledge",icon="Interface\\Icons\\Spell_Shadow_ImprovedVampiricEmbrace",ranks=3,row=7,col=3},
    {name="Demonic Tactics",icon="Interface\\Icons\\Spell_Shadow_DemonicTactics",ranks=5,row=8,col=2},
    {name="Summon Felguard",icon="Interface\\Icons\\Spell_Shadow_SummonFelGuard",ranks=1,row=9,col=2},
  }},
  [3]={bg="WarlockDestruction",treeName="Destruction",talents={
    {name="Improved Shadow Bolt",icon="Interface\\Icons\\Spell_Shadow_ShadowBolt",ranks=5,row=1,col=2},
    {name="Cataclysm",icon="Interface\\Icons\\Spell_Fire_WindsofWoe",ranks=5,row=1,col=3},
    {name="Bane",icon="Interface\\Icons\\Spell_Shadow_DeathPact",ranks=5,row=2,col=2},
    {name="Aftermath",icon="Interface\\Icons\\Spell_Fire_Fire",ranks=5,row=2,col=3},
    {name="Improved Firebolt",icon="Interface\\Icons\\Spell_Fire_FireBolt",ranks=2,row=3,col=1},
    {name="Improved Lash of Pain",icon="Interface\\Icons\\Spell_Shadow_Curse",ranks=2,row=3,col=2},
    {name="Devastation",icon="Interface\\Icons\\Spell_Fire_FlameShock",ranks=5,row=3,col=3},
    {name="Shadowburn",icon="Interface\\Icons\\Spell_Shadow_ScourgeBuild",ranks=1,row=3,col=4},
    {name="Intensity",icon="Interface\\Icons\\Spell_Fire_LavaSpawn",ranks=2,row=4,col=1},
    {name="Destructive Reach",icon="Interface\\Icons\\Spell_Shadow_CorpseExplode",ranks=2,row=4,col=2},
    {name="Improved Searing Pain",icon="Interface\\Icons\\Spell_Fire_SoulBurn",ranks=3,row=4,col=4},
    {name="Pyroclasm",icon="Interface\\Icons\\Spell_Fire_Volcano",ranks=2,row=5,col=1},
    {name="Improved Immolate",icon="Interface\\Icons\\Spell_Fire_Immolation",ranks=5,row=5,col=2},
    {name="Ruin",icon="Interface\\Icons\\Spell_Shadow_ShadowWordPain",ranks=1,row=5,col=3},
    {name="Nether Protection",icon="Interface\\Icons\\Spell_Shadow_NetherProtection",ranks=3,row=6,col=1},
    {name="Emberstorm",icon="Interface\\Icons\\Spell_Fire_SelfDestruct",ranks=5,row=6,col=3},
    {name="Backlash",icon="Interface\\Icons\\Spell_Fire_PlayingWithFire",ranks=3,row=7,col=1},
    {name="Conflagrate",icon="Interface\\Icons\\Spell_Fire_Fireball",ranks=1,row=7,col=2},
    {name="Soul Leech",icon="Interface\\Icons\\Spell_Shadow_SoulLeech_3",ranks=3,row=7,col=3},
    {name="Shadow and Flame",icon="Interface\\Icons\\Spell_Shadow_ShadowandFlame",ranks=5,row=8,col=2},
    {name="Shadowfury",icon="Interface\\Icons\\Spell_Shadow_Shadowfury",ranks=1,row=9,col=2},
  }},
}

TalentIcons["warrior"] = {
  [1]={bg="WarriorArms",treeName="Arms",talents={
    {name="Improved Heroic Strike",icon="Interface\\Icons\\Ability_Rogue_Ambush",ranks=3,row=1,col=1},
    {name="Deflection",icon="Interface\\Icons\\Ability_Parry",ranks=5,row=1,col=2},
    {name="Improved Rend",icon="Interface\\Icons\\Ability_Gouge",ranks=3,row=1,col=3},
    {name="Improved Charge",icon="Interface\\Icons\\Ability_Warrior_Charge",ranks=2,row=2,col=1},
    {name="Iron Will",icon="Interface\\Icons\\Spell_Magic_MageArmor",ranks=5,row=2,col=2},
    {name="Improved Thunder Clap",icon="Interface\\Icons\\Ability_ThunderClap",ranks=3,row=2,col=3},
    {name="Improved Overpower",icon="Interface\\Icons\\INV_Sword_05",ranks=2,row=3,col=1},
    {name="Anger Management",icon="Interface\\Icons\\Spell_Holy_BlessingOfStamina",ranks=1,row=3,col=2},
    {name="Deep Wounds",icon="Interface\\Icons\\Ability_BackStab",ranks=3,row=3,col=3},
    {name="Two-Handed Weapon Specialization",icon="Interface\\Icons\\INV_Axe_09",ranks=5,row=4,col=2},
    {name="Impale",icon="Interface\\Icons\\Ability_SearingArrow",ranks=2,row=4,col=3},
    {name="Poleaxe Specialization",icon="Interface\\Icons\\INV_Axe_06",ranks=5,row=5,col=1},
    {name="Death Wish",icon="Interface\\Icons\\Spell_Shadow_DeathPact",ranks=1,row=5,col=2},
    {name="Mace Specialization",icon="Interface\\Icons\\INV_Mace_01",ranks=5,row=5,col=3},
    {name="Sword Specialization",icon="Interface\\Icons\\INV_Sword_27",ranks=5,row=5,col=4},
    {name="Improved Intercept",icon="Interface\\Icons\\Ability_Rogue_Sprint",ranks=2,row=6,col=1},
    {name="Improved Hamstring",icon="Interface\\Icons\\Ability_ShockWave",ranks=3,row=6,col=3},
    {name="Improved Disciplines",icon="Interface\\Icons\\Ability_Warrior_ImprovedDisciplines",ranks=3,row=6,col=4},
    {name="Blood Frenzy",icon="Interface\\Icons\\Ability_Warrior_BloodFrenzy",ranks=2,row=7,col=1},
    {name="Mortal Strike",icon="Interface\\Icons\\Ability_Warrior_SavageBlow",ranks=1,row=7,col=2},
    {name="Second Wind",icon="Interface\\Icons\\Ability_Hunter_Harass",ranks=2,row=7,col=3},
    {name="Improved Mortal Strike",icon="Interface\\Icons\\Ability_Warrior_SavageBlow",ranks=5,row=8,col=2},
    {name="Endless Rage",icon="Interface\\Icons\\Ability_Warrior_EndlessRage",ranks=1,row=9,col=2},
  }},
  [2]={bg="WarriorFury",treeName="Fury",talents={
    {name="Booming Voice",icon="Interface\\Icons\\Spell_Nature_Purge",ranks=5,row=1,col=2},
    {name="Cruelty",icon="Interface\\Icons\\Ability_Rogue_Eviscerate",ranks=5,row=1,col=3},
    {name="Improved Demoralizing Shout",icon="Interface\\Icons\\Ability_Warrior_WarCry",ranks=5,row=2,col=2},
    {name="Unbridled Wrath",icon="Interface\\Icons\\Spell_Nature_StoneClawTotem",ranks=5,row=2,col=3},
    {name="Improved Cleave",icon="Interface\\Icons\\Ability_Warrior_Cleave",ranks=3,row=3,col=1},
    {name="Piercing Howl",icon="Interface\\Icons\\Spell_Shadow_DeathScream",ranks=1,row=3,col=2},
    {name="Blood Craze",icon="Interface\\Icons\\Spell_Shadow_SummonImp",ranks=3,row=3,col=3},
    {name="Commanding Presence",icon="Interface\\Icons\\Spell_Nature_FocusedMind",ranks=5,row=3,col=4},
    {name="Dual Wield Specialization",icon="Interface\\Icons\\Ability_DualWield",ranks=5,row=4,col=1},
    {name="Improved Execute",icon="Interface\\Icons\\INV_Sword_48",ranks=2,row=4,col=2},
    {name="Enrage",icon="Interface\\Icons\\Spell_Shadow_UnholyFrenzy",ranks=5,row=4,col=3},
    {name="Improved Slam",icon="Interface\\Icons\\Ability_Warrior_DecisiveStrike",ranks=2,row=5,col=1},
    {name="Sweeping Strikes",icon="Interface\\Icons\\Ability_Rogue_SliceDice",ranks=1,row=5,col=2},
    {name="Weapon Mastery",icon="Interface\\Icons\\Ability_Warrior_WeaponMastery",ranks=2,row=5,col=4},
    {name="Improved Berserker Rage",icon="Interface\\Icons\\Spell_Nature_AncestralGuardian",ranks=2,row=6,col=1},
    {name="Flurry",icon="Interface\\Icons\\Ability_GhoulFrenzy",ranks=5,row=6,col=3},
    {name="Precision",icon="Interface\\Icons\\Ability_Marksmanship",ranks=3,row=7,col=1},
    {name="Bloodthirst",icon="Interface\\Icons\\Spell_Nature_BloodLust",ranks=1,row=7,col=2},
    {name="Improved Whirlwind",icon="Interface\\Icons\\Ability_Whirlwind",ranks=2,row=7,col=3},
    {name="Improved Berserker Stance",icon="Interface\\Icons\\Ability_Racial_Avatar",ranks=5,row=8,col=3},
    {name="Rampage",icon="Interface\\Icons\\Ability_Warrior_Rampage",ranks=1,row=9,col=2},
  }},
  [3]={bg="WarriorProtection",treeName="Protection",talents={
    {name="Improved Bloodrage",icon="Interface\\Icons\\Ability_Racial_BloodRage",ranks=2,row=1,col=1},
    {name="Tactical Mastery",icon="Interface\\Icons\\Spell_Nature_EnchantArmor",ranks=3,row=1,col=2},
    {name="Anticipation",icon="Interface\\Icons\\Spell_Nature_MirrorImage",ranks=5,row=1,col=3},
    {name="Shield Specialization",icon="Interface\\Icons\\INV_Shield_06",ranks=5,row=2,col=2},
    {name="Toughness",icon="Interface\\Icons\\Spell_Holy_Devotion",ranks=5,row=2,col=3},
    {name="Last Stand",icon="Interface\\Icons\\Spell_Holy_AshesToAshes",ranks=1,row=3,col=1},
    {name="Improved Shield Block",icon="Interface\\Icons\\Ability_Defend",ranks=1,row=3,col=2},
    {name="Improved Revenge",icon="Interface\\Icons\\Ability_Warrior_Revenge",ranks=3,row=3,col=3},
    {name="Defiance",icon="Interface\\Icons\\Ability_Warrior_InnerRage",ranks=3,row=3,col=4},
    {name="Improved Sunder Armor",icon="Interface\\Icons\\Ability_Warrior_Sunder",ranks=3,row=4,col=1},
    {name="Improved Disarm",icon="Interface\\Icons\\Ability_Warrior_Disarm",ranks=3,row=4,col=2},
    {name="Improved Taunt",icon="Interface\\Icons\\Spell_Nature_Reincarnation",ranks=2,row=4,col=3},
    {name="Improved Shield Wall",icon="Interface\\Icons\\Ability_Warrior_ShieldWall",ranks=2,row=5,col=1},
    {name="Concussion Blow",icon="Interface\\Icons\\Ability_ThunderBolt",ranks=1,row=5,col=2},
    {name="Improved Shield Bash",icon="Interface\\Icons\\Ability_Warrior_ShieldBash",ranks=2,row=5,col=3},
    {name="Shield Mastery",icon="Interface\\Icons\\Ability_Warrior_ShieldMastery",ranks=3,row=6,col=1},
    {name="One-Handed Weapon Specialization",icon="Interface\\Icons\\INV_Sword_20",ranks=5,row=6,col=3},
    {name="Improved Defensive Stance",icon="Interface\\Icons\\Ability_Warrior_DefensiveStance",ranks=3,row=7,col=1},
    {name="Shield Slam",icon="Interface\\Icons\\INV_Shield_05",ranks=1,row=7,col=2},
    {name="Focused Rage",icon="Interface\\Icons\\Ability_Warrior_FocusedRage",ranks=3,row=7,col=3},
    {name="Vitality",icon="Interface\\Icons\\INV_Helmet_21",ranks=5,row=8,col=2},
    {name="Devastate",icon="Interface\\Icons\\INV_Sword_11",ranks=1,row=9,col=2},
  }},
}

local BisBuilds = {}
BisBuilds["druid"] = {
  ["Balance"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
        [1]=1,
        [11]=3,
        [12]=1,
        [13]=3,
        [14]=5,
        [15]=2,
        [16]=3,
        [17]=1,
        [18]=3,
        [19]=5,
        [20]=1,
        [4]=2,
        [5]=2,
        [6]=3,
        [7]=1,
        [8]=2,
        [9]=5,
      },
      [3]={
        [0]=5,
        [2]=2,
        [4]=3,
        [5]=3,
      },
    }},
  },
  ["Feral DPS"] = {
    {name="Standard Build",tabs={
      [2]={
        [0]=5,
        [10]=2,
        [11]=2,
        [12]=1,
        [14]=5,
        [15]=3,
        [17]=1,
        [18]=2,
        [19]=5,
        [2]=3,
        [20]=1,
        [4]=3,
        [5]=2,
        [6]=1,
        [7]=3,
        [8]=2,
        [9]=3,
      },
      [3]={
        [1]=5,
        [2]=5,
        [4]=3,
        [5]=3,
        [7]=1,
      },
    }},
  },
  ["Feral Tank"] = {
    {name="Standard Build",tabs={
      [2]={
        [0]=5,
        [10]=2,
        [11]=2,
        [12]=1,
        [14]=5,
        [15]=3,
        [17]=1,
        [18]=2,
        [19]=5,
        [2]=3,
        [20]=1,
        [4]=3,
        [5]=2,
        [6]=1,
        [7]=3,
        [8]=2,
        [9]=3,
      },
      [3]={
        [1]=5,
        [2]=5,
        [4]=3,
        [5]=3,
        [7]=1,
      },
    }},
  },
  ["Restoration"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
        [4]=2,
        [5]=2,
      },
      [3]={
        [0]=5,
        [10]=1,
        [11]=5,
        [14]=5,
        [15]=3,
        [16]=1,
        [17]=3,
        [18]=5,
        [19]=1,
        [2]=5,
        [3]=5,
        [4]=2,
        [5]=3,
        [6]=5,
        [9]=3,
      },
    }},
  },
}

BisBuilds["hunter"] = {
  ["Beast Mastery"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
        [1]=1,
        [10]=5,
        [12]=1,
        [13]=2,
        [14]=2,
        [15]=4,
        [16]=3,
        [17]=1,
        [19]=5,
        [2]=2,
        [20]=1,
        [5]=2,
        [8]=5,
        [9]=2,
      },
      [2]={
        [1]=5,
        [3]=5,
        [4]=2,
        [6]=1,
        [7]=2,
        [9]=5,
      },
    }},
  },
  ["Marksmanship"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
        [2]=2,
      },
      [2]={
        [1]=5,
        [11]=1,
        [12]=3,
        [13]=2,
        [14]=5,
        [15]=3,
        [16]=1,
        [17]=3,
        [18]=5,
        [2]=5,
        [3]=5,
        [4]=2,
        [6]=1,
        [7]=2,
        [9]=5,
      },
      [3]={
        [0]=3,
        [1]=3,
      },
    }},
  },
  ["Survival"] = {
    {name="Late Game Build",tabs={
      [1]={
        [0]=5,
        [2]=2,
      },
      [2]={
        [1]=5,
        [2]=5,
        [4]=2,
        [6]=1,
        [7]=2,
        [9]=5,
      },
      [3]={
        [0]=3,
        [1]=3,
        [11]=3,
        [12]=2,
        [13]=2,
        [14]=3,
        [17]=5,
        [18]=1,
        [2]=3,
        [20]=3,
        [3]=2,
        [7]=2,
        [8]=2,
      },
    }},
  },
}

BisBuilds["mage"] = {
  ["Arcane"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=2,
        [1]=5,
        [11]=3,
        [13]=1,
        [14]=5,
        [16]=3,
        [17]=3,
        [19]=1,
        [20]=2,
        [21]=5,
        [5]=5,
        [6]=2,
        [7]=3,
      },
      [3]={
        [1]=5,
        [11]=3,
        [14]=1,
        [2]=3,
        [3]=5,
        [7]=3,
        [8]=1,
      },
    }},
  },
  ["Fire"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=2,
      },
      [2]={
        [0]=5,
        [11]=3,
        [12]=3,
        [13]=3,
        [14]=1,
        [16]=5,
        [17]=3,
        [18]=1,
        [19]=2,
        [2]=5,
        [20]=5,
        [21]=1,
        [3]=2,
        [4]=1,
        [5]=2,
        [7]=1,
        [8]=2,
        [9]=3,
      },
      [3]={
        [1]=5,
        [2]=3,
        [5]=2,
        [8]=1,
      },
    }},
  },
  ["Frost"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=2,
        [1]=3,
        [11]=3,
        [5]=5,
        [6]=2,
        [7]=3,
      },
      [3]={
        [1]=5,
        [10]=2,
        [11]=3,
        [14]=1,
        [15]=2,
        [16]=2,
        [17]=5,
        [19]=5,
        [2]=3,
        [20]=5,
        [21]=1,
        [3]=5,
        [7]=3,
        [8]=1,
      },
    }},
  },
}

BisBuilds["paladin"] = {
  ["Holy"] = {
    {name="Standard Build",tabs={
      [1]={
        [1]=5,
        [11]=1,
        [12]=3,
        [13]=2,
        [14]=5,
        [15]=3,
        [16]=1,
        [18]=5,
        [19]=1,
        [2]=5,
        [4]=3,
        [5]=1,
        [6]=2,
        [7]=1,
        [8]=5,
        [9]=2,
      },
      [2]={
        [0]=5,
        [2]=3,
        [3]=2,
        [5]=1,
      },
      [3]={
        [0]=5,
      },
    }},
  },
  ["Protection"] = {
    {name="Standard Build",tabs={
      [2]={
        [1]=5,
        [13]=1,
        [14]=3,
        [15]=2,
        [16]=5,
        [17]=2,
        [18]=1,
        [2]=3,
        [20]=5,
        [4]=5,
        [6]=3,
        [8]=5,
      },
      [3]={
        [1]=5,
        [11]=3,
        [13]=1,
        [2]=2,
        [4]=5,
        [6]=2,
        [8]=3,
      },
    }},
    {name="Avenger's Shield",tabs={
      [2]={
        [1]=5,
        [13]=1,
        [14]=5,
        [15]=2,
        [16]=5,
        [17]=2,
        [18]=1,
        [2]=3,
        [20]=5,
        [21]=1,
        [4]=5,
        [6]=3,
        [8]=5,
      },
      [3]={
        [1]=5,
        [11]=3,
        [2]=2,
        [4]=5,
        [8]=3,
      },
    }},
  },
  ["Retribution"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
      },
      [2]={
        [0]=5,
        [2]=3,
        [3]=2,
        [5]=1,
      },
      [3]={
        [1]=5,
        [11]=3,
        [12]=3,
        [13]=1,
        [14]=2,
        [15]=5,
        [16]=3,
        [17]=3,
        [18]=1,
        [2]=2,
        [20]=5,
        [21]=1,
        [3]=3,
        [6]=5,
        [7]=1,
        [8]=2,
      },
    }},
  },
}

BisBuilds["priest"] = {
  ["Holy"] = {
    {name="Single Target Healing",tabs={
      [1]={
        [0]=5,
        [10]=5,
        [13]=1,
        [14]=2,
        [3]=2,
        [4]=3,
        [6]=1,
        [7]=1,
        [8]=3,
      },
      [2]={
        [0]=2,
        [1]=3,
        [12]=1,
        [13]=5,
        [15]=5,
        [16]=3,
        [19]=3,
        [2]=5,
        [4]=5,
        [7]=3,
        [9]=3,
      },
    }},
    {name="AoE Healing",tabs={
      [1]={
        [0]=5,
        [10]=5,
        [3]=2,
        [4]=3,
        [6]=1,
        [7]=1,
        [8]=3,
      },
      [2]={
        [0]=2,
        [1]=3,
        [11]=2,
        [12]=1,
        [13]=5,
        [15]=5,
        [16]=2,
        [19]=5,
        [2]=5,
        [20]=1,
        [4]=5,
        [7]=3,
        [8]=2,
      },
    }},
    {name="Power Infusion",tabs={
      [1]={
        [0]=5,
        [10]=5,
        [12]=5,
        [13]=1,
        [14]=2,
        [18]=1,
        [2]=3,
        [3]=2,
        [4]=3,
        [7]=1,
        [8]=3,
      },
      [2]={
        [0]=2,
        [1]=3,
        [12]=1,
        [13]=5,
        [15]=4,
        [2]=5,
        [4]=5,
        [7]=3,
        [9]=2,
      },
    }},
  },
  ["Shadow"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
        [3]=2,
        [4]=3,
        [7]=1,
        [8]=3,
      },
      [3]={
        [0]=5,
        [10]=4,
        [12]=1,
        [14]=3,
        [16]=5,
        [17]=1,
        [18]=4,
        [19]=5,
        [2]=3,
        [20]=1,
        [3]=2,
        [4]=5,
        [6]=5,
        [7]=1,
        [9]=2,
      },
    }},
  },
}

BisBuilds["rogue"] = {
  ["Assassination"] = {
    {name="Standard Build",tabs={
      [1]={
        [12]=1,
        [14]=2,
        [15]=5,
        [16]=2,
        [17]=1,
        [19]=5,
        [2]=5,
        [20]=1,
        [3]=3,
        [4]=2,
        [5]=3,
        [6]=1,
        [8]=5,
        [9]=5,
      },
      [2]={
        [11]=5,
        [2]=5,
        [3]=3,
        [5]=5,
        [8]=2,
      },
    }},
  },
  ["Combat"] = {
    {name="Standard Build",tabs={
      [1]={
        [2]=5,
        [3]=3,
        [4]=2,
        [6]=1,
        [7]=2,
        [8]=5,
        [9]=2,
      },
      [2]={
        [1]=2,
        [11]=5,
        [13]=1,
        [14]=5,
        [17]=2,
        [18]=3,
        [19]=2,
        [2]=3,
        [20]=1,
        [22]=5,
        [23]=1,
        [3]=3,
        [5]=5,
        [6]=1,
        [8]=2,
      },
    }},
    {name="Dragonmaw",tabs={
      [1]={
        [2]=5,
        [3]=3,
        [4]=2,
        [6]=1,
        [7]=2,
        [8]=3,
      },
      [2]={
        [1]=2,
        [11]=5,
        [12]=5,
        [13]=1,
        [14]=5,
        [17]=2,
        [18]=3,
        [19]=2,
        [2]=3,
        [20]=1,
        [22]=5,
        [23]=1,
        [3]=3,
        [5]=5,
        [8]=2,
      },
    }},
  },
  ["Subtlety"] = {
    {name="Standard Build",tabs={
      [1]={
        [2]=5,
        [3]=3,
        [4]=2,
        [6]=1,
      },
      [2]={
        [11]=5,
        [13]=1,
        [14]=5,
        [17]=2,
        [2]=5,
        [3]=3,
        [5]=5,
        [8]=2,
      },
      [3]={
        [1]=5,
        [10]=3,
        [13]=1,
        [14]=1,
        [2]=2,
        [4]=5,
        [5]=3,
        [9]=2,
      },
    }},
  },
}

BisBuilds["shaman"] = {
  ["Elemental"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=5,
        [1]=5,
        [11]=2,
        [12]=1,
        [13]=3,
        [14]=3,
        [15]=5,
        [16]=1,
        [18]=5,
        [19]=1,
        [4]=3,
        [5]=1,
        [6]=1,
        [7]=5,
      },
      [3]={
        [1]=5,
        [10]=5,
        [2]=1,
        [4]=5,
        [5]=3,
        [7]=1,
      },
    }},
  },
  ["Enhancement"] = {
    {name="Personal DPS",tabs={
      [1]={
        [0]=2,
        [1]=5,
        [4]=3,
        [6]=5,
        [8]=2,
      },
      [2]={
        [0]=5,
        [11]=1,
        [12]=1,
        [13]=3,
        [14]=3,
        [15]=5,
        [16]=3,
        [17]=1,
        [18]=1,
        [19]=5,
        [20]=1,
        [3]=5,
        [4]=2,
        [6]=2,
        [7]=1,
        [9]=5,
      },
    }},
    {name="Mana Efficient Build",tabs={
      [1]={
        [1]=2,
      },
      [2]={
        [0]=5,
        [11]=2,
        [12]=1,
        [13]=3,
        [14]=3,
        [15]=5,
        [16]=3,
        [17]=1,
        [18]=1,
        [19]=5,
        [20]=1,
        [3]=5,
        [4]=2,
        [6]=2,
        [7]=1,
        [9]=5,
      },
      [3]={
        [1]=5,
        [4]=5,
        [5]=3,
        [7]=1,
      },
    }},
  },
  ["Restoration"] = {
    {name="Standard Build",tabs={
      [2]={
        [0]=5,
      },
      [3]={
        [0]=5,
        [1]=5,
        [10]=5,
        [11]=3,
        [12]=1,
        [14]=5,
        [15]=1,
        [16]=3,
        [17]=3,
        [18]=2,
        [19]=1,
        [3]=3,
        [4]=5,
        [6]=5,
        [7]=1,
        [8]=3,
        [9]=5,
      },
    }},
  },
}

BisBuilds["warlock"] = {
  ["Affliction"] = {
    {name="Standard Build",tabs={
      [1]={
        [1]=5,
        [10]=2,
        [11]=3,
        [12]=5,
        [13]=1,
        [15]=5,
        [16]=5,
        [19]=3,
        [3]=2,
        [4]=2,
        [5]=2,
        [6]=2,
        [7]=1,
        [8]=1,
        [9]=1,
      },
      [3]={
        [0]=5,
        [13]=1,
        [2]=5,
        [6]=5,
        [7]=1,
        [8]=2,
        [9]=2,
      },
    }},
  },
  ["Demonology"] = {
    {name="Standard Build",tabs={
      [1]={
        [1]=1,
      },
      [2]={
        [0]=2,
        [11]=5,
        [13]=1,
        [15]=1,
        [16]=5,
        [18]=1,
        [19]=3,
        [2]=5,
        [20]=4,
        [5]=3,
        [6]=2,
        [7]=1,
        [8]=3,
        [9]=3,
      },
      [3]={
        [0]=5,
        [13]=1,
        [2]=5,
        [5]=2,
        [6]=5,
        [7]=1,
        [9]=2,
      },
    }},
  },
  ["Destruction"] = {
    {name="Standard Build",tabs={
      [2]={
        [0]=2,
        [10]=2,
        [11]=1,
        [13]=1,
        [2]=5,
        [5]=3,
        [7]=1,
        [8]=3,
        [9]=3,
      },
      [3]={
        [0]=5,
        [12]=5,
        [13]=1,
        [15]=5,
        [16]=3,
        [17]=1,
        [19]=5,
        [2]=5,
        [6]=5,
        [7]=1,
        [8]=2,
        [9]=2,
      },
    }},
  },
}

BisBuilds["warrior"] = {
  ["Arms"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=3,
        [1]=2,
        [10]=2,
        [12]=1,
        [14]=5,
        [17]=2,
        [18]=2,
        [19]=1,
        [3]=2,
        [4]=1,
        [5]=3,
        [7]=1,
        [8]=3,
        [9]=5,
      },
      [2]={
        [1]=5,
        [10]=5,
        [11]=2,
        [12]=1,
        [13]=2,
        [15]=3,
        [2]=5,
        [7]=5,
      },
    }},
  },
  ["Fury"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=3,
        [1]=5,
        [10]=2,
        [12]=1,
        [4]=5,
        [6]=1,
        [7]=1,
        [8]=3,
      },
      [2]={
        [1]=5,
        [10]=5,
        [12]=1,
        [13]=2,
        [15]=5,
        [17]=1,
        [18]=1,
        [19]=5,
        [3]=5,
        [7]=5,
        [8]=5,
      },
    }},
  },
  ["Protection"] = {
    {name="Standard Build",tabs={
      [1]={
        [0]=3,
        [1]=5,
        [10]=2,
        [5]=3,
        [7]=1,
        [8]=3,
      },
      [2]={
        [1]=3,
      },
      [3]={
        [11]=1,
        [13]=1,
        [15]=1,
        [16]=5,
        [18]=1,
        [19]=3,
        [2]=5,
        [20]=5,
        [21]=1,
        [3]=5,
        [4]=5,
        [5]=1,
        [6]=1,
        [8]=3,
        [9]=3,
      },
    }},
    {name="Mitigation Build",tabs={
      [1]={
        [1]=5,
        [5]=3,
      },
      [2]={
        [1]=5,
        [2]=5,
      },
      [3]={
        [12]=2,
        [13]=1,
        [15]=3,
        [16]=1,
        [17]=3,
        [18]=1,
        [19]=3,
        [2]=5,
        [20]=5,
        [21]=1,
        [3]=5,
        [4]=5,
        [5]=1,
        [6]=1,
        [8]=3,
        [9]=3,
      },
    }},
  },
}


-- Localisation
-- Libellés : Locale.lua (langue choisie dans l'addon)
local function L(key) return BisTooltipNG:L(key) end
local _L = setmetatable({}, {__index=function(_, k)
    local map = {not_required="t_not_required", bis_points="t_points", prev="t_prev", next="t_next"}
    return L(map[k] or k)
end})

local bisFrame        = nil
local talentBtns      = {}
local currentClass    = nil
local displayCn, displaySn = nil, nil
local currentBuilds   = nil
local currentBuildIdx = 1
local FRAME_W = 870
local FRAME_H = 680

local function GetPlayerClassAndSpec()
    if BisTooltipNG and BisTooltipNG.DetectPlayerSpec then
        local cn, sn = BisTooltipNG:DetectPlayerSpec()
        if cn and sn then return cn:lower(), sn end
    end
    local _, cn = UnitClass("player")
    if cn then cn = cn:lower() end
    return cn, nil
end

local function CreateBisFrame()
    local f = CreateFrame("Frame","BisTooltipNGTalentFrame",UIParent,"BackdropTemplate")
    f:SetSize(FRAME_W,FRAME_H)
    BisTooltipNG:RestoreFramePos("talents", f)
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(100)
    f:EnableMouse(true)
    BisTooltipNG:MakeMovable(f, "talents")
    f:SetBackdrop({
        bgFile="Interface\\Buttons\\WHITE8x8",
        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        tile=false,tileEdge=true,edgeSize=16,
        insets={top=4,left=4,bottom=4,right=4},
    })
    f:SetBackdropColor(0.05,0.05,0.10,0.95)
    f:SetBackdropBorderColor(1,0.84,0,0.8)
    -- Fermeture par Échap via UISpecialFrames (2.4.3 : pas de clavier propagé)
    BisTooltipNG_Compat.CloseOnEscape(f)
    f:Hide()

    f.title = f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    f.title:SetPoint("TOP",0,-5)
    f.title:SetTextColor(1,0.84,0)

    f.buildName = f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    f.buildName:SetPoint("TOP",0,-22)
    f.buildName:SetTextColor(0.7,0.9,1)

    f.closeBtn = CreateFrame("Button",nil,f,"UIPanelCloseButton")
    f.closeBtn:SetPoint("TOPRIGHT",4,4)
    f.closeBtn:SetScript("OnClick",function() f:Hide() end)

    f.prevBtn = CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    f.prevBtn:SetSize(90,22)
    f.prevBtn:SetPoint("BOTTOMLEFT",12,14)
    f.prevBtn:SetText(_L.prev)
    f.prevBtn:Hide()

    f.nextBtn = CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    f.nextBtn:SetSize(90,22)
    f.nextBtn:SetPoint("BOTTOMRIGHT",-12,14)
    f.nextBtn:SetText(_L.next)
    f.nextBtn:Hide()

    f.buildIdx = f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    f.buildIdx:SetPoint("BOTTOM",0,18)
    f.buildIdx:SetTextColor(0.8,0.8,0.8)

    local s1 = FRAME_W*0.33333
    local s2 = FRAME_W*0.66666
    f.trees = {}
    for i = 1,3 do
        local tf = CreateFrame("Frame",nil,f)
        tf:SetClipsChildren(true)
        tf.topLeft     = tf:CreateTexture(nil,"BACKGROUND")
        tf.topRight    = tf:CreateTexture(nil,"BACKGROUND")
        tf.bottomLeft  = tf:CreateTexture(nil,"BACKGROUND")
        tf.bottomRight = tf:CreateTexture(nil,"BACKGROUND")
        tf.topLeft:SetPoint("TOPLEFT")
        tf.topRight:SetPoint("TOPLEFT",    tf.topLeft,"TOPRIGHT")
        tf.bottomLeft:SetPoint("TOPLEFT",  tf.topLeft,"BOTTOMLEFT")
        tf.bottomRight:SetPoint("TOPLEFT", tf.topLeft,"BOTTOMRIGHT")
        tf.label = tf:CreateFontString(nil,"OVERLAY","GameFontNormal")
        tf.label:SetPoint("TOP",0,-8)
        tf.ptsFS = tf:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        tf.ptsFS:SetPoint("LEFT",tf.label,"RIGHT",4,0)
        tf.ptsFS:SetTextColor(0.6,0.9,1)
        f.trees[i] = tf
    end
    f.trees[1]:SetPoint("TOPLEFT",4,-38)
    f.trees[1]:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",s1,50)
    f.trees[2]:SetPoint("TOPLEFT",s1,-38)
    f.trees[2]:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",s2,50)
    f.trees[3]:SetPoint("TOPLEFT",s2,-38)
    f.trees[3]:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-4,50)

    return f
end

local function AdjustBackground(tf)
    local w = tf:GetWidth()
    local h = tf:GetHeight()
    local tw = w/(256+44)
    local th = h/(256+75)
    tf.topLeft:SetSize(tw*256,th*256)
    tf.topRight:SetSize(tw*64,th*256)
    tf.bottomLeft:SetSize(tw*256,th*128)
    tf.bottomRight:SetSize(tw*64,th*128)
end

local function MakeBtn(parent)
    local btn = CreateFrame("Button",nil,parent)
    btn:SetSize(37,37)
    btn.tex = btn:CreateTexture(nil,"BORDER")
    btn.tex:SetAllPoints()
    local norm = btn:CreateTexture(nil,"BORDER")
    norm:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    norm:SetSize(64,64); norm:SetPoint("CENTER",0,-1)
    btn:SetNormalTexture(norm)
    local pushed = btn:CreateTexture(nil,nil)
    pushed:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    pushed:SetSize(36,36); pushed:SetPoint("CENTER")
    btn:SetPushedTexture(pushed)
    local hl = btn:CreateTexture(nil,"HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD"); hl:SetAllPoints()
    btn:SetHighlightTexture(hl)
    btn.outerTex = btn:CreateTexture(nil,"BACKGROUND")
    btn.outerTex:SetTexture("Interface\\Buttons\\UI-EmptySlot-White")
    btn.outerTex:SetSize(64,64); btn.outerTex:SetPoint("CENTER",0,-1)
    btn.rankBg = btn:CreateTexture(nil,"OVERLAY")
    btn.rankBg:SetTexture("Interface\\TalentFrame\\TalentFrame-RankBorder")
    btn.rankBg:SetSize(20,20); btn.rankBg:SetPoint("BOTTOMRIGHT",8,-8)
    btn.rankFS = btn:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    btn.rankFS:SetPoint("CENTER",btn.rankBg)
    btn:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return btn
end

local function DisplayBuild(idx)
    if not currentBuilds or not bisFrame then return end
    idx = math.max(1,math.min(idx,#currentBuilds))
    currentBuildIdx = idx
    local build = currentBuilds[idx]
    local cn, sn = displayCn, displaySn
    if not cn then cn, sn = GetPlayerClassAndSpec() end
    local dispCn = cn and (cn:sub(1,1):upper()..cn:sub(2)) or "?"
    bisFrame.title:SetText(string.format(L("t_title"), BisTooltipNG:SpecName(sn), BisTooltipNG:ClassName(dispCn)))
    bisFrame.buildName:SetText(BisTooltipNG:TrBuild(build.name))
    bisFrame.buildIdx:SetText(string.format(L("t_build"), idx, #currentBuilds))
    if #currentBuilds > 1 then bisFrame.prevBtn:Show(); bisFrame.nextBtn:Show()
    else bisFrame.prevBtn:Hide(); bisFrame.nextBtn:Hide() end

    -- Reset boutons si classe changée
    if currentClass ~= cn then
        for t = 1,3 do
            if talentBtns[t] then
                for _,b in ipairs(talentBtns[t]) do b:Hide() end
            end
            talentBtns[t] = nil
        end
        currentClass = cn
    else
        for t = 1,3 do
            if talentBtns[t] then
                for _,b in ipairs(talentBtns[t]) do b:Hide() end
            end
        end
    end

    local classIconData = cn and TalentIcons[cn]
    if not classIconData then return end

    -- offX centré sur 4 colonnes dans chaque arbre
    local treeW = FRAME_W / 3
    local offX = (treeW - 37) / 5   -- col1=1slot, col4=4slots, +1 marge
    -- offY distribué sur 9 rows avec marge haut/bas
    local treeAvailH = FRAME_H - 38 + 45 - 80  -- 38 top, 50 tree bottom, 20 row padding
    local offY = treeAvailH / 10.0         -- 9 rows + 1 marge basse

    for tab = 1,3 do
        local treeData = classIconData[tab]
        if not treeData then break end
        local tf = bisFrame.trees[tab]

        -- Background
        tf.topLeft:SetTexture("Interface\\TalentFrame\\"..treeData.bg.."-TopLeft")
        tf.topRight:SetTexture("Interface\\TalentFrame\\"..treeData.bg.."-TopRight")
        tf.bottomLeft:SetTexture("Interface\\TalentFrame\\"..treeData.bg.."-BottomLeft")
        tf.bottomRight:SetTexture("Interface\\TalentFrame\\"..treeData.bg.."-BottomRight")
        AdjustBackground(tf)
        tf.label:SetText("|cFFFFFF00"..BisTooltipNG:TrTree(treeData.treeName).."|r")

        local bisTalents = build.tabs[tab] or {}
        local bisPoints = 0
        for _,r in pairs(bisTalents) do bisPoints = bisPoints + r end
        tf.ptsFS:SetText(bisPoints>0 and "|cFF9CD6DE("..bisPoints..")|r" or "")

        if not talentBtns[tab] then talentBtns[tab] = {} end

        for i, talentInfo in ipairs(treeData.talents) do
            local idx0 = i - 1  -- 0-based index comme dans BisBuilds
            local btn = talentBtns[tab][i]
            if not btn then
                btn = MakeBtn(tf)
                talentBtns[tab][i] = btn
            end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT",tf,"TOPLEFT",
                talentInfo.col * offX,
                -(talentInfo.row * offY))
            btn:Show()
            btn.tex:SetTexture(talentInfo.icon)

            local bisRanks = bisTalents[idx0]
            if bisRanks and bisRanks > 0 then
                btn.tex:SetDesaturated(false)
                btn.outerTex:SetVertexColor(1,0.84,0)
                btn.rankBg:Show(); btn.rankFS:Show()
                btn.rankFS:SetText(bisRanks)
                if bisRanks >= talentInfo.ranks then
                    btn.rankFS:SetTextColor(1,0.84,0)
                else
                    btn.rankFS:SetTextColor(0.4,1,0.4)
                end
            else
                btn.tex:SetDesaturated(true)
                btn.outerTex:SetVertexColor(0.5,0.5,0.5)
                btn.rankBg:Hide(); btn.rankFS:Hide()
            end

            btn.talentName = BisTooltipNG:TrTalent(cn, talentInfo.name)
            btn.bisRanks   = bisRanks or 0
            btn.maxRanks   = talentInfo.ranks
            btn:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                if self.bisRanks>0 then
                    GameTooltip:AddLine(self.talentName,1,0.84,0)
                    GameTooltip:AddLine(string.format(_L.bis_points, self.bisRanks, self.maxRanks),0.4,0.9,1)
                else
                    GameTooltip:AddLine(self.talentName,0.7,0.7,0.7)
                    GameTooltip:AddLine(_L.not_required,0.5,0.5,0.5)
                end
                GameTooltip:Show()
            end)
        end
    end
end

local function OpenBisTalentFrame(forceClass, forceSpec)
    if not bisFrame then
        bisFrame = CreateBisFrame()
        bisFrame.prevBtn:SetScript("OnClick",function() DisplayBuild(currentBuildIdx-1) end)
        bisFrame.nextBtn:SetScript("OnClick",function() DisplayBuild(currentBuildIdx+1) end)
    end

    -- Re-détecter la spec à chaque ouverture (gère les changements de spé)
    currentClass = nil  -- forcer le reset des boutons
    currentBuilds = nil

    local cn, sn
    if forceClass and forceSpec then
        -- Classe/spec forcées (ex: sélection de la Bislist) — clés minuscules
        cn, sn = forceClass:lower(), forceSpec
    else
        cn, sn = GetPlayerClassAndSpec()
    end
    if not cn or not sn then
        print("|cFFFF6600BisTooltipNG|r: "..L("no_spec")); return
    end
    local classBuilds = BisBuilds[cn]
    if not classBuilds then
        print("|cFFFF6600BisTooltipNG|r: "..string.format(L("t_no_class"), cn)); return
    end
    currentBuilds = classBuilds[sn]
    if not currentBuilds or #currentBuilds==0 then
        print("|cFFFF6600BisTooltipNG|r: "..string.format(L("t_no_build"), BisTooltipNG:SpecName(sn), cn)); return
    end
    -- Mémoriser pour le titre (DisplayBuild ne doit pas re-détecter)
    displayCn, displaySn = cn, sn
    currentBuildIdx = 1
    bisFrame:Show(); bisFrame:Raise()
    DisplayBuild(1)
end

SLASH_BISTALENTS1 = "/bistalents"
SLASH_BISTALENTS2 = "/bist"
SlashCmdList["BISTALENTS"] = function() OpenBisTalentFrame() end
function BisTooltipNG:OpenBisTalentFrame() OpenBisTalentFrame() end
function BisTooltipNG:OpenBisTalentFrameForSpec(cn, sn) OpenBisTalentFrame(cn, sn) end

-- Fenêtre ouverte : suit la classe/spec choisie dans la liste BiS
function BisTooltipNG:RefreshBisTalentFrameForSpec(cn, sn)
    if not (bisFrame and bisFrame:IsShown()) then return end
    local builds = cn and sn and BisBuilds[cn:lower()] and BisBuilds[cn:lower()][sn]
    if builds and #builds > 0 then
        OpenBisTalentFrame(cn, sn)
    else
        bisFrame:Hide()
    end
end

-- ============================================================
-- BOUTON "BiS Talents" dans le TalentFrame Blizzard
-- ============================================================
local bisTalentBtn = nil

local function CreateBisTalentButton()
    if bisTalentBtn then return end
    if not PlayerTalentFrame then return end

    bisTalentBtn = CreateFrame("Button", "BisTooltipNGTalentBtn", UIParent, "UIPanelButtonTemplate")
    bisTalentBtn:SetSize(90, 22)
    bisTalentBtn:SetText(L("bis_talents"))
    bisTalentBtn:SetFrameStrata("DIALOG")
    bisTalentBtn:SetFrameLevel(100)
    -- Se positionne au-dessus de la croix du PlayerTalentFrame
    bisTalentBtn:SetPoint("BOTTOMRIGHT", PlayerTalentFrame, "TOPRIGHT", 0, -2)
    bisTalentBtn:SetScript("OnClick", function()
        if bisFrame and bisFrame:IsShown() then
            bisFrame:Hide()
        else
            OpenBisTalentFrame()
        end
    end)

    -- Cacher/montrer le bouton avec le PlayerTalentFrame
    hooksecurefunc(PlayerTalentFrame, "Show", function()
        bisTalentBtn:Show()
    end)
    hooksecurefunc(PlayerTalentFrame, "Hide", function()
        bisTalentBtn:Hide()
        if bisFrame then bisFrame:Hide() end
    end)
    -- État initial
    if not PlayerTalentFrame:IsShown() then
        bisTalentBtn:Hide()
    end
end

local btnFrame = CreateFrame("Frame")
btnFrame:RegisterEvent("PLAYER_LOGIN")
btnFrame:RegisterEvent("ADDON_LOADED")
btnFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "PLAYER_LOGIN" then
        CreateBisTalentButton()
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_TalentUI" then
        CreateBisTalentButton()
    end
end)

-- Langue changée : boutons et fenêtre ouverte mis à jour
BisTooltipNG:OnLanguageChanged(function()
    if bisTalentBtn then bisTalentBtn:SetText(L("bis_talents")) end
    if bisFrame then
        bisFrame.prevBtn:SetText(_L.prev)
        bisFrame.nextBtn:SetText(_L.next)
        if bisFrame:IsShown() and currentBuilds then DisplayBuild(currentBuildIdx) end
    end
end)
