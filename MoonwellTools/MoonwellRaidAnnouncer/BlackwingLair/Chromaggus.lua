-- Server-driven boss registration. spellIds from boss_chromaggus.cpp.
-- Chromaggus has two breaths per spawn (picked from the five below) plus a
-- rotating elemental vulnerability; the server resolves which is active and
-- broadcasts it, so all five breaths are listed here.

MoonwellRaidAnnouncer:RegisterServerCasts("Chromaggus", "Blackwing Lair", {
	sections = {
		{ header = "Chromaggus - Breaths", casts = {
			23308, -- Incinerate
			23310, -- Time Lapse
			23313, -- Corrosive Acid
			23315, -- Ignite Flesh
			23187, -- Frost Burn
		}},
		{ header = "Chromaggus - Other", casts = {
			28371, -- Frenzy
			28747, -- Enrage
			23153, -- Brood Affliction: Blue
		}},
	},
})
