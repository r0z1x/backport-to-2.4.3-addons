------------------------------
--      Are you local?      --
------------------------------

local bboss = LibStub("LibBabble-Boss-3.0")
local bzone = LibStub("LibBabble-Zone-3.0")

local BZ = bzone:GetUnstrictLookupTable()
local BB = bboss:GetUnstrictLookupTable()
local BBR = bboss:GetReverseLookupTable()

-- Set two globals to make it easier on the boss modules.
_G.BZ = bzone:GetLookupTable()
_G.BB = bboss:GetLookupTable()

local L = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncer")

local customBossOptions = {}

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function() return {
	["%s mod enabled"] = true,
	["%s has been defeated"] = true,     -- "<boss> has been defeated"
	["%s have been defeated"] = true,    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = true,
	["Debug disabled."] = true,

	-- AceConsole strings
	["Bosses"] = true,
	["Options for bosses in %s."] = true, -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = true,     -- "Options for <boss> (<revision>)"
	["Plugins"] = true,
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = true,
	["Extras"] = true,
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = true,
	["Active"] = true,
	["Activate or deactivate this module."] = true,
	["Reboot"] = true,
	["Reboot this module."] = true,
	["Debugging"] = true,
	["Show debug messages."] = true,
	["Options"] = true,

	bosskill = "Boss death",
	bosskill_desc = "Announce when the boss has been defeated.",
	enrage = "Enrage",
	enrage_desc = "Warn when the boss enters an enraged state.",
	berserk = "Berserk",
	berserk_desc = "Warn when the boss goes Berserk.",

	["Load"] = true,
	["Load All"] = true,
	["Load all %s modules."] = true,
} end)

L:RegisterTranslations("frFR", function() return {
	["%s mod enabled"] = "Module %s activé",
	["%s has been defeated"] = "%s a été vaincu(e)",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s ont été vaincu(e)s",    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = "Déboguage activé, sortie dirigée vers %s.",
	["Debug disabled."] = "Déboguage désactivé.",

	-- AceConsole strings
	["Bosses"] = "Boss",
	["Options for bosses in %s."] = "Options concernant les boss dans %s.", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "Options concernant %s (r%d).",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "Plugins",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "Les plugins s'occupent des composants centraux de MoonwellRaidAnnouncer - comme l'affichage des messages, les barres temporelles, ainsi que d'autres composants essentiels.",
	["Extras"] = "Extras",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "Les extras sont des plugins tiers et incorporés dont MoonwellRaidAnnouncer peut se passer pour fonctionner correctement.",
	["Active"] = "Actif",
	["Activate or deactivate this module."] = "Active ou désactive ce module.",
	["Reboot"] = "Redémarrer",
	["Reboot this module."] = "Redémarre ce module.",
	["Debugging"] = "Déboguage",
	["Show debug messages."] = "Affiche les messages de déboguage.",
	["Options"] = "Options",

	bosskill = "Défaite du boss",
	bosskill_desc = "Prévient quand le boss est vaincu.",
	enrage = "Enrager",
	enrage_desc = "Prévient quand le boss devient enragé.",
	berserk = "Berserk",
	berserk_desc = "Prévient quand le boss passe en berserk.",

	["Load"] = "Charger",
	["Load All"] = "Tout charger",
	["Load all %s modules."] = "Charge tous les modules \"%s\".",
} end)

L:RegisterTranslations("deDE", function() return {
	["%s mod enabled"] = "%s Modul aktiviert",
	["%s has been defeated"] = "%s wurde besiegt",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s wurden besiegt",    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = "Debuggen aktiviert, Ausgabe umgeleitet zu %s.",
	["Debug disabled."] = "DEbuggen Deaktiviert.",

	-- AceConsole strings
	["Bosses"] = "Bosse",
	["Options for bosses in %s."] = "Optionen für Bosse in %s.", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "Optionen für %s (r%d).",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "Plugins",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "Plugins stellen die Grundfunktionen von MoonwellRaidAnnouncer zur verfügung -  wie das Anzeigen von Nachrichten, Zeitbalken, und weiteren benötigten Funktionen.",
	["Extras"] = "Extras",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "Extras sind Externe Plugin Addons und eingebaute zusätzliche Plugins ohne die MoonwellRaidAnnouncer auch korrekt funktioniert.",
	["Active"] = "Aktivieren",
	["Activate or deactivate this module."] = "Aktiviert oder deaktiviert dieses Modul.",
	["Reboot"] = "Neustarten",
	["Reboot this module."] = "Startet dieses Modul neu.",
	["Debugging"] = "Debugging",
	["Show debug messages."] = "Zeige Debug Nachrichten.",
	["Options"] = "Optionen",

	bosskill = "Boss besiegt",
	bosskill_desc = "Melde, wenn ein Boss besiegt wurde.",
	enrage = "Wutanfall",
	enrage_desc = "Melde, wenn ein Boss in einen Wutanfall Status geht.",
	berserk = "Berserker",
	berserk_desc = "Melde, wenn ein Boss in den Berserker Status geht.",

	["Load"] = "Laden",
	["Load All"] = "Alle Laden",
	["Load all %s modules."] = "Alle %s Module laden.",
} end)

L:RegisterTranslations("koKR", function() return {
	["%s mod enabled"] = "%s 모듈 시작",
	["%s has been defeated"] = "%s 물리침",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s 물리침",    -- "<bosses> have been defeated"
	
	["Debug enabled, output routed to %s."] = "디버그 사용, %s에 루트를 출력합니다.",
	["Debug disabled."] = "디버그 사용안함.",

	-- AceConsole strings
	["Bosses"] = "보스",
	["Options for bosses in %s."] = "%s에 보스들을 위한 설정입니다.", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "%s에 대한 설정입니다 (r%d).",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "플러그인",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "MoonwellRaidAnnouncer의 주요 기능을 다루는 플러그인 입니다. - 메세지 및 타이머 바 표시 기능, 기타 주요 기능 등.",
	["Extras"] = "기타",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "기타의 것은 MoonwellRaidAnnouncer가 제대로 작용할 서드파티와 플러그 접속식을 함께 포함합니다.",
	["Active"] = "활성화",
	["Activate or deactivate this module."] = "해당 모듈을 활성화하거나 비활성화합니다.",
	["Reboot"] = "재시작",
	["Reboot this module."] = "해당 모듈을 재시작합니다.",
	["Debugging"] = "디버깅",
	["Show debug messages."] = "디버그 메세지를 표시합니다.",
	["Options"] = "설정",

	bosskill = "보스 사망",
	bosskill_desc = "보스를 물리쳤을 때 알림니다.",
	enrage = "격노",
	enrage_desc = "보스가 격노 상태로 변경 시 경고합니다.",
	berserk = "광폭화",
	berserk_desc = "보스가 언제 광폭화가 되는지 경고합니다.",

	["Load"] = "불러오기",
	["Load All"] = "모두 불러오기",
	["Load all %s modules."] = "모든 %s 모듈들을 불러옵니다.",
} end)

L:RegisterTranslations("zhCN", function() return {
	["%s mod enabled"] = "%s 模块已启用。",
	["%s has been defeated"] = "%s 被击败了！",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s 被击败了！",    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = "调试功能启用，输出到%s。",
	["Debug disabled."] = "调试禁用。",

	-- AceConsole strings
	["Bosses"] = "首领模块",
	["Options for bosses in %s."] = "%s首领模块设置。", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "%s首领模块版本（r%d）。",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "综合设置",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "他们是 MoonwellRaidAnnouncer 最关键的核心 - 比如信息显示，记时条以及其他必要的功能。",
	["Extras"] = "附加功能",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "附加功能是第三方插件，是 MoonwellRaidAnnouncer 功能的一个增强。",
	["Active"] = "激活",
	["Activate or deactivate this module."] = "激活或关闭此模块。",
	["Reboot"] = "重置",
	["Reboot this module."] = "重置此模块。",
	["Debugging"] = "调试",
	["Show debug messages."] = "显示调试信息。",
	["Options"] = "设置",

	bosskill = "首领死亡",
	bosskill_desc = "首领被击杀时显示提示信息。",
	enrage = "狂暴",
	enrage_desc = "首领进入狂暴状态时发出警报。",
	berserk = "无敌",
	berserk_desc = "当首领进入无敌状态时发出警报。",

	["Load"] = "加载",
	["Load All"] = "加载所有",
	["Load all %s modules."] = "加载所有%s模块。",
} end)

L:RegisterTranslations("zhTW", function() return {
	["%s mod enabled"] = "%s模組已啟用",
	["%s has been defeated"] = "%s被擊敗了",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s被擊敗了",    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = "啟用除錯模式，輸出到%s",
	["Debug disabled."] = "關閉除錯模式",

	-- AceConsole strings
	["Bosses"] = "首領模組",
	["Options for bosses in %s."] = "%s首領模組選項", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "%s模組選項 版本(r%d)",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "插件",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "插件是 MoonwellRaidAnnouncer 的核心功能 - 如訊息顯示、計時條以及其他必要的功能",
	["Extras"] = "附加功能",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "附加功能是第三方插件，增強 MoonwellRaidAnnouncer 的功能",
	["Active"] = "啟動",
	["Activate or deactivate this module."] = "開啟或關閉此模組",
	["Reboot"] = "重啟",
	["Reboot this module."] = "重啟此模組",
	["Debugging"] = "除錯",
	["Show debug messages."] = "顯示除錯訊息",
	["Options"] = "選項",

	bosskill = "首領死亡",
	bosskill_desc = "首領被擊敗時發出提示",
	enrage = "狂怒",
	enrage_desc = "當首領狂怒時發出警報",
	berserk = "狂暴",
	berserk_desc = "當首領狂暴時發出警報",

	["Load"] = "載入",
	["Load All"] = "載入全部",
	["Load all %s modules."] = "載入全部%s模組",
} end)

L:RegisterTranslations("esES", function() return {
	["%s mod enabled"] = "Módulo %s activado",
	["%s has been defeated"] = "%s ha sido derrotado",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s han sido derrotados",    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = "Depuración activa, salida redirigida a %s.",
	["Debug disabled."] = "Depuración desactivada.",

	-- AceConsole strings
	["Bosses"] = "Jefes",
	["Options for bosses in %s."] = "Opciones para jefes de %s.", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "Opciones para %s (r%d).",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "Plugins",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "Los plugins administran las características de MoonwellRaidAnnouncer sobre cómo mostrar mensajes, barras de tiempo y otras características esenciales.",
	["Extras"] = "Extras",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "Extras son utilidades y plugins de terceros. MoonwellRaidAnnouncer puede funcionar con o sin ellos.",
	["Active"] = "Activo",
	["Activate or deactivate this module."] = "Activa o desactiva este módulo.",
	["Reboot"] = "Reiniciar",
	["Reboot this module."] = "Reiniciar el módulo.",
	["Debugging"] = "Depuración",
	["Show debug messages."] = "Mostrar mensajes de depuración.",
	["Options"] = "Opciones",

	bosskill = "Derrota del jefe",
	bosskill_desc = "Avisa cuando el jefe ha sido derrotado.",
	enrage = "Enfurecer (Enrage)",
	enrage_desc = "Avisa cuando el jefe entra en un estado enfurecido.",
	berserk = "Rabia (Berserk)",
	berserk_desc = "Avisa cuando el jefe entra en un estado rabioso.",

	["Load"] = "Cargar",
	["Load All"] = "Cargar todo",
	["Load all %s modules."] = "Cargar todos los módulos de %s.",
} end)

-- Translated by wow.playhard.ru translators
L:RegisterTranslations("ruRU", function() return {
	["%s mod enabled"] = "%s модуль включен",
	["%s has been defeated"] = "%s был побежден",     -- "<boss> has been defeated"
	["%s have been defeated"] = "%s были побеждены",    -- "<bosses> have been defeated"

	["Debug enabled, output routed to %s."] = "Отладка включена, вывод сообщений перемещен в %s.",
	["Debug disabled."] = "Отладка отключена.",

	-- AceConsole strings
	["Bosses"] = "Боссы",
	["Options for bosses in %s."] = "Опции для боссов в %s.", -- "Options for bosses in <zone>"
	["Options for %s (r%d)."] = "Опции для %s (r%d).",     -- "Options for <boss> (<revision>)"
	["Plugins"] = "Плагины",
	["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."] = "Плагины это основная особенность MoonwellRaidAnnouncerf - они показывают сообщения, время на барах, и другие важные особенности на боссах.",
	["Extras"] = "Дополнение",
	["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."] = "Дополнительные настройки для рейдов без которых  MoonwellRaidAnnouncer не будет должным образом работать",
	["Active"] = "Активен",
	["Activate or deactivate this module."] = "Активация или деактивация модуля",
	["Reboot"] = "Перезагрузка",
	["Reboot this module."] = "Перезагрузка данного модуля",
	["Debugging"] = "Отладка",
	["Show debug messages."] = "Показывает сообщения отладки",
	["Options"] = "Опции",

	bosskill = "Смерть босса",
	bosskill_desc = "Объявляет что босс побежден.",
	enrage = "Исступление",
	enrage_desc = "Предупреждает когда босс входит в состояние Исступления.",
	berserk = "Берсерк",
	berserk_desc = "Предупреждет когда Босс входит в состояние Берсерк.",

	["Load"] = "Загрузить",
	["Load All"] = "Загрузить все",
	["Load all %s modules."] = "Загружает все %s модули.",
} end)

---------------------------------
--      Addon Declaration      --
---------------------------------

MoonwellRaidAnnouncer = AceLibrary("AceAddon-2.0"):new(
	"AceEvent-2.0",
	"AceDebug-2.0",
	"AceModuleCore-2.0",
	"AceConsole-2.0",
	"AceDB-2.0"
)
MoonwellRaidAnnouncer.revision = tonumber(("$Revision: 4745 $"):sub(12, -3))
local MoonwellRaidAnnouncer = MoonwellRaidAnnouncer

MoonwellRaidAnnouncer:SetModuleMixins("AceEvent-2.0")

local options = {
	type = "group",
	handler = MoonwellRaidAnnouncer,
	-- No loose (non-group) entries at the root: in Waterfall's SECTIONS tree a
	-- root that holds any plain option/header spawns an extra top-level container
	-- node (the stray "Moonwell Tools"/addon tab). Keeping only "group" children
	-- here means the content groups render directly as the top-level sections.
	args = {
		[L["Plugins"]] = {
			type = "group",
			name = L["Plugins"],
			desc = L["Plugins handle the core features of MoonwellRaidAnnouncer - like displaying messages, timer bars, and other essential features."],
			args = {},
			disabled = "~IsActive",
			order = 202,
		},
		[L["Extras"]] = {
			type = "group",
			name = L["Extras"],
			desc = L["Extras are 3rd party and bundled plugins that MoonwellRaidAnnouncer will function properly without."],
			args = {},
			disabled = "~IsActive",
			order = 203,
		},
	},
}

MoonwellRaidAnnouncer.cmdtable = options

------------------------------
--      Initialization      --
------------------------------

function MoonwellRaidAnnouncer:OnInitialize()
	self:RegisterDB("MoonwellRaidAnnouncerDB")

	self:RegisterChatCommand("/mwra", "/moonwellraidannouncer", options, "MOONWELLRAIDANNOUNCER")

	if not self.version then self.version = GetAddOnMetadata("MoonwellRaidAnnouncer", "Version") end
	self.version = (self.version or "2.0") .. " |cffff8888r" .. self.revision .. "|r"

	self:RegisterBossOption("bosskill", L["bosskill"], L["bosskill_desc"])
	self:RegisterBossOption("enrage", L["enrage"], L["enrage_desc"])
	self:RegisterBossOption("berserk", L["berserk"], L["berserk_desc"])
end

function MoonwellRaidAnnouncer:OnEnable(first)
	-- We only really enable ourselves if we are told to do so by MoonwellRaidAnnouncerLoD.
	if not first then
		-- Real activation: remember the user wants it on, persisted so the LoD's
		-- zone-change handler won't re-enable something the user turned off.
		if self.db and self.db.account then self.db.account.enabled = true end

		-- this will trigger the LoadWithCore to load
		self:TriggerEvent("MoonwellRaidAnnouncer_CoreEnabled")

		-- Enable every module, boss modules included: bosses are always active
		-- (server-driven, so they never need to wait to "see" the boss first).
		for name, module in self:IterateModules() do
			self:ToggleModuleActive(module, true)
		end

		self:RegisterEvent("MoonwellRaidAnnouncer_TargetSeen")
		self:RegisterEvent("MoonwellRaidAnnouncer_RebootModule")
		self:RegisterEvent("MoonwellRaidAnnouncer_RecvSync")
	else
		-- First load starts in standby by design; flag it so OnDisable doesn't record
		-- this internal transition as a user-initiated disable.
		self._raInitStandby = true
		self:ToggleActive(false)
		self._raInitStandby = nil
	end
end

function MoonwellRaidAnnouncer:OnDisable()
	-- Persist an explicit user disable (but not the load-time standby transition),
	-- so it survives a relog instead of the LoD zone-change handler re-enabling it.
	if self.db and self.db.account and not self._raInitStandby then
		self.db.account.enabled = false
	end

	-- Disable all modules
	for name, module in self:IterateModules() do
		self:ToggleModuleActive(module, false)
	end

	self:TriggerEvent("MoonwellRaidAnnouncer_CoreDisabled")
end

function MoonwellRaidAnnouncer:OnDebugEnable() self:ToggleModuleDebugging(true) end
function MoonwellRaidAnnouncer:OnDebugDisable() self:ToggleModuleDebugging(false) end

-------------------------------
--      API                  --
-------------------------------

function MoonwellRaidAnnouncer:ToggleModuleDebugging(enable)
	local frame = self.debugFrame or ChatFrame5
	if enable then
		self:Print(L["Debug enabled, output routed to %s."]:format(frame:GetName()))
	else
		self:Print(L["Debug disabled."])
	end
	for name, module in self:IterateModules() do
		if type(module.SetDebugging) == "function" then
			module:SetDebugging( enable )
			module.debugFrame = frame
		end
	end
end

function MoonwellRaidAnnouncer:RegisterBossOption(key, name, desc, func)
	if customBossOptions[key] then
		error("The custom boss option %q has already been registered."):format(key)
	end
	customBossOptions[key] = { name, desc, func }
end

-------------------------------
--      Module Handling      --
-------------------------------

do
	local active = {
		type = "toggle",
		name = L["Active"],
		order = 1,
		desc = L["Activate or deactivate this module."],
	}
	local headerSpacer = {
		type = "header",
		order = 50,
		name = " ",
	}

	-- The options menu nests one level: <group> -> zone -> boss. This maps each
	-- zone (module.zonename) to its parent group (content tier, dungeon hub, or
	-- the vanilla buckets). A zone not listed stays a top-level entry.
	local GROUP_OF = {
		-- TBC raids, by content tier
		["Karazhan"]                  = "Tier 4",
		["Gruul's Lair"]              = "Tier 4",
		["Magtheridon's Lair"]        = "Tier 4",
		["Serpentshrine Cavern"]      = "Tier 5",
		["The Eye"]                   = "Tier 5",
		-- Zul'Aman is a standalone raid, not part of the T5 (SSC/TK) cluster, so
		-- it is intentionally left ungrouped to sit as its own top-level entry.
		["Hyjal Summit"]              = "Tier 6",
		["Black Temple"]              = "Tier 6",
		["Sunwell Plateau"]           = "Tier 6",

		-- TBC dungeons, by hub
		["Hellfire Ramparts"]         = "Hellfire Citadel",
		["The Blood Furnace"]         = "Hellfire Citadel",
		["The Shattered Halls"]       = "Hellfire Citadel",
		["The Slave Pens"]            = "Coilfang Reservoir",
		["The Underbog"]              = "Coilfang Reservoir",
		["The Steamvault"]            = "Coilfang Reservoir",
		["Mana-Tombs"]                = "Auchindoun",
		["Auchenai Crypts"]           = "Auchindoun",
		["Sethekk Halls"]             = "Auchindoun",
		["Shadow Labyrinth"]          = "Auchindoun",
		["The Mechanar"]              = "Tempest Keep",
		["The Botanica"]              = "Tempest Keep",
		["The Arcatraz"]              = "Tempest Keep",
		["Old Hillsbrad Foothills"]   = "Caverns of Time",
		["The Black Morass"]          = "Caverns of Time",

		-- Magisters' Terrace is a standalone TBC dungeon (no hub); it hangs
		-- directly under the TBC Dungeons bucket as its own location button.
		["Magisters' Terrace"]        = "The Burning Crusade Dungeons",

		-- TBC world bosses
		["Shadowmoon Valley"]         = "World Bosses TBC",
		["Hellfire Peninsula"]        = "World Bosses TBC",

		-- Vanilla raids
		["Molten Core"]               = "Vanilla Raids",
		["Blackwing Lair"]            = "Vanilla Raids",
		["Ahn'Qiraj"]                 = "Vanilla Raids",
		["Ruins of Ahn'Qiraj"]        = "Vanilla Raids",
		["Zul'Gurub"]                 = "Vanilla Raids",
		["Onyxia's Lair"]             = "Vanilla Raids",
		["Naxxramas"]                 = "Vanilla Raids",

		-- Vanilla dungeons
		["Ragefire Chasm"]            = "Vanilla Dungeons",
		["The Deadmines"]             = "Vanilla Dungeons",
		["Wailing Caverns"]           = "Vanilla Dungeons",
		["Shadowfang Keep"]           = "Vanilla Dungeons",
		["Blackfathom Deeps"]         = "Vanilla Dungeons",
		["The Stockade"]              = "Vanilla Dungeons",
		["Gnomeregan"]                = "Vanilla Dungeons",
		["Razorfen Kraul"]            = "Vanilla Dungeons",
		["Razorfen Downs"]            = "Vanilla Dungeons",
		["Scarlet Monastery"]         = "Vanilla Dungeons",
		["Uldaman"]                   = "Vanilla Dungeons",
		["Zul'Farrak"]                = "Vanilla Dungeons",
		["Maraudon"]                  = "Vanilla Dungeons",
		["The Temple of Atal'Hakkar"] = "Vanilla Dungeons",
		["Lower Blackrock Spire"]     = "Vanilla Dungeons",
		["Upper Blackrock Spire"]     = "Vanilla Dungeons",
		["Blackrock Depths"]          = "Vanilla Dungeons",
		["Scholomance"]               = "Vanilla Dungeons",
		["Stratholme"]                = "Vanilla Dungeons",
		["Dire Maul"]                 = "Vanilla Dungeons",
	}

	-- Some groups are themselves nested one level deeper: the TBC dungeon hubs
	-- (Hellfire Citadel, Coilfang Reservoir, ...) all live under a single "The
	-- Burning Crusade Dungeons" bucket, so the menu reads
	-- <TBC Dungeons> -> <hub/location> -> zone -> boss. A group not listed here
	-- stays a top-level group (the raid tiers and vanilla buckets do).
	local SUPERGROUP_OF = {
		["Hellfire Citadel"]    = "The Burning Crusade Dungeons",
		["Coilfang Reservoir"]  = "The Burning Crusade Dungeons",
		["Auchindoun"]          = "The Burning Crusade Dungeons",
		["Tempest Keep"]        = "The Burning Crusade Dungeons",
		["Caverns of Time"]     = "The Burning Crusade Dungeons",
	}

	-- Explicit ordering for the top-level menu entries (raid tiers, the dungeon
	-- and world-boss buckets, and the standalone Zul'Aman zone). Without this
	-- they'd sort alphabetically; we want content order instead, with Zul'Aman
	-- sitting between Tier 5 and Tier 6 the way it released. Entries not listed
	-- fall back to alphabetical after the ordered ones.
	local TOPLEVEL_ORDER = {
		["World Bosses TBC"]             = 10,
		["The Burning Crusade Dungeons"] = 20,
		["Tier 4"]                       = 30,
		["Tier 5"]                       = 40,
		["Zul'Aman"]                     = 45,
		["Tier 6"]                       = 50,
		["Vanilla Dungeons"]             = 60,
		["Vanilla Raids"]                = 70,
	}

	-- Boss panels otherwise sort alphabetically. For the current-content raids we
	-- order them the way the raid is actually cleared, so the menu reads top-to-
	-- bottom in pull order instead of A-Z. Keyed by boss module name; bosses not
	-- listed keep the default (alphabetical) placement. Numbers are per-zone (each
	-- zone is its own options sub-group), so they may repeat across zones.
	local ENCOUNTER_ORDER = {
		-- Tier 4 -- Karazhan
		["Attumen the Huntsman"] = 1,
		["Moroes"]               = 2,
		["Maiden of Virtue"]     = 3,
		["Opera Event"]          = 4,
		["The Curator"]          = 5,
		["Terestian Illhoof"]    = 6,
		["Shade of Aran"]        = 7,
		["Netherspite"]          = 8,
		["Prince Malchezaar"]    = 9,
		["Nightbane"]            = 10,
		-- Tier 4 -- Gruul's Lair
		["High King Maulgar"]     = 1,
		["Gruul the Dragonkiller"] = 2,
		-- Tier 4 -- Magtheridon's Lair
		["Magtheridon"] = 1,

		-- Tier 5 -- Serpentshrine Cavern
		["Hydross the Unstable"]    = 1,
		["The Lurker Below"]        = 2,
		["Leotheras the Blind"]     = 3,
		["Fathom-Lord Karathress"]  = 4,
		["Morogrim Tidewalker"]     = 5,
		["Lady Vashj"]              = 6,
		-- Tier 5 -- The Eye
		["Al'ar"]                    = 1,
		["Void Reaver"]              = 2,
		["High Astromancer Solarian"] = 3,
		["Kael'thas Sunstrider"]     = 4,

		-- Tier 6 -- Hyjal Summit
		["Rage Winterchill"] = 1,
		["Anetheron"]        = 2,
		["Kaz'rogal"]        = 3,
		["Azgalor"]          = 4,
		["Archimonde"]       = 5,
		-- Tier 6 -- Black Temple
		["High Warlord Naj'entus"] = 1,
		["Supremus"]               = 2,
		["Shade of Akama"]         = 3,
		["Teron Gorefiend"]        = 4,
		["Gurtogg Bloodboil"]      = 5,
		["Reliquary of Souls"]     = 6,
		["Mother Shahraz"]         = 7,
		["The Illidari Council"]   = 8,
		["Illidan Stormrage"]      = 9,
		-- Tier 6 -- Sunwell Plateau
		["Kalecgos"]          = 1,
		["Brutallus"]         = 2,
		["Felmyst"]           = 3,
		["The Eredar Twins"]  = 4,
		["M'uru"]             = 5,
		["Kil'jaeden"]        = 6,

		-- Zul'Aman
		["Akil'zon"]          = 1,
		["Nalorakk"]          = 2,
		["Jan'alai"]          = 3,
		["Halazzi"]           = 4,
		["Hex Lord Malacrass"] = 5,
		["Zul'jin"]           = 6,
	}

	-- Raid zones in clear order within their tier group (and the standalone ZA).
	-- Same scoping rule as above: each tier group is its own sub-menu, so the
	-- numbers restart per tier.
	local ZONE_ORDER = {
		-- Tier 4
		["Karazhan"]             = 1,
		["Gruul's Lair"]         = 2,
		["Magtheridon's Lair"]   = 3,
		-- Tier 5
		["Serpentshrine Cavern"] = 1,
		["The Eye"]              = 2,
		-- Tier 6
		["Hyjal Summit"]         = 1,
		["Black Temple"]         = 2,
		["Sunwell Plateau"]      = 3,
	}

	-- We can't use the AceModuleCore :OnModuleCreated, since the properties on the
	-- module has not been set when it's triggered.
	function MoonwellRaidAnnouncer:RegisterModule(module)
		local name = module.name
		local rev = module.revision
		if type(rev) ~= "number" then
			error(("%q does not have a valid revision field."):format(name))
		end

		if module:IsBossModule() then
			-- Bosses are always active (OnEnable re-asserts this for every module).
			self:ToggleModuleActive(module, true)
			-- Build a FRESH defaults table per module: AceDB:RegisterDefaults stores
			-- the table by reference, so a shared/reused table that we later clear
			-- would silently wipe the registered defaults (every boss's toggle
			-- defaults, including the off-by-default fillers, would be lost and the
			-- ability would show as if enabled). One table per call, never mutated
			-- afterwards.
			local opts = {}
			for i,v in ipairs(module.toggleoptions) do
				if type(v) == "string" then
					opts[v] = true
				elseif type(v) == "table" and v.textinput then
					-- Free-text field (e.g. a manually maintained name list), not a
					-- checkbox: its default is a string, so keep it out of the
					-- blanket "on" pass above.
					opts[v.textinput] = v.default or ""
				elseif type(v) == "table" and v.subgroup and v.options then
					-- Keys nested in a collapsible sub-group default to on too --
					-- except nested free-text fields, which default to their string.
					for _, key in ipairs(v.options) do
						if type(key) == "table" and key.textinput then
							opts[key.textinput] = key.default or ""
						elseif type(key) == "table" and key.button then
							-- An action button holds no state, so it gets no default;
							-- opts[<table>] = true would key the defaults by the table
							-- itself and leak into the registered profile.
						else
							opts[key] = true
						end
					end
				end
			end
			-- Per-toggle default overrides: an ability listed in toggleoptions but
			-- that should ship switched off (e.g. a spammy/internal cast) sets
			-- toggledefaults[key] = false. Applied after the blanket "on" above.
			if type(module.toggledefaults) == "table" then
				for k, val in pairs(module.toggledefaults) do
					opts[k] = val
				end
			end
			self:RegisterDefaults(name, "profile", opts)
			module.db = self:AcquireDBNamespace(name)
		elseif type(module.defaultDB) == "table" then
			self:RegisterDefaults(name, "profile", module.defaultDB)
			module.db = self:AcquireDBNamespace(name)
		end

		-- Set up AceConsole
		if module:IsBossModule() then
			local cons = module.consoleOptions
			local ML = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncer"..name)
			if module.toggleoptions then
				cons = {
					type = "group",
					name = name,
					desc = L["Options for %s (r%d)."]:format(name, rev),
					pass = true,
					get = function(key)
						if key == "active" then
							return self:IsModuleActive(module)
						else
							return module.db.profile[key]
						end
					end,
					set = function(key, value)
						if key == "active" then
							self:ToggleModuleActive(module)
						else
							module.db.profile[key] = value

							-- Invoke any custom boss option function handlers.
							if customBossOptions[key] and type(customBossOptions[key][3]) == "function" then
								customBossOptions[key][3](module)
							end
						end
					end,
					args = {
						active = active,
						reboot = {
							type = "execute",
							name = L["Reboot"],
							order = 2,
							desc = L["Reboot this module."],
							func = "MoonwellRaidAnnouncer_RebootModule",
							passValue = module,
							disabled = "~IsModuleActive",
						},
						headerSpacer = headerSpacer,
					},
				}
				local customBossOptionOrder = -100
				for i, v in ipairs(module.toggleoptions) do
					local x = i + 100
					if type(v) == "table" and v.header then
						-- Labeled section header, e.g. one per mob of a multi-NPC
						-- fight. { header = "<label>" } in toggleoptions.
						cons.args["__hdr"..i] = {
							type = "header",
							order = x,
							name = v.header,
						}
					elseif type(v) == "table" and v.textinput then
						-- Free-text edit box: { textinput = "<key>" } in toggleoptions.
						-- A "text" option with no validate list renders as a plain
						-- textbox in Waterfall, so the player can type an arbitrary
						-- value (e.g. a comma-separated list of names). Name/desc come
						-- from the module locale like any other key.
						local key = v.textinput
						cons.args[key] = {
							type = "text",
							order = x,
							name = ML:HasTranslation(key) and ML[key] or key,
							desc = ML:HasTranslation(key.."_desc") and ML[key.."_desc"] or key,
							usage = ML:HasTranslation(key.."_usage") and ML[key.."_usage"] or "<text>",
						}
					elseif type(v) == "table" and v.button then
						-- Action button: { button = "<key>", func = <function(module)> }
						-- in toggleoptions. Rendered by Waterfall as a clickable button
						-- that calls func with the boss module (e.g. "fill the party
						-- slots from the current raid roster"). Name/desc come from the
						-- module locale like any other key.
						local key = v.button
						local fn = v.func
						cons.args[key] = {
							type = "execute",
							order = x,
							name = ML:HasTranslation(key) and ML[key] or key,
							desc = ML:HasTranslation(key.."_desc") and ML[key.."_desc"] or key,
							func = function() if fn then fn(module) end end,
						}
					elseif type(v) == "table" and v.subgroup then
						-- Collapsible sub-group of toggles (e.g. Malacrass's copied
						-- abilities grouped by class): { subgroup = "<name>",
						-- options = {"<key>", ...} }. Rendered as a "+/-" accordion.
						-- Carries the same pass/get/set as the boss group so the
						-- nested checkboxes read/write the same per-cast profile keys
						-- (Waterfall re-resolves the pass handler at each group level).
						local grp = {
							type = "group",
							order = x,
							name = v.subgroup,
							desc = v.subgroup,
							wfCollapsible = true,
							pass = true,
							get = cons.get,
							set = cons.set,
							args = {},
						}
						for j, key in ipairs(v.options) do
							if type(key) == "table" and key.textinput then
								-- Free-text box nested in the sub-group (e.g. one slot of
								-- the party grid). Same rendering as the top-level case.
								local tk = key.textinput
								grp.args[tk] = {
									type = "text",
									order = j + 100,
									name = ML:HasTranslation(tk) and ML[tk] or tk,
									desc = ML:HasTranslation(tk.."_desc") and ML[tk.."_desc"] or tk,
									usage = ML:HasTranslation(tk.."_usage") and ML[tk.."_usage"] or "<text>",
								}
							elseif type(key) == "table" and key.button then
								-- Action button nested in the sub-group (e.g. "clear this
								-- party"). Same rendering as the top-level button case.
								local bk = key.button
								local bfn = key.func
								grp.args[bk] = {
									type = "execute",
									order = j + 100,
									name = ML:HasTranslation(bk) and ML[bk] or bk,
									desc = ML:HasTranslation(bk.."_desc") and ML[bk.."_desc"] or bk,
									func = function() if bfn then bfn(module) end end,
								}
							else
								local nm, dsc, ord
								if customBossOptions[key] then
									nm = customBossOptions[key][1]
									dsc = customBossOptions[key][2]
									ord = customBossOptionOrder
									customBossOptionOrder = customBossOptionOrder + 1
								else
									nm = ML:HasTranslation(key) and ML[key]
									local dk = key.."_desc"
									dsc = ML:HasTranslation(dk) and ML[dk] or key
									ord = j + 100
								end
								if nm then
									grp.args[key] = {
										type = "toggle",
										order = ord,
										name = nm,
										desc = dsc,
									}
									if ord > 0 and ML:HasTranslation(key.."_validate") then
										grp.args[key].type = "text"
										grp.args[key].validate = ML[key.."_validate"]
									end
								end
							end
						end
						cons.args["__grp"..i] = grp
					elseif type(v) == "number" then
						cons.args[i] = {
							type = "header",
							order = x,
							name = " ",
						}
					elseif type(v) == "string" then
						local optName, optDesc, optOrder
						if customBossOptions[v] then
							optName = customBossOptions[v][1]
							optDesc = customBossOptions[v][2]
							optOrder = customBossOptionOrder
							customBossOptionOrder = customBossOptionOrder + 1
						else
							optName = ML:HasTranslation(v) and ML[v]
							local descKey = v.."_desc" -- String concatenation ftl! Not sure how we can get rid of this.
							optDesc = ML:HasTranslation(descKey) and ML[descKey] or v
							optOrder = x
						end
						if optName then
							cons.args[v] = {
								type = "toggle",
								order = optOrder,
								name = optName,
								desc = optDesc,
							}
							if optOrder > 0 and ML:HasTranslation(v.."_validate") then
								cons.args[v].type = "text"
								cons.args[v].validate = ML[v.."_validate"]
							end
						end
					end
				end
			end

			if cons then
				-- Put the boss in pull order when we know it (else alphabetical).
				cons.order = ENCOUNTER_ORDER[name]
				if module.external then
					options.args[L["Extras"]].args[ML["cmd"]] = cons
				else
					local zone = nil
					if module.otherMenu then
						zone = BZ[module.otherMenu]
					else
						zone = type(module.zonename) == "table" and module.zonename[1] or module.zonename
					end
					-- Nest the zone under its group (tier / dungeon hub / vanilla
					-- bucket); unlisted zones stay top-level.
					local parent = options.args
					local group = GROUP_OF[zone]
					if group then
						-- If this group is itself bucketed (the TBC dungeon hubs
						-- under "The Burning Crusade Dungeons"), create/reuse that
						-- supergroup first and hang the hub group inside it.
						local groupParent = options.args
						local super = SUPERGROUP_OF[group]
						if super then
							if not options.args[super] then
								options.args[super] = {
									type = "group",
									name = super,
									desc = L["Options for bosses in %s."]:format(super),
									args = {},
									order = TOPLEVEL_ORDER[super],
									disabled = "~IsActive",
								}
							end
							groupParent = options.args[super].args
						end
						if not groupParent[group] then
							groupParent[group] = {
								type = "group",
								name = group,
								desc = L["Options for bosses in %s."]:format(group),
								args = {},
								-- Top-level groups (raid tiers, vanilla/world-boss
								-- buckets) get an explicit content order; hub groups
								-- nested inside a supergroup just sort alphabetically.
								order = not super and TOPLEVEL_ORDER[group] or nil,
								disabled = "~IsActive",
							}
						end
						parent = groupParent[group].args
					end
					if not parent[zone] then
						parent[zone] = {
							type = "group",
							name = zone,
							desc = L["Options for bosses in %s."]:format(zone),
							args = {},
							-- ZONE_ORDER positions raid wings inside a tier; a
							-- top-level zone (e.g. Zul'Aman) uses TOPLEVEL_ORDER.
							order = ZONE_ORDER[zone] or TOPLEVEL_ORDER[zone],
							disabled = "~IsActive",
						}
					end
					-- Render each boss as a collapsible accordion entry in the zone
					-- pane (just the name until clicked) instead of dumping every
					-- boss's full option list at once.
					cons.wfCollapsible = true
					parent[zone].args[ML["cmd"]] = cons
				end
			end
		elseif module.consoleOptions then
			if module.external then
				options.args[L["Extras"]].args[module.consoleCmd or name] = module.consoleOptions
			else
				options.args[L["Plugins"]].args[module.consoleCmd or name] = module.consoleOptions
			end
		end

		if type(module.OnRegister) == "function" then
			module:OnRegister()
		end

		self:TriggerEvent("MoonwellRaidAnnouncer_ModuleRegistered", name)
	end
end

function MoonwellRaidAnnouncer:EnableModule(moduleName, noSync)
	local m = self:GetModule(moduleName)
	if m and m:IsBossModule() and not self:IsModuleActive(m) then
		self:ToggleModuleActive(m, true)
		m:Message(L["%s mod enabled"]:format(moduleName or "??"), "Core", true)
		if not noSync then
			local token = m.synctoken or BBR[moduleName] or nil
			if not token then return end
			m:Sync(m.external and "EnableExternal" or "EnableModule", token)
		end
	end
end

function MoonwellRaidAnnouncer:MoonwellRaidAnnouncer_RebootModule(module)
	self:ToggleModuleActive(module, false)
	self:ToggleModuleActive(module, true)
end

function MoonwellRaidAnnouncer:MoonwellRaidAnnouncer_RecvSync(sync, module)
	if not module then return end
	if sync == "EnableModule" or sync == "EnableExternal" then
		local name = BB[module] or module
		if self:HasModule(name) then
			self:EnableModule(name, true)
		end
	elseif (sync == "BWBossDeath" or sync == "BWMultiBossDeath") and self:HasModule(module) then
		local mod = self:GetModule(module)
		if mod.db.profile.bosskill then
			if sync == "BWBossDeath" then
				mod:Message(L["%s has been defeated"]:format(module), "Bosskill", nil, "Victory")
			else
				mod:Message(L["%s have been defeated"]:format(module), "Bosskill", nil, "Victory")
			end
		end
		mod:TriggerEvent("MoonwellRaidAnnouncer_RemoveRaidIcon")
		-- Bosses stay active after a kill (always-active policy); we no longer
		-- deactivate the module here.
	end
end

do
	local function mobIsTrigger(module, name)
		local t = module.enabletrigger
		if type(t) == "string" then return name == t
		elseif type(t) == "table" then
			for i,mob in ipairs(t) do if mob == name then return true end end
		end
	end

	function MoonwellRaidAnnouncer:MoonwellRaidAnnouncer_TargetSeen(mobname, unit)
		for name, module in self:IterateModules() do
			if not self:IsModuleActive(module) and (name == mobname or (module:IsBossModule() and mobIsTrigger(module, mobname)
				and (not module.VerifyEnable or module:VerifyEnable(unit)))) then
				self:EnableModule(name)
			end
		end
	end
end

