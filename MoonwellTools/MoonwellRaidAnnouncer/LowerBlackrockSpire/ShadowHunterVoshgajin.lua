-- Server-driven boss registration. spellIds from boss_shadow_hunter_voshgajin.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Shadow Hunter Vosh'gajin", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			24673, -- Curse of Blood
			16708, -- Hex
			{ 20691, off = true }, -- Cleave: melee filler
		}},
	},
})
