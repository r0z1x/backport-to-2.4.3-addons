-- Server-driven boss registration. spellIds from boss_mother_shahraz.cpp.

-- Prismatic aura bars ("beams"): the server sends plain labelled timers
-- "Vulnerable: <school> +25%" / "Resistant: <school> -25%" (spellId 0). Group all
-- 12 labels under a single dedicated checkbox ("auras") so the raid can toggle the
-- whole magic-vulnerability readout on/off, and give each label its school icon.
local SCHOOL_ICON = {
	Holy   = "Interface\\Icons\\Spell_Holy_HolyBolt",
	Shadow = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
	Fire   = "Interface\\Icons\\Spell_Fire_FireBolt02",
	Frost  = "Interface\\Icons\\Spell_Frost_FrostBolt02",
	Arcane = "Interface\\Icons\\Spell_Holy_MagicalSentry",
	Nature = "Interface\\Icons\\Spell_Nature_Lightning",
}
local auraLabels = {}
for school, icon in pairs(SCHOOL_ICON) do
	auraLabels["Vulnerable: " .. school .. " +25%"] = icon
	auraLabels["Resistant: " .. school .. " -25%"] = icon
end

MoonwellRaidAnnouncer:RegisterServerCasts("Mother Shahraz", "Black Temple", {
	timers = {
		-- One checkbox controlling all prismatic vulnerability/resistance bars.
		{ key = "auras", name = "Magic vulnerability auras",
		  icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", labels = auraLabels },
	},
	sections = {
		{ casts = {
			{ 40869, timeronly = true }, -- Fatal Attraction: only the recharge countdown (else the self-cast bar overwrites it); victims announced in chat
			{ 40823, timeronly = true }, -- Silencing Shriek: only the next-cast timer, never on whom it lands
			34670,                       -- Enrage (soft enrage at 10%: shows as a cast bar when she gains it)
			45078,                       -- Berserk (10-min hard enrage countdown, sent from EnterCombat)
		}},
	},
})
