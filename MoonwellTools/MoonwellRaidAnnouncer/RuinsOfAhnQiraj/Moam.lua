-- Server-driven boss registration. spellIds from boss_moam.cpp.
-- Energize (mana-drain stun) is also pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Moam", "Ruins of Ahn'Qiraj", {
	sections = {
		{ casts = {
			25685, -- Energize
			15550, -- Trample
			25671, -- Drain Mana
			25679, -- Arcane Explosion
		}},
	},
})
