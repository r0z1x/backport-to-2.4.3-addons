-- Server-driven boss registration. spellIds from boss_marli.cpp.
-- Transition to Spider form is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("High Priestess Mar'li", "Zul'Gurub", {
	sections = {
		{ header = "Troll", casts = {
			24099, -- Poison Volley
			24686, -- Aspect of Mar'li
		}},
		{ header = "Spider", casts = {
			24084, -- Spider Form
			24110, -- Enveloping Webs
		}},
	},
})
