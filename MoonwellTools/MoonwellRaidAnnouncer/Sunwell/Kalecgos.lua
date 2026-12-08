-- Server-driven boss registration. Kalecgos (dragon, normal realm) and
-- Sathrovarr the Corruptor (spectral realm) are fought at once; the server
-- sends each NPC's own name, mapped here via ServerEvents' ENCOUNTER table.
-- spellIds from boss_kalecgos.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Kalecgos", "Sunwell Plateau", {
	triggers = {
		"Kalecgos",
		"Sathrovarr the Corruptor",
	},
	-- Spectral Blast throws its target into the spectral realm. Announce that
	-- player (and the party they were assigned to) so that party follows them down.
	-- First format arg is the target name, second is their party number.
	raidwarn = {
		[44869] = "Портал (спектр. мир): %s  [пати %d]",
	},
	-- Line naming everyone in the target's party, who follow them down.
	-- Single format arg = the comma-separated names.
	raidwarnfollow = {
		[44869] = "Идут в портал: %s",
	},
	-- Hand-made party split configured in the boss panel: 5 parties, each with 10
	-- slots so a party can hold more than the five it is rostered with. A portal
	-- names every player listed in the party it landed on. Empty slots are
	-- skipped; wholly empty parties are ignored.
	raidwarnparties = {
		[44869] = { parties = 5, slots = 10, key = "party" },
	},
	partygrid = {
		parties = 5,
		slots = 10,
		key = "party",
		header = "Составы пати для порталов",
		partyname = "Пати %d",
		-- Boxes sit inside their party's collapsible group, so the label only
		-- needs the slot number; the description spells the party out in full.
		-- slotname's format args are (slot, party); slotdesc's are (party, slot).
		slotname = "Слот %d",
		slotdesc = "Ник игрока: пати %d, слот %d. Оставьте пустым, чтобы пропустить слот.",
		slotusage = "<ник>",
		fillkey = "fillfromraid",
		fillname = "Заполнить из рейда",
		filldesc = "Подставить ники из первых 5 пати текущего рейда. Существующие значения перезаписываются, лишние слоты очищаются. После этого списки можно править вручную.",
		-- Clear buttons: one for the whole grid, plus one inside each party's group.
		clearkey = "clearparties",
		clearname = "Сбросить все пати",
		cleardesc = "Очистить все слоты всех 5 пати. Списки составов будут пустыми, остальные настройки босса не затрагиваются.",
		clearpartykey = "clearparty",
		clearpartyname = "Сбросить пати %d",
		clearpartydesc = "Очистить все слоты пати %d. Остальные пати не затрагиваются.",
	},
	sections = {
		{ header = "Kalecgos", casts = {
			44869, -- Spectral Blast
			45018, -- Arcane Buffet
			44799, -- Frost Breath
			45122, -- Tail Lash
		}},
		{ header = "Sathrovarr the Corruptor", casts = {
			45029, -- Corruption Strike
			45032, -- Curse of Boundless Agony
			45031, -- Shadow Bolt
			45026, -- Heroic Strike
		}},
	},
})
