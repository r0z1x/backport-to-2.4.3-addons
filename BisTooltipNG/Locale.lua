-- BisTooltipNG — Locale.lua
-- Interface strings in English and Russian. The language is chosen in the
-- options ("auto" follows the client locale) and can be switched from the BiS
-- window; data texts (item, gem and enchant names, rotation guides) stay as
-- they come from the client or the addon data.

local LOCALES = {}

LOCALES.enUS = {
    -- generic
    addon_title = "TBC Best In Slot Tooltip",
    lang_button = "RU",
    lang_tip = "Switch the interface to Russian",
    no_spec = "Spec not detected.",
    no_inspect = "No inspected player.",
    own_bags = "In your bags",
    proc_rate = "~%s proc/min", proc_cd = "CD: %ss", proc_chance = "%s%% chance",
    own_bank = "In your bank (last visit)",
    -- BiS window
    class = "Class", spec = "Spec", phase = "Phase",
    consumables = "Consumables", bis_talents = "BiS Talents",
    stats_cap = "Stats Cap", rotation = "Rotation",
    slot = "Slot", gems_ench = "Gems/Ench", scale = "Scale",
    no_data = "No data for %s %s %s",
    -- tooltip
    spec_name = "Spec name", alt_show_all = "ALT: show all",
    -- stats cap
    st_cap = "Cap", st_current = "Current (you)",
    st_hit_spell = "Spell Hit", st_hit_melee = "Melee Hit", st_hit_ranged = "Ranged Hit",
    st_crit_spell = "Spell Crit", st_crit = "Crit", st_expertise = "Expertise",
    st_defense = "Defense", st_avoidance = "Total Avoidance",
    st_no_cap_heal = "No cap (healing)", st_reduced_tal = "reduced by talents",
    st_specials = "specials", st_auto_dw = "auto (DW)", st_dodge = "dodge",
    st_anticrit = "anti-crit (boss)", st_anticrush = "anti-crush", st_resi = "+ resilience",
    st_racial = "racial",
    -- consumables
    c_title = "BiS Consumables",
    c_best_food = "Best Food", c_alt_food = "Alternative Food",
    c_best_flask = "Best Flask/Elixirs", c_alt_flask = "Alternative Flask",
    c_best_potion = "Best Potion", c_alt_potion = "Alternative Potion",
    c_scrolls = "Scrolls", c_scrolls_pet = "Scrolls (you + pet)",
    c_main_hand = "Main Hand", c_off_hand = "Off Hand",
    c_weapon_oil = "Weapon Oil", c_mana_runes = "Mana Runes", c_vs_demons = "Against Demons",
    c_shaman_totem = "Shaman totem", c_shaman_imbue = "Shaman weapon imbue",
    c_in_bags = "In bags: %d",
    c_no_data = "No consumables for %s %s",
    -- rotation
    r_title = "Rotation — %s %s", r_priority = "Rotation (Priority List)", r_aoe = "AoE",
    r_no_data = "No rotation for %s %s",
    -- talents
    t_title = "BiS Talents — %s %s", t_build = "Build %d / %d",
    t_not_required = "Not required in this build", t_points = "BiS Points: %d / %d",
    t_prev = "< Previous", t_next = "Next >",
    t_no_class = "No data for %s", t_no_build = "No BiS build for %s %s",
    -- inspect
    bis_list = "BiS List",
    -- minimap / options
    mm_left = "|cffffff00Left click|r BiS window", mm_right = "|cffffff00Right click|r Options",
    o_tooltip = "Tooltip", o_hl_phase = "Highlight active phase in tooltip",
    o_tooltip_specs = "Show classes, specs and ranks in item tooltips",
    o_phase = "Phase to highlight", o_highlight = "Highlight",
    o_auto = "Auto-detect my class/spec", o_manual = "Spec to highlight manually",
    o_filters = "Spec filters", o_visible = "Specs visible in tooltips",
    o_language = "Language", o_lang_auto = "Auto (client)",
    -- slots
    slot_head = "Head", slot_neck = "Neck", slot_shoulder = "Shoulder", slot_back = "Back",
    slot_chest = "Chest", slot_wrist = "Wrist", slot_hands = "Hands", slot_waist = "Waist",
    slot_legs = "Legs", slot_feet = "Feet", ["slot_finger 1"] = "Ring 1", ["slot_finger 2"] = "Ring 2",
    ["slot_trinket 1"] = "Trinket 1", ["slot_trinket 2"] = "Trinket 2",
    slot_weapon = "Weapon", ["slot_off hand"] = "Off Hand", ["slot_main hand"] = "Main Hand",
    slot_relic = "Relic", slot_idol = "Idol", slot_libram = "Libram", slot_totem = "Totem",
    slot_ranged = "Ranged", slot_ammo = "Ammo", slot_finger = "Ring", slot_trinket = "Trinket",
    ["slot_18 Slot Ammo Pouch"] = "Ammo Pouch", ["slot_18 Slot Quiver"] = "Quiver",
}

LOCALES.ruRU = {
    addon_title = "TBC Best In Slot Tooltip",
    lang_button = "EN",
    lang_tip = "Переключить интерфейс на английский",
    no_spec = "Спек не определён.",
    no_inspect = "Нет осматриваемого игрока.",
    own_bags = "Лежит в ваших сумках",
    proc_rate = "~%s прока/мин", proc_cd = "КД: %s с", proc_chance = "шанс %s%%",
    own_bank = "Лежит в вашем банке (последнее посещение)",
    class = "Класс", spec = "Спек", phase = "Фаза",
    consumables = "Расходники", bis_talents = "BiS таланты",
    stats_cap = "Капы статов", rotation = "Ротация",
    slot = "Слот", gems_ench = "Камни/Чары", scale = "Масштаб",
    no_data = "Нет данных для %s %s %s",
    spec_name = "Спек", alt_show_all = "ALT: показать все",
    st_cap = "Кап", st_current = "Сейчас (вы)",
    st_hit_spell = "Меткость заклинаний", st_hit_melee = "Меткость (ближний бой)", st_hit_ranged = "Меткость (дальний бой)",
    st_crit_spell = "Крит заклинаний", st_crit = "Крит", st_expertise = "Мастерство",
    st_defense = "Защита", st_avoidance = "Общее избегание",
    st_no_cap_heal = "Нет капа (лечение)", st_reduced_tal = "меньше с талантами",
    st_specials = "спецудары", st_auto_dw = "автоатака (2 оружия)", st_dodge = "уклонение",
    st_anticrit = "без критов (босс)", st_anticrush = "без сокрушающих", st_resi = "+ устойчивость",
    st_racial = "расовый",
    c_title = "BiS расходники",
    c_best_food = "Лучшая еда", c_alt_food = "Альтернативная еда",
    c_best_flask = "Лучшая фляга/эликсиры", c_alt_flask = "Альтернативная фляга",
    c_best_potion = "Лучшее зелье", c_alt_potion = "Альтернативное зелье",
    c_scrolls = "Свитки", c_scrolls_pet = "Свитки (вы + питомец)",
    c_main_hand = "Правая рука", c_off_hand = "Левая рука",
    c_weapon_oil = "Масло для оружия", c_mana_runes = "Руны маны", c_vs_demons = "Против демонов",
    c_shaman_totem = "Тотем шамана", c_shaman_imbue = "Наложение шамана на оружие",
    c_in_bags = "В сумках: %d",
    c_no_data = "Нет расходников для %s %s",
    r_title = "Ротация — %s %s", r_priority = "Ротация (приоритеты)", r_aoe = "АоЕ",
    r_no_data = "Нет ротации для %s %s",
    t_title = "BiS таланты — %s %s", t_build = "Билд %d / %d",
    t_not_required = "Не требуется в этом билде", t_points = "Очки BiS: %d / %d",
    t_prev = "< Назад", t_next = "Вперёд >",
    t_no_class = "Нет данных для %s", t_no_build = "Нет BiS билда для %s %s",
    bis_list = "BiS список",
    mm_left = "|cffffff00ЛКМ|r окно BiS", mm_right = "|cffffff00ПКМ|r настройки",
    o_tooltip = "Подсказка", o_hl_phase = "Выделять выбранную фазу в подсказке",
    o_tooltip_specs = "Показывать классы, спеки и ранги в подсказке предмета",
    o_phase = "Выделяемая фаза", o_highlight = "Выделение",
    o_auto = "Определять мой класс/спек автоматически", o_manual = "Спек для выделения вручную",
    o_filters = "Фильтр спеков", o_visible = "Спеки, видимые в подсказках",
    o_language = "Язык", o_lang_auto = "Авто (по клиенту)",
    slot_head = "Голова", slot_neck = "Шея", slot_shoulder = "Плечи", slot_back = "Спина",
    slot_chest = "Грудь", slot_wrist = "Запястья", slot_hands = "Кисти рук", slot_waist = "Пояс",
    slot_legs = "Ноги", slot_feet = "Ступни", ["slot_finger 1"] = "Кольцо 1", ["slot_finger 2"] = "Кольцо 2",
    ["slot_trinket 1"] = "Аксессуар 1", ["slot_trinket 2"] = "Аксессуар 2",
    slot_weapon = "Оружие", ["slot_off hand"] = "Левая рука", ["slot_main hand"] = "Правая рука",
    slot_relic = "Реликвия", slot_idol = "Идол", slot_libram = "Манускрипт", slot_totem = "Тотем",
    slot_ranged = "Дальний бой", slot_ammo = "Боеприпасы", slot_finger = "Кольцо", slot_trinket = "Аксессуар",
    ["slot_18 Slot Ammo Pouch"] = "Подсумок", ["slot_18 Slot Quiver"] = "Колчан",
    -- classes / specs (data keys stay English)
    class_Druid = "Друид", class_Hunter = "Охотник", class_Mage = "Маг", class_Paladin = "Паладин",
    class_Priest = "Жрец", class_Rogue = "Разбойник", class_Shaman = "Шаман",
    class_Warlock = "Чернокнижник", class_Warrior = "Воин",
    spec_Balance = "Баланс", ["spec_Feral DPS"] = "Сила зверя (урон)", ["spec_Feral Tank"] = "Сила зверя (танк)",
    spec_Restoration = "Исцеление", ["spec_Beast Mastery"] = "Повелитель зверей",
    spec_Marksmanship = "Стрельба", spec_Survival = "Выживание",
    spec_Arcane = "Тайная магия", spec_Fire = "Огонь", spec_Frost = "Лёд",
    spec_Holy = "Свет", spec_Protection = "Защита", spec_Retribution = "Воздаяние",
    spec_Discipline = "Послушание", spec_Shadow = "Тьма",
    spec_Assassination = "Ликвидация", spec_Combat = "Бой", spec_Subtlety = "Скрытность",
    spec_Elemental = "Укрощение стихии", spec_Enhancement = "Совершенствование",
    spec_Affliction = "Колдовство", spec_Demonology = "Демонология", spec_Destruction = "Разрушение",
    ["spec_Destruction Fire"] = "Разрушение (огонь)",
    spec_Arms = "Оружие", spec_Fury = "Неистовство",
}

BisTooltipNG.LOCALES = LOCALES

-- Active language: "enUS" or "ruRU" ("auto" setting follows the client).
function BisTooltipNG:GetLanguage()
    local setting = self.db and self.db.global.language or "auto"
    if setting == "enUS" or setting == "ruRU" then return setting end
    return GetLocale() == "ruRU" and "ruRU" or "enUS"
end

-- Localized string; English (then the key itself) as fallback.
function BisTooltipNG:L(key)
    local t = LOCALES[self:GetLanguage()]
    return t[key] or LOCALES.enUS[key] or key
end

-- Display names for data keys (class/spec/slot keys stay English).
function BisTooltipNG:ClassName(cn)
    return cn and (LOCALES[self:GetLanguage()]["class_" .. cn] or cn) or "?"
end

function BisTooltipNG:SpecName(sn)
    return sn and (LOCALES[self:GetLanguage()]["spec_" .. sn] or sn) or "?"
end

function BisTooltipNG:SlotName(slot)
    return self:L("slot_" .. slot)
end

-- Game data in Russian (LocaleData_ruRU.lua) when the language is Russian;
-- the English text otherwise or when no translation exists.
local function ru(category, key)
    if BisTooltipNG:GetLanguage() ~= "ruRU" or not BisTooltipNG_RU or key == nil then return nil end
    local t = BisTooltipNG_RU[category]
    return t and t[key]
end

function BisTooltipNG:TrSource(s) return ru("sources", s) or s end
function BisTooltipNG:TrTree(s) return ru("trees", s) or s end
function BisTooltipNG:TrBuild(s) return ru("builds", s) or s end
function BisTooltipNG:TrRotation(s) return ru("rotation", s) or s end
function BisTooltipNG:TrHeader(s) return ru("headers", s) or s end

function BisTooltipNG:TrTalent(class, name)
    local t = ru("talents", class and class:lower())
    return t and t[name] or name
end

function BisTooltipNG:TrSpell(id, name)
    return ru("spells", id) or ru("spellNames", name) or name
end

function BisTooltipNG:TrItem(id, name)
    return ru("items", id) or name
end

-- Windows register a rebuild callback; switching the language rebuilds the
-- open ones in place so every label is re-read.
local languageListeners = {}
function BisTooltipNG:OnLanguageChanged(fn)
    table.insert(languageListeners, fn)
end

function BisTooltipNG:SetLanguage(lang)
    self.db.global.language = lang
    for _, fn in ipairs(languageListeners) do
        local ok, err = pcall(fn)
        if not ok then geterrorhandler()(err) end
    end
    LibStub("AceConfigRegistry-3.0"):NotifyChange("BiS-Tooltip-NG")
end
