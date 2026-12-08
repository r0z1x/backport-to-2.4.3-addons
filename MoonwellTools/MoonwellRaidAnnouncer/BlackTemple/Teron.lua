-- Server-driven boss registration. spellIds from boss_teron_gorefiend.cpp.
--
-- Bars are driven entirely by the server (boss_teron_gorefiend.cpp + the core
-- Shadow-of-Death handler), rendered here as spell-bound labelled timers:
--   * Shadow of Death (40251): a per-victim bar counting down to the spirit form.
--   * Spiritual Vengeance (40268): the follow-up bar showing how long the spirit
--     form lasts, and on whom.
-- Incinerate/Crushing Shadows/Shadow Bolt are intentionally not listed, so their
-- mirrored casts stay hidden.

MoonwellRaidAnnouncer:RegisterServerCasts("Teron Gorefiend", "Black Temple", {
	sections = {
		{ casts = {
			40251,  -- Shadow of Death (countdown to spirit transformation)
			40268,  -- Spiritual Vengeance (spirit-form duration, on whom)
			45078,  -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 40188, timeronly = true }, -- Summon Doom Blossom
		}},
	},
})
