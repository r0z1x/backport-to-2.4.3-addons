local E, L, V, P, G = unpack(ElvUI)

-- Auras worth seeing on an enemy nameplate in arena: crowd control, defensive cooldowns, interrupt
-- lockouts. The list, the durations and the priorities come from XiconPlateBuffs (its built-in
-- table plus the custom spells of the owner's profile) and from the TBC list of Gladdy.
--
-- The 2.4.3 client tells the duration of an aura only for the player's own casts, so the nameplate
-- module (elements/auras.lua) takes it from here; 0 marks an aura without a timer. A nameplate has
-- few aura slots: the higher priority takes them first. Spells are matched by name, so one rank
-- stands for all of them.

local GetSpellInfo = GetSpellInfo

local INTERRUPT_PRIORITY = 15

-- {spellID, duration, priority}
local auras = {
	{33786, 6, 40},	-- Cyclone
	{18658, 10, 40},	-- Hibernate
	{26989, 10, 30},	-- Entangling Roots
	{16979, 4, 30},	-- Feral Charge
	{8983, 4, 30},	-- Bash
	{27006, 3, 40},	-- Pounce
	{22570, 6, 40},	-- Maim
	{29166, 20, 10},	-- Innervate
	{14309, 10, 40},	-- Freezing Trap Effect
	{19386, 10, 40},	-- Wyvern Sting
	{19503, 4, 40},	-- Scatter Shot
	{34490, 3, 15},	-- Silencing Shot
	{19577, 2, 40},	-- Intimidation
	{14327, 10, 40},	-- Scare Beast 14327
	{19229, 5, 20},	-- Improved Wing Clip 19229
	{34692, 18, 20},	-- The Beast Within
	{12826, 10, 40},	-- Polymorph
	{31661, 3, 40},	-- Dragon's Breath
	{27088, 8, 30},	-- Frost Nova
	{12494, 5, 30},	-- Frostbite
	{33395, 8, 30},	-- Freeze (Water Elemental)
	{18469, 4, 15},	-- Counterspell - Silence
	{45438, 10, 20},	-- Ice Block
	{10308, 6, 40},	-- Hammer of Justice
	{20066, 6, 40},	-- Repentance
	{10278, 10, 10},	-- Blessing of Protection
	{1044, 14, 10},	-- Blessing of Freedom
	{642, 12, 20},	-- Divine Shield
	{8122, 8, 40},	-- Psychic Scream
	{15269, 3, 40},	-- Blackout Stun 15269
	{44047, 8, 30},	-- Chastise
	{605, 10, 40},	-- Mind Control
	{15487, 5, 15},	-- Silence
	{33206, 8, 10},	-- Pain Suppression
	{6770, 10, 40},	-- Sap
	{2094, 10, 40},	-- Blind
	{1833, 4, 40},	-- Cheap Shot
	{8643, 6, 40},	-- Kidney Shot
	{1776, 4, 40},	-- Gouge
	{18425, 2, 15},	-- Kick - Silence
	{1330, 3, 15},	-- Garrote - Silence
	{31224, 5, 20},	-- Cloak of Shadows
	{5782, 10, 40},	-- Fear
	{27223, 3, 40},	-- Death Coil
	{30283, 2, 40},	-- Shadowfury
	{6358, 10, 40},	-- Seduction (Succubus)
	{5484, 8, 40},	-- Howl of Terror
	{24259, 3, 15},	-- Spell Lock (Felhunter)
	{31117, 5, 15},	-- Unstable Affliction
	{5246, 8, 15},	-- Intimidating Shout
	{12809, 5, 40},	-- Concussion Blow
	{25274, 3, 40},	-- Intercept Stun
	{7922, 1, 40},	-- Charge Stun
	{23694, 5, 40},	-- Improved Hamstring 23694
	{23920, 5, 10},	-- Spell Reflection
	{871, 10, 10},	-- Shield Wall
	{5530, 3, 40},	-- Mace Stun Effect
	{34510, 4, 40},	-- Storm Herald Stun effect
	{20549, 2, 40},	-- War Stomp
	{28730, 2, 15},	-- Arcane Torrent
	-- from Gladdy
	{16922, 3, 40},	-- Starfire Stun
	{12355, 2, 40},	-- Impact
	{710, 10, 40},	-- Banish
	{13120, 10, 30},	-- Net-o-Matic
	{14251, 6, 20},	-- Riposte
	{18498, 3, 15},	-- Shield Bash - Silenced
	{30457, 8, 15},	-- Complete Vulnerability
	{30458, 8, 15},	-- Nigh Invulnerability
	{5024, 8, 15},	-- Flee
	{7744, 5, 15},	-- Will of the Forsaken
	{12292, 30, 15},	-- Death Wish
	{8178, 0, 20},	-- Grounding Totem Effect (no timer)
	{6940, 30, 12},	-- Blessing of Sacrifice
	{3411, 10, 10},	-- Intervene
	{6346, 180, 9},	-- Fear Ward
	{34709, 15, 9},	-- Shadow Sight
	-- custom spells of the XiconPlateBuffs profile
	{31641, 8, 10},	-- Blazing Speed
	{31642, 8, 10},	-- Blazing Speed
	{45182, 3, 20},	-- Cheating Death
	{26669, 15, 10},	-- Evasion
	{17007, 0, 1},	-- Leader of the Pack (no timer)
	{20177, 10, 5},	-- Reckoning
	{11305, 15, 10},	-- Sprint
	{676, 10, 20},	-- Disarm
	{30330, 10, 8},	-- Mortal Strike
	{25212, 14, 7},	-- Hamstring
	{12323, 6, 7},	-- Piercing Howl
	{12721, 11, 5},	-- Deep Wounds
	{25203, 30, 5},	-- Demoralizing Shout
	{26993, 40, 5},	-- Faerie Fire
	{27011, 40, 5},	-- Faerie Fire (Feral)
	{33745, 15, 5},	-- Lacerate
	{27007, 18, 5},	-- Pounce Bleed
	{25208, 20, 5},	-- Rend
	{25225, 30, 5},	-- Sunder Armor
	{25264, 30, 5},	-- Thunder Clap
}

-- {spellID, lockout}: the spell that interrupted, shown on the interrupted unit
local interrupts = {
	{19675, 4},	-- Feral Charge Effect
	{2139, 8},	-- Counterspell
	{1766, 5},	-- Kick
	{6552, 4},	-- Pummel
	{72, 6},	-- Shield Bash
	{8042, 2},	-- Earth Shock
	{19244, 5},	-- Spell Lock
	{32747, 3},	-- Deadly Throw Interrupt
}

-- Interrupted casts of classes with a talent that cuts the lockout by 30%
local shortInterrupts = {
	331,	-- Healing Wave
	8004,	-- Lesser Healing Wave
	10622,	-- Chain Heal
	20609,	-- Ancestral Spirit
	635,	-- Holy Light
	19750,	-- Flash of Light
	10322,	-- Redemption
	24274,	-- Hammer of Wrath
	2878,	-- Turn Undead
	27139,	-- Holy Wrath
	10326,	-- Turn Evil
}

E.NamePlateAuraDurations = {}
E.NamePlateAuraPriority = {}
E.NamePlateAuraIDs = {}
E.NamePlateInterrupts = {}
E.NamePlateShortInterrupts = {}

local spells = {}
local function Whitelist(name)
	spells[name] = {["enable"] = true, ["priority"] = 0, ["stackThreshold"] = 0}
end

for i = 1, #auras do
	local id, duration, priority = auras[i][1], auras[i][2], auras[i][3]
	local name = GetSpellInfo(id)
	if name then
		E.NamePlateAuraDurations[name] = duration
		E.NamePlateAuraPriority[name] = priority
		E.NamePlateAuraIDs[name] = id
		Whitelist(name)
	end
end

for i = 1, #interrupts do
	local name = GetSpellInfo(interrupts[i][1])
	if name then
		E.NamePlateInterrupts[name] = interrupts[i][2]
		E.NamePlateAuraPriority[name] = E.NamePlateAuraPriority[name] or INTERRUPT_PRIORITY
		Whitelist(name)
	end
end

for i = 1, #shortInterrupts do
	local name = GetSpellInfo(shortInterrupts[i])
	if name then
		E.NamePlateShortInterrupts[name] = true
	end
end

G.unitframe.aurafilters["ArenaPlates"] = {
	["type"] = "Whitelist",
	["spells"] = spells
}
