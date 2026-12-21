-- The ready reminders for the raid bosses: a tick for a boss adds his set to the list, without the tick the set is gone
setfenv(1, MRT243.env) local GlobalAddonName, ExRT = "MRT", MRT243.addon

local module = ExRT.A.Reminder2
local ELib,L = ExRT.lib,ExRT.L
local RU = ExRT.locale == "ruRU"

-- [encounter] = { { spell, when, English, Russian }, ... }
-- when: C a cast begins, S the spell is cast, M the aura is on me (a warning for me alone, large and with a sound)
local SETS = {
	-- Karazhan
	[652] = {{29833,"S","Curses: dispel","Проклятия: снимать"}},
	[653] = {{29448,"S","Vanish: the Garrote is next","Исчез: сейчас Гаррота"},{37066,"M","Garrote on you","Гаррота на вас"}},
	[654] = {{29511,"C","Repentance: all are stunned","Покаяние: всех оглушит"},{29522,"C","Holy Fire: dispel","Священный огонь: рассеять"}},
	[655] = {{30753,"M","The wolf is after you: run!","Волк бежит за вами: убегайте!"},{30878,"C","Julianne heals: interrupt","Джулианна лечит: сбить"},{30890,"C","Blinding Passion: interrupt","Ослепляющая страсть: сбить"}},
	[656] = {{30254,"S","Evocation: all damage into the boss","Прилив сил: весь урон в босса"},{30403,"C","Enrage: finish him","Ярость: добивать"}},
	[657] = {{30115,"S","Sacrifice: break the chains of %targetName","Жертва: разбить цепи, %targetName"}},
	[658] = {{30004,"C","Flame Wreath: do not move!","Венец пламени: не двигаться!"},{29973,"C","Explosion: run to the wall!","Взрыв: бегом к стене!"},{29969,"C","Blizzard: step out","Снежная буря: выйти"}},
	[659] = {{38542,"S","Banish: away from the boss","Изгнание: отойти от босса"},{37063,"S","Void zone: step out","Портал бездны: выйти"},{38523,"C","Breath: do not stand in front","Дыхание: не стоять перед ним"}},
	[661] = {{30843,"M","Enfeeble: run from the boss!","Ослабление: бегом от босса!"},{30852,"C","Shadow Nova: step back","Кольцо тьмы: отойти"},{39095,"M","Amplify Damage on you","Усиление урона на вас"}},
	[662] = {{36922,"C","Fear","Страх"},{30129,"C","Charred Earth: step out","Горящая земля: выйти"},{37098,"S","In the air: stand together","Полет: стоять вместе"}},
	-- Gruul and Magtheridon
	[649] = {{33238,"S","Whirlwind: melee back","Вихрь: ближний бой отойти"},{33152,"C","Blindeye heals: interrupt","Слепоглаз лечит: сбить"},{33054,"S","Krosh: steal the shield","Крош: украсть щит"}},
	[650] = {{33525,"C","Ground Slam: run apart!","Удар по земле: разбежаться!"},{36240,"M","Cave In: step out!","Обвал: выйти!"},{36297,"S","Silence","Немота"}},
	[651] = {{30616,"C","Blast Nova: click the cubes!","Огненный взрыв: жать кубы!"},{30528,"C","The heal of the channeler: interrupt","Лечение начертателя: сбить"},{30657,"S","Quake","Землетрясение"}},
	-- Serpentshrine Cavern
	[623] = {{38235,"S","Water Tomb: heal %targetName","Водяная гробница: лечить, %targetName"},{38246,"M","Vile Sludge on you","Гнусная слизь на вас"}},
	[624] = {{37431,"C","Spout: under the water!","Струя: нырять!"},{37660,"S","Whirl","Вихрь"},{37550,"C","He dives: adds","Ныряет: помощники"}},
	[625] = {{37640,"S","Whirlwind: run away!","Вихрь: убегать!"},{37676,"C","Inner demons: kill your own","Внутренние демоны: убить своего"}},
	[626] = {{38330,"C","Caribdis heals: interrupt","Карибдис лечит: сбить"},{38236,"S","Totem: kill","Тотем: убить"},{38445,"C","Sear Nova","Огненная звезда"}},
	[627] = {{37764,"S","Earthquake: murlocs are coming","Землетрясение: идут мурлоки"},{38049,"M","Watery Grave on you","Водяная могила на вас"}},
	[628] = {{38280,"M","Static Charge: away from the others!","Статический заряд: отбежать от всех!"},{38316,"S","Entangle: free the tank","Корни: освободить танка"}},
	-- Tempest Keep
	[730] = {{34229,"S","Flame Quills: jump down!","Огненные перья: прыгать вниз!"},{35181,"S","Dive: two adds","Пике: два феникса"},{35410,"S","Melt Armor: change tanks","Плавление брони: смена танка"}},
	[731] = {{34162,"S","Pounding: melee back","Тяжкий удар: ближний бой отойти"},{25778,"S","Knock Away: change tanks","Отбрасывание: смена танка"}},
	[732] = {{42783,"M","You are the bomb: run away!","Вы бомба: отбежать!"},{34322,"S","Fear","Страх"}},
	[733] = {{36819,"C","Pyroblast: break the shield, interrupt","Огненная глыба: сбить щит и прервать"},{35941,"C","Gravity Lapse: spread out","Гравитация: рассредоточиться"},{44863,"C","Sanguinar: fear","Сангвинар: страх"},{36735,"S","Flame Strike: step out","Огненный столб: выйти"}},
	-- Hyjal
	[618] = {{31249,"S","Icebolt: heal %targetName","Ледяная стрела: лечить, %targetName"},{31258,"C","Death and Decay: step out","Смерть и разложение: выйти"}},
	[619] = {{31299,"C","Infernal: spread out","Инфернал: отбежать"},{31306,"S","Carrion Swarm: healing is weaker","Темная стая: лечение слабее"}},
	[620] = {{31447,"M","Mark: low on mana - step away","Метка: мало маны - отойти"}},
	[621] = {{31347,"M","Doom on you: go to your place!","Рок на вас: на свое место!"},{31344,"S","Howl: silence","Вой: немота"},{31340,"M","Rain of Fire: step out!","Огненный ливень: выйти!"}},
	[622] = {{32014,"C","Air Burst: the Tears ready","Воздушный удар: слезы наготове"},{31970,"C","Fear","Страх"},{31972,"M","Grip of the Legion: ask for a decurse","Хватка Легиона: снять проклятие"}},
	-- Black Temple
	[601] = {{39837,"S","Spine: pull it out of %targetName","Шип: вытащить, %targetName"},{39872,"S","Shield: throw a spine","Щит: бросить шип"}},
	[602] = {{41951,"M","He is after you: run!","Он бежит за вами: убегайте!"}},
	[604] = {{40251,"M","Shadow of Death: go to your place!","Тень смерти: на свое место!"},{40243,"M","Crushing Shadows on you","Сокрушающие тени на вас"}},
	[605] = {{42005,"S","Bloodboil: change the group","Кипение крови: смена группы"},{40604,"S","Fel Rage: away from %targetName","Ярость Скверны: прочь от %targetName"}},
	[606] = {{41426,"C","Spirit Shock: interrupt","Духовный шок: сбить"},{41410,"C","Deaden: interrupt or reflect","Омертвение: сбить или отразить"},{41431,"S","Rune Shield: steal it","Рунический щит: украсть"},{41376,"M","Spite on you","Злоба на вас"}},
	[607] = {{41001,"M","Attraction: run apart!","Притяжение: разбежаться!"},{40823,"S","Silence","Немота"}},
	[608] = {{41455,"C","Malande heals: interrupt","Маланда лечит: сбить"},{41482,"M","Blizzard: step out!","Снежная буря: выйти!"},{41481,"M","Flamestrike: step out!","Огненный столб: выйти!"},{41476,"S","Veras has vanished","Верас исчез"}},
	[609] = {{41032,"C","Shear: shield!","Срез: щит!"},{39908,"S","Eye Blast: away from the beam","Взрыв глаз: прочь от луча"},{40585,"S","Barrage: heal %targetName","Темный обстрел: лечить, %targetName"},
		{40932,"M","Agonizing Flames on you","Мучительное пламя на вас"},{41917,"M","Shadowfiend: away from the others!","Демон Тени: отбежать от всех!"},{41914,"M","Shadowfiend: away from the others!","Демон Тени: отбежать от всех!"}},
	-- Zul'Aman
	[779] = {{42402,"S","Surge: %targetName","Рывок: %targetName"},{42398,"S","Roar: silence","Рев: немота"}},
	[778] = {{43648,"S","Storm: everyone to %targetName!","Буря: все к %targetName!"}},
	[780] = {{43098,"S","Bombs: find a free place","Бомбы: встать на свободное место"},{43144,"C","All eggs hatch","Вылупляются все яйца"},{43140,"C","Flame Breath","Огненное дыхание"}},
	[781] = {{43302,"C","Totem: kill it at once","Тотем: сразу убить"}},
	[782] = {{43383,"S","Spirit Bolts: mass healing","Стрелы духов: массовое лечение"},{43451,"C","Holy Light: interrupt","Свет небес: сбить"},{43548,"C","Healing Wave: interrupt","Волна исцеления: сбить"}},
	[783] = {{43093,"S","Throw: heal %targetName to full","Бросок: вылечить полностью, %targetName"},{43095,"S","Paralysis: dispel","Паралич: рассеять"},{43150,"S","Claw Rage: heal %targetName","Ярость когтей: лечить, %targetName"}},
	-- Sunwell Plateau
	[724] = {{45032,"M","The curse is on you","Проклятие на вас"},{44869,"S","Portal: the next group","Портал: следующая группа"}},
	[725] = {{46394,"M","Burn: run out!","Ожог: отбежать!"},{45185,"S","Stomp: change tanks","Топот: смена танка"}},
	[726] = {{45855,"C","Gas Nova: mass dispel","Газовая звезда: массовое рассеивание"},{45661,"S","Encapsulate: away from %targetName","Заключение: прочь от %targetName"}},
	[727] = {{45342,"M","Conflagration: run out!","Воспламенение: отбежать!"},{45329,"C","Shadow Nova","Кольцо тьмы"}},
	[728] = {{45996,"C","Darkness: melee back","Тьма: ближний бой отойти"},{45988,"S","Void Sentinel: a tank","Часовой Бездны: танк"},{46282,"S","Black hole: run away","Черная дыра: убегать"}},
	[729] = {{46605,"C","Darkness: under the shield!","Тьма: под щит!"},{45641,"M","Fire Bloom: away from the others!","Огненный цветок: отойти от всех!"},{45892,"S","Reflections: kill","Отражения: убить"}},
}
local EVENT = {C = "SPELL_CAST_START",S = "SPELL_CAST_SUCCESS",M = "SPELL_AURA_APPLIED"}
local SOUND = "Interface\\AddOns\\MoonwellTools\\MoonwellRaidTools\\media\\Sounds\\bam.ogg"

-- the uid is the same for everyone: a set sent to the raid does not double the own one
local function UID(boss,n)
	return "preset-"..boss.."-"..n
end
local function Make(boss,n)
	local line = SETS[boss][n]
	local spell,when,text = line[1],line[2],RU and line[4] or line[3]
	local me = when == "M"
	local data = {
		uid = UID(boss,n),
		name = text:gsub(",? ?%%targetName",""),
		msg = "{spell:"..spell.."} "..text,
		msgSize = me and 2 or nil,
		sound = me and SOUND or nil,
		bossID = boss,
		dur = me and 4 or 3,
		countdown = when == "C" or nil,
		triggers = {{event = 1,eventCLEU = EVENT[when],spellID = spell,targetUnit = me and "player" or nil}},
		players = {},
		allPlayers = true,
	}
	return data
end

MRT243.PresetSets = SETS
function module:PresetHas(boss)
	for n=1,#SETS[boss] do
		if module:RemGet(UID(boss,n)) then
			return true
		end
	end
	return false
end
function module:PresetSet(boss,on)
	for n=1,#SETS[boss] do
		local uid = UID(boss,n)
		if on then
			if not module:RemGet(uid) then		-- what the player has changed stays
				local data = Make(boss,n)
				data.updatedName = ExRT.SDB.charName
				data.updatedTime = time()
				module:RemAdd(uid,data)
			end
		elseif module:RemGet(uid) then
			module:RemRem(uid)
		end
	end
end

function module:PresetWindow()
	local window = self.presetWindow
	if window then
		window:SetShown(not window:IsShown())
		return
	end
	window = ELib:Popup(RU and "Готовые напоминания" or "Ready reminders"):Size(640,590)
	ELib:Border(window,1,.4,.4,.4,.9)
	self.presetWindow = window
	ELib:Text(window,RU and "Отметьте босса, и его набор появится в списке напоминаний. Щелчок по названию рейда отмечает всех его боссов." or
		"Tick a boss and his set appears in the list of the reminders. A click on the name of a raid ticks all its bosses.",11):Size(610,30):Point("TOPLEFT",15,-25):Top():Color()

	local checks = {}
	local function Changed()
		for boss,check in pairs(checks) do
			check:SetChecked(module:PresetHas(boss))
		end
		module.options:Update()
		module:ReloadAll()
	end
	local column,row = 0,0
	for _,raid in ipairs(MRT243.RaidList()) do
		local bosses = {}
		for i=2,#raid do
			if SETS[ raid[i] ] then
				bosses[#bosses + 1] = raid[i]
			end
		end
		if row > 0 and row + #bosses + 1 > 25 then
			column,row = column + 1,0
		end
		local function Place(frame,dx)
			frame:Point("TOPLEFT",15 + column * 208 + dx,-60 - row * 20)
			row = row + 1
		end
		Place(ELib:Button(window,raid[1]):Size(190,18):OnClick(function()
			local all = true
			for _,boss in ipairs(bosses) do
				all = all and module:PresetHas(boss)
			end
			for _,boss in ipairs(bosses) do
				module:PresetSet(boss,not all)
			end
			Changed()
		end),0)
		for _,boss in ipairs(bosses) do
			local lines = {}
			for _,line in ipairs(SETS[boss]) do
				lines[#lines + 1] = "- "..(RU and line[4] or line[3]):gsub("%%targetName",RU and "(имя)" or "(name)")
			end
			local check = ELib:Check(window,L.bossName[boss],module:PresetHas(boss)):Tooltip(table.concat(lines,"\n")):OnClick(function(check)
				module:PresetSet(boss,check:GetChecked())
				Changed()
			end)
			checks[boss] = check
			Place(check,5)
		end
		row = row + .5
	end
	window:SetScript("OnShow",function()
		for boss,check in pairs(checks) do
			check:SetChecked(module:PresetHas(boss))
		end
	end)
	window:NewPoint("CENTER",UIParent,0,0)
	window:Show()
end
