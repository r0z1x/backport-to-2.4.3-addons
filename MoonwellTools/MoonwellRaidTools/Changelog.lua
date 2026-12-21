setfenv(1, MRT243.env) local GlobalAddonName, ExRT = "MRT", MRT243.addon

-- the help of the main page, under the title Options.lua gives it

ExRT.Options.Changelog = ExRT.locale == "ruRU" and [=[
Как открыть
* /rt или /mrt, либо /mw - кнопка «Raid Tools». Слева список разделов.

Заметка (Note)
* Пишите прямо в поле вкладки, иконки ставятся кнопками над полем, «Другие иконки» - спеллы рейда и боссов TBC.
* «Отправить» рассылает заметку рейду, у всех она откроется в окне. Окно закрывается крестиком.
* Черновики слева: сохраните заготовку на каждого босса и отправьте ее перед пуллом.

Визуальная заметка (Visual Note)
* «Выбрать заметку...» - «Готовые раскладки»: схемы расстановки на всех боссов TBC.
* Рисуйте мышью, текст - щелчок по карте и Enter, колесо над текстом меняет его размер.

Напоминания (Reminder)
* «Готовый набор» добавляет предупреждения о способностях боссов всех рейдов TBC.

Кулдауны рейда (Raid cooldowns)
* Показывает важные кулдауны рейда с учетом талантов каждого игрока.
* После убийства босса или вайпа кулдауны сбрасываются, как на сервере.

Группы рейда, кто запулил
* Роли берутся из талантов. «Кто запулил» называет игрока, чей пет, тотем или призыв начал бой.

Мифические рейды
* Мифик делится на три уровня, каждый следующий добавляет аффикс недели:
* +1 - только основной аффикс недели (Укреплённый или Тиранический);
* +2 - основной и аффикс трэша;
* +3 - все три аффикса недели.
* Уровень выбирается у NPC отдельно для каждого рейда, напоминания аддона включаются сами.
]=] or [=[
How to open
* /rt or /mrt, or /mw - the "Raid Tools" button. The sections are listed on the left.

Note
* Write right in the field of the tab, the buttons above it put icons in, "Other icons" holds the spells of the raid and of the TBC bosses.
* "Send" sends the note to the raid, everybody gets it in a window. The cross closes the window.
* Drafts on the left: keep a note for every boss and send it before the pull.

Visual Note
* "Choose a note..." - "Ready layouts": the positions for every TBC boss.
* Draw with the mouse; text - click the map, type, Enter; the wheel over a text changes its size.

Reminder
* "Ready set" adds the warnings of the boss abilities of every TBC raid.

Raid cooldowns
* Shows the important cooldowns of the raid with the talents of every player.
* A boss kill or a wipe brings the cooldowns back, as the server does.

Raid groups, who pulled
* The roles come from the talents. "Who pulled" names the player whose pet, totem or summon began the fight.

Mythic raids
* Mythic has three levels, each adds the next affix of the week:
* +1 - the base affix of the week only (Fortified or Tyrannical);
* +2 - the base and the trash affix;
* +3 - all three affixes of the week.
* The level is chosen at the NPC for every raid apart, the reminders of the addon switch on by themselves.
]=]
