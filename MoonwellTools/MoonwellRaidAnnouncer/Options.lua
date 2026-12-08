
assert(MoonwellRaidAnnouncer, "MoonwellRaidAnnouncer not found!")

------------------------------
--      Are you local?      --
------------------------------

local LC = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncer")
local L = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncerOptions")
local waterfall = AceLibrary:HasInstance("Waterfall-1.0") and AceLibrary("Waterfall-1.0") or nil
local FuBar = AceLibrary("FuBarPlugin-2.0")
local MoonwellRaidAnnouncer = MoonwellRaidAnnouncer

local hint = nil
local _G = getfenv(0)

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function() return {
	["|cff00ff00Module running|r"] = true,
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = true,
	["|cffeda55fClick|r to enable."] = true,
	["|cffeda55fShift-Click|r to open configuration window."] = true,
	["MoonwellRaidAnnouncer is currently disabled."] = true,
	["Active boss modules:"] = true,
	["All running modules have been reset."] = true,
	["All running modules have been disabled."] = true,
	["Menu"] = true,
	["Menu options."] = true,
} end)

L:RegisterTranslations("frFR", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00Module actif|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "|cffeda55fClic|r pour redémarrer les modules actifs. |cffeda55fAlt+Clic|r pour les désactiver. |cffeda55fCtrl-Alt+Clic|r pour désactiver complètement MoonwellRaidAnnouncer.",
	["|cffeda55fClick|r to enable."] = "|cffeda55fClic|r pour activer.",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fShift-Clic|r pour ouvrir la fenêtre de configuration.",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer est actuellement désactivé.",
	["Active boss modules:"] = "Modules de boss actifs :",
	["All running modules have been reset."] = "Tous les modules actifs ont été réinitialisés.",
	["All running modules have been disabled."] = "Tous les modules actifs ont été désactivés.",
	["Menu"] = "Menu",
	["Menu options."] = "Options du menu.",
} end)

L:RegisterTranslations("koKR", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00모듈 실행중|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "|cffeda55f클릭|r : 모두 초기화 |cffeda55f알트-클릭|r 비활성화 |cffeda55f컨트롤-알트-클릭|r : MoonwellRaidAnnouncer 비활성화.",
	["|cffeda55fClick|r to enable."] = "|cffeda55f클릭|r : 모듈 활성화.",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fSHIFT-클릭|r : 환경설정 열기.",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer가 비활성화 되어 있습니다.",
	["Active boss modules:"] = "사용중인 보스 모듈:",
	["All running modules have been reset."] = "모든 실행중인 모듈을 초기화합니다.",
	["All running modules have been disabled."] = "모든 실행중인 모듈을 비활성화 합니다.",
	["Menu"] = "메뉴",
	["Menu options."] = "메뉴 설정.",
} end)

L:RegisterTranslations("zhCN", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00首领模块运行中|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "你可以|cffeda55f点击|r图标重置所有运行中的模块；\n或者|cffeda55fAlt-点击|r可以禁用所有首领模块；\n或者 |cffeda55fCtrl-Alt-点击|r 可以禁用 MoonwellRaidAnnouncer 所有功能。",
	["|cffeda55fClick|r to enable."] = "|cffeda55f点击|r启用。",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fShift-点击|r打开设置面板。",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer 当前已被禁用。",
	["Active boss modules:"] = "激活首领模块：",
	["All running modules have been reset."] = "所有运行中的模块都已重置。",
	["All running modules have been disabled."] = "所有运行中的模块都已禁用。",
	["Menu"] = "目录",
	["Menu options."] = "目录设置。",
} end)

L:RegisterTranslations("zhTW", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00模組運作中|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "|cffeda55f點擊|r圖示重置所有運作中的模組。|cffeda55fAlt+點擊|r圖示關閉所有運作中的模組。|cffeda55fCtrl-Alt+點擊|r圖示關閉 MoonwellRaidAnnouncer。",
	["|cffeda55fClick|r to enable."] = "|cffeda55f點擊|r圖示開啟 MoonwellRaidAnnouncer。",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fShift-點擊|r 開啟設置視窗。",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer 目前關閉。",
	["Active boss modules:"] = "啟動首領模組",
	["All running modules have been reset."] = "所有運行中的模組都已重置。",
	["All running modules have been disabled."] = "所有運行中的模組都已關閉。",
	["Menu"] = "選單",
	["Menu options."] = "選單設置",
} end)

L:RegisterTranslations("deDE", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00Modul aktiv|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "|cffeda55fKlicken|r, um alle laufenden Module zurückzusetzen. |cffeda55fAlt+Klick|r um alle laufenden Module zu beenden. |cffeda55fStrg-Alt+Klick|r um MoonwellRaidAnnouncer komplett zu beenden.",
	["|cffeda55fClick|r to enable."] = "|cffeda55fKlicken|r um zu aktivieren.",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fShift-Klick|r zum öffnen des Konfigurationsfensters.",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer ist gegenwärtig deaktiviert.",
	["Active boss modules:"] = "Aktive Boss Module:",
	["All running modules have been reset."] = "Alle laufenden Module wurden zurückgesetzt.",
	["All running modules have been disabled."] = "Alle laufenden Module wurden beendet.",
	["Menu"] = "Menü",
	["Menu options."] = "Menü-Optionen",
} end)

L:RegisterTranslations("esES", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00Módulo activo|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "|cffeda55fClic|r para reiniciar los módulos activos.|n|cffeda55fAlt+Clic|r para desactivarlos.|n|cffeda55fCtrl-Alt+Clic|r para desactivar por completo MoonwellRaidAnnouncer.|n",
	["|cffeda55fClick|r to enable."] = "|cffeda55fClic|r para activar.",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fShift-Clic|r para abrir la ventana de configuración.",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer está desactivado.",
	["Active boss modules:"] = "Módulos de jefe activos :",
	["All running modules have been reset."] = "Todos los módulos activos han sido reiniciados.",
	["All running modules have been disabled."] = "Todos los módulos activos han sido desactivados.",
	["Menu"] = "Menú",
	["Menu options."] = "Opciones del menú.",
} end)
-- Translated by wow.playhard.ru translators
L:RegisterTranslations("ruRU", function() return {
	["|cff00ff00Module running|r"] = "|cff00ff00Модуль запущен|r",
	["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."] = "|cffeda55fКлик|r чтобы сбросить все запущенные модули. |cffeda55fAlt-Клик|r чтобы отключить их. |cffeda55fCtrl-Alt-Клик|r чтобы отключить MoonwellRaidAnnouncer полностью.",
	["|cffeda55fClick|r to enable."] = "|cffeda55fКлик|r чтобы включить.",
	["|cffeda55fShift-Click|r to open configuration window."] = "|cffeda55fShift-Клик|r чтобы открыть окно настроек.",
	["MoonwellRaidAnnouncer is currently disabled."] = "MoonwellRaidAnnouncer в данный момент отключен",
	["Active boss modules:"] = "Активные модули боссов:",
	["All running modules have been reset."] = "Все запущенные модули сброшены",
	["All running modules have been disabled."] = "Все запущенные модули отключены",
	["Menu"] = "Меню",
	["Menu options."] = "Опции меню",
} end)

----------------------------
--      FuBar Plugin      --
----------------------------

MoonwellRaidAnnouncerOptions = AceLibrary("AceAddon-2.0"):new("AceEvent-2.0", "AceDB-2.0", "FuBarPlugin-2.0")
local MoonwellRaidAnnouncerOptions = MoonwellRaidAnnouncerOptions

-- FuBarPlugin-2.0 derives the addon folder from debugstack() at embed time to
-- build the icon path (and the load-on-demand key). On this 2.4.3 client that
-- detection can come back nil (embedded addon / non-standard stack format), and
-- the first SetIcon(self.hasIcon) then runs format("...%s...", nil) and errors.
-- That error aborts OnInitialize BEFORE waterfall:Register below, so opening the
-- config later dies with "cannot open a waterfall without registering it first".
-- Pin the folder explicitly and hand SetIcon a ready-made path string so it
-- never has to fall back to folderName at all.
MoonwellRaidAnnouncerOptions.folderName = "MoonwellTools"
MoonwellRaidAnnouncerOptions.hasIcon = "Interface\\AddOns\\MoonwellTools\\icon"

-----------------------------
--      Menu Handling      --
-----------------------------

function MoonwellRaidAnnouncerOptions:OnInitialize()
	self:RegisterDB("MoonwellRaidAnnouncerFubarDB")

	hint = L["|cffeda55fClick|r to reset all running modules. |cffeda55fAlt-Click|r to disable them. |cffeda55fCtrl-Alt-Click|r to disable MoonwellRaidAnnouncer completely."]
	if waterfall then
		hint = hint .. " " .. L["|cffeda55fShift-Click|r to open configuration window."]
	end

	self.title = "Moonwell Tools"
	self.hasNoColor = true
	self.hasIcon = "Interface\\AddOns\\MoonwellTools\\icon"
	self.defaultMinimapPosition = 180
	self.hideWithoutStandby = true
	self.hideMenuTitle = true
	self.OnMenuRequest = MoonwellRaidAnnouncer.cmdtable
	self.blizzardTooltip = true
	self.cannotDetachTooltip = true

	MoonwellRaidAnnouncer.hideMenuTitle = true

	-- The FuBar plugin's own AceOptions ("Menu" tab: reset / disable / config)
	-- used to be injected into the options window here. It's redundant with the
	-- Moonwell Tools minimap icon controls, so we no longer add that tab.

	-- Register with waterfall if it's available.
	if waterfall then
		waterfall:Register(
			"MoonwellRaidAnnouncer",
			"aceOptions", MoonwellRaidAnnouncer.cmdtable,
			"treeType","SECTIONS",
			"colorR", .6, "colorG", .5, "colorB", .8
		)
	end
end

-----------------------------
--      Icon Handling      --
-----------------------------

function MoonwellRaidAnnouncerOptions:OnEnable()
	self:RegisterEvent("MoonwellRaidAnnouncer_CoreEnabled", "CoreState")
	self:RegisterEvent("MoonwellRaidAnnouncer_CoreDisabled", "CoreState")

	self:CoreState()

	-- This plugin no longer owns a separate minimap/FuBar button: its controls
	-- (reset / disable / config) are merged into the single Moonwell Tools
	-- minimap icon. Retire our own button so only one icon remains. The waterfall
	-- config registration and OnMenuRequest stay intact, so Shift-clicking the
	-- Moonwell Tools icon still opens this addon's options window.
	--
	-- Neutering Show() (not just calling Hide once) is required: FuBarPlugin-2.0
	-- schedules a deferred CheckShow on enable that would otherwise re-create and
	-- re-show the button a frame after our Hide() on a fresh profile.
	self.Show = function() end
	self:Hide()
	if self.minimapFrame then self.minimapFrame:Hide() end
end

function MoonwellRaidAnnouncerOptions:CoreState()
	-- Always show the clean Moonwell logo on the minimap/FuBar, regardless of
	-- whether the boss-mod core is active in the current zone.
	self:SetIcon("Interface\\AddOns\\MoonwellTools\\icon")

	self:UpdateTooltip()
end

-----------------------------
--      FuBar Methods      --
-----------------------------

-- God, blizzard sucks some times.
local zoneFunctions = {"GetRealZoneText", "GetZoneText"}

function MoonwellRaidAnnouncerOptions:OnClick()
	if MoonwellRaidAnnouncer:IsActive() then
		if IsAltKeyDown() then
			if IsControlKeyDown() then
				MoonwellRaidAnnouncer:ToggleActive(false)
				self:UpdateTooltip()
			else
				for name, module in MoonwellRaidAnnouncer:IterateModules() do
					if module:IsBossModule() and MoonwellRaidAnnouncer:IsModuleActive(module) then
						MoonwellRaidAnnouncer:ToggleModuleActive(module, false)
					end
				end
				MoonwellRaidAnnouncer:Print(L["All running modules have been disabled."])
			end
		elseif IsShiftKeyDown() and waterfall then
			local subGroup = nil
			for i = 1, #zoneFunctions do
				local zone = _G[zoneFunctions[i]]()
				if zone and self.OnMenuRequest.args[zone] then
					subGroup = zone
					break
				end
			end
			waterfall:Open("MoonwellRaidAnnouncer", subGroup)
		else
			for name, module in MoonwellRaidAnnouncer:IterateModules() do
				if module:IsBossModule() and MoonwellRaidAnnouncer:IsModuleActive(module) then
					MoonwellRaidAnnouncer:MoonwellRaidAnnouncer_RebootModule(module)
				end
			end
			MoonwellRaidAnnouncer:Print(L["All running modules have been reset."])
		end
	else
		MoonwellRaidAnnouncer:ToggleActive(true)
	end

	self:UpdateTooltip()
end

function MoonwellRaidAnnouncerOptions:OnTooltipUpdate()
	GameTooltip:AddLine("MoonwellRaidAnnouncer")
	if MoonwellRaidAnnouncer:IsActive() then
		local added = nil
		for name, module in MoonwellRaidAnnouncer:IterateModules() do
			if module:IsBossModule() and MoonwellRaidAnnouncer:IsModuleActive(module) then
				if not added then
					GameTooltip:AddLine(L["Active boss modules:"], 1, 1, 1)
					added = true
				end
				GameTooltip:AddLine(name)
			end
		end
		GameTooltip:AddLine(hint, 0.2, 1, 0.2, 1)
	else
		GameTooltip:AddLine(L["MoonwellRaidAnnouncer is currently disabled."])
		GameTooltip:AddLine(L["|cffeda55fClick|r to enable."], 0.2, 1, 0.2)
	end
end

