-- Server-driven boss registration. spellIds from boss_grandmaster_vorpil.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Grandmaster Vorpil", "Shadow Labyrinth", {
	sections = {
		{ casts = {
			33563, -- Draw Shadows (teleport raid to him)
			33846, -- Shadow Nova
			33841, -- Shadow Bolt Volley
			33617, -- Rain of Fire
		}},
	},
})
