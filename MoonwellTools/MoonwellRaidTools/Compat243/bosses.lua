-- The raids of 2.4.3 and their bosses: the modern client takes the names from its dungeon journal, here they are written.

local RU = GetLocale() == "ruRU"
local RAIDS = {		-- map, name, encounters: { id, English, Russian }
	{ 532, "Karazhan", "Каражан", { 652, "Attumen the Huntsman", "Ловчий Аттумен" }, { 653, "Moroes", "Мороуз" }, { 654, "Maiden of Virtue", "Благочестивая дева" },
		{ 655, "Opera Hall", "Оперный зал" }, { 656, "The Curator", "Смотритель" }, { 657, "Terestian Illhoof", "Терестиан Больное Копыто" },
		{ 658, "Shade of Aran", "Тень Арана" }, { 659, "Netherspite", "Гнев Пустоты" }, { 660, "Chess Event", "Шахматы" },
		{ 661, "Prince Malchezaar", "Принц Малчезар" }, { 662, "Nightbane", "Ночная Погибель" } },
	{ 565, "Gruul's Lair", "Логово Груула", { 649, "High King Maulgar", "Король Молгар" }, { 650, "Gruul the Dragonkiller", "Груул Драконобой" } },
	{ 544, "Magtheridon's Lair", "Логово Магтеридона", { 651, "Magtheridon", "Магтеридон" } },
	{ 548, "Serpentshrine Cavern", "Змеиное святилище", { 623, "Hydross the Unstable", "Гидросс Нестабильный" }, { 624, "The Lurker Below", "Скрытень из глубин" },
		{ 625, "Leotheras the Blind", "Леотерас Слепец" }, { 626, "Fathom-Lord Karathress", "Повелитель глубин Каратресс" },
		{ 627, "Morogrim Tidewalker", "Морогрим Волноступ" }, { 628, "Lady Vashj", "Леди Вайш" } },
	{ 550, "Tempest Keep", "Крепость Бурь", { 730, "Al'ar", "Ал'ар" }, { 731, "Void Reaver", "Страж Бездны" },
		{ 732, "High Astromancer Solarian", "Верховный звездочет Солариан" }, { 733, "Kael'thas Sunstrider", "Кель'тас Солнечный Скиталец" } },
	{ 534, "Hyjal Summit", "Вершина Хиджала", { 618, "Rage Winterchill", "Лютый Хлад" }, { 619, "Anetheron", "Анетерон" }, { 620, "Kaz'rogal", "Каз'рогал" },
		{ 621, "Azgalor", "Азгалор" }, { 622, "Archimonde", "Архимонд" } },
	{ 564, "Black Temple", "Черный храм", { 601, "High Warlord Naj'entus", "Верховный Полководец Надж'ентус" }, { 602, "Supremus", "Супремус" },
		{ 603, "Shade of Akama", "Тень Акамы" }, { 604, "Teron Gorefiend", "Терон Кровожад" }, { 605, "Gurtogg Bloodboil", "Гуртогг Кипящая Кровь" },
		{ 606, "Reliquary of Souls", "Реликварий душ" }, { 607, "Mother Shahraz", "Матушка Шахраз" }, { 608, "The Illidari Council", "Совет Иллидари" },
		{ 609, "Illidan Stormrage", "Иллидан Ярость Бури" } },
	{ 568, "Zul'Aman", "Зул'Аман", { 778, "Akil'zon", "Акил'зон" }, { 779, "Nalorakk", "Налоракк" }, { 780, "Jan'alai", "Джан'алай" }, { 781, "Halazzi", "Халаззи" },
		{ 782, "Hex Lord Malacrass", "Повелитель проклятий Малакрасс" }, { 783, "Zul'jin", "Зул'джин" } },
	{ 580, "Sunwell Plateau", "Плато Солнечного Колодца", { 724, "Kalecgos", "Калесгос" }, { 725, "Brutallus", "Бруталл" }, { 726, "Felmyst", "Пророк Скверны" },
		{ 727, "The Eredar Twins", "Эредарские близнецы" }, { 728, "M'uru", "М'ууру" }, { 729, "Kil'jaeden", "Кил'джеден" } },
}

local names, zones, list = {}, {}, {}
for i, raid in ipairs(RAIDS) do
	local entry = { RU and raid[3] or raid[2] }
	zones[raid[1]] = entry[1]
	for j = 4, #raid do
		entry[#entry + 1] = raid[j][1]
		names[raid[j][1]] = RU and raid[j][3] or raid[j][2]
	end
	list[i] = entry
end

function MRT243.BossName(id) return names[id] end
function MRT243.RaidName(map) return zones[map] end
-- in the form of ExRT.F.GetEncountersList; the dungeons of 2.4.3 send no fights, so they have no list
function MRT243.RaidList(reverse, onlyDung)
	local new = {}
	if not onlyDung then
		for i = 1, #list do
			new[reverse and #list + 1 - i or i] = list[i]
		end
	end
	return new
end
