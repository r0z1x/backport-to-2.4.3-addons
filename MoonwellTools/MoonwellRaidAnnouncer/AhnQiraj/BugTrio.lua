-- Server-driven boss registration. spellIds from boss_bug_trio.cpp.
-- Three bosses share one module; member names map here via the ENCOUNTER table
-- in ServerEvents ("The Bug Trio").

MoonwellRaidAnnouncer:RegisterServerCasts("The Bug Trio", "Ahn'Qiraj", {
	triggers = {
		"Lord Kri",
		"Vem",
		"Princess Yauj",
	},
	sections = {
		{ header = "Lord Kri", casts = {
			25812, -- Toxic Volley
		}},
		{ header = "Vem", casts = {
			26561, -- Charge
			26027, -- Knock Back
			34624, -- Enrage (on death)
		}},
		{ header = "Princess Yauj", casts = {
			25807, -- Heal
			19408, -- Fear
		}},
	},
})
