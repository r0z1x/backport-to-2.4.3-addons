-- Server-driven boss registration. spellIds from boss_blood_guard_porung.cpp.
-- (Heroic-only boss.)

MoonwellRaidAnnouncer:RegisterServerCasts("Blood Guard Porung", "The Shattered Halls", {
	sections = {
		{ casts = {
			30952, -- Flame Arrow
			15496, -- Cleave
		}},
	},
})
