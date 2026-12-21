--[[
	Moonwell Tools
	A thin launcher/hub that visually links MoonwellRaidAnnouncer, Moonwell Threat Meter
	and the other parts (Moonwell Raid Tools among them) and opens their configuration
	from one place. It does not embed any library
	and only calls the public entry points of the two addons, so both stay
	independent and updatable.
]]

local ADDON = "MoonwellTools"
-- Use the clean blue Moonwell logo, not icon.blp (which is the Omen/Threat
-- Meter glyph copied from MoonwellThreatMeter).
local ICON = "Interface\\AddOns\\MoonwellTools\\logo"

-- Addon version. Drives both the panel footer and the peer version-check broadcast
-- below. Declared up here (not next to the version-check block) so the panel footer
-- shows it directly instead of GetAddOnMetadata("Version"), which the client only
-- re-reads from the .toc on a full restart (not on /reload). Raise by 1 on every
-- release and bump ## Version in the .toc to match.
local VERSION = 4

local defaults = {
	minimapAngle = 200,   -- degrees around the minimap
	panel = nil,          -- {point, x, y} once the user moves it
	hideMinimap = false,
}

----------------------------------------------------------------------
-- Config openers (public entry points only)
----------------------------------------------------------------------

local function OpenBossMods()
	-- MoonwellRaidAnnouncer (Ace2) ships Waterfall for its GUI and registers it
	-- through AceLibrary (not LibStub). Open the window directly; calling the
	-- slash command instead would just dump the option list into chat.
	local AceLibrary = _G.AceLibrary
	if AceLibrary and AceLibrary:HasInstance("Waterfall-1.0") then
		AceLibrary("Waterfall-1.0"):Open("MoonwellRaidAnnouncer")
		return
	end
	DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r MoonwellRaidAnnouncer config not available.")
end

local function OpenThreatMeter()
	if _G.MoonwellThreatMeter and MoonwellThreatMeter.ShowConfig then
		MoonwellThreatMeter:ShowConfig()
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r Threat Meter not loaded.")
	end
end

local function OpenWeaponSwingTimer()
	-- Reuse WeaponSwingTimer's own /wst handler (which opens its config window,
	-- standalone-options shim included) so this stays correct on this client.
	if SlashCmdList and SlashCmdList["WEAPONSWINGTIMER_CONFIG"] then
		SlashCmdList["WEAPONSWINGTIMER_CONFIG"]("")
	elseif InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory("WeaponSwingTimer")
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r WeaponSwingTimer not loaded.")
	end
end

----------------------------------------------------------------------
-- Boss-mod controls (driven from the minimap icon)
-- These mirror the old MoonwellRaidAnnouncer FuBar button, which is now
-- hidden, so all boss-mod actions live on the single Moonwell Tools icon.
----------------------------------------------------------------------

-- Reset (reboot) every running boss module. If the core is in standby, bring
-- it back up instead so a plain click is never a no-op.
local function BossModsReset()
	local M = _G.MoonwellRaidAnnouncer
	if not M then
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r MoonwellRaidAnnouncer not loaded.")
		return
	end
	if not M:IsActive() then
		M:ToggleActive(true)
		return
	end
	for name, module in M:IterateModules() do
		if module:IsBossModule() and M:IsModuleActive(module) then
			M:MoonwellRaidAnnouncer_RebootModule(module)
		end
	end
	M:Print("All running boss modules have been reset.")
end

-- AtlasLootClassic (loot browser): toggle its main window.
local function OpenAtlasLoot()
	if _G.AtlasLoot and _G.AtlasLoot.GUI and _G.AtlasLoot.GUI.Toggle then
		_G.AtlasLoot.GUI:Toggle()
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r AtlasLoot not loaded.")
	end
end

-- PallyPower (raid paladin blessings): left-click toggles its assignment window,
-- right-click opens its configuration (mirrors PallyPower's own minimap button).
local function OpenPallyPower()
	if _G.PallyPowerBlessings_Toggle then
		PallyPowerBlessings_Toggle()
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r PallyPower not loaded.")
	end
end

local function OpenPallyPowerConfig()
	if _G.PallyPower and PallyPower.OpenConfigWindow then
		PallyPower:OpenConfigWindow()
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r PallyPower not loaded.")
	end
end

-- Moonwell Raid Tools (raid notes, visual notes, reminders, raid check): its own
-- options window. GMRT is absent off Moonwell and when its box is unticked.
local function OpenRaidTools()
	if _G.GMRT and GMRT.Options and GMRT.Options.Open then
		GMRT.Options:Open()
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Moonwell Tools:|r Raid Tools not loaded.")
	end
end

----------------------------------------------------------------------
-- Panel with launcher buttons
----------------------------------------------------------------------

local panel

-- Per-module enable/disable adapters. Each module persists its own on/off state
-- (Threat Meter -> Standby in its DB; WeaponSwingTimer -> per-character settings;
-- RaidAnnouncer -> db.account.enabled), so these just read/flip that state and the
-- module re-applies it on its own load.
local MODULE_TOGGLES = {
	RaidAnnouncer = {
		present   = function() return _G.MoonwellRaidAnnouncer ~= nil end,
		isEnabled = function()
			local M = _G.MoonwellRaidAnnouncer
			if not M then return true end
			-- Prefer the persisted user choice over the transient standby state
			-- (it is in standby for a moment at login before ZoneChanged activates).
			if M.db and M.db.account and M.db.account.enabled ~= nil then
				return M.db.account.enabled ~= false
			end
			return M.IsActive and M:IsActive() and true or false
		end,
		setEnabled = function(v)
			local M = _G.MoonwellRaidAnnouncer
			if M and M.ToggleActive then M:ToggleActive(v and true or false) end
		end,
	},
	ThreatMeter = {
		present   = function() return _G.MoonwellThreatMeter ~= nil end,
		isEnabled = function()
			local M = _G.MoonwellThreatMeter
			if not (M and M.GetOption) then return true end
			return not M:GetOption("Standby")
		end,
		setEnabled = function(v)
			local M = _G.MoonwellThreatMeter
			if not M then return end
			if v then
				if M.SetOption then M:SetOption("Standby", false) end
				if M.Enable then M:Enable() end
			else
				if M.SetOption then M:SetOption("Standby", true) end
				if M.Disable then M:Disable() end
			end
		end,
	},
	WeaponSwingTimer = {
		present   = function() return _G.WeaponSwingTimer_NS ~= nil end,
		isEnabled = function()
			local p = _G.character_player_settings
			if type(p) ~= "table" then return true end
			return p.enabled ~= false
		end,
		setEnabled = function(v)
			v = v and true or false
			local sv = { _G.character_player_settings, _G.character_target_settings,
				_G.character_hunter_settings, _G.character_castbar_settings }
			for _, s in ipairs(sv) do
				if type(s) == "table" then s.enabled = v end
			end
			local ns = _G.WeaponSwingTimer_NS
			if ns and ns.core and ns.core.UpdateAllVisualsOnSettingsChange then
				ns.core.UpdateAllVisualsOnSettingsChange()
			end
		end,
	},
	AtlasLoot = {
		-- AtlasLoot is an on-demand browser; the only always-running behavior is the
		-- Favourites loot-window highlight + favourite tooltip, gated by Favourites.db
		-- (which persists itself in AtlasLootClassicDB). The browser button still works.
		present   = function()
			local AL = _G.AtlasLoot
			return AL and AL.Addons and AL.Addons.GetAddon and AL.Addons:GetAddon("Favourites") ~= nil
		end,
		isEnabled = function()
			local AL = _G.AtlasLoot
			local fav = AL and AL.Addons and AL.Addons:GetAddon("Favourites")
			if fav and fav.db then return fav.db.enabled ~= false end
			return true
		end,
		setEnabled = function(v)
			local AL = _G.AtlasLoot
			local fav = AL and AL.Addons and AL.Addons:GetAddon("Favourites")
			if fav and fav.db then fav.db.enabled = v and true or false end
		end,
	},
	PallyPower = {
		-- AceAddon-3.0 :Enable()/:Disable() (OnDisable hides its UI + unregisters
		-- everything). AceAddon does NOT persist the enabled state, so we keep our own
		-- flag in MoonwellToolsDB.modules and re-apply it after login (see loader).
		needsApply = true,
		present   = function() return _G.PallyPower ~= nil end,
		isEnabled = function()
			local m = MoonwellToolsDB and MoonwellToolsDB.modules
			if m and m.PallyPower ~= nil then return m.PallyPower ~= false end
			return true
		end,
		setEnabled = function(v)
			v = v and true or false
			MoonwellToolsDB.modules = MoonwellToolsDB.modules or {}
			MoonwellToolsDB.modules.PallyPower = v
			local M = _G.PallyPower
			if M then
				if v then
					if M.Enable then M:Enable() end
				else
					if M.Disable then M:Disable() end
				end
			end
		end,
	},
	RaidTools = {
		-- MRT reads MoonwellToolsDB.modules.MRT itself when the interface loads
		-- (MRT243.IsOff) and stays silent if it is false: it cannot be stopped on the
		-- fly, so a change takes effect after /reload.
		present   = function() return _G.MRT243 ~= nil end,
		isEnabled = function()
			local m = MoonwellToolsDB and MoonwellToolsDB.modules
			return not (m and m.MRT == false)
		end,
		setEnabled = function(v)
			MoonwellToolsDB.modules = MoonwellToolsDB.modules or {}
			MoonwellToolsDB.modules.MRT = v and true or false
			DEFAULT_CHAT_FRAME:AddMessage("|cff40c0f0Moonwell Tools:|r Raid Tools " ..
				(v and "включится" or "выключится") .. " после /reload.")
		end,
		-- the launcher button follows the box only after /reload: until then MRT runs as it was loaded
		buttonOn  = function() return _G.GMRT ~= nil and _G.GMRT.Options and _G.GMRT.Options.Open ~= _G.GMRT.NULLfunc end,
	},
}

-- Re-apply saved module disables that the module itself does not persist across
-- sessions (currently only PallyPower). Called one frame after PLAYER_LOGIN so it
-- runs after AceAddon has finished its own enable pass.
local function ApplyModuleStates()
	local m = MoonwellToolsDB and MoonwellToolsDB.modules
	if not m then return end
	for key, a in pairs(MODULE_TOGGLES) do
		if a.needsApply and m[key] == false and a.present() then
			a.setEnabled(false)
		end
	end
end

local function MakeButton(parent, label, onclick, y)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(150)
	b:SetHeight(24)
	b:SetPoint("TOP", parent, "TOP", 15, y)  -- shifted right to leave room for a left toggle checkbox
	b:SetText(label)
	b:SetScript("OnClick", onclick)
	return b
end

-- Attach an enable/disable checkbox to the left of a module's launcher button.
local function AttachToggle(parent, button, key, tooltip)
	local a = MODULE_TOGGLES[key]
	if not (a and button) then return end
	local cb = CreateFrame("CheckButton", "MoonwellToolsToggle"..key, parent, "UICheckButtonTemplate")
	cb:SetWidth(24)
	cb:SetHeight(24)
	cb:SetPoint("RIGHT", button, "LEFT", -2, 0)
	local function refresh()
		if a.present() then
			cb:Enable()
			local on = a.isEnabled()
			cb:SetChecked(on)
			-- The module is off when unchecked, so grey out its launcher button too:
			-- a disabled module shouldn't be openable/usable from the panel.
			if a.buttonOn then on = a.buttonOn() end
			if on then button:Enable() else button:Disable() end
		else
			cb:SetChecked(false)
			cb:Disable()
			button:Disable()
		end
	end
	cb:SetScript("OnClick", function()
		if not a.present() then return end
		a.setEnabled(cb:GetChecked() and true or false)
		refresh()
	end)
	cb:SetScript("OnEnter", function()
		GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
		GameTooltip:AddLine(tooltip or "Enable / disable")
		GameTooltip:Show()
	end)
	cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	cb:SetScript("OnShow", refresh)  -- re-sync whenever the panel re-opens
	refresh()
	return cb
end

local function CreatePanel()
	local f = CreateFrame("Frame", "MoonwellToolsPanel", UIParent)
	f:SetWidth(205)
	f:SetHeight(252)
	f:SetBackdrop({
		bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true, tileSize = 32, edgeSize = 32,
		insets = { left = 11, right = 12, top = 12, bottom = 11 },
	})
	f:SetPoint("CENTER")
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() this:StartMoving() end)
	f:SetScript("OnDragStop", function()
		this:StopMovingOrSizing()
		local point, _, _, x, y = this:GetPoint()
		MoonwellToolsDB.panel = { point = point, x = x, y = y }
	end)

	local logo = f:CreateTexture(nil, "ARTWORK")
	logo:SetTexture("Interface\\AddOns\\MoonwellTools\\logo")
	logo:SetWidth(32)
	logo:SetHeight(32)
	logo:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)

	local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOP", f, "TOP", 8, -18)
	title:SetText("Moonwell Tools")

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)

	-- Rows that map to a toggleable module get an enable/disable checkbox on the left.
	AttachToggle(f, MakeButton(f, "Boss Mods", OpenBossMods, -44), "RaidAnnouncer", "Enable / disable Raid Announcer (boss mods)")
	AttachToggle(f, MakeButton(f, "Threat Meter", OpenThreatMeter, -72), "ThreatMeter", "Enable / disable Threat Meter")
	AttachToggle(f, MakeButton(f, "WeaponSwingTimer", OpenWeaponSwingTimer, -100), "WeaponSwingTimer", "Enable / disable WeaponSwingTimer bars")
	AttachToggle(f, MakeButton(f, "AtlasLoot", OpenAtlasLoot, -128), "AtlasLoot", "Enable / disable AtlasLoot loot-window highlight & favourite tooltips")
	-- PallyPower row: left-click opens the assignment window, right-click opens config.
	local ppBtn = MakeButton(f, "PallyPower", OpenPallyPower, -156)
	ppBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	ppBtn:SetScript("OnClick", function()
		if arg1 == "RightButton" then OpenPallyPowerConfig() else OpenPallyPower() end
	end)
	AttachToggle(f, ppBtn, "PallyPower", "Enable / disable PallyPower  (button: L=open, R=config)")
	AttachToggle(f, MakeButton(f, "Raid Tools", OpenRaidTools, -184), "RaidTools", "Enable / disable Raid Tools: notes, visual notes, reminders (after /reload)")

	-- Version line at the bottom of the panel.
	local version = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	version:SetPoint("BOTTOM", f, "BOTTOM", 0, 9)
	version:SetText("v" .. VERSION .. ".0")

	f:Hide()
	return f
end

local function TogglePanel()
	if not panel then panel = CreatePanel() end
	if panel:IsShown() then
		panel:Hide()
	else
		if MoonwellToolsDB.panel then
			local p = MoonwellToolsDB.panel
			panel:ClearAllPoints()
			panel:SetPoint(p.point, UIParent, p.point, p.x, p.y)
		end
		panel:Show()
	end
end

----------------------------------------------------------------------
-- Minimap button (icon taken from Moonwell Threat Meter)
----------------------------------------------------------------------

local minimapButton

local function UpdateMinimapPosition()
	local angle = math.rad(MoonwellToolsDB.minimapAngle)
	local r = 80
	minimapButton:SetPoint("CENTER", Minimap, "CENTER", r * math.cos(angle), r * math.sin(angle))
end

local function CreateMinimapButton()
	local b = CreateFrame("Button", "MoonwellToolsMinimapButton", Minimap)
	b:SetWidth(31)
	b:SetHeight(31)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)

	local overlay = b:CreateTexture(nil, "OVERLAY")
	overlay:SetWidth(53)
	overlay:SetHeight(53)
	overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	overlay:SetPoint("TOPLEFT")

	-- Icon sizing/offset mirror Moonwell Threat Meter's minimap button so the
	-- glyph sits centered inside the tracking border the same way.
	local icon = b:CreateTexture(nil, "BACKGROUND")
	icon:SetWidth(17)
	icon:SetHeight(17)
	icon:SetTexture(ICON)
	icon:SetTexCoord(0, 1, 0, 1)
	icon:SetPoint("CENTER", b, "CENTER", 0.25, 0.5)

	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function()
		if arg1 == "RightButton" then
			TogglePanel()                 -- right-click: Moonwell Tools panel
		elseif IsAltKeyDown() then
			BossModsReset()               -- alt+left: reset all running boss modules
		elseif IsShiftKeyDown() then
			OpenBossMods()                -- shift+left: boss mods config window
		else
			TogglePanel()                 -- left: Moonwell Tools panel
		end
	end)

	-- drag around the minimap
	b:RegisterForDrag("LeftButton")
	b:SetMovable(true)
	b:SetScript("OnDragStart", function()
		this:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local px, py = GetCursorPosition()
			local scale = Minimap:GetEffectiveScale()
			px, py = px / scale, py / scale
			MoonwellToolsDB.minimapAngle = math.deg(math.atan2(py - my, px - mx))
			UpdateMinimapPosition()
		end)
	end)
	b:SetScript("OnDragStop", function() this:SetScript("OnUpdate", nil) end)

	b:SetScript("OnEnter", function()
		GameTooltip:SetOwner(this, "ANCHOR_LEFT")
		GameTooltip:AddLine("Moonwell Tools")
		GameTooltip:AddLine("Click: open panel", 1, 1, 1)
		GameTooltip:AddLine("Alt-Click: reset boss modules", 1, 1, 1)
		GameTooltip:AddLine("Shift-Click: boss mods config", 1, 1, 1)
		GameTooltip:AddLine("Right-click: open panel", 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)

	return b
end

----------------------------------------------------------------------
-- Slash command
----------------------------------------------------------------------

SLASH_MOONWELLTOOLS1 = "/mw"
SLASH_MOONWELLTOOLS2 = "/raidtools"
SlashCmdList["MOONWELLTOOLS"] = function(msg)
	msg = string.lower(msg or "")
	if msg == "boss" then
		OpenBossMods()
	elseif msg == "threat" then
		OpenThreatMeter()
	elseif msg == "mrt" or msg == "raid" then
		OpenRaidTools()
	elseif msg == "version" or msg == "ver" then
		DEFAULT_CHAT_FRAME:AddMessage("|cff40c0f0Moonwell Tools:|r версия v" .. VERSION .. ".0"
			.. (newestSeen > VERSION and (" |cffff2020(доступна v" .. newestSeen .. ".0)|r") or ""))
	elseif msg == "minimap" then
		MoonwellToolsDB.hideMinimap = not MoonwellToolsDB.hideMinimap
		if minimapButton then
			if MoonwellToolsDB.hideMinimap then minimapButton:Hide() else minimapButton:Show() end
		end
	else
		TogglePanel()
	end
end

----------------------------------------------------------------------
-- Init
----------------------------------------------------------------------

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
	MoonwellToolsDB = MoonwellToolsDB or {}
	for k, v in pairs(defaults) do
		if MoonwellToolsDB[k] == nil then MoonwellToolsDB[k] = v end
	end

	minimapButton = CreateMinimapButton()
	UpdateMinimapPosition()
	if MoonwellToolsDB.hideMinimap then minimapButton:Hide() end

	-- Re-apply saved module disables one frame later, so it runs after AceAddon
	-- (PallyPower) has finished enabling addons for this session.
	loader.applyPending = true
end)
loader:SetScript("OnUpdate", function()
	if loader.applyPending then
		loader.applyPending = nil
		ApplyModuleStates()
	end
end)

----------------------------------------------------------------------
-- Version check / out-of-date reminder
--   VERSION is a single hardcoded number. Bump it on EVERY release.
--   Each client quietly broadcasts its VERSION to guild / party / raid.
--   If we ever hear a higher number than our own, we are out of date and
--   remind the player (only in their own chat) once every 30 minutes.
--   Detection only works by comparing with other players: a client with
--   the old file cannot know about a newer one until it meets someone
--   running it, so the first updated player has to be seen by the others.
----------------------------------------------------------------------

local COMM_PREFIX = "MWTOOLS"
local NAG_INTERVAL = 30 * 60            -- seconds between reminders (30 minutes)
local REBROADCAST_INTERVAL = 5 * 60     -- keep telling peers which version we run

local newestSeen = VERSION
local outdated = false
local started = false
local broadcastIn = 8                   -- first announce ~8s after login
local nagIn = NAG_INTERVAL

local function VersionBroadcast()
	local msg = "V:" .. VERSION
	if IsInGuild() then
		SendAddonMessage(COMM_PREFIX, msg, "GUILD")
	end
	if GetNumRaidMembers() > 0 then
		SendAddonMessage(COMM_PREFIX, msg, "RAID")
	elseif GetNumPartyMembers() > 0 then
		SendAddonMessage(COMM_PREFIX, msg, "PARTY")
	end
end

local DOWNLOAD_URL = "https://forum.moonwell.su/topic/5922-moonwelltools/"

-- Small popup with the download link pre-selected so the player can copy it
-- (Ctrl+C). Chat URLs are not clickable in 2.4.3, so we open this on demand.
StaticPopupDialogs["MOONWELLTOOLS_URL"] = {
	text = "Ссылка на актуальную версию (выделено \226\128\148 нажмите Ctrl+C):",
	button1 = "Закрыть",
	hasEditBox = 1,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	OnShow = function()
		local eb = getglobal(this:GetName() .. "EditBox")
		if eb then
			eb:SetWidth(360)
			eb:SetText(DOWNLOAD_URL)
			eb:HighlightText()
			eb:SetFocus()
		end
	end,
	EditBoxOnEnterPressed = function() this:GetParent():Hide() end,
	EditBoxOnEscapePressed = function() this:GetParent():Hide() end,
}

-- Route clicks on our custom |Hmwturl|h chat link to the copy popup, while
-- leaving every other hyperlink (items, quests, ...) untouched.
local _orig_SetItemRef = SetItemRef
function SetItemRef(link, text, button)
	if link == "mwturl" then
		StaticPopup_Show("MOONWELLTOOLS_URL")
		return
	end
	return _orig_SetItemRef(link, text, button)
end

local function VersionNag()
	DEFAULT_CHAT_FRAME:AddMessage(
		"|cffff2020Moonwell Tools:|r установлена устаревшая версия аддона (v" .. VERSION ..
		"). Доступна v" .. newestSeen .. " \226\128\148 обновите аддон!")
	DEFAULT_CHAT_FRAME:AddMessage(
		"|cffff2020Moonwell Tools:|r скачать: |cff40c0f0|Hmwturl|h[нажмите, чтобы скопировать ссылку]|h|r")
end

local function HandleIncoming(versionText)
	local version = tonumber(versionText)
	if not version then return end
	if version > newestSeen then
		newestSeen = version
	end
	if version > VERSION and not outdated then
		outdated = true
		VersionNag()            -- first reminder right away
		nagIn = NAG_INTERVAL    -- then keep it on the 30-minute cycle
	end
end

local vcheck = CreateFrame("Frame")
vcheck:RegisterEvent("PLAYER_LOGIN")
vcheck:RegisterEvent("PLAYER_ENTERING_WORLD")
vcheck:RegisterEvent("PARTY_MEMBERS_CHANGED")
vcheck:RegisterEvent("RAID_ROSTER_UPDATE")
vcheck:RegisterEvent("CHAT_MSG_ADDON")
vcheck:SetScript("OnEvent", function()
	if event == "CHAT_MSG_ADDON" then
		if arg1 == "SMSG_MWT_VER" and arg2 then
			-- authoritative latest version pushed by the server on login
			HandleIncoming(arg2)
		elseif arg1 == COMM_PREFIX and arg2 and arg4 ~= UnitName("player") then
			-- version a nearby player broadcast (peer fallback)
			local v = string.match(arg2, "^V:(%d+)")
			if v then HandleIncoming(v) end
		end
		return
	end
	-- login or any roster change: (re)announce our version soon
	started = true
	if broadcastIn > 8 then broadcastIn = 8 end
end)

vcheck:SetScript("OnUpdate", function()
	if not started then return end
	local elapsed = arg1

	broadcastIn = broadcastIn - elapsed
	if broadcastIn <= 0 then
		VersionBroadcast()
		broadcastIn = REBROADCAST_INTERVAL
	end

	if outdated then
		nagIn = nagIn - elapsed
		if nagIn <= 0 then
			VersionNag()
			nagIn = NAG_INTERVAL
		end
	end
end)
