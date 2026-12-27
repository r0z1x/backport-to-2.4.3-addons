PallyPower = LibStub("AceAddon-3.0"):NewAddon("PallyPower", "AceConsole-3.0", "AceEvent-3.0", "AceBucket-3.0", "AceTimer-3.0")

PallyPower.isVanilla = (_G.WOW_PROJECT_ID == _G.WOW_PROJECT_CLASSIC)
PallyPower.isBCC = (_G.WOW_PROJECT_ID == _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC)
PallyPower.isWrath = (_G.WOW_PROJECT_ID == _G.WOW_PROJECT_WRATH_CLASSIC)

local L = LibStub("AceLocale-3.0"):GetLocale("PallyPower")
local LSM3 = LibStub("LibSharedMedia-3.0")
local AceGUI = LibStub("AceGUI-3.0")
local LUIDDM = LibStub("LibUIDropDownMenu-4.0")

local LCD = (PallyPower.isVanilla) and LibStub("LibClassicDurations", true)
-- 2.4.3 (8606): native UnitBuff/UnitDebuff return
--   name, rank, icon, count[, dispelType], duration, timeLeft
-- where timeLeft is SECONDS REMAINING. Emulate the retail UnitAura layout this
-- addon consumes: name, icon, count, dispelType, duration, expirationTime
-- (expirationTime absolute = GetTime() + timeLeft), so `expire - GetTime()`
-- callers recover the remaining time correctly.
-- 2.4.3: UnitBuff gives timeLeft only for a buff this client saw the player
-- cast. It is lost on /reload and never there for another paladin's blessing.
-- The player's own buff list still knows the time, so ask it by buff name.
local function PlayerBuffTimeLeft(buffName)
	if not (GetPlayerBuff and GetPlayerBuffName and GetPlayerBuffTimeLeft) then return nil end
	for i = 1, 40 do
		local index, untilCancelled = GetPlayerBuff(i, "HELPFUL")
		if not index or index <= 0 then return nil end
		if GetPlayerBuffName(index) == buffName then
			if untilCancelled == 1 then return nil end
			local left = GetPlayerBuffTimeLeft(index)
			return (left and left > 0) and left or nil
		end
	end
	return nil
end

-- 2.4.3: another paladin's blessing has no time in UnitBuff at all. The combat
-- log shows every blessing cast nearby, so the time left is counted from the
-- cast: [unit name][buff name] = { GetTime() when it ends, full duration }.
local trackedBuffs = {}
local function TrackedBuffTime(unit, buffName)
	local name = UnitName(unit)
	local buffs = name and trackedBuffs[name]
	local entry = buffs and buffs[buffName]
	if not entry then return nil end
	local left = entry[1] - GetTime()
	if left <= 0 then
		buffs[buffName] = nil
		return nil
	end
	return left, entry[2]
end

local UnitAura
do
	local _UnitBuff, _UnitDebuff, _GetTime = UnitBuff, UnitDebuff, GetTime
	UnitAura = function(unit, index, filter)
		if filter and string.find(filter, "HARMFUL") then
			local name, _, icon, count, dispelType, duration, timeLeft = _UnitDebuff(unit, index)
			if not name then return nil end
			local expiration = (timeLeft and timeLeft > 0) and (_GetTime() + timeLeft) or 0
			return name, icon, count, dispelType, duration or 0, expiration
		else
			local name, _, icon, count, duration, timeLeft = _UnitBuff(unit, index)
			if not name then return nil end
			if not (timeLeft and timeLeft > 0) and UnitIsUnit(unit, "player") then
				timeLeft = PlayerBuffTimeLeft(name)
			end
			if not (timeLeft and timeLeft > 0) then
				local left, total = TrackedBuffTime(unit, name)
				if left then
					timeLeft = left
					if not (duration and duration > 0) then duration = total end
				end
			end
			-- expiration 0 = the buff is there, its time is unknown
			local expiration = (timeLeft and timeLeft > 0) and (_GetTime() + timeLeft) or 0
			return name, icon, count, nil, duration or 0, expiration
		end
	end
	if LCD then UnitAura = LCD.UnitAuraWrapper end
end

-- 2.4.3: GetSpellCooldown takes a spellbook index, not a global spellID. Resolve
-- id -> name -> spellbook index, then query. Returns start, duration, enabled.
local GetSpellCooldownByID
do
	local _GetSpellCooldown = GetSpellCooldown
	local BOOKTYPE = BOOKTYPE_SPELL or "spell"
	GetSpellCooldownByID = function(spellID)
		local name = GetSpellInfo(spellID)
		if not name then return nil end
		local i = 1
		while true do
			local sName = GetSpellName(i, BOOKTYPE)
			if not sName then break end
			if sName == name then
				return _GetSpellCooldown(i, BOOKTYPE)
			end
			i = i + 1
		end
		return nil
	end
end

local tinsert = table.insert
local tremove = table.remove
local twipe = table.wipe
local tsort = table.sort
local strfind = string.find
local strsub = string.sub
local format = string.format

local WisdomPallys, MightPallys, KingsPallys, SalvPallys, LightPallys, SancPallys = {}, {}, {}, {}, {}, {}
local classlist, classes = {}, {}

PallyPower.player = UnitName("player")
PallyPower_Talents = {}
PallyPower_Assignments = {}
PallyPower_NormalAssignments = {}
PallyPower_AuraAssignments = {}

AllPallys = {}
SyncList = {}
PP_DebugEnabled = false

local initialized = false
local isPally = false

PP_Symbols = 0
PP_Leader = false
PP_LeaderSalv = false

-- unit tables
local party_units = {}
local raid_units = {}
local leaders = {}
local roster = {}
local raidmaintanks = {}
local classmaintanks = {}
local raidmainassists = {}

local lastMsg = ""
local prevBuffDuration

-- 2.4.3 has no instance (LFG) groups: the only group that behaves like the
-- retail "instance group" (no leader authority, battleground templates) is a
-- battleground raid. Do not ask IsInGroup(LE_PARTY_CATEGORY_INSTANCE): other
-- addons (Details, WeakAuras) replace the global with one that ignores the
-- category, which turned every dungeon and raid into an "instance group".
local function IsInstanceGroup()
	local inInstance, instanceType = IsInInstance()
	return (inInstance and instanceType == "pvp") and true or false
end

-- group state for the 2.4.3 roster events (see PallyPower:GroupRosterChanged)
local wasInGroup = false
local enabledAt = 0

do
	table.insert(party_units, "player")
	table.insert(party_units, "pet")

	for i = 1, MAX_PARTY_MEMBERS do
		table.insert(party_units, ("party%d"):format(i))
	end
	for i = 1, MAX_PARTY_MEMBERS do
		table.insert(party_units, ("partypet%d"):format(i))
	end

	for i = 1, MAX_RAID_MEMBERS do
		table.insert(raid_units, ("raid%d"):format(i))
	end
	for i = 1, MAX_RAID_MEMBERS do
		table.insert(raid_units, ("raidpet%d"):format(i))
	end
end

PallyPower.Credits1 = "PallyPower"
PallyPower.Credits2 = ""

function PallyPower:Debug(s)
	if (PP_DebugEnabled) then
		DEFAULT_CHAT_FRAME:AddMessage("[PP] " .. tostring(s), 1, 0, 0)
	end
end

-------------------------------------------------------------------
-- Ace Framework Events
-------------------------------------------------------------------
function PallyPower:OnInitialize()
	if select(2, UnitClass("player")) == "PALADIN" then
		self.db = LibStub("AceDB-3.0"):New("PallyPowerDB", PALLYPOWER_DEFAULT_VALUES, "Default")
	else
		self.db = LibStub("AceDB-3.0"):New("PallyPowerDB", PALLYPOWER_OTHER_VALUES, "Other")
		self.db:SetProfile("Other")
	end

	self.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")

	self.opt = self.db.profile
	self.options.args.profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db)

	LibStub("AceConfig-3.0"):RegisterOptionsTable("PallyPower", self.options, {"pp", "pallypower"})
	self.optionsFrame = LibStub("AceConfigDialog-3.0"):AddToBlizOptions("PallyPower", "PallyPower")

	LSM3:Register("background", "None", "Interface\\Tooltips\\UI-Tooltip-Background")
	LSM3:Register("background", "Banto", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\Banto")
	LSM3:Register("background", "BantoBarReverse", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\BantoBarReverse")
	LSM3:Register("background", "Glaze", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\Glaze")
	LSM3:Register("background", "Gloss", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\Gloss")
	LSM3:Register("background", "Healbot", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\Healbot")
	LSM3:Register("background", "oCB", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\oCB")
	LSM3:Register("background", "Smooth", "Interface\\AddOns\\MoonwellTools\\PallyPower\\Skins\\Smooth")

	self.zone = GetRealZoneText()

	self:ScanInventory()
	self:CreateLayout()

	if self.opt.skin then
		self:ApplySkin(self.opt.skin)
	end

	self.AutoBuffedList = {}
	self.PreviousAutoBuffedUnit = nil
	self.menuFrame = LUIDDM:Create_UIDropDownMenu("PallyPowerMenuFrame", UIParent)

	if not PallyPowerConfigFrame then
		local ConfigFrame = AceGUI:Create("Frame")
		ConfigFrame:EnableResize(false)
		LibStub("AceConfigDialog-3.0"):SetDefaultSize("PallyPower", 625, 580)
		LibStub("AceConfigDialog-3.0"):Open("PallyPower", ConfigFrame)
		ConfigFrame:Hide()
		_G["PallyPowerConfigFrame"] = ConfigFrame.frame
		table.insert(UISpecialFrames, "PallyPowerConfigFrame")
	end

	self.MinimapIcon = LibStub("LibDBIcon-1.0")
	self.LDB =
		LibStub("LibDataBroker-1.1"):NewDataObject(
		"PallyPower",
		{
			["type"] = "data source",
			["text"] = "PallyPower",
			["icon"] = "Interface\\AddOns\\MoonwellTools\\PallyPower\\Icons\\SummonChampion",
			["OnTooltipShow"] = function(tooltip)
				if self.opt.ShowTooltips then
					tooltip:SetText(PALLYPOWER_NAME)
					tooltip:AddLine(L["MINIMAP_ICON_TOOLTIP"])
					tooltip:Show()
				end
			end,
			["OnClick"] = function(_, button)
				if (button == "LeftButton") then
					PallyPowerBlessings_Toggle()
				else
					self:OpenConfigWindow()
				end
			end
		}
	)
	self.MinimapIcon:Register("PallyPower", self.LDB, self.opt.minimap)
	-- Bundled inside MoonwellTools, which exposes its own PallyPower launcher entry,
	-- so suppress PallyPower's standalone minimap button entirely. opt.minimap.show
	-- = false keeps PallyPowerMinimapIcon_Toggle hiding it; .hide is LibDBIcon's own
	-- visibility flag; Hide() takes it down immediately.
	self.opt.minimap.show = false
	self.opt.minimap.hide = true
	self.MinimapIcon:Hide("PallyPower")

	if self.isVanilla then
		LCD:Register("PallyPower")
	end

	-- the transition from TBC Classic to Wrath Classic has caused some errors for players with SavedVariables values intended for the 2.5.4 clients and earlier
	if self.isWrath and not self.opt.WrathTransition then
		PallyPower:Purge()

		self.opt.WrathTransition = true
	end

	if not PallyPower_SavedPresets then
		PallyPower_SavedPresets = {}
		PallyPower_SavedPresets["PallyPower_Assignments"] = {[0] = {}}
		PallyPower_SavedPresets["PallyPower_NormalAssignments"] = {[0] = {}}
		PallyPower_SavedPresets["PallyPower_AuraAssignments"] = {[0] = {}}
	end
	local h = _G["PallyPowerFrame"]
	h:ClearAllPoints()
	h:SetPoint("CENTER", "UIParent", "CENTER", self.opt.display.offsetX, self.opt.display.offsetY)

end

function PallyPower:OnEnable()
	isPally = select(2, UnitClass("player")) == "PALADIN"
	-- Disable cancels every timer of the addon but keeps the stale handle
	self.buttonUpdate = nil

	self.opt.enable = true
	-- OnDisable hides the main bar frame; bring it back so UpdateLayout can re-draw
	-- the per-class blessing buttons under it.
	if PallyPowerFrame then PallyPowerFrame:Show() end
	self:ScanTalents()
	self:ScanSpells()
	self:ScanCooldowns()
	self:RegisterEvent("CHAT_MSG_ADDON")
	self:RegisterEvent("ZONE_CHANGED")
	self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
	self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	self:RegisterEvent("PLAYER_REGEN_DISABLED")
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	-- 2.4.3: GROUP_JOINED / GROUP_LEFT / GROUP_ROSTER_UPDATE / PLAYER_ROLES_ASSIGNED
	-- do not exist on 8606. The roster events of this client are RAID_ROSTER_UPDATE
	-- and PARTY_MEMBERS_CHANGED; joining and leaving a group are derived from them
	-- in GroupRosterChanged, a leader change comes as PARTY_LEADER_CHANGED.
	self:RegisterEvent("PARTY_LEADER_CHANGED", "PLAYER_ROLES_ASSIGNED")
	self:RegisterEvent("UPDATE_BINDINGS", "BindKeys")
	self:RegisterEvent("CHANNEL_UI_UPDATE", "ReportChannels")
	-- a spec switch that keeps the same spellbook fires no SPELLS_CHANGED, so the
	-- improved-blessing points ("7+2") went stale until /reload
	self:RegisterBucketEvent({"SPELLS_CHANGED", "CHARACTER_POINTS_CHANGED", "LEARNED_SPELL_IN_TAB"}, 1, "SPELLS_CHANGED")
	self:RegisterBucketEvent("PLAYER_ENTERING_WORLD", 2, "PLAYER_ENTERING_WORLD")
	self:RegisterBucketEvent({"RAID_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "PLAYER_REGEN_ENABLED", "UNIT_PET", "UNIT_AURA"}, 1, "UpdateRoster")
	self:RegisterBucketEvent({"RAID_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED"}, 1, "GroupRosterChanged")
	enabledAt = GetTime()
	wasInGroup = GetNumGroupMembers() > 0
	if wasInGroup then
		-- /reload inside a group: announce ourselves and ask the others again
		C_Timer.After(3.0, function() self:ResyncGroup() end)
	end
	if isPally then
		self:ScheduleRepeatingTimer(self.ScanInventory, 60, self)
		self.ButtonsUpdate(self)
	end
	self:BindKeys()
	self:UpdateRoster()
end

function PallyPower:OnDisable()
	self.opt.enable = false
	for i = 1, PALLYPOWER_MAXCLASSES do
		classlist[i] = 0
		classes[i] = {}
	end
	self:UpdateRoster()
	self.auraButton:Hide()
	self.rfButton:Hide()
	self.autoButton:Hide()
	PallyPowerAnchor:Hide()
	-- Hide the whole on-screen bar: the per-class blessing buttons are children of
	-- PallyPowerFrame, and their visibility is gated by opt.enabled (a separate flag
	-- from AceAddon's enable), so UpdateLayout alone would keep drawing them. Hiding
	-- the parent frame takes the assigned-blessing bar down regardless.
	if PallyPowerFrame then PallyPowerFrame:Hide() end
	-- Close the assignment/config windows too, so a disabled addon never leaves its
	-- blessing grid floating on screen.
	if PallyPowerBlessingsFrame then PallyPowerBlessingsFrame:Hide() end
	if PallyPowerConfigFrame then PallyPowerConfigFrame:Hide() end
	self:UnbindKeys()
	self:UnregisterAllEvents()
	self:UnregisterAllBuckets()
end

function PallyPower:OnProfileChanged()
	self.opt = self.db.profile
	self:UpdateLayout()
end

function PallyPower:BindKeys()
	local key1 = GetBindingKey("AUTOKEY1")
	local key2 = GetBindingKey("AUTOKEY2")
	if key1 then
		SetOverrideBindingClick(self.autoButton, false, key1, "PallyPowerAuto", "Hotkey1")
	end
	if key2 then
		SetOverrideBindingClick(self.autoButton, false, key2, "PallyPowerAuto", "Hotkey2")
	end
end

function PallyPower:UnbindKeys()
	ClearOverrideBindings(self.autoButton)
end

-------------------------------------------------------------------
-- Config Window Functionality
-------------------------------------------------------------------
function PallyPower:Purge()
	PallyPower_Assignments = nil
	PallyPower_NormalAssignments = nil
	PallyPower_AuraAssignments = nil
	PallyPower_Assignments = {}
	PallyPower_NormalAssignments = {}
	PallyPower_AuraAssignments = {}

	PallyPower_SavedPresets = nil
end

function PallyPower:Reset()
	if InCombatLockdown() then return end

	local h = _G["PallyPowerFrame"]
	h:ClearAllPoints()
	h:SetPoint("CENTER", "UIParent", "CENTER", self.opt.display.offsetX, self.opt.display.offsetY)
	self.opt.buffscale = 0.9
	self.opt.border = "Blizzard Tooltip"
	self.opt.layout = "Layout 2"
	self.opt.skin = "Smooth"
	local c = _G["PallyPowerBlessingsFrame"]
	c:ClearAllPoints()
	c:SetPoint("CENTER", "UIParent", "CENTER", 0, 0)
	self.opt.configscale = 0.9
	self:ApplySkin()
	self:UpdateLayout()
end

function PallyPower:OpenConfigWindow()
	if PallyPowerBlessingsFrame:IsVisible() then
		PallyPowerBlessingsFrame:Hide()
		LUIDDM:CloseDropDownMenus()
	end
	if not PallyPowerConfigFrame:IsShown() then
		PallyPowerConfigFrame:Show()
		PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
	else
		PallyPowerConfigFrame:Hide()
		PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE)
	end
end

local function tablecopy(tbl)
	if type(tbl) ~= "table" then return tbl end
	local t = {}
	for i,v in pairs(tbl) do
	  t[i] = tablecopy(v)
	end
	return t
  end

local function safeget(t,k) -- always return nil or t[k] if at least t is a table / Treeston
	return t and t[k]    
end

function PallyPowerBlessings_Clear()
	if InCombatLockdown() then return end

	if GetNumGroupMembers() > 0 and PallyPower:CheckLeader(PallyPower.player) then
		PallyPower:ClearAssignments(PallyPower.player)
		PallyPower:SendMessage("CLEAR")
	elseif GetNumGroupMembers() > 0 and not PallyPower:CheckLeader(PallyPower.player) then
		for leadername in pairs(leaders) do
			if not IsGuildMember(leadername) or PP_Leader == false then
				PallyPower:ClearAssignments(PallyPower.player)
				PallyPower:SendSelf()
			end
		end
	else
		PallyPower:ClearAssignments(PallyPower.player)
	end
	PallyPower:UpdateLayout()
	PallyPower:UpdateRoster()
end

function PallyPowerBlessings_Refresh()
	PallyPower:Debug("PallyPowerBlessings_Refresh")
	PallyPower:ScanSpells()
	PallyPower:ScanCooldowns()
	PallyPower:ScanInventory()
	if GetNumGroupMembers() > 0 then
		PallyPower:SendSelf()
		PallyPower:SendMessage("REQ")
	end
	PallyPower:UpdateLayout()
	PallyPower:UpdateRoster()
end

function PallyPowerBlessings_Toggle()
	if PallyPower.configFrame and PallyPower.configFrame:IsShown() then
		PallyPower.configFrame:Hide()
	end
	if PallyPowerBlessingsFrame:IsVisible() then
		PallyPowerBlessingsFrame:Hide()
		LUIDDM:CloseDropDownMenus()
		PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE)
	else
		local c = _G["PallyPowerBlessingsFrame"]
		c:ClearAllPoints()
		c:SetPoint("CENTER", "UIParent", "CENTER", 0, 0)
		PallyPower:ScanSpells()
		PallyPower:ScanCooldowns()
		PallyPower:ScanInventory()
		if GetNumGroupMembers() > 0 then
			PallyPower:SendSelf()
			PallyPower:SendMessage("REQ")
		end
		PallyPowerBlessingsFrame:Show()
		PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
		table.insert(UISpecialFrames, "PallyPowerBlessingsFrame")
	end
end

function PallyPowerMinimapIcon_Toggle()
	if (PallyPower.opt.minimap.show == false) then
		PallyPower.MinimapIcon:Hide("PallyPower")
	else
		PallyPower.MinimapIcon:Show("PallyPower")
	end
end

function PallyPowerBlessings_ShowCredits(self)
	if PallyPower.opt.ShowTooltips then
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(PallyPower.Credits1, 1, 1, 1)
		GameTooltip:AddLine(PallyPower.Credits2, 1, 1, 1)
		GameTooltip:Show()
	end
end

function GetNormalBlessings(pname, class, tname)
	if PallyPower_NormalAssignments[pname] and PallyPower_NormalAssignments[pname][class] then
		local blessing = PallyPower_NormalAssignments[pname][class][tname]
		if blessing then
			return tostring(blessing)
		else
			return "0"
		end
	end
end

function SetNormalBlessings(pname, class, tname, value)
	if not PallyPower_NormalAssignments[pname] then
		PallyPower_NormalAssignments[pname] = {}
	end
	if not PallyPower_NormalAssignments[pname][class] then
		PallyPower_NormalAssignments[pname][class] = {}
	end
	if value == 0 then
		value = nil
	end
	PallyPower_NormalAssignments[pname][class][tname] = value
	local msgQueue
	msgQueue =
		C_Timer.NewTimer(
		2.0,
		function()
			if PallyPower_NormalAssignments and PallyPower_NormalAssignments[pname] and PallyPower_NormalAssignments[pname][class] and PallyPower_NormalAssignments[pname][class][tname] then
				PallyPower:SendNormalBlessings(pname, class, tname)
				PallyPower:UpdateLayout()
				msgQueue:Cancel()
			end
		end
	)
end

-- sends blessing to tname as previously set in PallyPower_NormalAssignments[pname]...
function PallyPower:SendNormalBlessings(pname, class, tname)
	local value = safeget(safeget(safeget(PallyPower_NormalAssignments, pname), class), tname)
	if value == nil then value = 0 end
	self:SendMessage("NASSIGN " .. pname .. " " .. class .. " " .. tname .. " " .. value)
end

function PallyPowerGrid_NormalBlessingMenu(btn, mouseBtn, pname, class)
	if InCombatLockdown() then return end

	if (mouseBtn == "LeftButton") then

		local menu = {}

		local shortname = strsplit("%-", pname)

		tinsert(menu, {text = "|cffffffff" .. shortname .. "|r " .. L["can be assigned"], isTitle = true, isNotRadio = true, notCheckable = 1})
		tinsert(menu, {text = L["a Normal Blessing from:"], isTitle = true, isNotRadio = true, notCheckable = 1})

		local pre, suf
		for pally in pairs(AllPallys) do
			local pallyMenu = {}
			local control = PallyPower:CanControl(pally)
			if not control then
				pre = "|cff999999"
				suf = "|r"
			else
				pre = ""
				suf = ""
			end

			tinsert(pallyMenu, {
				text = format("%s%s%s", pre, "(none)", suf),
				checked = function() if GetNormalBlessings(pally, class, pname) == "0" then return true end end,
				func = function() LUIDDM:CloseDropDownMenus(); SetNormalBlessings(pally, class, pname, 0) end
			})

			for index, blessing in ipairs(PallyPower.Spells) do
				if PallyPower:CanBuff(pally, index) then
					local unitID = PallyPower:GetUnitIdByName(pname)
					if PallyPower:CanBuffBlessing(index, 0, unitID, true) then
						tinsert(pallyMenu, {
							text = format("%s%s%s", pre, blessing, suf),
							checked = function() if GetNormalBlessings(pally, class, pname) == tostring(index) then return true end end,
							func = function() LUIDDM:CloseDropDownMenus(); if control then SetNormalBlessings(pally, class, pname, index + 0) end end
						})
					end
				end
			end

			local shortname = strsplit("%-", pally)

			tinsert(menu, {
				text = format("%s%s%s", pre, shortname, suf),
				hasArrow = true,
				menuList = pallyMenu,
				checked = function()
					if PallyPower_NormalAssignments[pally] and PallyPower_NormalAssignments[pally][class] and PallyPower_NormalAssignments[pally][class][pname] then
						return true
					else
						SetNormalBlessings(pally, class, pname, 0)
					end
				end
			})
		end

		tinsert(menu, {text = _G.CANCEL, func = function() end, isNotRadio = true, notCheckable = 1})

		-- anchor the menu to the clicked cell (part of the main window) instead of
		-- the cursor, so it appears attached to the assignment window.
		LUIDDM:EasyMenu(menu, PallyPower.menuFrame, btn, 0, 0, "MENU")

	elseif (mouseBtn == "RightButton") then
		for pally in pairs(AllPallys) do
			if PallyPower_NormalAssignments[pally] and PallyPower_NormalAssignments[pally][class] and PallyPower_NormalAssignments[pally][class][pname] then
				PallyPower_NormalAssignments[pally][class][pname] = nil
			end
			PallyPower:SendNormalBlessings(pally, class, pname)
			PallyPower:UpdateLayout()
		end
	end
end

function PallyPowerPlayerButton_OnClick(btn, mouseBtn)
	if InCombatLockdown() then return end

	local _, _, class, pnum = strfind(btn:GetName(), "PallyPowerBlessingsFrameClassGroup(.+)PlayerButton(.+)")
	class = tonumber(class)
	pnum = tonumber(pnum)
	local pname = classes[class][pnum].name

	PallyPowerGrid_NormalBlessingMenu(btn, mouseBtn, pname, class)
end

function PallyPowerPlayerButton_OnMouseWheel(btn, arg1)
	if InCombatLockdown() then return end

	local _, _, class, pnum = strfind(btn:GetName(), "PallyPowerBlessingsFrameClassGroup(.+)PlayerButton(.+)")
	class = tonumber(class)
	pnum = tonumber(pnum)
	local pname = classes[class][pnum].name
	PallyPower:PerformPlayerCycle(arg1, pname, class)
end

function PallyPowerGridButton_OnClick(btn, mouseBtn)
	if InCombatLockdown() then return end

	local _, _, pnum, class = strfind(btn:GetName(), "PallyPowerBlessingsFramePlayer(.+)Class(.+)")
	class = tonumber(class)
	pnum = tonumber(pnum)
	local pname = _G["PallyPowerBlessingsFramePlayer" .. pnum .. "Name"]:GetText()
	if not PallyPower:CanControl(pname) then
		return false
	end
	if (mouseBtn == "RightButton") then
		if PallyPower_Assignments and PallyPower_Assignments[pname] and PallyPower_Assignments[pname][class] then
			PallyPower_Assignments[pname][class] = 0
		end
		PallyPower:SendMessage("ASSIGN " .. pname .. " " .. class .. " 0")
		PallyPower:UpdateLayout()
	else
		PallyPower:PerformCycle(pname, class)
	end
end

function PallyPowerGridButton_OnMouseWheel(btn, arg1)
	if InCombatLockdown() then return end

	local _, _, pnum, class = strfind(btn:GetName(), "PallyPowerBlessingsFramePlayer(.+)Class(.+)")
	class = tonumber(class)
	pnum = tonumber(pnum)
	local pname = _G["PallyPowerBlessingsFramePlayer" .. pnum .. "Name"]:GetText()
	if not PallyPower:CanControl(pname) then
		return false
	end
	if (arg1 == -1) then --mouse wheel down
		PallyPower:PerformCycle(pname, class)
	else
		PallyPower:PerformCycleBackwards(pname, class)
	end
end

function PallyPowerBlessingsFrame_MouseUp()
	if (PallyPowerBlessingsFrame.isMoving) then
		PallyPowerBlessingsFrame:StopMovingOrSizing()
		PallyPowerBlessingsFrame.isMoving = false
	end
end

function PallyPowerBlessingsFrame_MouseDown(self, button)
	if (((not PallyPowerBlessingsFrame.isLocked) or (PallyPowerBlessingsFrame.isLocked == 0)) and (button == "LeftButton")) then
		PallyPowerBlessingsFrame:StartMoving()
		PallyPowerBlessingsFrame:SetClampedToScreen(true)
		PallyPowerBlessingsFrame.isMoving = true
	end
end

function PallyPowerBlessingsGrid_Update(self, elapsed)
	if not initialized then
		return
	end
	if PallyPowerBlessingsFrame:IsVisible() then
		local numPallys = 0
		local numMaxClass = 0
		for i = 1, PALLYPOWER_MAXCLASSES do
			local fname = "PallyPowerBlessingsFrameClassGroup" .. i
			_G[fname .. "ClassButtonIcon"]:SetTexture(PallyPower.ClassIcons[i])
			for j = 1, PALLYPOWER_MAXPERCLASS do
				local pbnt = fname .. "PlayerButton" .. j
				if classes[i] and classes[i][j] then
					local unit = classes[i][j]
					if unit.name then
						local shortname = Ambiguate(unit.name, "short")
						if unit.unitid:find("pet") then
							_G[pbnt .. "Text"]:SetText("|T132242:0|t "..shortname)
						else
							_G[pbnt .. "Text"]:SetText(shortname)
						end
					end
					local normal, greater = PallyPower:GetSpellID(i, unit.name)
					if normal ~= greater then
						_G[pbnt .. "Icon"]:SetTexture(PallyPower.NormalBlessingIcons[normal])
					else
						_G[pbnt .. "Icon"]:SetTexture("")
					end
					_G[pbnt]:Show()
				else
					_G[pbnt]:Hide()
				end
			end
			if classlist[i] then
				numMaxClass = math.max(numMaxClass, classlist[i])
			end
		end
		PallyPowerBlessingsFrame:SetScale(PallyPower.opt.configscale)
		for i, name in pairs(SyncList) do
			local fname = "PallyPowerBlessingsFramePlayer" .. i
			local SkillInfo = AllPallys[name]
			local BuffInfo = PallyPower_Assignments[name]
			local NormalBuffInfo = PallyPower_NormalAssignments[name]
			_G[fname .. "Name"]:SetText(name)
			if PallyPower:CanControl(name) then
				_G[fname .. "Name"]:SetTextColor(1, 1, 1)
			else
				if PallyPower:CheckLeader(name) then
					_G[fname .. "Name"]:SetTextColor(0, 1, 0)
				else
					_G[fname .. "Name"]:SetTextColor(1, 0, 0)
				end
			end
			_G[fname .. "Symbols"]:SetText(SkillInfo.symbols)
			_G[fname .. "Symbols"]:SetTextColor(1, 1, 0.5)
			for id = 1, PallyPower.isWrath and 4 or 6 do
				if SkillInfo[id] then
					_G[fname .. "Icon" .. id]:Show()
					_G[fname .. "Skill" .. id]:Show()
					local txt = SkillInfo[id].rank
					if SkillInfo[id].talent and (SkillInfo[id].talent + 0 > 0) then
						if PallyPower.isWrath and id > 2 then
							txt = SkillInfo[id].talent
						else
							txt = txt .. "+" .. SkillInfo[id].talent
						end
					end
					_G[fname .. "Skill" .. id]:SetText(txt)
				else
					_G[fname .. "Icon" .. id]:Hide()
					_G[fname .. "Skill" .. id]:Hide()
				end
			end
			if not AllPallys[name].AuraInfo then
				AllPallys[name].AuraInfo = {}
			end
			local AuraInfo = AllPallys[name].AuraInfo
			for id = 1, 3 do
				if AuraInfo[id] then
					_G[fname .. "AIcon" .. id]:Show()
					_G[fname .. "ASkill" .. id]:Show()
					local txt = AuraInfo[id].rank
					if AuraInfo[id].talent and (AuraInfo[id].talent + 0 > 0) then
						txt = txt .. "+" .. AuraInfo[id].talent
					end
					_G[fname .. "ASkill" .. id]:SetText(txt)
				else
					_G[fname .. "AIcon" .. id]:Hide()
					_G[fname .. "ASkill" .. id]:Hide()
				end
			end
			local aura = PallyPower_AuraAssignments[name]
			if (aura and aura > 0) then
				_G[fname .. "Aura1Icon"]:SetTexture(PallyPower.AuraIcons[aura])
			else
				_G[fname .. "Aura1Icon"]:SetTexture(nil)
			end
			if not AllPallys[name].CooldownInfo then
				AllPallys[name].CooldownInfo = {}
			end
			local CooldownInfo = AllPallys[name].CooldownInfo
			for id = 1, 2 do
				if CooldownInfo[id] then
					_G[fname .. "CIcon" .. id]:Show()
					_G[fname .. "CSkill" .. id]:Show()
					local txt
					if CooldownInfo[id].start and CooldownInfo[id].duration and CooldownInfo[id].start ~= 0 and CooldownInfo[id].duration ~= 0 then
						CooldownInfo[id].text = PallyPower:FormatTime(CooldownInfo[id].start + CooldownInfo[id].duration - GetTime())
						if CooldownInfo[id].start + CooldownInfo[id].duration - GetTime() < 1 then
							CooldownInfo[id].text = "|cff00ff00Ready|r"
						end
					else
						CooldownInfo[id].text = "|cff00ff00Ready|r"
					end
					if CooldownInfo[id].text then
						txt = CooldownInfo[id].text
					end
					-- points in the talent that improves the spell (Improved Lay on Hands)
					if txt and (CooldownInfo[id].talent or 0) > 0 then
						txt = txt .. " |cffffffff+" .. CooldownInfo[id].talent .. "|r"
					end
					_G[fname .. "CSkill" .. id]:SetText(txt)
				else
					_G[fname .. "CIcon" .. id]:Hide()
					_G[fname .. "CSkill" .. id]:Hide()
				end
			end
			for id = 1, PALLYPOWER_MAXCLASSES do
				if BuffInfo and BuffInfo[id] then
					_G[fname .. "Class" .. id .. "Icon"]:SetTexture(PallyPower.BlessingIcons[BuffInfo[id]])
				else
					_G[fname .. "Class" .. id .. "Icon"]:SetTexture(nil)
				end
				local found
			end
			i = i + 1
			numPallys = numPallys + 1
		end
		PallyPowerBlessingsFrame:SetHeight(14 + 24 + 56 + (numPallys * 100) + 22 + 13 * numMaxClass + (PallyPower.extraBottomHeight or 0))
		_G["PallyPowerBlessingsFramePlayer1"]:SetPoint("TOPLEFT", 8, -80 - 13 * numMaxClass)
		for i = 1, PALLYPOWER_MAXCLASSES do
			_G["PallyPowerBlessingsFrameClassGroup" .. i .. "Line"]:SetHeight(56 + 13 * numMaxClass)
		end
		_G["PallyPowerBlessingsFrameAuraGroup1Line"]:SetHeight(56 + 13 * numMaxClass)
		for i = 1, PALLYPOWER_MAXPERCLASS do
			local fname = "PallyPowerBlessingsFramePlayer" .. i
			if i <= numPallys then
				_G[fname]:Show()
			else
				_G[fname]:Hide()
			end
		end
		PallyPowerBlessingsFrameFreeAssign:SetChecked(PallyPower.opt.freeassign)
	end
end

function PallyPower_StartScaling(self, button)
	if button == "RightButton" then
		PallyPower.opt.configscale = 0.9
		local c = _G["PallyPowerBlessingsFrame"]
		c:ClearAllPoints()
		c:SetPoint("CENTER", "UIParent", "CENTER", 0, 0)
		PallyPowerBlessingsFrame:Show()
	end
	if button == "LeftButton" then
		self:LockHighlight()
		PallyPower.FrameToScale = self:GetParent()
		PallyPower.ScalingWidth = self:GetParent():GetWidth() * PallyPower.FrameToScale:GetParent():GetEffectiveScale()
		PallyPower.ScalingHeight = self:GetParent():GetHeight() * PallyPower.FrameToScale:GetParent():GetEffectiveScale()
		PallyPowerScalingFrame:Show()
	end
end

function PallyPower_StopScaling(self, button)
	if button == "LeftButton" then
		PallyPowerScalingFrame:Hide()
		PallyPower.FrameToScale = nil
		self:UnlockHighlight()
	end
end

function PallyPower_ScaleFrame(scale)
	local frame = PallyPower.FrameToScale
	local oldscale = frame:GetScale() or 1
	local framex = (frame:GetLeft() or PallyPowerPerOptions.XPos) * oldscale
	local framey = (frame:GetTop() or PallyPowerPerOptions.YPos) * oldscale
	frame:SetScale(scale)
	if frame:GetName() == "PallyPowerBlessingsFrame" then
		frame:SetClampedToScreen(true)
		frame:SetPoint("TOPLEFT", "UIParent", "BOTTOMLEFT", framex / scale, framey / scale)
		PallyPower.opt.configscale = scale
	end
end

function PallyPower_ScalingFrame_Update(self, elapsed)
	if not PallyPower.ScalingTime then
		PallyPower.ScalingTime = 0
	end
	PallyPower.ScalingTime = PallyPower.ScalingTime + elapsed
	if PallyPower.ScalingTime > 0.25 then
		PallyPower.ScalingTime = 0
		local frame = PallyPower.FrameToScale
		local oldscale = frame:GetEffectiveScale()
		local framex, framey, cursorx, cursory = frame:GetLeft() * oldscale, frame:GetTop() * oldscale, GetCursorPosition()
		if PallyPower.ScalingWidth > PallyPower.ScalingHeight then
			if (cursorx - framex) > 32 then
				local newscale = (cursorx - framex) / PallyPower.ScalingWidth
				if newscale < 0.5 then
					PallyPower_ScaleFrame(0.5)
				else
					PallyPower_ScaleFrame(newscale)
				end
			end
		else
			if (framey - cursory) > 32 then
				local newscale = (framey - cursory) / PallyPower.ScalingHeight
				if newscale < 0.5 then
					PallyPower_ScaleFrame(0.5)
				else
					PallyPower_ScaleFrame(newscale)
				end
			end
		end
	end
end

-------------------------------------------------------------------
-- Main Functionality
-------------------------------------------------------------------
function PallyPower:ReportChannels()
	local channels = {GetChannelList()}
	PallyPower_ChanNames = {}
	PallyPower_ChanNames[0] = "None"
	for i = 1, #channels / 3 do
		local chanName = channels[i * 3 - 1]
		if chanName ~= "LookingForGroup" and chanName ~= "General" and chanName ~= "Trade" and chanName ~= "LocalDefense" and chanName ~= "WorldDefense" and chanName ~= "GuildRecruitment" then
			PallyPower_ChanNames[i] = chanName
		end
	end
	return PallyPower_ChanNames
end

function PallyPower:Report(type, chanNum)
	if not type then
		if GetNumGroupMembers() > 0 then
			-- No "INSTANCE_CHAT" on 2.4.3; see the note in PallyPower:SendMessage.
			if IsInRaid() then
				type = "RAID"
			elseif IsInGroup() then
				type = "PARTY"
			end
			if self:CheckLeader(self.player) and type ~= "INSTANCE_CHAT" then
				if #SyncList > 0 then
					SendChatMessage(L["--- Paladin assignments ---"], type)
					local list = {}
					for name in pairs(AllPallys) do
						local blessings
						for i = 1, self.isWrath and 4 or 6 do
							list[i] = 0
						end
						for id = 1, PALLYPOWER_MAXCLASSES do
							local bid = PallyPower_Assignments[name][id]
							if bid and bid > 0 then
								list[bid] = list[bid] + 1
							end
						end
						for id = 1, self.isWrath and 4 or 6 do
							if (list[id] > 0) then
								if (blessings) then
									blessings = blessings .. ", "
								else
									blessings = ""
								end
								local spell = self.Spells[id]
								blessings = blessings .. spell
							end
						end
						if not (blessings) then
							blessings = "Nothing"
						end
						SendChatMessage(name .. ": " .. blessings, type)
					end
					SendChatMessage(L["--- End of assignments ---"], type)
				end
			else
				if type == "INSTANCE_CHAT" then
					self:Print("Blessings Report is disabled in Battlegrounds.")
				elseif type == "RAID" then
					self:Print("You are not the raid leader or do not have raid assist.")
				else
					self:Print(ERR_NOT_LEADER)
				end
			end
		else
			if type == "RAID" then
				self:Print(ERR_NOT_IN_RAID)
			else
				self:Print(ERR_NOT_IN_GROUP)
			end
		end
	else
		if ((type and (type ~= "INSTANCE_CHAT" or type ~= "RAID" or type ~= "PARTY")) and chanNum and (IsInRaid() or IsInGroup())) then
			SendChatMessage(L["--- Paladin assignments ---"], type, nil, chanNum)
			local list = {}
			for name in pairs(AllPallys) do
				local blessings
				for i = 1, self.isWrath and 4 or 6 do
					list[i] = 0
				end
				for id = 1, PALLYPOWER_MAXCLASSES do
					local bid = PallyPower_Assignments[name][id]
					if bid and bid > 0 then
						list[bid] = list[bid] + 1
					end
				end
				for id = 1, self.isWrath and 4 or 6 do
					if (list[id] > 0) then
						if (blessings) then
							blessings = blessings .. ", "
						else
							blessings = ""
						end
						local spell = self.Spells[id]
						blessings = blessings .. spell
					end
				end
				if not (blessings) then
					blessings = "Nothing"
				end
				SendChatMessage(name .. ": " .. blessings, type, nil, chanNum)
			end
			SendChatMessage(L["--- End of assignments ---"], type, nil, chanNum)
		elseif not IsInGroup() then
			self:Print(ERR_NOT_IN_GROUP)
		elseif not IsInRaid() then
			self:Print(ERR_NOT_IN_RAID)
		end
	end
end

function PallyPower:PerformCycle(name, class, skipzero)
	local shift = (IsShiftKeyDown() and PallyPowerBlessingsFrame:IsMouseOver())
	local control = (IsControlKeyDown() and PallyPowerBlessingsFrame:IsMouseOver())
	local cur
	if shift then
		class = 5
	end
	if not PallyPower_Assignments[name] then
		PallyPower_Assignments[name] = {}
	end
	if not PallyPower_Assignments[name][class] then
		cur = 0
	else
		cur = PallyPower_Assignments[name][class]
	end
	PallyPower_Assignments[name][class] = 0
	for testB = cur + 1, self.isWrath and 5 or 7 do
		cur = testB
		if self:CanBuff(name, testB) and (self:NeedsBuff(class, testB) or shift or control) then
			do
				break
			end
		end
	end
	if (self.isWrath and cur == 5) or (not self.isWrath and cur == 7) then
		if skipzero then
			if self:CanBuff(name, 1) then
				if self.opt.SmartBuffs and (class == 1 or class == 2 or (self.isWrath and class == 10)) then
					cur = 2
				else
					cur = 1
				end
			elseif self:CanBuff(name, 2) then
				if self.opt.SmartBuffs and (class == 3 or (self.isVanilla and class == 6) or class == 7 or class == 8) then
					cur = 1
				else
					cur = 2
				end
			end
		else
			cur = 0
		end
	end
	if shift then
		for testC = 1, PALLYPOWER_MAXCLASSES do
			PallyPower_Assignments[name][testC] = cur
		end
		local msgQueue
		msgQueue =
			C_Timer.NewTimer(
			2.0,
			function()
				self:SendMessage("MASSIGN " .. name .. " " .. PallyPower_Assignments[name][class])
				self:UpdateLayout()
				msgQueue:Cancel()
			end
		)
	else
		PallyPower_Assignments[name][class] = cur
		local msgQueue
		msgQueue =
			C_Timer.NewTimer(
			2.0,
			function()
				self:SendMessage("ASSIGN " .. name .. " " .. class .. " " .. PallyPower_Assignments[name][class])
				self:UpdateLayout()
				msgQueue:Cancel()
			end
		)
	end
end

function PallyPower:PerformCycleBackwards(name, class, skipzero)
	local shift = (IsShiftKeyDown() and PallyPowerBlessingsFrame:IsMouseOver())
	local control = (IsControlKeyDown() and PallyPowerBlessingsFrame:IsMouseOver())
	local cur
	if shift then
		class = 5
	end
	if name and not PallyPower_Assignments[name] then
		PallyPower_Assignments[name] = {}
	end
	if not PallyPower_Assignments[name][class] then
		cur = self.isWrath and 5 or 7
	else
		cur = PallyPower_Assignments[name][class]
		local testB
		if self:CanBuff(name, 1) then
			if self.opt.SmartBuffs and (class == 1 or class == 2 or (self.isWrath and class == 10)) then
				testB = 2
			else
				testB = 1
			end
		elseif self:CanBuff(name, 2) then
			if self.opt.SmartBuffs and (class == 3 or (self.isVanilla and class == 6) or class == 7 or class == 8) then
				testB = 1
			else
				testB = 2
			end
		else
			testB = 0
		end
		if cur == 0 or skipzero and cur == testB then
			cur = self.isWrath and 5 or 7
		end
	end
	PallyPower_Assignments[name][class] = 0
	for testC = cur - 1, 0, -1 do
		cur = testC
		if self:CanBuff(name, testC) and (self:NeedsBuff(class, testC) or shift or control) then
			do
				break
			end
		end
	end
	if shift then
		for testC = 1, PALLYPOWER_MAXCLASSES do
			PallyPower_Assignments[name][testC] = cur
		end
		local msgQueue
		msgQueue =
			C_Timer.NewTimer(
			2.0,
			function()
				self:SendMessage("MASSIGN " .. name .. " " .. PallyPower_Assignments[name][class])
				self:UpdateLayout()
				msgQueue:Cancel()
			end
		)
	else
		PallyPower_Assignments[name][class] = cur
		local msgQueue
		msgQueue =
			C_Timer.NewTimer(
			2.0,
			function()
				self:SendMessage("ASSIGN " .. name .. " " .. class .. " " .. PallyPower_Assignments[name][class])
				self:UpdateLayout()
				msgQueue:Cancel()
			end
		)
	end
end

function PallyPower:PerformPlayerCycle(delta, pname, class)
	local control = (IsControlKeyDown() and PallyPowerBlessingsFrame:IsMouseOver())
	local blessing = 0
	if not isPally then
		return
	end
	if PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][pname] then
		blessing = PallyPower_NormalAssignments[self.player][class][pname]
	end
	local count
	-- Can't give Blessing of Sacrifice to yourself
	if self.isWrath then
		count = 5
	else
		if pname == self.player then
			count = 7
		else
			count = 8
		end
	end
	local test = (blessing - delta) % count
	while not (PallyPower:CanBuff(self.player, test) and PallyPower:NeedsBuff(class, test, pname) or control) and test > 0 do
		test = (test - delta) % count
		if test == blessing then
			test = 0
			break
		end
	end
	SetNormalBlessings(self.player, class, pname, test)
end

function PallyPower:AssignPlayerAsClass(pname, pclass, tclass)
	local greater, target, targetsorted, freepallies = {}, {}, {}, {}
	for pally, classes in pairs(PallyPower_Assignments) do
		if AllPallys[pally] and classes[tclass] and classes[tclass] > 0 then
			target[classes[tclass]] = pally
			tinsert(targetsorted, classes[tclass])
		end
	end
	tsort(
		targetsorted,
		function(a, b)
			return a == 2 or a == 1 and b ~= 2
		end
	)
	for pally, info in pairs(AllPallys) do
		if PallyPower_Assignments[pally] and PallyPower_Assignments[pally][pclass] then
			local blessing = PallyPower_Assignments[pally][pclass]
			greater[blessing] = pally
			if not target[blessing] then
				freepallies[pally] = info
			end
		else
			freepallies[pally] = info
		end
	end
	for _, blessing in pairs(targetsorted) do
		if greater[blessing] then
			local pally = greater[blessing]
			if PallyPower_NormalAssignments[pally] and PallyPower_NormalAssignments[pally][pclass] and PallyPower_NormalAssignments[pally][pclass][pname] then
				SetNormalBlessings(pally, pclass, pname, 0)
			end
		else
			local maxname, maxrank, maxtalent = nil, 0, 0
			local targetpally = target[blessing]
			for pally, blessinginfo in pairs(freepallies) do
				local blessinginfo = blessinginfo[blessing]
				local rank, talent = 0, 0
				if blessinginfo then
					rank, talent = blessinginfo.rank, blessinginfo.talent
				end
				if rank > maxrank or (rank == maxrank and talent > maxtalent) or pally == targetpally then
					maxname = pally
					maxrank = rank
					maxtalent = talent
				end
			end
			if maxname then
				freepallies[maxname] = nil
				SetNormalBlessings(maxname, pclass, pname, blessing)
			end
		end
	end
end

function PallyPower:CanBuff(name, test)
	if (self.isWrath and test == 10) or (not self.isWrath and test == 9) then
		return true
	end
	if (not AllPallys[name][test]) or (AllPallys[name][test].rank == 0) then
		return false
	end
	return true
end

function PallyPower:CanBuffBlessing(spellId, gspellId, unitId, config)
	if unitId and spellId or gspellId then
		local normSpell, greatSpell
		if UnitLevel(unitId) >= 60 then
			if spellId > 0 then
				if not self.isWrath and spellId == 7 and GetUnitName(unitId, false) == self.player then
					normSpell = nil
				else
					normSpell = self.Spells[spellId]
				end
			else
				normSpell = nil
			end
			if gspellId > 0 then
				greatSpell = self.GSpells[gspellId]
			else
				greatSpell = nil
			end
			return normSpell, greatSpell
		end
		if spellId > 0 then
			for _, v in pairs(self.NormalBuffs[spellId]) do
				if IsSpellKnown(v[2]) or config then
					if UnitLevel(unitId) >= v[1] then
						local spellName = GetSpellInfo(v[2])
						local spellRank = GetSpellSubtext(v[2])
						-- 2.4.3: rank may be unresolvable (GetSpellSubtext nil); fall
						-- back to the bare name, which casts the highest known rank.
						if spellName then
							if spellId == 3 or spellId == 4 or not spellRank or spellRank == "" then
								normSpell = spellName
							else
								normSpell = spellName .. "(" .. spellRank .. ")"
							end
						end
						if not self.isWrath and spellId == 7 and GetUnitName(unitId, false) == self.player then
							normSpell = nil
						end
						break
					else
						normSpell = nil
					end
				end
			end
		else
			normSpell = nil
		end
		if gspellId > 0 and UnitLevel(unitId) > 49 then
			for _, v in pairs(self.GreaterBuffs[gspellId]) do
				if IsSpellKnown(v[2]) then
					if UnitLevel(unitId) >= v[1] then
						local gspellName = GetSpellInfo(v[2])
						local gspellRank = GetSpellSubtext(v[2])
						-- 2.4.3: rank may be unresolvable; bare name casts highest rank.
						if gspellName then
							if gspellId == 3 or gspellId == 4 or not gspellRank or gspellRank == "" then
								greatSpell = gspellName
							else
								greatSpell = gspellName .. "(" .. gspellRank .. ")"
							end
						end
						break
					else
						greatSpell = nil
					end
				end
			end
		else
			greatSpell = nil
		end
		return normSpell, greatSpell
	end
end

function PallyPower:NeedsBuff(class, test, playerName)
	if (self.isWrath and test == 10) or (not self.isWrath and test == 9) or test == 0 then
		return true
	end
	if self.opt.SmartBuffs then
		-- no wisdom for warriors, rogues, and death knights
		if (class == 1 or class == 2 or (self.isWrath and class == 10)) and test == 1 then
			return false
		end
		-- no might for casters (and hunters in Classic)
		if (class == 3 or class == 7 or class == 8) and test == 2 then -- removed (self.isVanilla and class == 6) or
			return false
		end
	end
	if playerName then
		for pname, classes in pairs(PallyPower_NormalAssignments) do
			if AllPallys[pname] and not pname == self.player then
				for _, tnames in pairs(classes) do
					for _, blessing_id in pairs(tnames) do
						if blessing_id == test then
							return false
						end
					end
				end
			end
		end
	end
	for name, skills in pairs(PallyPower_Assignments) do
		if (AllPallys[name]) and ((skills[class]) and (skills[class] == test)) then
			return false
		end
	end
	return true
end

function PallyPower:ScanTalents()
	local numTabs = GetNumTalentTabs()
	for t = 1, numTabs do
		for i = 1, GetNumTalents(t) do
			local _, textureID = GetTalentInfo(t, i)
			if textureID then
				PallyPower_Talents[strlower(textureID)] = {t, i}
			end
		end
	end
end

-- 2.4.3: GetSpellInfo(<name>) / GetSpellSubtext(<name>) cannot tell whether the
-- player knows a spell or at which rank (the compat shim echoes any name back
-- and has no rank for it), so every paladin used to report all six blessings at
-- rank 1. Read the spellbook itself instead: name -> highest known rank + icon.
local function ScanSpellBook()
	local book = {}
	local bookType = BOOKTYPE_SPELL or "spell"
	local i = 1
	while true do
		local name, rankText = GetSpellName(i, bookType)
		if not name then
			break
		end
		-- spells without ranks (Kings, Salvation, Concentration...) count as rank 1
		local rank = tonumber(string.match(rankText or "", "(%d+)")) or 1
		local entry = book[name]
		if not entry then
			entry = {rank = rank}
			book[name] = entry
		elseif rank > entry.rank then
			entry.rank = rank
		end
		if not entry.texture then
			entry.texture = GetSpellTexture(i, bookType)
		end
		i = i + 1
	end
	return book
end

-- points spent in the talent that shares its icon with the given spell
local function TalentPointsByTexture(texture)
	local loc = texture and PallyPower_Talents[strlower(texture)]
	if not loc then
		return 0
	end
	return select(5, GetTalentInfo(loc[1], loc[2])) or 0
end

-- every talent's spent points in one string; a change means the talents were
-- respecced or the spec was switched
local function TalentSignature()
	local sig = {}
	for t = 1, GetNumTalentTabs() do
		for i = 1, GetNumTalents(t) do
			sig[#sig + 1] = select(5, GetTalentInfo(t, i)) or 0
		end
	end
	return table.concat(sig)
end

-- polled once a second from ButtonsUpdate: no client event is guaranteed on a
-- server-side spec switch
function PallyPower:CheckTalentsChanged()
	if not initialized or not isPally then
		return
	end
	if TalentSignature() ~= self.talentSignature then
		self:SPELLS_CHANGED()
	end
end

function PallyPower:ScanSpells()
	--self:Debug("[ScanSpells]")
	if isPally then
		-- the icon -> talent map is rebuilt on every scan: at login OnEnable runs
		-- before the client has the talents, and a map filled only there stayed
		-- empty, so the improved points showed up only after /reload
		self:ScanTalents()
		self.talentSignature = TalentSignature()
		local book = ScanSpellBook()
		local RankInfo = {}
		for i = 1, #self.Spells do -- find max spell ranks
			local known = self.Spells[i] and book[self.Spells[i]]
			if known then -- only blessings the player has actually learned
				RankInfo[i] = {}
				local talent = 0
				-- only for Wisdom, Might, Sanctuary blessings
				if i == 1 or i == 2 or i == 6 then
					talent = TalentPointsByTexture(known.texture)
				end
				RankInfo[i].talent = talent
				RankInfo[i].rank = known.rank
			end
		end
		self:SyncAdd(self.player)
		AllPallys[self.player] = RankInfo
		AllPallys[self.player].AuraInfo = {}
		for i = 1, PALLYPOWER_MAXAURAS do -- find max ranks/talents for auaras
			local known = self.Auras[i] and book[self.Auras[i]]
			if known then
				AllPallys[self.player].AuraInfo[i] = {}
				local talent = 0
				if i == 1 or i == 2 or i == 3 or i == 7 then
					talent = TalentPointsByTexture(known.texture)
				end
				AllPallys[self.player].AuraInfo[i].talent = talent
				AllPallys[self.player].AuraInfo[i].rank = known.rank
			end
		end
		if not AllPallys[self.player].CooldownInfo then
			AllPallys[self.player].CooldownInfo = {}
		end
		local CooldownInfo = AllPallys[self.player].CooldownInfo
		for cd, spells in pairs(self.Cooldowns) do
			for _, spell in pairs(spells) do
				if IsSpellKnown(spell) then
					CooldownInfo[cd] = {}
				end
			end
		end
		if CooldownInfo[1] then -- Improved Lay on Hands shares the spell's icon
			local loh = GetSpellInfo(633)
			local known = loh and book[loh]
			CooldownInfo[1].talent = known and TalentPointsByTexture(known.texture) or 0
		end
		isPally = true
		if not AllPallys[self.player].subgroup then
			AllPallys[self.player].subgroup = 1
		end
	end
	initialized = true
end

function PallyPower:ScanCooldowns()
	--self:Debug("[ScanCooldowns]")
	if not initialized or not isPally then
		return
	end
	local CooldownInfo = AllPallys[self.player].CooldownInfo
	for cd, spells in pairs(self.Cooldowns) do
		for _, spell in pairs(spells) do
			if CooldownInfo[cd] then
				local start, duration = GetSpellCooldownByID(spell)
				if start then
					CooldownInfo[cd].start = start
					CooldownInfo[cd].duration = duration
					CooldownInfo[cd].remaining = math.max(start + duration - GetTime(), 0)
					break
				end
			end
		end
	end
end

function PallyPower:ScanInventory()
	if not initialized or not isPally then
		return
	end
	--self:Debug("[ScanInventory]")
	PP_Symbols = GetItemCount(21177)
	AllPallys[self.player].symbols = PP_Symbols
end

function PallyPower:SendSelf(sender)
	if not initialized or GetNumGroupMembers() == 0 then
		return
	else
		if PallyPower:CheckLeader(self.player) then
			self:SendMessage("PPLEADER " .. self.player)
		end
		if not isPally then
			return
		end
	end
	local leader = self:CheckLeader(sender)
	if sender and not leader then
		--self:Debug("[SendSelf] - WHISPER: " .. sender)
	else
		--self:Debug("[SendSelf] - GROUP")
	end
	local s = ""
	local SkillInfo = AllPallys[self.player]
	for i = 1, self.isWrath and 4 or 6 do
		if not SkillInfo[i] then
			s = s .. "nn"
		else
			s = s .. format("%x%x", SkillInfo[i].rank, SkillInfo[i].talent)
		end
	end
	s = s .. "@"
	if not PallyPower_Assignments[self.player] then
		PallyPower_Assignments[self.player] = {}
		for i = 1, PALLYPOWER_MAXCLASSES do
			PallyPower_Assignments[self.player][i] = 0
		end
	end
	local BuffInfo = PallyPower_Assignments[self.player]
	for i = 1, PALLYPOWER_MAXCLASSES do
		if not BuffInfo[i] or BuffInfo[i] == 0 then
			s = s .. "n"
		else
			s = s .. BuffInfo[i]
		end
	end
	if sender and not leader then
		self:SendMessage("SELF " .. s, "WHISPER", sender)
	else
		self:SendMessage("SELF " .. s)
	end
	s = ""
	local AuraInfo = AllPallys[self.player].AuraInfo
	for i = 1, PALLYPOWER_MAXAURAS do
		if not AuraInfo[i] then
			s = s .. "nn"
		else
			s = s .. format("%x%x", AuraInfo[i].rank, AuraInfo[i].talent)
		end
	end
	if not PallyPower_AuraAssignments[self.player] then
		PallyPower_AuraAssignments[self.player] = 0
	end
	s = s .. "@" .. PallyPower_AuraAssignments[self.player]
	if sender and not leader then
		self:SendMessage("ASELF " .. s, "WHISPER", sender)
	else
		self:SendMessage("ASELF " .. s)
	end
	local AssignList = {}
	if PallyPower_NormalAssignments[self.player] then
		for class_id, tnames in pairs(PallyPower_NormalAssignments[self.player]) do
			for tname, blessing_id in pairs(tnames) do
				tinsert(AssignList, format("%s %s %s %s", self.player, class_id, tname, blessing_id))
			end
		end
	end
	local count = table.getn(AssignList)
	if count > 0 then
		local offset = 1
		repeat
			if sender and not leader then
				self:SendMessage("NASSIGN " .. table.concat(AssignList, "@", offset, min(offset + 4, count)), "WHISPER", sender)
			else
				self:SendMessage("NASSIGN " .. table.concat(AssignList, "@", offset, min(offset + 4, count)))
			end
			offset = offset + 5
		until offset > count
	end
	if GetNumGroupMembers() > 0 then
		PP_Symbols = GetItemCount(21177)
		AllPallys[self.player].symbols = PP_Symbols
		AllPallys[self.player].freeassign = self.opt.freeassign
		local CooldownInfo, Cooldowns
		if #AllPallys[self.player].CooldownInfo > 0 then
			local s = ""
			CooldownInfo = AllPallys[self.player].CooldownInfo
			for i = 1, 2 do
				if CooldownInfo[i] then
					if not CooldownInfo[i].duration then
						s = s .. ":n"
					else
						s = s .. ":" .. CooldownInfo[i].duration
					end
					if not CooldownInfo[i].remaining then
						s = s .. ":n"
					else
						s = s .. ":" .. CooldownInfo[i].remaining
					end
				else
					s = s .. ":n:n"
				end
				Cooldowns = s
			end
		else
			Cooldowns = ":n:n:n:n"
		end
		-- trailing field: Improved Lay on Hands points (older builds ignore it)
		CooldownInfo = AllPallys[self.player].CooldownInfo
		Cooldowns = Cooldowns .. ":" .. ((CooldownInfo[1] and CooldownInfo[1].talent) or 0)

		if sender and not leader then
			--self:Debug("[SendFreeAssign] - WHISPER: " .. sender)
			if self.opt.freeassign then
				self:SendMessage("FREEASSIGN YES | SYMCOUNT " .. PP_Symbols .. " | COOLDOWNS" .. Cooldowns, "WHISPER", sender)
			else
				self:SendMessage("FREEASSIGN NO | SYMCOUNT " .. PP_Symbols .. " | COOLDOWNS" .. Cooldowns, "WHISPER", sender)
			end
		else
			--self:Debug("[SendFreeAssign] - GROUP")
			if self.opt.freeassign then
				self:SendMessage("FREEASSIGN YES | SYMCOUNT " .. PP_Symbols .. " | COOLDOWNS" .. Cooldowns)
			else
				self:SendMessage("FREEASSIGN NO | SYMCOUNT " .. PP_Symbols .. " | COOLDOWNS" .. Cooldowns)
			end
		end
	end
end

-- Exchange with the original 2.4.3 PallyPower (2.01.00) -------------------------
-- The old addon reads "PLPWR" from PARTY/RAID only (never WHISPER), does not know
-- PASSIGN, wants SYMCOUNT and FREEASSIGN as separate messages, and numbers the
-- blessings Wisdom, Might, Salvation, Light, Kings, Sanctuary (no Sacrifice).
local TO_LEGACY = {[0] = 0, 1, 2, 5, 3, 4, 6, 0}
local FROM_LEGACY = {[0] = 0, 1, 2, 4, 5, 3, 6}
local LEGACY_CLASSES = 10

local newPeers = {} -- players heard on commPrefix: their "PLPWR" copies are ignored
local portPeers = {} -- players with a build of this version that predates commPrefix
local lastSelf = {}
local legacyOnly = false

local function MapSkill(map, skill)
	return map[tonumber(skill) or 0] or 0
end

local function MapAssign(map, assign)
	return (string.gsub(assign, "%d", function(d)
		local id = MapSkill(map, d)
		return id == 0 and "n" or tostring(id)
	end))
end

-- "SELF <rank+talent pairs by blessing>@<blessing by class>[@<spec>]"
local function MapSelf(map, msg)
	local _, _, numbers, assign = strfind(msg, "^SELF ([0-9a-fn]*)@([0-9n]*)")
	if not numbers then
		return nil
	end
	local pairsById = {}
	for i = 1, 6 do
		local pair = strsub(numbers, i * 2 - 1, i * 2)
		pairsById[map[i]] = #pair == 2 and pair or "nn"
	end
	return "SELF " .. table.concat(pairsById, "", 1, 6) .. "@" .. MapAssign(map, assign)
end

local function MapNormal(map, msg)
	local list = {}
	for pname, class, tname, skill in string.gmatch(strsub(msg, 9), "([^@]*) ([^@]*) ([^@]*) ([^@]*)") do
		tinsert(list, format("%s %s %s %d", pname, class, tname, MapSkill(map, skill)))
	end
	return "NASSIGN " .. table.concat(list, "@")
end

-- commands that both versions share, with the blessing ids renumbered
local function MapCommon(map, msg)
	if strfind(msg, "^SELF ") then
		return MapSelf(map, msg)
	elseif strfind(msg, "^NASSIGN ") then
		return MapNormal(map, msg)
	end
	local _, _, head, skill = strfind(msg, "^(M?ASSIGN .*) (%d+)$")
	if head then
		return head .. " " .. MapSkill(map, skill)
	end
end

-- our message -> list of messages for the old addon (empty: it has no counterpart)
local function ToLegacy(msg)
	if msg == "REQ" then
		return {msg}
	elseif strfind(msg, "^CLEAR") then
		return {"CLEAR"}
	elseif strfind(msg, "^FREEASSIGN") then
		local _, _, free, symbols = strfind(msg, "^FREEASSIGN (%a+) | SYMCOUNT (%d+)")
		return free and {"SYMCOUNT " .. symbols, "FREEASSIGN " .. free} or {}
	elseif strfind(msg, "^PASSIGN") then
		local _, _, name, assign = strfind(msg, "^PASSIGN (.*)@([0-9n]*)")
		if not name then
			return {}
		end
		-- most common blessing for every class at once, then the classes that differ
		local skills, count, common = {}, {}, 0
		for i = 1, LEGACY_CLASSES do
			local id = MapSkill(TO_LEGACY, strsub(assign, i, i))
			skills[i] = id
			count[id] = (count[id] or 0) + 1
			if count[id] > (count[common] or 0) then
				common = id
			end
		end
		local list = {"MASSIGN " .. name .. " " .. common}
		for i = 1, LEGACY_CLASSES do
			if skills[i] ~= common then
				tinsert(list, "ASSIGN " .. name .. " " .. i .. " " .. skills[i])
			end
		end
		return list
	end
	return {MapCommon(TO_LEGACY, msg)}
end

-- message of the old addon -> our format (nil: nothing to do)
local function FromLegacy(msg)
	if msg == "CLEARROLES" then
		return nil -- would match "^CLEAR" and wipe the assignments
	end
	return MapCommon(FROM_LEGACY, msg) or msg
end

-- only a build of this version sends these on "PLPWR"
local function IsPortMessage(msg, distribution)
	return distribution == "WHISPER" or msg == "CLEAR SKIP" or strfind(msg, "^PASSIGN") or strfind(msg, "^ASELF") or
		strfind(msg, "^AASSIGN") or strfind(msg, "^PPLEADER") or strfind(msg, "| SYMCOUNT")
end

-- A build of this version sends every message twice: on commPrefix and, in the
-- old format, on "PLPWR". The second copy must be dropped. It used to be dropped
-- for anybody ever heard on commPrefix, which also silenced a player who went
-- back to the old addon on the same character (or was answering an old REQ).
-- Now only the exact copies that a commPrefix message announces are dropped.
local expectedCopies = {} -- sender -> list of {text, time}
local COPY_TTL, COPY_MAX = 120, 60

local function ExpectLegacyCopies(sender, msg)
	local list = expectedCopies[sender]
	if not list then
		list = {}
		expectedCopies[sender] = list
	end
	local now = GetTime()
	while list[1] and (now - list[1][2] > COPY_TTL or #list > COPY_MAX) do
		tremove(list, 1)
	end
	for _, text in ipairs(ToLegacy(msg)) do
		tinsert(list, {text, now})
	end
end

local function IsExpectedCopy(sender, msg)
	local list = expectedCopies[sender]
	if not list then
		return false
	end
	local now = GetTime()
	for i = 1, #list do
		if list[i][1] == msg and now - list[i][2] <= COPY_TTL then
			tremove(list, i)
			return true
		end
	end
	return false
end

local legacyParse = false -- true while ParseMessage runs on an old-format message

function PallyPower:ParseLegacyMessage(sender, msg, distribution)
	if sender == self.player or IsExpectedCopy(sender, msg) then
		return
	end
	if newPeers[sender] then
		-- not a copy: the player runs the old addon now, or answers an old REQ in
		-- the old format only. Either way the blessing ids are the old ones.
		if msg == "REQ" then
			legacyOnly = true
			self:SendSelf()
			legacyOnly = false
			return
		end
		msg = FromLegacy(msg)
		if msg then
			legacyParse = true
			self:ParseMessage(sender, msg)
			legacyParse = false
		end
		return
	end
	if msg == "REQ" then
		-- the old addon ignores whispers: answer to the group, in its format only
		legacyOnly = true
		self:SendSelf()
		legacyOnly = false
		return
	end
	if not portPeers[sender] and IsPortMessage(msg, distribution) then
		portPeers[sender] = true
		-- the SELF before this message was read with the old ids: read it again
		if lastSelf[sender] then
			self:ParseMessage(sender, lastSelf[sender])
		end
	end
	if strfind(msg, "^SELF ") then
		lastSelf[sender] = msg
	end
	if not portPeers[sender] then
		msg = FromLegacy(msg)
	end
	if msg then
		self:ParseMessage(sender, msg)
	end
end

function PallyPower:ForgetPeers()
	twipe(newPeers)
	twipe(portPeers)
	twipe(expectedCopies)
	twipe(lastSelf)
end

function PallyPower:SendMessage(msg, type, target)
	if GetNumGroupMembers() == 0 then
		return
	end
	if not legacyOnly then
		if lastMsg == msg then
			return
		end
		lastMsg = msg
	end
	-- 2.4.3 (8606) has no "INSTANCE_CHAT" addon distribution (added in
	-- Cataclysm), and Details/WeakAuras replace the global IsInGroup with a
	-- version that ignores the category arg, so IsInGroup(LE_PARTY_CATEGORY_
	-- INSTANCE) wrongly reports an instance group. Use only the distributions
	-- this client knows, else SendAddonMessage errors "Unknown addon chat type".
	if target then
		ChatThrottleLib:SendAddonMessage("NORMAL", self.commPrefix, msg, "WHISPER", target)
		return
	end
	type = type or (IsInRaid() and "RAID" or "PARTY")
	-- one queue for both prefixes: the commPrefix copy has to arrive first
	if not legacyOnly then
		ChatThrottleLib:SendAddonMessage("NORMAL", self.commPrefix, msg, type, nil, self.commPrefix)
	end
	for _, text in ipairs(ToLegacy(msg)) do
		ChatThrottleLib:SendAddonMessage("NORMAL", self.legacyPrefix, text, type, nil, self.commPrefix)
	end
end

function PallyPower:SPELLS_CHANGED()
	--self:Debug("EVENT: SPELLS_CHANGED")
	if not initialized then
		PallyPower:ScanSpells()
		return
	end
	PallyPower:ScanSpells()
	PallyPower:ScanCooldowns()
	PallyPower:SendSelf()
	PallyPower:UpdateLayout()
end

function PallyPower:PLAYER_ENTERING_WORLD()
	--self:Debug("EVENT: PLAYER_ENTERING_WORLD")
	PallyPower.realm = GetNormalizedRealmName() --GetRealmName()
	self:UpdateLayout()
	self:UpdateRoster()
	self:ReportChannels()

end

function PallyPower:ZONE_CHANGED()
	if IsInRaid() then
		self.zone = GetRealZoneText()
		self:UpdateLayout()
		self:UpdateRoster()
	end
end

function PallyPower:ZONE_CHANGED_NEW_AREA()
	if IsInRaid() then
		self.zone = GetRealZoneText()
		self:UpdateLayout()
		self:UpdateRoster()
	end
end

function PallyPower:CHAT_MSG_ADDON(event, prefix, message, distribution, source)
	if prefix ~= self.commPrefix and prefix ~= self.legacyPrefix then
		return
	end
	local sender = Ambiguate(source, "none")
	if not sender or not (distribution == "PARTY" or distribution == "RAID" or distribution == "INSTANCE_CHAT" or distribution == "WHISPER") then
		return
	end
	if prefix == self.commPrefix then
		newPeers[sender] = true
		if distribution ~= "WHISPER" then
			ExpectLegacyCopies(sender, message)
		end
		self:ParseMessage(sender, message)
	else
		self:ParseLegacyMessage(sender, message, distribution)
	end
end

-- Announce our own blessings and ask the group for theirs, without dropping any
-- assignment (used after a login or /reload inside an existing group).
function PallyPower:ResyncGroup()
	if GetNumGroupMembers() == 0 then
		return
	end
	self:ScanSpells()
	self:ScanCooldowns()
	self:ScanInventory()
	self:SendSelf()
	self:SendMessage("REQ")
	self:UpdateLayout()
	self:UpdateRoster()
end

-- 2.4.3 roster handler (bucket of RAID_ROSTER_UPDATE / PARTY_MEMBERS_CHANGED):
-- turns the group size transitions into the GROUP_JOINED / GROUP_LEFT handlers
-- the addon was written for, and prunes paladins that left on every change.
function PallyPower:GroupRosterChanged()
	local inGroup = GetNumGroupMembers() > 0
	if inGroup and not wasInGroup then
		wasInGroup = true
		if (GetTime() - enabledAt) < 15 then
			-- the group shows up a moment after login: we were in it already
			self:ResyncGroup()
		else
			self:GROUP_JOINED()
		end
		return
	end
	if wasInGroup and not inGroup then
		wasInGroup = false
		PP_Leader = false
		self:GROUP_LEFT()
		return
	end
	self:UpdateAllPallys()
end

function PallyPower:GROUP_JOINED(event)
	--self:Debug("[Event] GROUP_JOINED")
	AllPallys = {}
	SyncList = {}
	PallyPower_NormalAssignments = {}
	self:ScanSpells()
	self:ScanCooldowns()
	self:ScanInventory()
	C_Timer.After(
		2.0,
		function()
			self:SendSelf()
			self:SendMessage("REQ")
			self:UpdateLayout()
			self:UpdateRoster()
		end
	)
	self.zone = GetRealZoneText()
end

function PallyPower:GROUP_LEFT(event)
	--self:Debug("[Event] GROUP_LEFT")
	self:ForgetPeers()
	AllPallys = {}
	SyncList = {}
	PallyPower_NormalAssignments = {}
	for pname in pairs(PallyPower_Assignments) do
		local match = false
		if pname == self.player then
			match = true
		end
		for i = 1, GetNumGuildMembers() do
			local name = Ambiguate(GetGuildRosterInfo(i), "short")
			if pname == name then
				match = true
				break
			end
		end
		if match == false then
			PallyPower_Assignments[pname] = nil
		end
	end
	self:ScanSpells()
	self:ScanCooldowns()
	self:ScanInventory()
	self:UpdateLayout()
	self:UpdateRoster()
end

function PallyPower:UpdateAllPallys()
	if not initialized then
		return
	end

	local units
	if IsInRaid() then
		units = raid_units
	else
		units = party_units
	end

	local countAllPallys = 0
	for _ in pairs(AllPallys) do countAllPallys = countAllPallys + 1 end

	local found = 0
	for _, unitid in pairs(units) do
		if unitid and (not unitid:find("pet")) and UnitExists(unitid) then
			if AllPallys[GetUnitName(unitid, true)] then found = found + 1 end
		end
	end

	if found < countAllPallys then -- Zid: if AllPallys count is reduced do a fresh setup
		C_Timer.After(
			0.5,
			function()
				AllPallys = {}
				SyncList = {}
				self:ScanSpells()
				self:ScanCooldowns()
				self:ScanInventory()
				self:SendSelf()
				self:SendMessage("REQ")
				self:UpdateLayout()
				self:UpdateRoster()
			end
		)
	end
end

-- Blessing name -> full duration, filled on first use (the name tables come
-- from PallyPowerValues.lua, loaded after this file).
local blessingDuration
local function BlessingDuration(spellName)
	if not blessingDuration then
		blessingDuration = {}
		for i = 1, 6 do
			local normal, greater = PallyPower.Spells[i], PallyPower.GSpells[i]
			if normal and normal ~= "" then blessingDuration[normal] = 10 * 60 end
			if greater and greater ~= "" then blessingDuration[greater] = 30 * 60 end
		end
	end
	return blessingDuration[spellName]
end

local function TrackBuff(name, spellName, duration)
	if not name then return end
	local buffs = trackedBuffs[name]
	if not buffs then
		buffs = {}
		trackedBuffs[name] = buffs
	end
	buffs[spellName] = {GetTime() + duration, duration}
end

-- 2.4.3 combat log: timestamp, event, srcGUID, srcName, srcFlags, dstGUID,
-- dstName, dstFlags, spellId, spellName, ...
function PallyPower:COMBAT_LOG_EVENT_UNFILTERED(event, _, subevent, _, _, _, _, destName, _, _, spellName)
	if subevent ~= "SPELL_CAST_SUCCESS" and subevent ~= "SPELL_AURA_APPLIED" and subevent ~= "SPELL_AURA_REMOVED" then
		return
	end
	if type(spellName) ~= "string" or not destName then return end
	local duration = BlessingDuration(spellName)
	if not duration then return end

	if subevent == "SPELL_AURA_REMOVED" then
		local buffs = trackedBuffs[destName]
		if buffs then buffs[spellName] = nil end
		return
	end

	TrackBuff(destName, spellName, duration)

	-- A greater blessing renews the buff on the whole class, and a renewed buff
	-- gets no SPELL_AURA_APPLIED on 2.4.3: restart the time for every member of
	-- the target's class that is in sight.
	if subevent == "SPELL_CAST_SUCCESS" and duration > 10 * 60 then
		for _, class in pairs(classes) do
			local found = false
			for _, unit in pairs(class) do
				if unit.unitid and UnitName(unit.unitid) == destName then
					found = true
					break
				end
			end
			if found then
				for _, unit in pairs(class) do
					if unit.unitid and UnitIsVisible(unit.unitid) then
						TrackBuff(UnitName(unit.unitid), spellName, duration)
					end
				end
				break
			end
		end
	end
end

function PallyPower:UNIT_SPELLCAST_SUCCEEDED(event, unitTarget, spellName, spellRank)
	-- 2.4.3: this event fires as (unit, spellName, spellRank) — there is no
	-- castGUID/spellID. Match the cooldown spells by name instead.
	if unitTarget and select(2, UnitClass(unitTarget)) == "PALADIN" then
		for _, spells in pairs(self.Cooldowns) do
			for _, spell in pairs(spells) do
				if spellName == GetSpellInfo(spell) then
					C_Timer.After(
						2.0,
						function()
							PallyPower:ScanCooldowns()
							if GetNumGroupMembers() > 0 then
								PallyPower:SendSelf()
							end
						end
					)
				end
			end
		end
	end
end

function PallyPower:PLAYER_ROLES_ASSIGNED(event)
	--self:Debug("[Event] PLAYER_ROLES_ASSIGNED")
	C_Timer.After(
		2.0,
		function()
			for name in pairs(leaders) do
				PP_Leader = false
				if name == self.player then
					self:SendSelf()
				end
			end
		end
	)
end

function PallyPower:ParseMessage(sender, msg)
	sender = self:RemoveRealmName(sender)

	if strfind(msg, "^PPLEADER") then
		local _, _, name = strfind(msg, "^PPLEADER (.*)")
		name = self:RemoveRealmName(name)
		if self:CheckLeader(name) then
			PP_Leader = true
		end
	end

	if (sender == self.player or sender == nil) or not initialized then return end

	--self:Debug("[Parse Message] sender: " .. sender .. " | msg: " .. msg)

	local leader = self:CheckLeader(sender)

	if msg == "REQ" then
		if IsInRaid() and IsInstanceGroup() and IsInInstance() then
			self:SendSelf()
		else
			self:SendSelf(sender)
		end
	end

	if strfind(msg, "^SELF") then
		PallyPower_NormalAssignments[sender] = {}
		PallyPower_Assignments[sender] = {}
		-- the old addon never sends auras or cooldowns, keep the tables present;
		-- an old-format SELF from a known peer must not drop what it sent before
		local known = legacyParse and AllPallys[sender]
		AllPallys[sender] = {AuraInfo = known and known.AuraInfo or {}, CooldownInfo = known and known.CooldownInfo or {}}
		self:SyncAdd(sender)
		local _, _, numbers, assign = strfind(msg, "SELF ([0-9a-fn]*)@([0-9n]*)")
		for i = 1, 6 do
			local rank = strsub(numbers, (i - 1) * 2 + 1, (i - 1) * 2 + 1)
			local talent = strsub(numbers, (i - 1) * 2 + 2, (i - 1) * 2 + 2)
			if rank ~= "n" then
				AllPallys[sender][i] = {}
				AllPallys[sender][i].rank = tonumber(rank, 16)
				AllPallys[sender][i].talent = tonumber(talent)
			end
		end
		if assign then
			for i = 1, PALLYPOWER_MAXCLASSES do
				local tmp = strsub(assign, i, i)
				if tmp == "n" or tmp == "" then
					tmp = 0
				end
				PallyPower_Assignments[sender][i] = tmp + 0
			end
		end
	end

	if strfind(msg, "^ASSIGN") then
		local _, _, name, class, skill = strfind(msg, "^ASSIGN (.*) (.*) (.*)")
		name = self:RemoveRealmName(name)
		if name ~= sender and not (leader or self.opt.freeassign) then
			return false
		end
		if not PallyPower_Assignments[name] then
			PallyPower_Assignments[name] = {}
		end
		class = class + 0
		skill = skill + 0
		PallyPower_Assignments[name][class] = skill
	end

	if strfind(msg, "^PASSIGN") then
		local _, _, name, assign = strfind(msg, "^PASSIGN (.*)@([0-9n]*)")
		name = self:RemoveRealmName(name)
		if name ~= sender and not (leader or self.opt.freeassign) then
			return false
		end
		if not PallyPower_Assignments[name] then
			PallyPower_Assignments[name] = {}
		end
		if assign then
			for i = 1, PALLYPOWER_MAXCLASSES do
				local tmp = strsub(assign, i, i)
				if tmp == "n" or tmp == "" then
					tmp = 0
				end
				PallyPower_Assignments[name][i] = tmp + 0
			end
		end
	end

	if strfind(msg, "^NASSIGN") then
		for pname, class, tname, skill in string.gmatch(strsub(msg, 9), "([^@]*) ([^@]*) ([^@]*) ([^@]*)") do
			local name = self:RemoveRealmName(pname)
			if name ~= sender and not (leader or self.opt.freeassign) then
				return
			end
			if not PallyPower_NormalAssignments[name] then
				PallyPower_NormalAssignments[name] = {}
			end
			class = class + 0
			if not PallyPower_NormalAssignments[name][class] then
				PallyPower_NormalAssignments[name][class] = {}
			end
			skill = skill + 0
			if skill == 0 then
				skill = nil
			end
			PallyPower_NormalAssignments[name][class][tname] = skill
		end
	end

	if strfind(msg, "^MASSIGN") then
		local _, _, name, skill = strfind(msg, "^MASSIGN (.*) (.*)")
		name = self:RemoveRealmName(name)
		if name ~= sender and not (leader or self.opt.freeassign) then
			return false
		end
		if not PallyPower_Assignments[name] then
			PallyPower_Assignments[name] = {}
		end
		skill = skill + 0
		for i = 1, PALLYPOWER_MAXCLASSES do
			PallyPower_Assignments[name][i] = skill
		end
	end

	if strfind(msg, "SYMCOUNT") then
		local _, _, symcount = strfind(msg, "SYMCOUNT ([0-9]*)")
		if AllPallys[sender] then
			if symcount == nil or symcount == "0" then
				AllPallys[sender].symbols = 0
			else
				AllPallys[sender].symbols = symcount
			end
		end
	end

	if strfind(msg, "COOLDOWNS") then
		local _, duration1, remaining1, duration2, remaining2, talent1 = strsplit(":", msg)
		if AllPallys[sender] then
			if not AllPallys[sender].CooldownInfo then
				AllPallys[sender].CooldownInfo = {}
			end
			if not AllPallys[sender].CooldownInfo[1] and remaining1 ~= "n" then
				AllPallys[sender].CooldownInfo[1] = {}
				duration1 = tonumber(duration1)
				remaining1 = tonumber(remaining1)
				AllPallys[sender].CooldownInfo[1].start = GetTime() - (duration1 - remaining1)
				AllPallys[sender].CooldownInfo[1].duration = duration1
			end
			if AllPallys[sender].CooldownInfo[1] then
				AllPallys[sender].CooldownInfo[1].talent = tonumber(talent1) or 0
			end
			if not AllPallys[sender].CooldownInfo[2] and remaining2 ~= "n" then
				AllPallys[sender].CooldownInfo[2] = {}
				duration2 = tonumber(duration2)
				remaining2 = tonumber(remaining2)
				AllPallys[sender].CooldownInfo[2].start = GetTime() - (duration2 - remaining2)
				AllPallys[sender].CooldownInfo[2].duration = duration2
			end
		end
	end

	if strfind(msg, "^CLEAR") then
		if leader then
			self:ClearAssignments(sender, strfind(msg, "SKIP"))
		elseif self.opt.freeassign then
			self:ClearAssignments(self.player, strfind(msg, "SKIP"))
		end
	end

	if strfind(msg, "FREEASSIGN YES") and AllPallys[sender] then
		AllPallys[sender].freeassign = true
	end

	if strfind(msg, "FREEASSIGN NO") and AllPallys[sender] then
		AllPallys[sender].freeassign = false
	end

	if strfind(msg, "^ASELF") then
		PallyPower_AuraAssignments[sender] = 0
		if AllPallys[sender] then
			if not AllPallys[sender].AuraInfo then
				AllPallys[sender].AuraInfo = {}
			end
			local _, _, numbers, assign = strfind(msg, "ASELF ([0-9a-fn]*)@([0-9n]*)")
			for i = 1, PALLYPOWER_MAXAURAS do
				local rank = strsub(numbers, (i - 1) * 2 + 1, (i - 1) * 2 + 1)
				local talent = strsub(numbers, (i - 1) * 2 + 2, (i - 1) * 2 + 2)
				if rank ~= "n" then
					AllPallys[sender].AuraInfo[i] = {}
					AllPallys[sender].AuraInfo[i].rank = tonumber(rank, 16)
					AllPallys[sender].AuraInfo[i].talent = tonumber(talent)
				end
			end
			if assign then
				if assign == "n" or assign == "" then
					assign = 0
				end
				PallyPower_AuraAssignments[sender] = assign + 0
			end
		end
	end

	if strfind(msg, "^AASSIGN") then
		local _, _, name, aura = strfind(msg, "^AASSIGN (.*) (.*)")
		name = self:RemoveRealmName(name)
		if name ~= sender and not (leader or self.opt.freeassign) then
			return false
		end
		if not PallyPower_AuraAssignments[name] then
			PallyPower_AuraAssignments[name] = {}
		end
		aura = aura + 0
		PallyPower_AuraAssignments[name] = aura
	end

	self:UpdateLayout()
end

function PallyPower:CanControl(name)
	if IsInstanceGroup() and IsInInstance() then
		return (name == self.player) or (AllPallys[name] and (AllPallys[name].freeassign == true))
	else
		if UnitIsGroupLeader(self.player) or UnitIsGroupAssistant(self.player) then
			return true
		else
			return (name == self.player) or (AllPallys[name] and (AllPallys[name].freeassign == true))
		end
	end
end

function PallyPower:CheckLeader(nick)
	if leaders[nick] == true then
		return true
	end
	-- The table is refilled by UpdateRoster a second after a roster event, so it
	-- can lag behind (a fresh group, a promotion). Ask the client directly as
	-- well, or an assignment sent by the leader in that window is refused.
	if not nick or (IsInstanceGroup() and IsInInstance()) then
		return false
	end
	local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
	if raid > 0 then
		for i = 1, raid do
			local name, rank = GetRaidRosterInfo(i)
			if name == nick then
				return (rank or 0) > 0
			end
		end
		return false
	end
	if nick == self.player then
		return IsPartyLeader and IsPartyLeader() and true or false
	end
	for i = 1, (GetNumPartyMembers and GetNumPartyMembers() or 0) do
		if UnitName("party" .. i) == nick then
			return UnitIsPartyLeader and UnitIsPartyLeader("party" .. i) and true or false
		end
	end
	return false
end

function PallyPower:CheckMainTanks(nick)
	return raidmaintanks[nick]
end

function PallyPower:CheckMainAssists(nick)
	return raidmainassists[nick]
end

function PallyPower:ClearAssignments(sender, skipAuras)
	local leader = self:CheckLeader(sender)
	for name in pairs(PallyPower_Assignments) do
		if leader or name == self.player then
			for i = 1, PALLYPOWER_MAXCLASSES do
				PallyPower_Assignments[name][i] = 0
			end
		end
	end
	for pname, classes in pairs(PallyPower_NormalAssignments) do
		if leader or pname == self.player then
			for _, tnames in pairs(classes) do
				for tname in pairs(tnames) do
					tnames[tname] = nil
				end
			end
		end
	end
	if skipAuras then return end
	for name in pairs(PallyPower_AuraAssignments) do
		if leader or name == self.player then
			PallyPower_AuraAssignments[name] = 0
		end
	end
end

function PallyPower:SyncClear()
	SyncList = {}
end

function PallyPower:SyncAdd(name)
	local chk = 0
	for _, v in ipairs(SyncList) do
		if v == name then
			chk = 1
		end
	end
	if chk == 0 then
		tinsert(SyncList, name)
		tsort(
			SyncList,
			function(a, b)
				return a < b
			end
		)
	end
end

function PallyPower:FormatTime(time)
	if not time or time < 0 or time == 9999 then
		return ""
	end
	local mins = floor(time / 60)
	local secs = time - (mins * 60)
	return format("%d:%02d", mins, secs)
end

function PallyPower:AddRealmName(unitID)
	local name, realm = strsplit("%-", unitID)
	realm = realm or self.realm

	return name .. "-" .. realm
end

function PallyPower:RemoveRealmName(unitID)
	local name, realm = strsplit("%-", unitID)
	if realm and realm ~= self.realm then
		return unitID
	else
		return name
	end
end

function PallyPower:GetClassID(class)
	for id, name in pairs(self.ClassID) do
		if (name == class) then
			return id
		end
	end
	return -1
end

function PallyPower:UpdateRoster()
	--self:Debug("UpdateRoster()")
	local units
	for i = 1, PALLYPOWER_MAXCLASSES do
		classlist[i] = 0
		classes[i] = {}
		classmaintanks[i] = false
	end
	if IsInRaid() then
		units = raid_units
	else
		units = party_units
	end
	twipe(roster)
	twipe(leaders)
	for _, unitid in pairs(units) do
		if unitid and UnitExists(unitid) then
			local tmp = {}
			tmp.unitid = unitid
			tmp.name = GetUnitName(unitid, true)
			local isPet = tmp.unitid:find("pet")
			local ShowPets = self.opt.ShowPets
			local pclass = (select(2, UnitClass(unitid)))
			if ShowPets or (not isPet) then
				tmp.class = pclass
				if isPet then
					if not PallyPower.petsShareBaseClass then
						tmp.class = "PET"
					end
					-- 2.4.3: the GUID is "0x" + 16 hex digits: type (4), entry (6),
					-- counter (6). For a real pet (F140) the entry field is the pet
					-- number, not the creature id, so the id list works only for the
					-- other creatures; a real pet is judged by its owner's class.
					local guid = UnitGUID(unitid) or ""
					local isRealPet = (strupper(strsub(guid, 3, 6)) == "F140")
					local npcId = (not isRealPet) and tonumber(strsub(guid, 7, 12), 16) or nil
					local ownerId = (unitid == "pet") and "player" or (gsub(unitid, "pet", ""))
					local ownerClass = (select(2, UnitClass(ownerId)))
					-- Mage and priest have only short-lived pets (Water Elemental,
					-- Shadowfiend), never buffed. 510 / 19668 / 1863: the same two and
					-- a Succubus that is not a warlock's own pet.
					if (isRealPet and (ownerClass == "MAGE" or ownerClass == "PRIEST")) or (npcId == 510) or (npcId == 19668) or (npcId == 1863) then
						tmp.class = false
					else
						-- 2.4.3: UnitBuff has no spell id, match Phase Shift (4511, Imp) by name
						local phaseShift = GetSpellInfo(4511) or "Phase Shift"
						local i = 1
						local buffName = UnitBuff(unitid, i)
						while buffName do
							if buffName == phaseShift then
								tmp.class = false
								break
							end
							i = i + 1
							buffName = UnitBuff(unitid, i)
						end
					end
				end
			end
			if IsInRaid() and (not isPet) then
				local n = select(3, unitid:find("(%d+)"))
				tmp.name, tmp.rank, tmp.subgroup = GetRaidRosterInfo(n)
				tmp.zone = select(7, GetRaidRosterInfo(n))
				
				if self.opt.hideHighGroups then
					local maxPlayerCount = (select(5, GetInstanceInfo()))
					if maxPlayerCount and (maxPlayerCount > 5) then
						local numVisibleSubgroups = math.ceil(maxPlayerCount/5)
						if not (tmp.subgroup <= numVisibleSubgroups) then
							tmp.class = nil
						end
					end
				end
				
				local raidtank = select(10, GetRaidRosterInfo(n))
				tmp.tank = ((raidtank == "MAINTANK") or (self.opt.mainAssist and (raidtank == "MAINASSIST")))
				
				local class = self:GetClassID(pclass)
				-- Warriors and Death Knights
				if (class == 1 or (self.isWrath and class == 10)) then
					if (raidmaintanks[tmp.name] == true) then
						if PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] == self.opt.mainTankSpellsW then
							if PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainTankGSpellsW and (raidtank == "MAINTANK" and self.opt.mainTank) then
							else
								SetNormalBlessings(self.player, class, tmp.name, 0)
								raidmaintanks[tmp.name] = false
							end
						end
					end
					if (raidmainassists[tmp.name] == true) then
						if PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] == self.opt.mainAssistSpellsW then
							if PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainAssistGSpellsW and (raidtank == "MAINASSIST" and self.opt.mainAssist) then
							else
								SetNormalBlessings(self.player, class, tmp.name, 0)
								raidmainassists[tmp.name] = false
							end
						end
					end
					if (raidtank == "MAINTANK" and self.opt.mainTank) then
						if (PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainTankGSpellsW and (raidmaintanks[tmp.name] == false or raidmaintanks[tmp.name] == nil)) or (PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] ~= self.opt.mainTankSpellsW and raidmaintanks[tmp.name] == true) then
							SetNormalBlessings(self.player, class, tmp.name, self.opt.mainTankSpellsW)
							raidmaintanks[tmp.name] = true
						end
					end
					if (raidtank == "MAINASSIST" and self.opt.mainAssist) then
						if (PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainAssistGSpellsW and (raidmainassists[tmp.name] == false or raidmainassists[tmp.name] == nil)) or (PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] ~= self.opt.mainAssistSpellsW and raidmainassists[tmp.name] == true) then
							SetNormalBlessings(self.player, class, tmp.name, self.opt.mainAssistSpellsW)
							raidmainassists[tmp.name] = true
						end
					end
				end
				-- Druids and Paladins
				if (class == 4 or class == 5) then
					if (raidmaintanks[tmp.name] == true) then
						if PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] == self.opt.mainTankSpellsDP then
							if PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainTankGSpellsDP and (raidtank == "MAINTANK" and self.opt.mainTank) then
							else
								SetNormalBlessings(self.player, class, tmp.name, 0)
								raidmaintanks[tmp.name] = false
							end
						end
					end
					if (raidmainassists[tmp.name] == true) then
						if PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] == self.opt.mainAssistSpellsDP then
							if PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainAssistGSpellsDP and (raidtank == "MAINASSIST" and self.opt.mainAssist) then
							else
								SetNormalBlessings(self.player, class, tmp.name, 0)
								raidmainassists[tmp.name] = false
							end
						end
					end
					if (raidtank == "MAINTANK" and self.opt.mainTank) then
						if (PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainTankGSpellsDP and (raidmaintanks[tmp.name] == false or raidmaintanks[tmp.name] == nil)) or (PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] ~= self.opt.mainTankSpellsDP and raidmaintanks[tmp.name] == true) then
							if (self.player == tmp.name and self.opt.mainTankSpellsDP == 7) then
								SetNormalBlessings(self.player, class, tmp.name, 0)
							else
								SetNormalBlessings(self.player, class, tmp.name, self.opt.mainTankSpellsDP)
							end
							raidmaintanks[tmp.name] = true
						end
					end
					if (raidtank == "MAINASSIST" and self.opt.mainAssist) then
						if (PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][class] == self.opt.mainAssistGSpellsDP and (raidmainassists[tmp.name] == false or raidmainassists[tmp.name] == nil)) or (PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][class] and PallyPower_NormalAssignments[self.player][class][tmp.name] ~= self.opt.mainAssistSpellsDP and raidmainassists[tmp.name] == true) then
							if (self.player == tmp.name and self.opt.mainTankSpellsDP == 7) then
								SetNormalBlessings(self.player, class, tmp.name, 0)
							else
								SetNormalBlessings(self.player, class, tmp.name, self.opt.mainAssistSpellsDP)
							end
							raidmainassists[tmp.name] = true
						end
					end
				end

				if raidtank == "MAINTANK" then
					classmaintanks[class] = true
				end
			else
				tmp.rank = UnitIsGroupLeader(unitid) and 2 or 0
				tmp.subgroup = 1
				-- A raid pet sits in its owner's subgroup: with "hide high groups" on, the pet of
				-- a player outside the subgroups of this raid is hidden together with him.
				if isPet and IsInRaid() then
					local owner = tonumber((select(3, unitid:find("(%d+)"))))
					local ownerGroup = owner and select(3, GetRaidRosterInfo(owner))
					if ownerGroup then
						tmp.subgroup = ownerGroup
						if self.opt.hideHighGroups then
							local maxPlayerCount = (select(5, GetInstanceInfo()))
							if maxPlayerCount and (maxPlayerCount > 5) and (ownerGroup > math.ceil(maxPlayerCount/5)) then
								tmp.class = nil
							end
						end
					end
				end
			end
			if tmp.class == "PALADIN" and (not isPet) then
				if AllPallys[tmp.name] then
					AllPallys[tmp.name].subgroup = tmp.subgroup
				end
			end
			if tmp.name and (tmp.rank > 0) then
				if IsInstanceGroup() and IsInInstance() then
				else
					leaders[tmp.name] = true
					if tmp.name == self.player and PP_Leader == false then
						PP_Leader = true
					end
				end
			end
			if tmp.class and tmp.subgroup then
				tinsert(roster, tmp)
				for i = 1, PALLYPOWER_MAXCLASSES do
					if tmp.class == self.ClassID[i] then
						tmp.visible = false
						tmp.hasbuff = false
						tmp.specialbuff = false
						tmp.dead = false
						classlist[i] = classlist[i] + 1
						tinsert(classes[i], tmp)
					end
				end
			end
		end
	end
	self:UpdateLayout()
end

function PallyPower:ScanClass(classID)
	for _, unit in pairs(classes[classID]) do
		if unit.unitid then
			local spellID, gspellID = self:GetSpellID(classID, unit.name)
			local spell = self.Spells[spellID]
			local spell2 = self.GSpells[spellID]
			local gspell = self.GSpells[gspellID]
			local isMainTank = false
			if IsInRaid() then
				local n = select(3, unit.unitid:find("(%d+)"))
				if unit.zone then
					unit.zone = select(7, GetRaidRosterInfo(n))
				end
			end
			unit.inrange = IsSpellInRange(spell, unit.unitid) == 1
			unit.visible = UnitIsVisible(unit.unitid) and UnitIsConnected(unit.unitid)
			unit.dead = UnitIsDeadOrGhost(unit.unitid)
			unit.hasbuff = self:IsBuffActive(spell, spell2, unit.unitid)
			unit.specialbuff = (spellID ~= gspellID)
		end
	end
end

-- A strip between the auto buff button and the class buttons with the auto
-- buff switches: combat mode and "Wait for Players". Plain (not secure) frames.
function PallyPower:CreateAutoBuffOptions()
	local strip = CreateFrame("Frame", "PallyPowerAutoOptions", self.Header)
	strip:SetFrameStrata("LOW")
	strip:Hide()
	self.autoOptions = strip

	local function MakeToggle(name, title, text, onClick)
		local b = CreateFrame("Button", name, strip)
		b:SetBackdrop({
			bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 8, edgeSize = 8,
			insets = {left = 2, right = 2, top = 2, bottom = 2},
		})
		b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:RegisterForClicks("LeftButtonUp")
		b:SetScript("OnClick", onClick)
		b:SetScript("OnEnter", function()
			GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
			GameTooltip:SetText(title, 1, 1, 1)
			GameTooltip:AddLine(text, nil, nil, nil, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return b
	end

	strip.enable = MakeToggle("PallyPowerAutoOptionsEnable", L["Auto buff"],
		L["Enabled: the auto buff button casts blessings. Disabled: the button does nothing."],
		function() PallyPower:ToggleAutoBuffActive() end)
	strip.combat = MakeToggle("PallyPowerAutoOptionsCombat", L["Auto buff in combat"],
		L["On: in combat the button casts on the target picked when the fight started. Off: the button does nothing in combat."],
		function() PallyPower:ToggleAutoBuffCombat() end)
	strip.wait = MakeToggle("PallyPowerAutoOptionsWait", L["Wait for Players"],
		L["If this option is enabled then the Auto Buff Button and the Class Buff Button(s) will not auto buff a Greater Blessing if recipient(s) are not within the Paladins range (100yds). This range check excludes AFK, Dead and Offline players."],
		function()
			PallyPower.opt.autobuff.waitforpeople = not PallyPower.opt.autobuff.waitforpeople
			PallyPower:UpdateAutoBuffCombatGlow()
		end)
end

function PallyPower:CreateLayout()
	--self:Debug("CreateLayout()")
	-- 2.4.3 backport: the original hover cascade was built on the 3.0+ secure
	-- restricted environment (SecureHandler*Template + _onenter/_onstate/_onhide
	-- snippets + AddToAutoHide/RegisterAutoHide). None of that exists on 8606.
	-- The client's own 2.4.3 templates do the same job, in and out of combat:
	-- SecureAnchorEnterTemplate (mouse over) and SecureStateHeaderTemplate (shows
	-- and hides its children by state), see SetupStateHeaders().
	self.Header = _G["PallyPowerFrame"]
	self.autoButton = CreateFrame("Button", "PallyPowerAuto", self.Header, "SecureActionButtonTemplate, PallyPowerAutoButtonTemplate")
	self.autoButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	self:CreateAutoBuffOptions()
	self.rfButton = CreateFrame("Button", "PallyPowerRF", self.Header, "PallyPowerRFButtonTemplate")
	self.rfButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	self.auraButton = CreateFrame("Button", "PallyPowerAura", self.Header, "PallyPowerAuraButtonTemplate")
	self.auraButton:RegisterForClicks("LeftButtonUp")
	self.classButtons = {}
	self.playerButtons = {}
	self.playerHeaders = {}
	for cbNum = 1, PALLYPOWER_MAXCLASSES do
		-- create class buttons
		local cButton = CreateFrame("Button", "PallyPowerC" .. cbNum, self.Header, "SecureActionButtonTemplate, SecureAnchorEnterTemplate, PallyPowerButtonTemplate")
		cButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		cButton:EnableMouseWheel(1)
		self.classButtons[cbNum] = cButton
		self.playerButtons[cbNum] = {}
		self.playerHeaders[cbNum] = {}
		local pButtons = self.playerButtons[cbNum]
		for pbNum = 1, PALLYPOWER_MAXPERCLASS do
			local pButton = CreateFrame("Button", "PallyPowerC" .. cbNum .. "P" .. pbNum, UIParent, "SecureActionButtonTemplate, SecureAnchorEnterTemplate, PallyPowerPopupTemplate")
			pButton:SetParent(cButton)
			pButton:SetFrameStrata("DIALOG")
			-- AnyUp: the mouse wheel reaches the button as a key binding click
			-- with the buttons "wu" / "wd" (see SetupStateHeaders)
			pButton:RegisterForClicks("AnyUp")
			-- no OnMouseWheel here: the wheel has to fall through to the bindings
			pButton:EnableMouseWheel(false)
			pButton:Hide()
			pButtons[pbNum] = pButton
		end -- by pbNum
	end -- by classIndex
	self:SetupFanout()
	self:SetupStateHeaders()
	self:UpdateLayout()
end

-- The hover menu, the same in and out of combat. Addon code cannot show or
-- hide a casting button in combat, the client's own templates can.
--
-- Main header, state 0 = no list, state N = the player list of class button N.
--   A class button is a SecureAnchorEnterTemplate: mouse over it sends its
--   number to the header ("state-anchor"), which becomes the state. Mouse out
--   starts a delayed return to 0 that waits while the mouse is over any class
--   or player button ("delayhover").
--
-- Every player button sits in a header of its own, shown by the main header in
-- the state of its class button. The state of that small header is the normal
-- blessing picked for the player: 0-7 (0 = the blessing of the class), +10
-- while the mouse is over the button. In the +10 states the header binds the
-- mouse wheel to clicks of the player button ("wu" / "wd"), and those clicks
-- step the state through the blessings the player may get. A right click casts
-- the blessing of the current state ("statebutton2" -> "n1".."n7"). So the
-- wheel picks and the right click casts in combat too. PollPlayerPicks() reads
-- the states and copies the picks into the assignments. (The header's own
-- StateChanged callback is not used: it would taint the client code that runs
-- after it and get the next Show() blocked in combat.)
local WHEEL_MAX = 7 -- normal blessings 1..7, as in PerformPlayerCycle

function PallyPower:SetupStateHeaders()
	if self.stateHeader or InCombatLockdown() or not self.classButtons then return end
	self.playerPick = {}
	for cb = 1, PALLYPOWER_MAXCLASSES do
		self.playerPick[cb] = {}
	end
	local header = CreateFrame("Frame", "PallyPowerStateHeader", self.Header, "SecureStateHeaderTemplate")
	header:SetWidth(1)
	header:SetHeight(1)
	header:SetPoint("CENTER", self.Header, "CENTER", 0, 0)
	header:SetAttribute("state", "0")
	header:SetAttribute("statemap-anchor", "$input")
	header:SetAttribute("statemap-anchor-leave", ";")
	header:SetAttribute("delaystatemap-anchor-leave", "*:0")
	header:SetAttribute("delaytimemap-anchor-leave", "*:0.3")
	header:SetAttribute("delayhovermap-anchor-leave", "*:true")
	header:Show()

	local enterMap, leaveMap, remap = {}, {}, {}
	for k = 0, WHEEL_MAX do
		enterMap[#enterMap + 1] = k .. ":" .. (10 + k)
		leaveMap[#leaveMap + 1] = (10 + k) .. ":" .. k
		if k > 0 then
			remap[#remap + 1] = k .. "," .. (10 + k) .. ":n" .. k
		end
	end
	enterMap, leaveMap, remap = table.concat(enterMap, ";"), table.concat(leaveMap, ";"), table.concat(remap, ";")

	for cb = 1, PALLYPOWER_MAXCLASSES do
		local cButton = self.classButtons[cb]
		local shown = cButton:IsShown()
		header:SetAttribute("addchild", cButton) -- re-parents the button to the header
		cButton:SetFrameStrata("LOW")
		if shown then cButton:Show() else cButton:Hide() end
		cButton:SetAttribute("anchorchild", header)
		cButton:SetAttribute("*childstate-OnEnter", "^" .. cb)
		cButton:SetAttribute("*childstate-OnLeave", "^leave")
		for pb, pButton in ipairs(self.playerButtons[cb]) do
			local sub = CreateFrame("Frame", "PallyPowerC" .. cb .. "P" .. pb .. "State", header, "SecureStateHeaderTemplate")
			sub:SetWidth(1)
			sub:SetHeight(1)
			sub:SetPoint("CENTER", self.Header, "CENTER", 0, 0)
			sub:SetAttribute("state", "0")
			sub:SetAttribute("statemap-anchor-enter", enterMap)
			sub:SetAttribute("statemap-anchor-leave", leaveMap)
			sub:SetAttribute("statebindings", "10-" .. (10 + WHEEL_MAX) .. ":wheel;*:none")
			sub:SetAttribute("showstates", "99") -- a state that never comes
			header:SetAttribute("addchild", sub)
			sub:SetAttribute("addchild", pButton)
			pButton:SetFrameStrata("DIALOG")
			pButton:SetAttribute("anchorchild", sub)
			pButton:SetAttribute("*childstate-OnEnter", "^enter")
			pButton:SetAttribute("*childstate-OnLeave", "^leave")
			pButton:SetAttribute("bindings-wheel", "MOUSEWHEELUP:wu;MOUSEWHEELDOWN:wd")
			pButton:SetAttribute("*statebutton2", remap)
			-- ctrl + right click: back to the blessing of the class
			pButton:SetAttribute("ctrl-statebutton2", "rst")
			pButton:SetAttribute("*newstate-rst", "0-" .. WHEEL_MAX .. ":0;*:10")
			pButton:Hide()
			self.playerHeaders[cb][pb] = sub
		end
	end
	self.stateHeader = header
end

-- Wheel steps for one player: the blessings 1..7 this paladin has and the
-- player may get, plus 0. Returns the "newstate" rules of the wheel up and the
-- wheel down clicks for the hovered states (10..17).
function PallyPower:WheelRules(allowed)
	local up, down = {}, {}
	for k = 0, WHEEL_MAX do
		local nxt, prv
		for i = 1, #allowed do
			if allowed[i] > k then nxt = allowed[i] break end
		end
		for i = #allowed, 1, -1 do
			if allowed[i] < k then prv = allowed[i] break end
		end
		nxt = nxt or allowed[1]
		prv = prv or allowed[#allowed]
		down[#down + 1] = (10 + k) .. ":" .. (10 + nxt)
		up[#up + 1] = (10 + k) .. ":" .. (10 + prv)
	end
	return table.concat(up, ";"), table.concat(down, ";")
end

-- Out of combat: what the wheel and the right click of one player button do.
function PallyPower:ConfigurePlayerButton(cbNum, pbNum, classIndex, unit)
	local pButton = self.playerButtons[cbNum][pbNum]
	local sub = self.playerHeaders and self.playerHeaders[cbNum] and self.playerHeaders[cbNum][pbNum]
	if not sub or InCombatLockdown() then return end
	local known = AllPallys[self.player]
	local allowed = {0}
	local tankNoSalv = (not self.isWrath) and IsInRaid() and (not self.opt.SalvInCombat) and classmaintanks[unit.unitid] == true
	for k = 1, WHEEL_MAX do
		local spell
		if known and self:CanBuff(self.player, k) and not (k == 7 and unit.name == self.player) and not (k == 4 and tankNoSalv) then
			spell = self:CanBuffBlessing(k, 0, unit.unitid)
			if spell and self:NeedsBuff(classIndex, k, unit.name) then
				allowed[#allowed + 1] = k
			end
		end
		pButton:SetAttribute("*type-n" .. k, "spell")
		pButton:SetAttribute("*unit-n" .. k, unit.unitid)
		pButton:SetAttribute("*spell-n" .. k, spell)
	end
	local up, down = self:WheelRules(allowed)
	pButton:SetAttribute("*newstate-wu", up)
	pButton:SetAttribute("*newstate-wd", down)
	self:SyncPlayerState(cbNum, pbNum, classIndex, unit)
end

-- Out of combat: bring the small header in line with the assignment, and make
-- the plain right click (state 0) cast the blessing of the class.
function PallyPower:SyncPlayerState(cbNum, pbNum, classIndex, unit)
	local sub = self.playerHeaders and self.playerHeaders[cbNum] and self.playerHeaders[cbNum][pbNum]
	if not sub or InCombatLockdown() then return end
	local pButton = self.playerButtons[cbNum][pbNum]
	local state = tonumber(sub:GetAttribute("state")) or 0
	-- a wheel pick not yet seen by PollPlayerPicks goes into the assignments
	-- first, otherwise the old assignment would undo it here
	if state % 10 ~= (self.playerPick[cbNum][pbNum] or 0) then
		self.playerPick[cbNum][pbNum] = state % 10
		self:PlayerPicked(cbNum, pbNum, state % 10, true)
	end
	local assigned = 0
	local mine = PallyPower_NormalAssignments[self.player]
	if mine and mine[classIndex] and mine[classIndex][unit.name] then
		assigned = tonumber(mine[classIndex][unit.name]) or 0
	end
	if assigned < 0 or assigned > WHEEL_MAX then assigned = 0 end
	local hovered = state >= 10
	-- a button hidden or moved from under the mouse gets no "mouse out": its
	-- header would keep the wheel bound
	if hovered and not (pButton:IsVisible() and MouseIsOver(pButton)) then
		hovered = false
	end
	local want = assigned + (hovered and 10 or 0)
	self.playerPick[cbNum][pbNum] = assigned
	if want ~= state then
		sub:SetAttribute("state", tostring(want))
	end
	local _, classSpell = self:GetSpellID(classIndex)
	local nSpell = self:CanBuffBlessing(classSpell, 0, unit.unitid)
	if classSpell == 4 and (not self.isWrath) and IsInRaid() and (not self.opt.SalvInCombat) and classmaintanks[unit.unitid] == true then
		nSpell = nil
	end
	pButton:SetAttribute("spell2", nSpell)
end

-- The wheel or ctrl + right click picked another normal blessing for a
-- player. Works in combat: the assignment is plain addon data.
function PallyPower:PlayerPicked(cbNum, pbNum, picked, quiet)
	local pButton = self.playerButtons[cbNum][pbNum]
	local classID = pButton:GetAttribute("classID")
	local playerID = pButton:GetAttribute("playerID")
	if not (classID and playerID and classID > 0 and playerID > 0) then return end
	local unit = classes[classID] and classes[classID][playerID]
	if not (unit and unit.name) then return end
	local mine = PallyPower_NormalAssignments[self.player]
	local assigned = mine and mine[classID] and mine[classID][unit.name] or 0
	if picked == assigned then return end
	SetNormalBlessings(self.player, classID, unit.name, picked)
	if picked == 0 then
		-- SetNormalBlessings tells the others only about a blessing that is set
		self:SendNormalBlessings(self.player, classID, unit.name)
	end
	if not quiet then
		self:UpdatePButton(pButton, pButton:GetName(), classID, playerID)
	end
end

-- Ten times a second, in and out of combat: the picks of the open list.
function PallyPower:PollPlayerPicks()
	local header = self.stateHeader
	if not header then return end
	local cb = tonumber(header:GetAttribute("state")) or 0
	if cb < 1 or cb > PALLYPOWER_MAXCLASSES then return end
	for pb, sub in ipairs(self.playerHeaders[cb]) do
		local pick = (tonumber(sub:GetAttribute("state")) or 0) % 10
		if pick ~= (self.playerPick[cb][pb] or 0) then
			self.playerPick[cb][pb] = pick
			self:PlayerPicked(cb, pb, pick)
		end
	end
end

-- Called from PLAYER_REGEN_DISABLED, the last moment a button can be set up.
-- With the combat mode on, the left click of a class button is fixed for the
-- fight: the greater blessing somebody lacks, else the normal one somebody
-- lacks, else the greater one. The player lists open by mouse over as always.
function PallyPower:ArmCombatButtons()
	if InCombatLockdown() or not self.classButtons then return end
	if not (isPally and self.opt.autobuff.combat) then return end
	for cb = 1, PALLYPOWER_MAXCLASSES do
		local cButton = self.classButtons[cb]
		local classID = cButton:GetAttribute("classID")
		if cButton:GetAttribute("Display") == 1 and classID and classID > 0 then
			self:ButtonPreClick(cButton, "LeftButton")
			if not cButton:GetAttribute("macrotext1") then
				self:ButtonPostClick(cButton, "LeftButton")
			end
		end
	end
end

function PallyPower:PLAYER_REGEN_ENABLED()
	self:ClearAutoBuffPreset()
	-- the layout could not be built or refreshed during the fight
	self:SetupStateHeaders()
	self:UpdateLayout()
end

-- The class buttons can be hidden until the mouse is over the auto button
-- (option "show class buttons" off). That part is plain addon code and works
-- out of combat only; the player lists are driven by the state header.
function PallyPower:SetupFanout()
	local pp = self
	local driver = CreateFrame("Frame")
	driver.elapsed = 0
	driver:SetScript("OnUpdate", function(self, e)
		self.elapsed = self.elapsed + e
		if self.elapsed < 0.1 then return end
		self.elapsed = 0
		pp:PollPlayerPicks()
		if InCombatLockdown() then return end

		if pp.autoButton and pp.autoButton:IsShown() and MouseIsOver(pp.autoButton) then
			pp:RevealClassButtons()
		elseif not pp:MouseOverFanout() then
			pp:HideFanout()
		end
	end)
	pp.fanoutDriver = driver
end

function PallyPower:MouseOverFanout()
	if self.autoButton and MouseIsOver(self.autoButton) then return true end
	for cb = 1, PALLYPOWER_MAXCLASSES do
		local cButton = self.classButtons[cb]
		if cButton:IsShown() and MouseIsOver(cButton) then return true end
		for _, pb in ipairs(self.playerButtons[cb]) do
			if pb:IsVisible() and MouseIsOver(pb) then return true end
		end
	end
	return false
end

function PallyPower:RevealClassButtons()
	if InCombatLockdown() then return end
	for cbNum = 1, PALLYPOWER_MAXCLASSES do
		local cButton = self.classButtons[cbNum]
		if cButton:GetAttribute("Display") == 1 then
			cButton:Show()
		end
	end
end

function PallyPower:HideFanout()
	if InCombatLockdown() then return end
	if self.opt.display.showClassButtons then return end
	for cb = 1, PALLYPOWER_MAXCLASSES do
		self.classButtons[cb]:Hide()
	end
end

function PallyPower:CountClasses()
	local val = 0
	if not classes then
		return 0
	end
	for i = 1, PALLYPOWER_MAXCLASSES do
		if classlist[i] and classlist[i] > 0 then
			val = val + 1
		end
	end
	return val
end

function PallyPower:UpdateLayout()
	--self:Debug("UpdateLayout()")
	if InCombatLockdown() then return end
	-- roster/bucket events can fire before CreateLayout has built the buttons
	if not self.classButtons then return end
	self:SetupStateHeaders() -- no-op once built; the first try may fall into a fight

	PallyPowerFrame:SetScale(self.opt.buffscale)
	local x = self.opt.display.buttonWidth
	local y = self.opt.display.buttonHeight
	local point = "TOPLEFT"
	local pointOpposite = "BOTTOMLEFT"
	local layout = self.Layouts[self.opt.layout]
	-- the auto buff options strip sits between the auto button and the first
	-- class button; the class buttons move half a cell away to make room
	local autoShown = isPally and self.opt.enabled and self.opt.autobuff.autobutton and ((GetNumGroupMembers() == 0 and self.opt.ShowWhenSolo) or (GetNumGroupMembers() > 0 and self.opt.ShowInParty))
	local dirX = layout.c[1].x - layout.ab.x
	local dirY = layout.c[1].y - layout.ab.y
	dirX = (dirX > 0 and 1) or (dirX < 0 and -1) or 0
	dirY = (dirY > 0 and 1) or (dirY < 0 and -1) or 0
	if dirY ~= 0 then dirX = 0 end
	local stripShown = autoShown and (dirX ~= 0 or dirY ~= 0) and self.autoOptions
	-- disabled: one "Disable" toggle (half a cell); enabled: the switch plus the
	-- combat and wait toggles under it (a whole cell)
	local autoActive = (self.opt.autobuff.active ~= false)
	local stripW = (autoActive or dirY ~= 0) and x or (x / 2)
	local stripH = (autoActive or dirX ~= 0) and y or (y / 2)
	local shiftX = stripShown and (dirX * stripW) or 0
	local shiftY = stripShown and (dirY * stripH) or 0
	for cbNum = 1, PALLYPOWER_MAXCLASSES do
		local cx = layout.c[cbNum].x
		local cy = layout.c[cbNum].y
		local cButton = self.classButtons[cbNum]
		self:SetButton("PallyPowerC" .. cbNum)
		cButton.x = cx * x + shiftX
		cButton.y = cy * y + shiftY
		cButton:ClearAllPoints()
		cButton:SetPoint(point, self.Header, "CENTER", cButton.x, cButton.y)
		local pButtons = self.playerButtons[cbNum]
		for pbNum = 1, PALLYPOWER_MAXPERCLASS do
			local px = layout.c[cbNum].p[pbNum].x
			local py = layout.c[cbNum].p[pbNum].y
			local pButton = pButtons[pbNum]
			self:SetPButton("PallyPowerC" .. cbNum .. "P" .. pbNum)
			pButton:ClearAllPoints()
			pButton:SetPoint(point, self.Header, "CENTER", cButton.x + px * x, cButton.y + py * y)
		end
	end
	local ox = layout.ab.x * x
	local oy = layout.ab.y * y
	local autob = self.autoButton
	autob:ClearAllPoints()
	autob:SetPoint(point, self.Header, "CENTER", ox, oy)
	autob:SetAttribute("type", "spell")
	local strip = self.autoOptions
	if strip then
		if stripShown then
			strip:ClearAllPoints()
			strip.enable:ClearAllPoints()
			strip.combat:ClearAllPoints()
			strip.wait:ClearAllPoints()
			strip:SetWidth(stripW)
			strip:SetHeight(stripH)
			if dirY < 0 then
				strip:SetPoint(point, self.Header, "CENTER", ox, oy - y)
			elseif dirY > 0 then
				strip:SetPoint(point, self.Header, "CENTER", ox, oy + stripH)
			elseif dirX > 0 then
				strip:SetPoint(point, self.Header, "CENTER", ox + x, oy)
			else
				strip:SetPoint(point, self.Header, "CENTER", ox - stripW, oy)
			end
			strip.enable:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, 0)
			strip.enable:SetWidth(stripW)
			if autoActive then
				strip.enable:SetHeight(stripH / 2)
				strip.combat:SetWidth(stripW * 0.62)
				strip.combat:SetHeight(stripH / 2)
				strip.combat:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
				strip.wait:SetWidth(stripW * 0.38)
				strip.wait:SetHeight(stripH / 2)
				strip.wait:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
				strip.combat:Show()
				strip.wait:Show()
			else
				strip.enable:SetHeight(stripH)
				strip.combat:Hide()
				strip.wait:Hide()
			end
			strip:Show()
			self:UpdateAutoBuffCombatGlow()
		else
			strip:Hide()
		end
	end
	if isPally and self.opt.enabled and self.opt.autobuff.autobutton and ((GetNumGroupMembers() == 0 and self.opt.ShowWhenSolo) or (GetNumGroupMembers() > 0 and self.opt.ShowInParty)) then
		autob:Show()
	else
		autob:Hide()
	end
	local rfb = self.rfButton
	if self.opt.autobuff.autobutton then
		ox = layout.rf.x * x
		oy = layout.rf.y * y
		rfb:ClearAllPoints()
		rfb:SetPoint(point, self.Header, "CENTER", ox, oy)
	else
		ox = layout.rfd.x * x
		oy = layout.rfd.y * y
		rfb:ClearAllPoints()
		rfb:SetPoint(point, self.Header, "CENTER", ox, oy)
	end
	rfb:SetAttribute("type1", "spell")
	rfb:SetAttribute("unit1", "player")
	self:RFAssign(self.opt.rf)
	-- 2.4.3 (Moonwell core): secure casts only honor the base unit1 self-target;
	-- unit2 (right-click) and modified units are ignored ("no target"). Seals are
	-- self-only, so cast them via a /cast macro (no unit needed) on both
	-- right-click and shift+left-click.
	rfb:SetAttribute("type2", "macro")
	rfb:SetAttribute("shift-type1", "macro")
	self:SealAssign(self.opt.seal)
	if isPally and self.opt.enabled and self.opt.rfbuff and ((GetNumGroupMembers() == 0 and self.opt.ShowWhenSolo) or (GetNumGroupMembers() > 0 and self.opt.ShowInParty)) then
		rfb:Show()
	else
		rfb:Hide()
	end
	local auraBtn = self.auraButton
	if (not self.opt.autobuff.autobutton and self.opt.rfbuff) or (self.opt.autobuff.autobutton and not self.opt.rfbuff) then
		ox = layout.aud1.x * x
		oy = layout.aud1.y * y
		auraBtn:ClearAllPoints()
		auraBtn:SetPoint(point, self.Header, "CENTER", ox, oy)
	elseif not self.opt.autobuff.autobutton and not self.opt.rfbuff then
		ox = layout.aud2.x * x
		oy = layout.aud2.y * y
		auraBtn:ClearAllPoints()
		auraBtn:SetPoint(point, self.Header, "CENTER", ox, oy)
	else
		ox = layout.au.x * x
		oy = layout.au.y * y
		auraBtn:ClearAllPoints()
		auraBtn:SetPoint(point, self.Header, "CENTER", ox, oy)
	end
	auraBtn:SetAttribute("type1", "spell")
	auraBtn:SetAttribute("unit1", "player")
	if self.opt.auras then
		self:UpdateAuraButton(PallyPower_AuraAssignments[self.player])
	end
	if isPally and self.opt.enabled and self.opt.auras and AllPallys[self.player].AuraInfo[1] and ((GetNumGroupMembers() == 0 and self.opt.ShowWhenSolo) or (GetNumGroupMembers() > 0 and self.opt.ShowInParty)) then
		auraBtn:Show()
	else
		auraBtn:Hide()
	end
	local cbNum = 0
	for classIndex = 1, PALLYPOWER_MAXCLASSES do
		local _, gspellID = self:GetSpellID(classIndex)
		if (classlist[classIndex] and classlist[classIndex] ~= 0 and (gspellID ~= 0 or self:NormalBlessingCount(classIndex) > 0)) then
			cbNum = cbNum + 1
			local cButton = self.classButtons[cbNum]
			-- 2.4.3 backport: the reveal/auto-hide that these secure _onenter /
			-- _onhide snippets used to drive is now handled insecurely by
			-- SetupFanout(); nothing to configure per-button here.
			if isPally and self.opt.enabled and self.opt.display.showClassButtons and ((GetNumGroupMembers() == 0 and self.opt.ShowWhenSolo) or (GetNumGroupMembers() > 0 and self.opt.ShowInParty)) then
				cButton:Show()
			else
				cButton:Hide()
			end
			cButton:SetAttribute("Display", 1)
			cButton:SetAttribute("classID", classIndex)
			cButton:SetAttribute("type1", "macro")
			cButton:SetAttribute("type2", "macro")
			if (cButton:GetAttribute("macrotext1") == nil) then
				if IsInRaid() then
					PallyPower:ButtonPostClick(cButton, "LeftButton")
				else
					PallyPower:ButtonPreClick(cButton, "LeftButton")
				end
			end
			local pButtons = self.playerButtons[cbNum]
			for pbNum = 1, math.min(classlist[classIndex], PALLYPOWER_MAXPERCLASS) do
				local pButton = pButtons[pbNum]
				if self.opt.display.showPlayerButtons then
					pButton:SetAttribute("Display", 1)
				else
					pButton:SetAttribute("Display", 0)
				end
				-- shown inside its own header, which the state header shows while
				-- the mouse is over this class button
				pButton:Show()
				if self.playerHeaders[cbNum][pbNum] then
					self.playerHeaders[cbNum][pbNum]:SetAttribute("showstates", self.opt.display.showPlayerButtons and tostring(cbNum) or "99")
				end
				pButton:SetAttribute("classID", classIndex)
				pButton:SetAttribute("playerID", pbNum)
				local unit = self:GetUnit(classIndex, pbNum)
				local spellID, gspellID = self:GetSpellID(classIndex, unit.name)
				local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
				-- Greater Blessings (Left Mouse Button [1]) - disable Greater Blessing of Salvation globally. Enabled in PButtonPreClick().
				pButton:SetAttribute("type1", "spell")
				pButton:SetAttribute("unit1", unit.unitid)
				if not self.isWrath and IsInRaid() and gspellID == 4 and (classIndex == 1 or classIndex == 4 or classIndex == 5) and not self.opt.SalvInCombat then
					pButton:SetAttribute("spell1", nil)
				else
					pButton:SetAttribute("spell1", gSpell)
				end
				-- Set Maintank role in a raid
				if IsInRaid() then
					pButton:SetAttribute("ctrl-type1", "maintank")
					pButton:SetAttribute("ctrl-action1", "toggle")
					pButton:SetAttribute("ctrl-unit1", unit.unitid)
				end
				-- Normal Blessings (Right Mouse Button [2]) - disable Normal Blessing of Salvation globally. Enabled in PButtonPreClick().
				pButton:SetAttribute("type2", "spell")
				pButton:SetAttribute("unit2", unit.unitid)
				if not self.isWrath and IsInRaid() and spellID == 4 and (classIndex == 1 or classIndex == 4 or classIndex == 5) and not self.opt.SalvInCombat then
					pButton:SetAttribute("spell2", nil)
				else
					pButton:SetAttribute("spell2", nSpell)
				end
				-- Reset Alternate Blessings: ctrl + right click, see SetupStateHeaders
				pButton:SetAttribute("ctrl-type2", nil)
				pButton:SetAttribute("ctrl-macrotext2", nil)
				self:ConfigurePlayerButton(cbNum, pbNum, classIndex, unit)
			end
			for pbNum = classlist[classIndex] + 1, PALLYPOWER_MAXPERCLASS do
				local pButton = pButtons[pbNum]
				pButton:SetAttribute("Display", 0)
				pButton:SetAttribute("classID", 0)
				pButton:SetAttribute("playerID", 0)
				pButton:Hide()
				if self.playerHeaders[cbNum][pbNum] then
					self.playerHeaders[cbNum][pbNum]:SetAttribute("showstates", "99")
				end
			end
		end
	end
	cbNum = cbNum + 1
	for i = cbNum, PALLYPOWER_MAXCLASSES do
		local cButton = self.classButtons[i]
		cButton:SetAttribute("Display", 0)
		cButton:SetAttribute("classID", 0)
		cButton:Hide()
		local pButtons = self.playerButtons[i] -- was [cbNum]: only one column got reset
		for pbNum = 1, PALLYPOWER_MAXPERCLASS do
			local pButton = pButtons[pbNum]
			pButton:SetAttribute("Display", 0)
			pButton:SetAttribute("classID", 0)
			pButton:SetAttribute("playerID", 0)
			pButton:Hide()
			if self.playerHeaders[i][pbNum] then
				self.playerHeaders[i][pbNum]:SetAttribute("showstates", "99")
			end
		end
	end
	-- apply the new "showstates" without closing the list that is open
	if self.stateHeader then
		self.stateHeader:SetAttribute("state", tostring(self.stateHeader:GetAttribute("state") or "0"))
	end

	-- Preset Button handling: show/hide if leader
	local presetButton = _G["PallyPowerBlessingsFramePreset"]
	local reportButton = _G["PallyPowerBlessingsFrameReport"]
	local autoassignButton = _G["PallyPowerBlessingsAutoAssign"]
	if self:CheckLeader(self.player) then
		presetButton:Show()
		reportButton:SetPoint("BOTTOMRIGHT", presetButton, "BOTTOMLEFT", -7, 0)
	else
		presetButton:Hide()
		reportButton:SetPoint("BOTTOMRIGHT", autoassignButton, "BOTTOMLEFT", -7, 0)
	end

	self:ButtonsUpdate()
	self:UpdateAnchor(displayedButtons)
end

function PallyPower:SetButton(baseName)
	local time = _G[baseName .. "Time"]
	local text = _G[baseName .. "Text"]
	if (self.opt.display.HideCountText) then
		text:Hide()
	else
		text:Show()
	end
	if (self.opt.display.HideTimerText) then
		time:Hide()
	else
		time:Show()
	end
end

function PallyPower:SetPButton(baseName)
	local rng = _G[baseName .. "Rng"]
	local dead = _G[baseName .. "Dead"]
	local name = _G[baseName .. "Name"]
	if (self.opt.display.HideRngText) then
		rng:Hide()
	else
		rng:Show()
	end
	if (self.opt.display.HideDeadText) then
		dead:Hide()
	else
		dead:Show()
	end
	if (self.opt.display.HideNameText) then
		name:Hide()
	else
		name:Show()
	end
end

function PallyPower:UpdateButtonOnPostClick(button, mousebutton)
	local classID = button:GetAttribute("classID")
	if classID and classID > 0 then
		local _, _, cbNum = strfind(button:GetName(), "PallyPowerC(.+)")
		self:UpdateButton(button, "PallyPowerC" .. cbNum, classID)
		self:ButtonsUpdate()
		C_Timer.After(
		1.0,
		function()
			self:UpdateButton(button, "PallyPowerC" .. cbNum, classID)
			self:ButtonsUpdate()
		end
		)
	end
end

-- returns:
-- "need_big" for missing greater blessing
-- "need_small" for missing single blessing
-- "have" for no missing buff
local function ClassifyUnitBuffStateForButton(unit)
	-- do not highlight dead players in combat
	if unit.dead and InCombatLockdown() then
		return "have"
	end
	if not unit.hasbuff then
		if unit.specialbuff then
			return "need_small"
		else
			return "need_big"
		end
	else
		return "have"
	end
end

function PallyPower:SetButtonGlow(button, lit)
	if not button then return end
	if lit then
		if not button.ppGlow then
			local glow = button:CreateTexture(nil, "OVERLAY")
			glow:SetTexture("Interface\\Buttons\\CheckButtonHilight")
			glow:SetBlendMode("ADD")
			glow:SetAllPoints(button)
			button.ppGlow = glow
		end
		button.ppGlow:Show()
		button:SetBackdropBorderColor(1, 0.9, 0, 1)
	else
		if button.ppGlow then button.ppGlow:Hide() end
		button:SetBackdropBorderColor(1, 1, 1, 1)
	end
end

function PallyPower:UpdateButton(button, baseName, classID)
	local button = _G[baseName]
	local classIcon = _G[baseName .. "ClassIcon"]
	local buffIcon = _G[baseName .. "BuffIcon"]
	local time = _G[baseName .. "Time"]
	local time2 = _G[baseName .. "Time2"]
	local text = _G[baseName .. "Text"]
	local nneed = 0
	local nspecial = 0
	local nhave = 0
	local reachableNeed, allPresent = false, true
	for _, unit in pairs(classes[classID]) do
		local state = ClassifyUnitBuffStateForButton(unit)
		if ((unit.subgroup or 1) <= 5) and not unit.visible then
			allPresent = false
		end
		-- do not show tanks clicking off salvation on the class button
		if not self.isWrath and unit.tank and (state == "need_big") and (self:GetSpellID(classID, unit.name) == 4) then
			state = "have"
		end
		-- do not show unreachable units on the class button
		if (not unit.visible) and InCombatLockdown() then
			state = "have"
		end
		
		if state == "need_big" then
			nneed = nneed + 1
		elseif state == "need_small" then
			nspecial = nspecial + 1
		else
			nhave = nhave + 1
		end
		if state ~= "have" and unit.inrange and not unit.dead then
			reachableNeed = true
		end
	end
	-- Lit = somebody lacks the blessing and it can be cast now. With Wait for
	-- Players on, only when the whole class is here as well.
	if allPresent and self:PetOwnersMissing(classID) then
		allPresent = false
	end
	self:SetButtonGlow(button, reachableNeed and (allPresent or not self.opt.autobuff.waitforpeople))
	classIcon:SetTexture(self.ClassIcons[classID])
	classIcon:SetVertexColor(1, 1, 1)
	local _, gspellID = self:GetSpellID(classID)
	buffIcon:SetTexture(self.BlessingIcons[gspellID])
	local classExpire, classDuration, specialExpire, specialDuration = self:GetBuffExpiration(classID)
	time:SetText(self:FormatTime(classExpire))
	time:SetTextColor(self:GetSeverityColor(classExpire and classDuration and classDuration > 0 and (classExpire / classDuration) or 0))
	time2:SetText(self:FormatTime(specialExpire))
	time2:SetTextColor(self:GetSeverityColor(specialExpire and specialDuration and specialDuration > 0 and (specialExpire / specialDuration) or 0))
	if (nneed + nspecial > 0) then
		text:SetText(nneed + nspecial)
	else
		text:SetText("")
	end
	if (nhave == 0) then
		self:ApplyBackdrop(button, self.opt.cBuffNeedAll)
	elseif (nneed > 0) then
		self:ApplyBackdrop(button, self.opt.cBuffNeedSome)
	elseif (nspecial > 0) then
		self:ApplyBackdrop(button, self.opt.cBuffNeedSpecial)
	else
		self:ApplyBackdrop(button, self.opt.cBuffGood)
	end
	if gspellID == 0 then
		if (nspecial > 0) then
			self:ApplyBackdrop(button, self.opt.cBuffNeedSpecial)
		else
			self:ApplyBackdrop(button, self.opt.cBuffGood)
		end
	end
	return classExpire, classDuration, specialExpire, specialDuration, nhave, nneed, nspecial
end

function PallyPower:GetSeverityColor(percent)
	if (percent >= 0.5) then
		return (1.0 - percent) * 2, 1.0, 0.0
	else
		return 1.0, percent * 2, 0.0
	end
end

function PallyPower:GetBuffExpiration(classID)
	local class = classes[classID]
	local classExpire, classDuration, specialExpire, specialDuration = 9999, 9999, 9999, 9999
	for _, unit in pairs(class) do
		if unit.unitid then
			local j = 1
			local spellID, gspellID = self:GetSpellID(classID, unit.name)
			local isMight = (spellID == 2) or (gspellID == 2)
			local spell = self.Spells[spellID]
			local gspell = self.GSpells[gspellID]
			local buffName = UnitBuff(unit.unitid, j)
			while buffName do
				if (buffName == gspell) or (not isWrath and isMight and buffName == PallyPower.Spells[8]) then
					local _, _, _, _, buffDuration, buffExpire = UnitAura(unit.unitid, j, "HELPFUL")
					if buffExpire then
						-- 0 = time unknown (not our cast): leave the timer empty
						-- instead of showing an expired 0:00.
						if buffExpire ~= 0 then
							buffExpire = buffExpire - GetTime()
							if not buffDuration or buffDuration <= 0 then buffDuration = 30 * 60 end
							classExpire = min(classExpire, buffExpire)
							classDuration = min(classDuration, buffDuration)
						end
						--self:Debug("[GetBuffExpiration] buffName: "..buffName.." | classExpire: "..classExpire.." | classDuration: "..classDuration)
						break
					end
				elseif (buffName == spell) or (not isWrath and isMight and buffName == PallyPower.Spells[8]) then
					local _, _, _, _, buffDuration, buffExpire = UnitAura(unit.unitid, j, "HELPFUL")
					if buffExpire then
						if buffExpire ~= 0 then
							buffExpire = buffExpire - GetTime()
							if not buffDuration or buffDuration <= 0 then buffDuration = 10 * 60 end
							specialExpire = min(specialExpire, buffExpire)
							specialDuration = min(specialDuration, buffDuration)
						end
						--self:Debug("[GetBuffExpiration] buffName: "..buffName.." | specialExpire: "..classExpire.." | specialDuration: "..classDuration)
						break
					end
				end
				j = j + 1
				buffName = UnitBuff(unit.unitid, j)
			end
		end
	end
	return classExpire, classDuration, specialExpire, specialDuration
end

function PallyPower:GetRFExpiration()
	local spell = self.RFSpell
	local j = 1
	local rfExpire, rfDuration = 9999, 30 * 60
	-- 2.4.3: UnitBuff pos6 is timeLeft (seconds remaining), not an expiration.
	local buffName, _, _, _, buffDuration, buffTimeLeft = UnitBuff("player", j)
	while buffName do
		if buffName == spell then
			rfExpire = buffTimeLeft or PlayerBuffTimeLeft(buffName) or 0
			rfDuration = buffDuration or rfDuration
			break
		end
		j = j + 1
		buffName, _, _, _, buffDuration, buffTimeLeft = UnitBuff("player", j)
	end
	return rfExpire, rfDuration
end

function PallyPower:GetSealExpiration()
	local spell = self.Seals[self.opt.seal]
	local j = 1
	local sealExpire, sealDuration = 9999, 30 * 60
	-- 2.4.3: UnitBuff pos6 is timeLeft (seconds remaining), not an expiration.
	local buffName, _, _, _, buffDuration, buffTimeLeft = UnitBuff("player", j)
	while buffName do
		if buffName == spell then
			sealExpire = buffTimeLeft or PlayerBuffTimeLeft(buffName) or 0
			sealDuration = buffDuration or sealDuration
			break
		end
		j = j + 1
		buffName, _, _, _, buffDuration, buffTimeLeft = UnitBuff("player", j)
	end
	return sealExpire, sealDuration
end

function PallyPower:UpdatePButtonOnPostClick(button, mousebutton)
	local classID = button:GetAttribute("classID")
	local playerID = button:GetAttribute("playerID")
	if classID and playerID then
		local _, _, cbNum, pbNum = strfind(button:GetName(), "PallyPowerC(.+)P(.+)")
		self:UpdatePButton(button, "PallyPowerC" .. cbNum .. "P" .. pbNum, classID, playerID, mousebutton)
		self:ButtonsUpdate()
		C_Timer.After(
			1.0,
			function()
				self:UpdatePButton(button, "PallyPowerC" .. cbNum .. "P" .. pbNum, classID, playerID, mousebutton)
				self:ButtonsUpdate()
			end
		)
	end
end

function PallyPower:PButtonPreClick(button, mousebutton)
	if InCombatLockdown() then return end

	local classID = button:GetAttribute("classID")
	local playerID = button:GetAttribute("playerID")
	if not self.isWrath and classID and playerID then
		local unit = classes[classID][playerID]
		local spellID, gspellID = self:GetSpellID(classID, unit.name)
		local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
		-- Enable Greater Blessing of Salvation on everyone but do not allow Blessing of Salvation on tanks if SalvInCombat is disabled
		if IsInRaid() and (spellID == 4 or gspellID == 4) and not self.opt.SalvInCombat then
			for k, v in pairs(classmaintanks) do
				-- If for some reason the targeted unit is in combat and there is a tank present
				-- in the Class Group then disable Greater Blessing of Salvation for this unit.
				if UnitAffectingCombat(unit.unitid) and gspellID == 4 and (k == classID and v == true) then
					gSpell = nil
				end
				if k == unit.unitid and v == true then
					-- Do not allow Salvation on tanks - Blessings [disabled]
					if (spellID == 4) then
						nSpell = nil
					end
					if (gspellID == 4) then
						gSpell = nil
					end
				end
			end
			-- Greater Blessing of Salvation [enabled for non-tanks]
			button:SetAttribute("spell1", gSpell)
			-- Normal Blessing of Salvation [enabled for non-tanks]
			button:SetAttribute("spell2", nSpell)
		end
	end
end

function PallyPower:UpdatePButton(button, baseName, classID, playerID, mousebutton)
	--self:Debug("UpdatePButton()")
	local button = _G[baseName]
	local buffIcon = _G[baseName .. "BuffIcon"]
	local tankIcon = _G[baseName .. "TankIcon"]
	local rng = _G[baseName .. "Rng"]
	local dead = _G[baseName .. "Dead"]
	local name = _G[baseName .. "Name"]
	local time = _G[baseName .. "Time"]
	local unit = classes[classID][playerID]
	local raidtank
	if unit then
		local spellID, gspellID = self:GetSpellID(classID, unit.name)
		tankIcon[unit.tank and "Show" or "Hide"](tankIcon)
		-- a player button stands for the 10 minute blessing: its own icon
		buffIcon:SetTexture(self.NormalBlessingIcons[spellID] or self.BlessingIcons[spellID])
		buffIcon:SetVertexColor(1, 1, 1)
		-- hasbuff 0 = buff present, time unknown: no timer text
		time:SetText(self:FormatTime((unit.hasbuff and unit.hasbuff > 0) and unit.hasbuff or nil))
		
		-- The following logic keeps Blessing of Salvation from being assigned to Warrior, Druid and Paladin tanks while in a RAID
		-- and SalvInCombat isn't enabled. Allows Normal Blessing of Salvation on everyone else and all other blessings.
		if not InCombatLockdown() then
			local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
			-- Normal Blessing of Salvation [enabled] and Greater Blessing of Salvation [disabled] in a raid and SalvInCombat isn't allowed
			if not self.isWrath and IsInRaid() and (spellID == 4 or gspellID == 4) and not self.opt.SalvInCombat then
				for k, v in pairs(classmaintanks) do
					-- If for some reason the targeted unit is in combat and there is a tank present
					-- in the Class Group then disable Greater Blessing of Salvation for this unit.
					if gspellID == 4 and (k == classID and v == true) then
						-- This assignment is enabled by the PButtonPreClick() function for non-tanks on a per-click basis while not in combat
						gSpell = nil
					end
					if k == unit.unitid and v == true then
						-- Do not allow Salvation on tanks - Blessings [disabled]
						if (spellID == 4) then
							nSpell = nil
						end
						if (gspellID == 4) then
							gSpell = nil
						end
					end
				end
				-- Greater Blessing of Salvation [enabled for non-tanks]
				button:SetAttribute("spell1", gSpell)
				-- Normal Blessing of Salvation [enabled for non-tanks]
				button:SetAttribute("spell2", nSpell)
			else
				-- Greater Blessings [enabled]
				button:SetAttribute("spell1", gSpell)
				-- Normal Blessings [enabled]
				button:SetAttribute("spell2", nSpell)
			end
			-- the picked normal blessing is cast through the state of the
			-- button's header; the plain right click is the blessing of the class
			local _, _, cb, pb = strfind(baseName, "^PallyPowerC(%d+)P(%d+)$")
			if cb then
				self:SyncPlayerState(tonumber(cb), tonumber(pb), classID, unit)
				spellID = self:GetSpellID(classID, unit.name)
				buffIcon:SetTexture(self.NormalBlessingIcons[spellID] or self.BlessingIcons[spellID])
			end
		end
		
		local state = ClassifyUnitBuffStateForButton(unit)
		if state == "need_big" then
			self:ApplyBackdrop(button, self.opt.cBuffNeedAll)
		elseif state == "need_small" then
			self:ApplyBackdrop(button, self.opt.cBuffNeedSpecial)
		else
			self:ApplyBackdrop(button, self.opt.cBuffGood)
		end
		
		if unit.hasbuff then
			buffIcon:SetAlpha(1)
			if not unit.visible and not unit.inrange then
				rng:SetVertexColor(1, 0, 0)
				rng:SetAlpha(1)
			elseif unit.visible and not unit.inrange then
				rng:SetVertexColor(1, 1, 0)
				rng:SetAlpha(1)
			else
				rng:SetVertexColor(0, 1, 0)
				rng:SetAlpha(1)
			end
			dead:SetAlpha(0)
		else
			buffIcon:SetAlpha(0.4)
			if not unit.visible and not unit.inrange then
				rng:SetVertexColor(1, 0, 0)
				rng:SetAlpha(1)
			elseif unit.visible and not unit.inrange then
				rng:SetVertexColor(1, 1, 0)
				rng:SetAlpha(1)
			else
				rng:SetVertexColor(0, 1, 0)
				rng:SetAlpha(1)
			end
			if unit.dead then
				dead:SetVertexColor(1, 0, 0)
				dead:SetAlpha(1)
			else
				dead:SetVertexColor(0, 1, 0)
				dead:SetAlpha(0)
			end
		end
		if unit.name then
			local shortname = Ambiguate(unit.name, "short")
			if unit.unitid:find("pet") then
				name:SetText("|T132242:0|t "..shortname)
			else
				name:SetText(shortname)
			end
		end
	else
		self:ApplyBackdrop(button, self.opt.cBuffGood)
		buffIcon:SetAlpha(0)
		rng:SetAlpha(0)
		dead:SetAlpha(0)
	end
end

function PallyPower:ButtonsUpdate()
	--self:Debug("ButtonsUpdate()")
	self:CheckTalentsChanged()
	local minClassExpire, minClassDuration, minSpecialExpire, minSpecialDuration, sumnhave, sumnneed, sumnspecial = 9999, 9999, 9999, 9999, 0, 0, 0
	for cbNum = 1, PALLYPOWER_MAXCLASSES do -- scan classes and if populated then assign textures, etc
		local cButton = self.classButtons[cbNum]
		local classIndex = cButton:GetAttribute("classID")
		if classIndex > 0 then
			self:ScanClass(classIndex) -- scanning for in-range and buffs
			local classExpire, classDuration, specialExpire, specialDuration, nhave, nneed, nspecial = self:UpdateButton(cButton, "PallyPowerC" .. cbNum, classIndex)
			minClassExpire = min(minClassExpire, classExpire)
			minSpecialExpire = min(minSpecialExpire, specialExpire)
			minClassDuration = min(minClassDuration, classDuration)
			minSpecialDuration = min(minSpecialDuration, specialDuration)
			sumnhave = sumnhave + nhave
			sumnneed = sumnneed + nneed
			sumnspecial = sumnspecial + nspecial
			local pButtons = self.playerButtons[cbNum]
			for pbNum = 1, PALLYPOWER_MAXPERCLASS do
				local pButton = pButtons[pbNum]
				local playerIndex = pButton:GetAttribute("playerID")
				if playerIndex > 0 then
					self:UpdatePButton(pButton, "PallyPowerC" .. cbNum .. "P" .. pbNum, classIndex, playerIndex)
				end
			end -- by pbnum
		end -- class has players
	end -- by cnum
	local autobutton = _G["PallyPowerAuto"]
	local time = _G["PallyPowerAutoTime"]
	local time2 = _G["PallyPowerAutoTime2"]
	local text = _G["PallyPowerAutoText"]
	if (sumnhave == 0) then
		self:ApplyBackdrop(autobutton, self.opt.cBuffNeedAll)
	elseif (sumnneed > 0) then
		self:ApplyBackdrop(autobutton, self.opt.cBuffNeedSome)
	elseif (sumnspecial > 0) then
		self:ApplyBackdrop(autobutton, self.opt.cBuffNeedSpecial)
	else
		self:ApplyBackdrop(autobutton, self.opt.cBuffGood)
	end
	time:SetText(self:FormatTime(minClassExpire))
	time:SetTextColor(self:GetSeverityColor(minClassExpire and minClassDuration and minClassDuration > 0 and (minClassExpire / minClassDuration) or 0))
	time2:SetText(self:FormatTime(minSpecialExpire))
	time2:SetTextColor(self:GetSeverityColor(minSpecialExpire and minSpecialDuration and minSpecialDuration > 0 and (minSpecialExpire / minSpecialDuration) or 0))
	if (sumnneed + sumnspecial > 0) then
		text:SetText(sumnneed + sumnspecial)
	else
		text:SetText("")
	end
	local rfbutton = _G["PallyPowerRF"]
	local time1 = _G["PallyPowerRFTime1"] -- rf timer
	local time2 = _G["PallyPowerRFTime2"] -- seal timer
	local expire1, duration1 = self:GetRFExpiration()
	local expire2, duration2 = self:GetSealExpiration()
	if self.opt.rf then
		time1:SetText(self:FormatTime(expire1))
		time1:SetTextColor(self:GetSeverityColor(expire1 / duration1))
		if self.opt.display.buffDuration == true and expire1 < 1800 then
			prevBuffDuration = true
			self.opt.display.buffDuration = false
		elseif self.opt.display.buffDuration == false and prevBuffDuration == true then
			prevBuffDuration = nil
			self.opt.display.buffDuration = true
		end
	else
		time1:SetText("")
	end
	time2:SetText(self:FormatTime(expire2))
	time2:SetTextColor(self:GetSeverityColor(expire2 / duration2))
	if (expire1 == 9999 and self.opt.rf) and (expire2 == 9999 and self.opt.seal == 0) then
		self:ApplyBackdrop(rfbutton, self.opt.cBuffNeedAll)
	elseif (expire1 == 9999 and self.opt.rf) or (expire2 == 9999 and self.opt.seal > 0) then
		self:ApplyBackdrop(rfbutton, self.opt.cBuffNeedSome)
	else
		self:ApplyBackdrop(rfbutton, self.opt.cBuffGood)
	end
	if self.opt.auras then
		self:UpdateAuraButton(PallyPower_AuraAssignments[self.player])
	end
	-- The once-a-second refresh used to run only while some buff timer was
	-- counting. With none (nobody has our blessing yet, or the times are unknown)
	-- it stopped, and nothing noticed people coming into range or getting other
	-- buffs: the buttons froze until the next roster event. Keep it running
	-- whenever the bar is on.
	if isPally and self.opt.enabled then
		if not self.buttonUpdate then
			self.buttonUpdate = self:ScheduleRepeatingTimer(self.ButtonsUpdate, 1, self)
		end
	elseif self.buttonUpdate then
		self:CancelTimer(self.buttonUpdate)
		self.buttonUpdate = nil
	end
end

function PallyPower:UpdateAnchor(displayedButtons)
	PallyPowerAnchor:SetChecked(self.opt.display.frameLocked)
	if self.opt.display.enableDragHandle and ((GetNumGroupMembers() == 0 and self.opt.ShowWhenSolo) or (GetNumGroupMembers() > 0 and self.opt.ShowInParty)) then
		PallyPowerAnchor:Show()
	else
		PallyPowerAnchor:Hide()
	end
end

function PallyPower:NormalBlessingCount(classID)
	local nbcount = 0
	if classlist[classID] then
		for pbNum = 1, math.min(classlist[classID], PALLYPOWER_MAXPERCLASS) do
			local unit = self:GetUnit(classID, pbNum)
			if unit and unit.name and PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][classID] and PallyPower_NormalAssignments[self.player][classID][unit.name] then
				nbcount = nbcount + 1
			end
		end -- by pbnum
	end
	return nbcount
end

function PallyPower:GetSpellID(classID, playerName)
	local normal = 0
	local greater = 0
	if playerName and PallyPower_NormalAssignments[self.player] and PallyPower_NormalAssignments[self.player][classID] and PallyPower_NormalAssignments[self.player][classID][playerName] then
		normal = PallyPower_NormalAssignments[self.player][classID][playerName]
	end
	if PallyPower_Assignments[self.player] and PallyPower_Assignments[self.player][classID] then
		greater = PallyPower_Assignments[self.player][classID]
	end
	if normal == 0 then
		normal = greater
	end
	return normal, greater
end

function PallyPower:GetUnit(classID, playerID)
	return classes[classID][playerID]
end

function PallyPower:GetUnitIdByName(name)
	for _, unit in ipairs(roster) do
		if unit.name == name then
			return unit.unitid
		end
	end
end

-- A greater blessing with less than this many seconds left is recast by the
-- left click (auto buff button and class buttons). Set in the options, in minutes.
function PallyPower:GreaterRefreshTime()
	local minutes = tonumber(self.opt.autobuff.greaterRefresh) or 10
	if minutes < 1 then minutes = 1 elseif minutes > 29 then minutes = 29 end
	return minutes * 60
end

function PallyPower:GetUnitAndSpellSmart(classid, mousebutton)
	local class = classes[classid]
	local now = time()
	-- Greater Blessings
	if (mousebutton == "LeftButton") then
		local refresh = self:GreaterRefreshTime()
		local minExpire, classMinExpire, classNeedsBuff, classMinUnitPenalty, classMinUnit, classMinSpell, classMaxSpell = refresh, refresh, true, 600, nil, nil, nil
		for _, unit in pairs(class) do
			local spellID, gspellID = self:GetSpellID(classid, unit.name)
			local spell = self.Spells[spellID]
			local gspell = self.GSpells[gspellID]
			if (not unit.specialbuff) and (IsSpellInRange(gspell, unit.unitid) == 1) and (not UnitIsDeadOrGhost(unit.unitid)) then
				local penalty = 0
				local buffExpire, buffDuration, buffName = self:IsBuffActive(spell, gspell, unit.unitid)
				local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
				local recipients = #classes[classid]

				if (self.AutoBuffedList[unit.name] and now - self.AutoBuffedList[unit.name] < recipients*1.65) then
					penalty = PALLYPOWER_GREATERBLESSINGDURATION
				end
				if (self.PreviousAutoBuffedUnit and (unit.hasbuff and unit.hasbuff > minExpire) and unit.name == self.PreviousAutoBuffedUnit.name and GetNumGroupMembers() > 0) then
					penalty = PALLYPOWER_GREATERBLESSINGDURATION
				else
					penalty = 0
				end
				-- Buff Duration option disabled - allow spamming buffs
				if not self.opt.display.buffDuration then
					for i = 1, recipients do
						local unitID = classes[classid][i]
						if IsSpellInRange(gspell, unitID.unitid) ~= 1 or UnitIsDeadOrGhost(unitID.unitid) or UnitIsAFK(unitID.unitid) or not UnitIsConnected(unitID.unitid) then
							recipients = recipients - 1
						end
					end
					if not self.AutoBuffedList[unit.name] or now - self.AutoBuffedList[unit.name] > (1.65 * recipients) then
						buffExpire = 0
						penalty = 0
					end
				else
					-- If normal blessing - set duration to zero and buff it - but only if an alternate blessing isn't assigned
					if (buffName and buffName == spell and spellID == gspellID) then
						buffExpire = 0
						penalty = 0
					end
				end

				if not self.isWrath and gspellID == 4 then
					-- Skip tanks if Salv is assigned. This allows autobuff to work since some tanks
					-- have addons and/or scripts to auto cancel Salvation. Prevents getting stuck
					-- buffing a tank when auto buff rotates among players in the class group.
					if unit.tank then
						buffExpire = 9999
						penalty = 9999
					end
				end

				-- Moonwell: pets are a class of their own for greater blessings, a
				-- cast on one pet covers every pet of the raid. No exclusion here.
				-- Refresh any greater blessing under a 10 min duration
				if ((not buffExpire or (buffExpire < classMinExpire) and buffExpire < PALLYPOWER_GREATERBLESSINGDURATION) and classMinExpire > 0) then
					if (penalty < classMinUnitPenalty) then
						classMinUnit = unit
						classMinUnitPenalty = penalty
					end
					classMinSpell = nSpell
					classMaxSpell = gSpell
					classMinExpire = (buffExpire or 0)
				end
			-- 2.4.3: UnitIsVisible returns 1 or nil, never false, so the old
			-- "== false" test never fired and Wait for Players waited for nobody.
			-- Wait for Players = the whole class is here. Anyone out of sight (far,
			-- in another zone, offline) holds the class back; raid groups 6-8 do not count.
			elseif (not UnitIsVisible(unit.unitid)) and ((unit.subgroup or 1) <= 5) then
				classNeedsBuff = false
			end
		end
		-- Refresh any greater blessing under a 10 min duration
		if (classMinUnit and classMinUnit.name and ((classNeedsBuff and not self:PetOwnersMissing(classid)) or not self.opt.autobuff.waitforpeople) and classMinExpire + classMinUnitPenalty < minExpire and minExpire > 0) then
			self.AutoBuffedList[classMinUnit.name] = now
			self.PreviousAutoBuffedUnit = classMinUnit
			return classMinUnit.unitid, classMinSpell, classMaxSpell
		end
	-- Normal Blessings
	elseif (mousebutton == "RightButton") then
		local minExpire = 240
		for _, unit in pairs(class) do
			local spellID, gspellID = self:GetSpellID(classid, unit.name)
			local spell = self.Spells[spellID]
			local spell2 = self.GSpells[spellID]
			local gspell = self.GSpells[gspellID]
			if (IsSpellInRange(spell, unit.unitid) == 1) and (not UnitIsDeadOrGhost(unit.unitid)) then
				local penalty = 0
				local greaterBlessing = false
				local buffExpire, buffDuration, buffName = self:IsBuffActive(spell, spell2, unit.unitid)
				local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
				local recipients = #classes[classid]

				if (self.AutoBuffedList[unit.name] and now - self.AutoBuffedList[unit.name] < recipients*1.65) then
					penalty = PALLYPOWER_NORMALBLESSINGDURATION
				end
				if (self.PreviousAutoBuffedUnit and (unit.hasbuff and unit.hasbuff > minExpire) and unit.name == self.PreviousAutoBuffedUnit.name and GetNumGroupMembers() > 0) then
					penalty = PALLYPOWER_NORMALBLESSINGDURATION
				else
					penalty = 0
				end
				-- Flag valid Greater Blessings | If it falls below 4 min refresh it with a Normal Blessing
				if buffName and buffName == gspell and buffExpire > minExpire then
					greaterBlessing = true
					penalty = PALLYPOWER_NORMALBLESSINGDURATION
				elseif buffName and buffName == gspell and buffExpire < minExpire then
					greaterBlessing = false
					penalty = 0
				end
				if (buffName and buffName == gspell) then
					-- If we're using Blessing of Sacrifice then set the expiration to match Normal Blessings so Auto Buff works.
					if not self.isWrath and (spell == self.Spells[7]) then
						greaterBlessing = false
						buffExpire = 270
						penalty = 0
					-- Alternate Blessing assigned then always allow buffing over a Greater Blessing: Set duration to zero and buff it.
					elseif (self.isWrath and spellID ~= gspellID) or (spell ~= self.Spells[7] and spellID ~= gspellID) then
						greaterBlessing = false
						buffExpire = 0
						penalty = 0
					end
				end
				-- Buff Duration option disabled - allow spamming buffs
				-- This logic counts the number of players in a class and subtracts the ratio from the
				-- buffs overall duration resulting in a "round robin" approach for spamming buffs so
				-- auto buff doesn't get stuck on one person. The ratio is reduced when a player has
				-- a Greater Blessing, is out of range, dead, afk, or not connected.
				if not self.opt.display.buffDuration then
					for i = 1, recipients do
						local unitID = classes[classid][i]
						if (unitID.hasbuff and unitID.hasbuff > 300) or IsSpellInRange(nSpell, unitID.unitid) ~= 1 or UnitIsDeadOrGhost(unitID.unitid) or UnitIsAFK(unitID.unitid) or not UnitIsConnected(unitID.unitid) then
							recipients = recipients - 1
						end
					end
					-- Blessing of Sacrifice
					if not self.isWrath and (spell == self.Spells[7]) then
						if not buffExpire or buffExpire < (30 - ((1.65 * recipients) - 1.65)) then
							buffExpire = 0
							penalty = 0
						end
					-- Normal Blessings
					elseif self.isWrath or (spell ~= self.Spells[7]) then
						if not buffExpire or buffExpire < (300 - ((1.65 * recipients) - 1.65)) then
							buffExpire = 0
							penalty = 0
						end
					end
				end
				if not self.isWrath and IsInRaid() then
					-- Skip tanks if Salv is assigned. This allows autobuff to work since some tanks
					-- have addons and/or scripts to auto cancel Salvation. Tanks shouldn't have a
					-- Normal Blessing of Salvation but sometimes there are way more Paladins in a
					-- Raid than there are buffs to assign so an Alternate Blessing might not be in
					-- use to wipe Salvation from a tank. Prevents getting stuck buffing a tank when
					-- auto buff rotates among players in the class group.
					for k, v in pairs(classmaintanks) do
						if k == unit.unitid and v == true then
							if (spellID == 4 and not self.opt.SalvInCombat) then
								buffExpire = 9999
								penalty = 9999
							end
						end
					end
				end
				-- Refresh any normal blessing under a 4 min duration
				if ((not buffExpire or buffExpire + penalty < minExpire and buffExpire < PALLYPOWER_NORMALBLESSINGDURATION) and minExpire > 0 and not greaterBlessing) then
					self.AutoBuffedList[unit.name] = now
					self.PreviousAutoBuffedUnit = unit
					return unit.unitid, nSpell, gSpell
				end
			end
		end
	end
	return nil, "", ""
end

function PallyPower:IsBuffActive(spellName, gspellName, unitID)
	local isMight = (spellName == PallyPower.Spells[2]) or (gSpellName == PallyPower.GSpells[2])
	local j = 1
	local buffName = UnitBuff(unitID, j)
	while buffName do
		if (buffName == spellName) or (buffName == gspellName) or (not isWrath and isMight and buffName == PallyPower.Spells[8] )then
			local _, _, _, _, buffDuration, buffExpire = UnitAura(unitID, j, "HELPFUL")
			if buffExpire then
				if buffExpire == 0 then
					buffExpire = 0
				else
					buffExpire = buffExpire - GetTime()
				end
			end
			--self:Debug("[IsBuffActive] buffName: "..buffName.." | buffExpire: "..buffExpire.." | buffDuration: "..buffDuration)
			return buffExpire, buffDuration, buffName
		end
		j = j + 1
		buffName = UnitBuff(unitID, j)
	end
	return nil
end

function PallyPower:ButtonPreClick(button, mousebutton)
	if InCombatLockdown() then return end

	-- Greater Blessing: Clear
	button:SetAttribute("macrotext1", nil)
	button:SetAttribute("spellName1", nil)
	button:SetAttribute("step1", nil)
	-- (2.4.3: no WrapScript to undo)
	-- Normal Blessing: Clear
	button:SetAttribute("macrotext2", nil)
	local classid = button:GetAttribute("classID")
	local spell, gspell, unitName, unitid
	if classid and classid > 0 then
		if IsInRaid() and (mousebutton == "LeftButton") and not (self.isWrath and classid == 11) then
			unitid, spell, gspell = self:GetUnitAndSpellSmart(classid, mousebutton)
			if unitid and classid then
				unitName = unitid:find("pet") and PallyPower.PetMacroName(unitid) or GetUnitName(unitid, true)
			end
			spell = false
		elseif not IsInRaid() or ((IsInRaid() and mousebutton == "RightButton")) then
			unitid, spell, gspell = self:GetUnitAndSpellSmart(classid, mousebutton)
			if unitid then
				if (self.isWrath and classid == 11) or (not self.isWrath and classid == 10) then
					local unitPrefix = "party"
					local offSet = 9
					if (unitid:find("raid")) then
						unitPrefix = "raid"
						offSet = 8
					end
					unitName = GetUnitName(unitPrefix .. unitid:sub(offSet), true) .. "-pet"
				else
					unitName = GetUnitName(unitid, true)
				end
			end
			if mousebutton == "LeftButton" then
				spell = false
			end
			if mousebutton == "RightButton" then
				gspell = false
			end
		end
		if unitName then
			local spellID, gspellID = self:GetSpellID(classid, unitName)
			-- Enable Greater Blessing of Salvation on everyone but do not allow Normal Blessing of Salvation on tanks if SalvInCombat is disabled
			if not self.isWrath then
				if IsInRaid() and (spellID == 4 or gspellID == 4) and (not self.opt.SalvInCombat) then
					for k, v in pairs(classmaintanks) do
						-- If the buff recipient unit(s) is in combat and there is a tank present in
						-- the Class Group then disable Greater Blessing of Salvation for this unit(s).
						if UnitAffectingCombat(unitid) and (gspellID == 4) and (k == classid and v == true) then
							gspell = false
						end
						if k == unitid and v == true then
							-- Do not allow Salvation on tanks - Blessings [disabled]
							if (spellID == 4) then
								spell = false
							end
							if (gspellID == 4) then
								gspell = false
							end
						end
					end
				end
			end
			-- Set Greater Blessing: left click
			if gspell then
				local gspellMacro = "/cast [target=" .. unitName .. ",help,nodead] " .. gspell
				button:SetAttribute("macrotext1", gspellMacro)
				--self:Debug("Single Unit Macro Executed: "..gspellMacro)
			end
			-- Set Normal Blessing: right click (Only works while not in combat. Cleared in PostClick.)
			if spell then
				local spellMacro = "/cast [target=" .. unitName .. ",help,nodead] " .. spell
				button:SetAttribute("macrotext2", spellMacro)
				--self:Debug("Single Unit Macro Executed: "..spellMacro)
			end
		end
		-- Left click when every greater blessing of the class is given: cast the
		-- normal blessing that is still missing. Right click gives the normal
		-- ones at any time, as before.
		if mousebutton == "LeftButton" and not button:GetAttribute("macrotext1") and not self:ClassGreaterPending(classid) then
			local nUnit, nSpell = self:GetUnitAndSpellSmart(classid, "RightButton")
			if nUnit and nSpell and nSpell ~= "" then
				local nName = nUnit:find("pet") and PallyPower.PetMacroName(nUnit) or GetUnitName(nUnit, true)
				button:SetAttribute("macrotext1", "/cast [target=" .. nName .. ",help,nodead] " .. nSpell)
			end
		end
	end
end

function PallyPower:ButtonPostClick(button, mousebutton)
	if InCombatLockdown() then return end

	if IsInRaid() then
		-- Greater Blessing: Clear current macro
		button:SetAttribute("macrotext1", nil)
		button:SetAttribute("spellName1", nil)
		button:SetAttribute("step1", nil)
		-- (2.4.3: no WrapScript to undo)
		-- Create a list of viable players for the greater-blessing macro
		local targetNames = {}
		local gSpell = false
		local numPlayers = 0
		local classid = button:GetAttribute("classID")
		if (mousebutton == "LeftButton") then
			for i = 1, PALLYPOWER_MAXPERCLASS do
				if numPlayers < 9 and classid and classes[classid] and classes[classid][i] then
					local unit = classes[classid][i]
					local spellID, gspellID = self:GetSpellID(classid, unit.name)
					local _, gspell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
					if gspell and (IsSpellInRange(gspell, unit.unitid) == 1) and (not UnitIsDeadOrGhost(unit.unitid)) and (not UnitIsAFK(unit.unitid)) and UnitIsConnected(unit.unitid) then
						local unitName = unit.unitid:find("pet") and PallyPower.PetMacroName(unit.unitid) or GetUnitName(unit.unitid, true)
						table.insert(targetNames, unitName)
						numPlayers = numPlayers + 1
						gSpell = gspell
					end
				else
					break
				end
			end
		end
		-- If there is a tank present for this "classid" then disable Greater Blessing of Salvation.
		if not self.isWrath then
			if gSpell and strfind(gSpell, self.GSpells[4]) and not self.opt.SalvInCombat then
				for k, v in pairs(classmaintanks) do
					if (k == classid and v == true) then
						gSpell = false
					end
				end
			end
		end
		if gSpell and numPlayers > 0 then
			-- 2.4.3 backport: no secure WrapScript / restricted environment, so
			-- the in-combat multi-target cycler cannot be reproduced. Cast the
			-- greater blessing on the first viable target (picked above, out of
			-- combat). Subsequent clicks re-run PreClick/PostClick and re-pick
			-- while out of combat; in combat the last-set target is reused.
			button:SetAttribute("spellName1", gSpell)
			button:SetAttribute("macrotext1", "/cast [target=" .. targetNames[1] .. ",help,nodead] " .. gSpell)
		end
	end
	-- Normal Blessing: Clear current macro
	button:SetAttribute("macrotext2", nil)
end

function PallyPower:ClickHandle(button, mousebutton)
	-- Lock & Unlock the frame on left click, and toggle config dialog with right click
	local function RelockActionBars()
		self.opt.display.frameLocked = true
		if (self.opt.display.LockBuffBars) then
			LOCK_ACTIONBAR = "1"
		end
		_G["PallyPowerAnchor"]:SetChecked(true)
	end
	if (mousebutton == "RightButton") then
		if IsShiftKeyDown() then
			self:OpenConfigWindow()
			button:SetChecked(self.opt.display.frameLocked)
		else
			PallyPowerBlessings_Toggle()
			button:SetChecked(self.opt.display.frameLocked)
		end
	elseif (mousebutton == "LeftButton") then
		self.opt.display.frameLocked = not self.opt.display.frameLocked
		if (self.opt.display.frameLocked) then
			if (self.opt.display.LockBuffBars) then
				LOCK_ACTIONBAR = "1"
			end
			local h = _G["PallyPowerFrame"]
			_, _, _, self.opt.display.offsetX, self.opt.display.offsetY = h:GetPoint()
		else
			if (self.opt.display.LockBuffBars) then
				LOCK_ACTIONBAR = "0"
			end
			self:ScheduleTimer(RelockActionBars, 30)
		end
		button:SetChecked(self.opt.display.frameLocked)
	end
end

function PallyPower:DragStart()
	-- Start dragging if not locked
	if (not self.opt.display.frameLocked) then
		_G["PallyPowerFrame"]:StartMoving()
		PallyPowerFrame:SetClampedToScreen(true)
	end
end

function PallyPower:DragStop()
	-- End dragging
	_G["PallyPowerFrame"]:StopMovingOrSizing()
end

-- Auto buff in combat. On 2.4.3 a button cannot pick a target while in combat,
-- so the mode works on a preset: the target and the blessing are chosen at the
-- moment the fight starts and every click in combat casts exactly that.
-- Mode off: the button casts nothing in combat. Shift-click the button to switch.
-- master switch of the auto buff button; the strip shows the other two toggles
-- only while it is on
function PallyPower:ToggleAutoBuffActive()
	if InCombatLockdown() then return end
	self.opt.autobuff.active = (self.opt.autobuff.active == false)
	if self.opt.autobuff.active then
		self:Print(L["Auto buff is enabled."])
	else
		self:Print(L["Auto buff is disabled."])
		self:ClearAutoBuffPreset()
	end
	self:UpdateLayout()
	self:UpdateAutoBuffCombatGlow()
end

function PallyPower:ToggleAutoBuffCombat()
	-- the preset cannot be set or cleared during a fight
	if InCombatLockdown() then return end
	self.opt.autobuff.combat = not self.opt.autobuff.combat
	if self.opt.autobuff.combat then
		self:Print(L["Auto buff in combat is on: the button casts on the target picked before the fight."])
	else
		self:Print(L["Auto buff in combat is off."])
	end
	self:UpdateAutoBuffCombatGlow()
end

-- the button is lit orange while the combat mode is on
function PallyPower:UpdateAutoBuffCombatGlow()
	local button, icon = _G["PallyPowerAuto"], _G["PallyPowerAutoIcon"]
	if not button then return end
	local active = (self.opt.autobuff.active ~= false)
	if not active then
		button:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
		if icon then icon:SetVertexColor(0.4, 0.4, 0.4) end
	elseif self.opt.autobuff.combat then
		button:SetBackdropBorderColor(1, 0.55, 0, 1)
		if icon then icon:SetVertexColor(1, 0.6, 0.1) end
	else
		button:SetBackdropBorderColor(1, 1, 1, 1)
		if icon then icon:SetVertexColor(1, 1, 1) end
	end
	local strip = self.autoOptions
	if strip then
		if active then
			strip.enable:SetBackdropColor(0, 0.6, 0, 0.9)
			strip.enable.label:SetText(L["Enable"])
			strip.enable.label:SetTextColor(1, 1, 1)
		else
			strip.enable:SetBackdropColor(0.6, 0, 0, 0.9)
			strip.enable.label:SetText(L["Disable"])
			strip.enable.label:SetTextColor(1, 1, 1)
		end
		if self.opt.autobuff.combat then
			strip.combat:SetBackdropColor(1, 0.55, 0, 0.9)
			strip.combat.label:SetText(L["Combat"])
			strip.combat.label:SetTextColor(1, 1, 1)
		else
			strip.combat:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
			strip.combat.label:SetText(L["No combat"])
			strip.combat.label:SetTextColor(0.7, 0.7, 0.7)
		end
		strip.wait.label:SetText(L["Wait"])
		if self.opt.autobuff.waitforpeople then
			strip.wait:SetBackdropColor(0, 0.6, 0, 0.9)
			strip.wait.label:SetTextColor(1, 1, 1)
		else
			strip.wait:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
			strip.wait.label:SetTextColor(0.7, 0.7, 0.7)
		end
	end
end

function PallyPower:ClearAutoBuffPreset()
	local button = self.autoButton
	if not button or InCombatLockdown() then return end
	button:SetAttribute("unit", nil)
	button:SetAttribute("spell", nil)
end

-- fires just before the combat lockdown: the last moment the preset can be set
function PallyPower:PLAYER_REGEN_DISABLED()
	local button = self.autoButton
	if not button or InCombatLockdown() then return end
	self:ArmCombatButtons()
	button:SetAttribute("unit", nil)
	button:SetAttribute("spell", nil)
	if not (isPally and self.opt.autobuff.combat and self.opt.autobuff.active ~= false) then return end

	-- whoever needs a blessing right now: greater first, then normal
	self:AutoBuff(button, "Hotkey2")
	if not button:GetAttribute("spell") then
		self:AutoBuff(button, "Hotkey1")
	end
	if button:GetAttribute("spell") then return end

	-- nobody needs one: take the greater blessing that runs out first
	local bestUnit, bestSpell, bestLeft
	for i = 1, PALLYPOWER_MAXCLASSES do
		for j = 1, PALLYPOWER_MAXPERCLASS do
			local unit = classes[i] and classes[i][j]
			if unit and unit.unitid and not unit.specialbuff then
				local _, gspellID = self:GetSpellID(i, unit.name)
				local gspell = self.GSpells[gspellID]
				local salvOnTank = (gspellID == 4) and unit.tank
				if gspell and gspell ~= "" and not salvOnTank and IsSpellInRange(gspell, unit.unitid) == 1 and not UnitIsDeadOrGhost(unit.unitid) then
					local left = (type(unit.hasbuff) == "number") and unit.hasbuff or 0
					if not bestLeft or left < bestLeft then
						bestUnit, bestSpell, bestLeft = unit, gspell, left
					end
				end
			end
		end
	end
	if bestUnit then
		button:SetAttribute("unit", bestUnit.unitid)
		button:SetAttribute("spell", bestSpell)
	end
end

-- "raidpet5" -> "Owner-pet", the name a /cast [target=...] macro understands
local function PetMacroName(unitid)
	local owner = (unitid == "pet") and "player" or (gsub(unitid, "pet", ""))
	return (GetUnitName(owner, true) or "") .. "-pet"
end
PallyPower.PetMacroName = PetMacroName

-- For the pet class only: true when a hunter or a warlock of raid groups 1-5 is
-- out of sight. No owner here means no pet here, so the pets are not all in.
function PallyPower:PetOwnersMissing(classID)
	if classID ~= self.ClassToID["PET"] then return false end
	for _, token in ipairs({"HUNTER", "WARLOCK"}) do
		local class = classes[self.ClassToID[token]]
		if class then
			for _, unit in pairs(class) do
				if unit.unitid and ((unit.subgroup or 1) <= 5) and not UnitIsVisible(unit.unitid) then
					return true
				end
			end
		end
	end
	return false
end

-- True while a member of the class still lacks the greater blessing assigned to
-- the class. Members out of sight count only with Wait for Players on: then the
-- class is being waited for, otherwise they cannot be buffed anyway.
function PallyPower:ClassGreaterPending(classID)
	local class = classID and classes[classID]
	if not class then return false end
	for _, unit in pairs(class) do
		if unit.unitid and (not unit.specialbuff) and (not unit.hasbuff) and (not unit.dead)
			and (unit.visible or self.opt.autobuff.waitforpeople) then
			local _, gspellID = self:GetSpellID(classID, unit.name)
			if gspellID and gspellID > 0 and not (gspellID == 4 and unit.tank) then
				return true
			end
		end
	end
	return false
end

function PallyPower:AutoBuff(button, mousebutton)
	if InCombatLockdown() then return end
	if self.opt.autobuff.active == false then return end
	-- 2.4.3: an XML click handler may get the mouse button only as the global arg1
	mousebutton = mousebutton or arg1
	-- Shift-click switches the combat mode and casts nothing
	if IsShiftKeyDown() and (mousebutton == "LeftButton" or mousebutton == "RightButton") then
		self:ToggleAutoBuffCombat()
		return
	end

	local now = time()
	local greater = (mousebutton == "LeftButton" or mousebutton == "Hotkey2")
	if greater then
		-- Greater Blessings
		local refresh = self:GreaterRefreshTime()
		local minExpire, minUnit, minSpell, maxSpell = refresh, nil, nil, nil
		for i = 1, PALLYPOWER_MAXCLASSES do
			local classMinExpire, classNeedsBuff, classMinUnitPenalty, classMinUnit, classMinSpell, classMaxSpell = refresh, true, 600, nil, nil, nil
			for j = 1, PALLYPOWER_MAXPERCLASS do
				if (classes[i] and classes[i][j]) then
					local unit = classes[i][j]
					local spellID, gspellID = self:GetSpellID(i, unit.name)
					local spell = self.Spells[spellID]
					local gspell = self.GSpells[gspellID]
					if (not unit.specialbuff) and (IsSpellInRange(gspell, unit.unitid) == 1) and not UnitIsDeadOrGhost(unit.unitid) then
						local penalty = 0
						local buffExpire, buffDuration, buffName = self:IsBuffActive(spell, gspell, unit.unitid)
						local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
						local recipients = #classes[i]

						if (self.AutoBuffedList[unit.name] and now - self.AutoBuffedList[unit.name] < recipients*1.65) then
							penalty = PALLYPOWER_GREATERBLESSINGDURATION
						end

						if (self.PreviousAutoBuffedUnit and (unit.hasbuff and unit.hasbuff > minExpire) and unit.name == self.PreviousAutoBuffedUnit.name and GetNumGroupMembers() > 0) then
							penalty = PALLYPOWER_GREATERBLESSINGDURATION
						else
							penalty = 0
						end
						-- If normal blessing - set duration to zero and buff it - but only if an alternate blessing isn't assigned
						if buffName and buffName == spell and spellID == gspellID then
							buffExpire = 0
							penalty = 0
						end
						
						if not self.isWrath and gspellID == 4 then
							-- If for some reason the targeted unit is in combat and there is a tank present
							-- in the Class Group then disable Greater Blessing of Salvation for this unit.
							if (not self.opt.SalvInCombat) and UnitAffectingCombat(unit.unitid) and classmaintanks[classID] then
								buffExpire = 9999
								penalty = 9999
							end
							-- Skip tanks if Salv is assigned. This allows autobuff to work since some tanks
							-- have addons and/or scripts to auto cancel Salvation. Prevents getting stuck
							-- buffing a tank when auto buff rotates among players in the class group.
							if unit.tank then
								buffExpire = 9999
								penalty = 9999
							end
						end
						

						-- Refresh any greater blessing under a 10 min duration
						if ((not buffExpire or buffExpire < classMinExpire and buffExpire < PALLYPOWER_GREATERBLESSINGDURATION) and classMinExpire > 0) then
							if (penalty < classMinUnitPenalty) then
								classMinUnit = unit
								classMinUnitPenalty = penalty
							end

							classMaxSpell = gSpell
							classMinExpire = (buffExpire or 0)
						end
					-- 2.4.3: UnitIsVisible returns 1 or nil, never false, so the old
					-- "== false" test never fired and Wait for Players waited for nobody.
					-- Wait for Players = the whole class is here. Anyone out of sight (far,
			-- in another zone, offline) holds the class back; raid groups 6-8 do not count.
					elseif (not UnitIsVisible(unit.unitid)) and ((unit.subgroup or 1) <= 5) then
						classNeedsBuff = false
					end
				end
			end
			if (((classNeedsBuff and not self:PetOwnersMissing(i)) or not self.opt.autobuff.waitforpeople) and classMinExpire + classMinUnitPenalty < minExpire and minExpire > 0) then
				minExpire = classMinExpire + classMinUnitPenalty
				minUnit = classMinUnit
				maxSpell = classMaxSpell
			end
		end
		if (minExpire < refresh) then
			local button = self.autoButton
			button:SetAttribute("unit", minUnit.unitid)
			button:SetAttribute("spell", maxSpell)
			self.AutoBuffedList[minUnit.name] = now
			self.PreviousAutoBuffedUnit = minUnit
			C_Timer.After(
				1.0,
				function()
					local _, unitClass = UnitClass(minUnit.unitid)
					local cID = self.ClassToID[unitClass]
					self:UpdateButton(nil, "PallyPowerC" .. cID, cID)
					self:ButtonsUpdate()
				end
			)
		elseif not self.autoSkipPending then
			-- Left click with nothing greater to cast: give the normal blessings,
			-- skipping the classes that still wait for their greater one.
			self.autoSkipPending = true
			self:AutoBuff(button, "Hotkey1")
			self.autoSkipPending = nil
		end
	else
		-- Normal Blessings
		local minExpire, minUnit, minSpell = 240, nil, nil
		for _, unit in ipairs(roster) do
			local spellID, gspellID = self:GetSpellID(self:GetClassID(unit.class), unit.name)
			local spell = self.Spells[spellID]
			local spell2 = self.GSpells[spellID]
			local gspell = self.GSpells[gspellID]
			if (IsSpellInRange(spell, unit.unitid) == 1) and not UnitIsDeadOrGhost(unit.unitid)
				and not (self.autoSkipPending and self:ClassGreaterPending(self:GetClassID(unit.class))) then
				local penalty = 0
				local buffExpire, buffDuration, buffName = self:IsBuffActive(spell, spell2, unit.unitid)
				local nSpell, gSpell = self:CanBuffBlessing(spellID, gspellID, unit.unitid)
				local recipients = #roster

				if (self.AutoBuffedList[unit.name] and now - self.AutoBuffedList[unit.name] < recipients*1.65) then
					penalty = PALLYPOWER_NORMALBLESSINGDURATION
				end
				if (self.PreviousAutoBuffedUnit and (unit.hasbuff and unit.hasbuff > minExpire) and unit.name == self.PreviousAutoBuffedUnit.name and GetNumGroupMembers() > 0) then
					penalty = PALLYPOWER_NORMALBLESSINGDURATION
				else
					penalty = 0
				end
				-- If a Greater Blessing falls below 4 min, refresh it with a Normal Blessing
				if buffName and buffName == gspell and buffExpire > minExpire then
					penalty = PALLYPOWER_NORMALBLESSINGDURATION
				elseif buffName and buffName == gspell and buffExpire < minExpire then
					penalty = 0
				end
				if (buffName and buffName == gspell) then
					-- If we're using Blessing of Sacrifice then set the expiration to match Normal Blessings so Auto Buff works.
					if not self.isWrath and (spell == self.Spells[7]) then
						buffExpire = 270
						penalty = 0
					-- Alternate Blessing assigned then always allow buffing over a Greater Blessing: Set duration to zero and buff it.
					elseif (self.isWrath and spellID ~= gspellID) or (spell ~= self.Spells[7] and spellID ~= gspellID) then
						buffExpire = 0
						penalty = 0
					end
				end
				if IsInRaid() then
					-- Skip tanks if Salv is assigned. This allows autobuff to work since some tanks
					-- have addons and/or scripts to auto cancel Salvation. Tanks shouldn't have a
					-- Normal Blessing of Salvation but sometimes there are way more Paladins in a
					-- Raid than there are buffs to assign so an Alternate Blessing might not be in
					-- use to wipe Salvation from a tank. Prevents getting stuck buffing a tank when
					-- auto buff rotates among players in the class group.
					
					if unit.tank then
						if not self.isWrath and (spellID == 4 and not self.opt.SalvInCombat) then
							buffExpire = 9999
							penalty = 9999
						end
					end
				end
				-- Refresh any blessing under a 4 min duration
				if ((not buffExpire or buffExpire + penalty < minExpire and buffExpire < PALLYPOWER_NORMALBLESSINGDURATION) and minExpire > 0) then
					minExpire = (buffExpire or 0) + penalty
					minUnit = unit
					minSpell = nSpell
				end
			end
		end
		if (minExpire < 240) then
			local button = self.autoButton
			button:SetAttribute("unit", minUnit.unitid)
			button:SetAttribute("spell", minSpell)
			self.AutoBuffedList[minUnit.name] = now
			self.PreviousAutoBuffedUnit = minUnit
			C_Timer.After(
				1.0,
				function()
					local _, unitClass = UnitClass(minUnit.unitid)
					local cID = self.ClassToID[unitClass]
					if cID then
						self:UpdateButton(nil, "PallyPowerC" .. cID, cID)
					end
					self:ButtonsUpdate()
				end
			)
		end
	end
end

function PallyPower:AutoBuffClear(button, mousebutton)
	if InCombatLockdown() then return end

	local button = self.autoButton
	if not button:GetAttribute("unit") == nil then
		local abUnit = button:GetAttribute("unit")
		local abName = UnitName(abUnit)
		for _, unit in ipairs(roster) do
			if unit.unitid == abUnit and unit.name == abName then
				local classIndex = self.ClassToID[unit.class]
				self:UpdateButton(button, "PallyPowerC" .. classIndex, classIndex)
			end
		end
	end
	button:SetAttribute("unit", nil)
	button:SetAttribute("spell", nil)
end

function PallyPower:ApplySkin()
	local border = LSM3:Fetch("border", self.opt.border)
	local background = LSM3:Fetch("background", self.opt.skin)
	local tmp = {bgFile = background, edgeFile = border, tile = false, tileSize = 8, edgeSize = 8, insets = {left = 0, right = 0, top = 0, bottom = 0}}
	if BackdropTemplateMixin then
		Mixin(PallyPowerAura, BackdropTemplateMixin)
		Mixin(PallyPowerRF, BackdropTemplateMixin)
		Mixin(PallyPowerAuto, BackdropTemplateMixin)
	end
	PallyPowerAura:SetBackdrop(tmp)
	PallyPowerRF:SetBackdrop(tmp)
	PallyPowerAuto:SetBackdrop(tmp)
	self:UpdateAutoBuffCombatGlow()
	for cbNum = 1, PALLYPOWER_MAXCLASSES do
		local cButton = self.classButtons[cbNum]
		if BackdropTemplateMixin then
			Mixin(cButton, BackdropTemplateMixin)
		end
		cButton:SetBackdrop(tmp)
		local pButtons = self.playerButtons[cbNum]
		for pbNum = 1, PALLYPOWER_MAXPERCLASS do
			local pButton = pButtons[pbNum]
			if BackdropTemplateMixin then
				Mixin(pButton, BackdropTemplateMixin)
			end
			pButton:SetBackdrop(tmp)
		end
	end
end

function PallyPower:ApplyBackdrop(button, preset)
	-- button coloring: preset
	if BackdropTemplateMixin then
		Mixin(button, BackdropTemplateMixin)
	end
	button:SetBackdropColor(preset["r"], preset["g"], preset["b"], preset["t"])
end

function PallyPower:SetSeal(seal)
	self.opt.seal = seal
end

function PallyPower:SealCycle()
	if InCombatLockdown() then return end

	if IsShiftKeyDown() then
		self.opt.rf = not self.opt.rf
		self:RFAssign()
	else
		if not self.opt.seal then
			self.opt.seal = 0
		end
		local cur = self.opt.seal
		for test = cur + 1, self.isWrath and 10 or 11 do
			cur = test
			if GetSpellInfo(self.Seals[cur]) then
				do
					break
				end
			end
		end
		if (self.isWrath and cur == 10) or (not self.isWrath and cur == 11) then
			cur = 0
		end
		self:SealAssign(cur)
	end
end

function PallyPower:SealCycleBackward()
	if InCombatLockdown() then return end

	if IsShiftKeyDown() then
		self.opt.rf = not self.opt.rf
		self:RFAssign()
	else
		if not self.opt.seal then
			self.opt.seal = 0
		end
		local cur = self.opt.seal
		if cur == 0 then
			cur = self.isWrath and 10 or 11
		end
		for test = cur - 1, 0, -1 do
			cur = test
			if GetSpellInfo(self.Seals[test]) then
				do
					break
				end
			end
		end
		self:SealAssign(cur)
	end
end

function PallyPower:RFAssign()
	local name, _, icon = GetSpellInfo(self.RFSpell)
	local rfIcon = _G["PallyPowerRFIcon"]
	if self.opt.rf then
		rfIcon:SetTexture(icon)
		self.rfButton:SetAttribute("spell1", name)
	else
		rfIcon:SetTexture(nil)
		self.rfButton:SetAttribute("spell1", nil)
	end
end

function PallyPower:SealAssign(seal)
	self.opt.seal = seal
	local name, _, icon = GetSpellInfo(self.Seals[seal])
	local sealIcon = _G["PallyPowerRFIconSeal"] -- seal icon
	sealIcon:SetTexture(icon)
	-- 2.4.3 (Moonwell core): seals require an explicit target here, and right-click
	-- secure casts ignore unit2, so cast via a macro that self-targets.
	local macro = name and ("/cast [target=player] " .. name) or nil
	self.rfButton:SetAttribute("macrotext2", macro)
	self.rfButton:SetAttribute("shift-macrotext1", macro)
end

function PallyPower:AutoAssign()
	if InCombatLockdown() then return end

	local shift = (IsShiftKeyDown() and PallyPowerBlessingsFrame:IsMouseOver())
	local precedence
	if IsInRaid() and not (IsInstanceGroup() and IsInInstance() or shift) then
		if self.isWrath then
			precedence = {6, 1, 3, 2, 4, 5, 7} -- fire, devotion, concentration, retribution, shadow, frost, crusader
		else
			precedence = {6, 1, 3, 2, 4, 5, 7, 8} -- fire, devotion, concentration, retribution, shadow, frost, sanctity, crusader
		end
	else
		if self.isWrath then
			precedence = {1, 3, 2, 4, 5, 6, 7} -- devotion, concentration, retribution, shadow, frost, fire, crusader
		else
			precedence = {1, 3, 2, 4, 5, 6, 7, 8} -- devotion, concentration, retribution, shadow, frost, fire, sanctity, crusader
		end
	end
	if self:CheckLeader(self.player) or PP_Leader == false then
		WisdomPallys, MightPallys, KingsPallys, SalvPallys, LightPallys, SancPallys = {}, {}, {}, {}, {}, {}
		self:ClearAssignments(self.player)
		self:SendMessage("CLEAR")
		self:AutoAssignBlessings(shift)
		self:UpdateRoster()
		C_Timer.After(
			0.25,
			function()
				for name in pairs(AllPallys) do
					local s = ""
					local BuffInfo = PallyPower_Assignments[name]
					for i = 1, PALLYPOWER_MAXCLASSES do
						if not BuffInfo[i] or BuffInfo[i] == 0 then
							s = s .. "n"
						else
							s = s .. BuffInfo[i]
						end
					end
					self:SendMessage("PASSIGN " .. name .. "@" .. s)
				end
				C_Timer.After(
					0.25,
					function()
						self:AutoAssignAuras(precedence)
						self:UpdateLayout()
					end
				)
			end
		)
	end
end

function PallyPower:StorePreset()
	PallyPower_SavedPresets = {}
	PallyPower_SavedPresets["PallyPower_Assignments"] = {[0] = {}}
	PallyPower_SavedPresets["PallyPower_NormalAssignments"] = {[0] = {}}
	PallyPower_SavedPresets["PallyPower_AuraAssignments"] = {[0] = {}}
	--save current Assignments to preset
	PallyPower_SavedPresets["PallyPower_Assignments"][0] = tablecopy(PallyPower_Assignments)
	PallyPower_SavedPresets["PallyPower_NormalAssignments"][0] = tablecopy(PallyPower_NormalAssignments)
	PallyPower_SavedPresets["PallyPower_AuraAssignments"][0] = tablecopy(PallyPower_AuraAssignments)
end

function PallyPower:LoadPreset()
	-- if leader, load preset and publish to other pallys if possible
	if not PallyPower:CheckLeader(PallyPower.player) then return end

	PallyPower:ClearAssignments(PallyPower.player, true)
	PallyPower:SendMessage("CLEAR SKIP")
	PallyPower_Assignments = tablecopy(PallyPower_SavedPresets["PallyPower_Assignments"][0])
	PallyPower_NormalAssignments = tablecopy(PallyPower_SavedPresets["PallyPower_NormalAssignments"][0])
	PallyPower_AuraAssignments = tablecopy(PallyPower_SavedPresets["PallyPower_AuraAssignments"][0])
	C_Timer.After(
		0.25,
		function() -- send Class-Assignments
			for name in pairs(AllPallys) do
				local s = ""
				local BuffInfo = PallyPower_Assignments[name]
				for i = 1, PALLYPOWER_MAXCLASSES do
					if not BuffInfo[i] or BuffInfo[i] == 0 then
						s = s .. "n"
					else
						s = s .. BuffInfo[i]
					end
				end
				PallyPower:SendMessage("PASSIGN " .. name .. "@" .. s)
			end
			C_Timer.After(
				0.25,
				function() -- send Single-Assignments
					for pname, passignments in pairs(PallyPower_NormalAssignments) do
						if (AllPallys[pname] and PallyPower:GetUnitIdByName(pname) and passignments) then
							for class, cassignments in pairs(passignments) do
								if cassignments then 
									for tname, value in pairs(cassignments) do
										PallyPower:SendNormalBlessings(pname, class, tname)
									end
								end
							end
						end
					end
					C_Timer.After(
						0.25,
						function()
							PallyPower:UpdateLayout()
							PallyPower:UpdateRoster()
						end
					)
				end
			)
		end
	)
end

function PallyPower:CalcSkillRanks(name)
	local wisdom, might, kings, salv, light, sanct
	if AllPallys[name][1] then
		wisdom = tonumber(AllPallys[name][1].rank) + tonumber(AllPallys[name][1].talent) -- /12 removed division / Zid
	end
	if AllPallys[name][2] then
		might = tonumber(AllPallys[name][2].rank) + tonumber(AllPallys[name][2].talent) -- /10 removed division / Zid
	end
	if AllPallys[name][3] then
		kings = tonumber(AllPallys[name][3].rank)
	end
	if not self.isWrath and AllPallys[name][4] then
		salv = tonumber(AllPallys[name][4].rank)
	end
	if not self.isWrath and AllPallys[name][5] then
		light = tonumber(AllPallys[name][5].rank)
	end
	if not self.isWrath and AllPallys[name][6] then
		sanct = tonumber(AllPallys[name][6].rank)
	end
	if self.isWrath and AllPallys[name][4] then
		sanct = tonumber(AllPallys[name][4].rank)
	end
	return wisdom, might, kings, salv, light, sanct
end

function PallyPower:AutoAssignBlessings(shift)
	local pallycount = 0
	local pallytemplate
	for name in pairs(AllPallys) do
		pallycount = pallycount + 1
	end
	if pallycount == 0 then
		return
	end
	if self.isWrath then
		if pallycount > 4 then
			pallycount = 4
		end
	else
		if pallycount > 6 then
			pallycount = 6
		end
	end

	if not self.isWrath and isPally then
		-- Does leader have salvation? This is the hardest assignment to deal with so
		-- we'd want someone with experience dealing with DPS classes that can also
		-- Tank; and thus know how to assign alternate Normal Blessings to Tanks so
		-- DPS'ers can have Greater Blessing of Salvation. Only leaders can use the
		-- Auto Assign feature so it makes sense to insert this logic here and only
		-- apply it to Raid groups specifically.
		local _, _, _, salv, _, _ = self:CalcSkillRanks(self.player)
		if (IsInRaid() and not IsInstanceGroup() and self:CheckLeader(self.player) and not shift and salv) then
			PP_LeaderSalv = true
		end
	end

	for name in pairs(AllPallys) do
		local wisdom, might, kings, salv, light, sanct = self:CalcSkillRanks(name)
		if wisdom then
			tinsert(WisdomPallys, {pallyname = name, skill = wisdom})
		end
		if might then
			tinsert(MightPallys, {pallyname = name, skill = might})
		end
		if kings then
			tinsert(KingsPallys, {pallyname = name, skill = kings})
		end
		if not self.isWrath and salv then
			tinsert(SalvPallys, {pallyname = name, skill = salv})
		end
		if not self.isWrath and light then
			tinsert(LightPallys, {pallyname = name, skill = light})
		end
		if sanct then
			tinsert(SancPallys, {pallyname = name, skill = sanct})
		end
	end

	-- get template for the number of available paladins in the raid
	if IsInstanceGroup() and IsInInstance() or shift then
		pallytemplate = self.BattleGroundTemplates[pallycount]
	else
		if IsInRaid() then
			pallytemplate = self.RaidTemplates[pallycount]
		else
			pallytemplate = self.Templates[pallycount]
		end
	end
	-- re-rate buffs for each of the improvable/skillable buffs / Zid
	self:AssignNewBuffRatings(WisdomPallys)
	self:AssignNewBuffRatings(MightPallys)
	self:AssignNewBuffRatings(KingsPallys)
	self:AssignNewBuffRatings(SancPallys)
	-- assign based on the class templates
	self:SelectBuffsByClass(pallycount, 1, pallytemplate[1]) -- warrior
	self:SelectBuffsByClass(pallycount, 2, pallytemplate[2]) -- rogue
	self:SelectBuffsByClass(pallycount, 3, pallytemplate[3]) -- priest
	self:SelectBuffsByClass(pallycount, 4, pallytemplate[4]) -- druid
	self:SelectBuffsByClass(pallycount, 5, pallytemplate[5]) -- paladin
	self:SelectBuffsByClass(pallycount, 6, pallytemplate[6]) -- hunter
	self:SelectBuffsByClass(pallycount, 7, pallytemplate[7]) -- mage
	self:SelectBuffsByClass(pallycount, 8, pallytemplate[8]) -- lock
	self:SelectBuffsByClass(pallycount, 9, pallytemplate[9]) -- shaman
	self:SelectBuffsByClass(pallycount, 10, pallytemplate[10]) -- deathknights
	self:SelectBuffsByClass(pallycount, 11, pallytemplate[11]) -- pets
end

function PallyPower:AssignNewBuffRatings(BuffPallys)
	-- assign new buff ratings based on the given BuffPallys (WisdomPallys, MightPallys, etc..) / Zid
	for _, pally in ipairs(BuffPallys) do
		if (pally.skill > 1) then
			-- reduce the rated difference from default buffs
			self:DownRateDefaultBuffs(pally.pallyname, pally.skill - 1)
		end
	end
end

function PallyPower:DownRateDefaultBuffs(name, rating)
	-- SalyPallys and LightPallys skill-rating will be reduced for given pallys by given rating / Zid
	for i, pally in ipairs(SalvPallys) do
		if (pally.pallyname == self.player and PP_LeaderSalv) then
			SalvPallys[i].skill = SalvPallys[i].skill + rating
		elseif pally.pallyname == name then
			SalvPallys[i].skill = SalvPallys[i].skill - rating
		end
	end
	for i, pally in ipairs(LightPallys) do
		if (pally.pallyname == name) then
			LightPallys[i].skill = LightPallys[i].skill - rating
		end
	end
end

function PallyPower:SelectBuffsByClass(pallycount, class, prioritylist)
	local pallys = {}
	for name in pairs(AllPallys) do
		if self:CanControl(name) then
			tinsert(pallys, name)
		end
	end
	local bufftable = prioritylist
	if pallycount > 0 then
		local pallycounter = 1
		for _, nextspell in pairs(bufftable) do
			if pallycounter <= pallycount then
				local buffer = self:BuffSelections(nextspell, class, pallys)
				for i in pairs(pallys) do
					if buffer == pallys[i] then
						tremove(pallys, i)
					end
				end
				if buffer ~= "" then
					pallycounter = pallycounter + 1
				end
			end
		end
	end
end

function PallyPower:BuffSelections(buff, class, pallys)
	local t = {}
	if buff == 1 then
		t = WisdomPallys
	end
	if buff == 2 then
		t = MightPallys
	end
	if buff == 3 then
		t = KingsPallys
	end
	if not self.isWrath and buff == 4 then
		t = SalvPallys
	end
	if not self.isWrath and buff == 5 then
		t = LightPallys
	end
	if not self.isWrath and buff == 6 then
		t = SancPallys
	end
	if self.isWrath and buff == 4 then
		t = SancPallys
	end
	local Buffer = ""
	tsort(
		t,
		function(a, b)
			return a.skill > b.skill
		end
	)
	for _, v in pairs(t) do
		if self:PallyAvailable(v.pallyname, pallys) then --removed check if v.skill / Zid
			Buffer = v.pallyname
			break
		end
	end
	if Buffer ~= "" then
		if (IsInRaid() and buff > 2) then
			for pclass = 1, PALLYPOWER_MAXCLASSES do
				PallyPower_Assignments[Buffer][pclass] = buff
			end
		elseif PallyPower_Assignments and not PallyPower_Assignments[Buffer] then
			PallyPower_Assignments[Buffer] = {}
			PallyPower_Assignments[Buffer][class] = buff
		else
			PallyPower_Assignments[Buffer][class] = buff
		end
		if IsInRaid() then
			-----------------------------------------------------------------------------------------------------------------
			-- Warriors and Death Knights
			-----------------------------------------------------------------------------------------------------------------
			if (buff == self.opt.mainTankGSpellsW) and (class == 1 or (self.isWrath and class == 10)) and self.opt.mainTank then
				for i = 1, MAX_RAID_MEMBERS do
					local playerName, _, _, _, playerClass = GetRaidRosterInfo(i)
					if playerName and self:CheckMainTanks(playerName) and (class == self:GetClassID(string.upper(playerClass))) then
						SetNormalBlessings(Buffer, class, playerName, self.opt.mainTankSpellsW)
					end
				end
			end
			if (buff == self.opt.mainAssistGSpellsW) and (class == 1 or (self.isWrath and class == 10)) and self.opt.mainAssist then
				for i = 1, MAX_RAID_MEMBERS do
					local playerName, _, _, _, playerClass = GetRaidRosterInfo(i)
					if playerName and self:CheckMainAssists(playerName) and (class == self:GetClassID(string.upper(playerClass))) then
						SetNormalBlessings(Buffer, class, playerName, self.opt.mainAssistSpellsW)
					end
				end
			end
			-----------------------------------------------------------------------------------------------------------------
			-- Druids and Paladins
			-----------------------------------------------------------------------------------------------------------------
			if (buff == self.opt.mainTankGSpellsDP) and (class == 4 or class == 5) and self.opt.mainTank then
				for i = 1, MAX_RAID_MEMBERS do
					local playerName, _, _, _, playerClass = GetRaidRosterInfo(i)
					if playerName and self:CheckMainTanks(playerName) and (class == self:GetClassID(string.upper(playerClass))) then
						SetNormalBlessings(Buffer, class, playerName, self.opt.mainTankSpellsDP)
					end
				end
			end
			if (buff == self.opt.mainAssistGSpellsDP) and (class == 4 or class == 5) and self.opt.mainAssist then
				for i = 1, MAX_RAID_MEMBERS do
					local playerName, _, _, _, playerClass = GetRaidRosterInfo(i)
					if playerName and self:CheckMainAssists(playerName) and (class == self:GetClassID(string.upper(playerClass))) then
						SetNormalBlessings(Buffer, class, playerName, self.opt.mainAssistSpellsDP)
					end
				end
			end
		end
	else
	end
	return Buffer
end

function PallyPower:PallyAvailable(pally, pallys)
	local available = false
	for i in pairs(pallys) do
		if pallys[i] == pally then
			available = true
		end
	end
	return available
end

function PallyPowerAuraButton_OnClick(btn, mouseBtn)
	if InCombatLockdown() then return end

	local _, _, pnum = strfind(btn:GetName(), "PallyPowerBlessingsFramePlayer(.+)Aura1")
	pnum = pnum + 0
	local pname = _G["PallyPowerBlessingsFramePlayer" .. pnum .. "Name"]:GetText()
	if not PallyPower:CanControl(pname) then
		return false
	end
	if (mouseBtn == "RightButton") then
		PallyPower_AuraAssignments[pname] = 0
		PallyPower:SendMessage("AASSIGN " .. pname .. " 0")
	else
		PallyPower:PerformAuraCycle(pname)
	end
end

function PallyPowerAuraButton_OnMouseWheel(btn, arg1)
	if InCombatLockdown() then return end

	local _, _, pnum = strfind(btn:GetName(), "PallyPowerBlessingsFramePlayer(.+)Aura1")
	pnum = pnum + 0
	local pname = _G["PallyPowerBlessingsFramePlayer" .. pnum .. "Name"]:GetText()
	if not PallyPower:CanControl(pname) then
		return false
	end
	if (arg1 == -1) then --mouse wheel down
		PallyPower:PerformAuraCycle(pname)
	else
		PallyPower:PerformAuraCycleBackwards(pname)
	end
end

function PallyPower:HasAura(name, test)
	if (not AllPallys[name].AuraInfo[test]) or (AllPallys[name].AuraInfo[test].rank == 0) then
		return false
	end
	return true
end

function PallyPower:PerformAuraCycle(name, skipzero)
	if not PallyPower_AuraAssignments[name] then
		PallyPower_AuraAssignments[name] = 0
	end
	local cur = PallyPower_AuraAssignments[name]
	for test = cur + 1, PALLYPOWER_MAXAURAS do
		if self:HasAura(name, test) then
			cur = test
			do
				break
			end
		end
	end
	if (cur == PallyPower_AuraAssignments[name]) then
		if skipzero and self:HasAura(name, 1) then
			cur = 1
		else
			cur = 0
		end
	end
	PallyPower_AuraAssignments[name] = cur
	local msgQueue
	msgQueue =
		C_Timer.NewTimer(
		2.0,
		function()
			self:SendMessage("AASSIGN " .. name .. " " .. PallyPower_AuraAssignments[name])
			self:UpdateLayout()
			msgQueue:Cancel()
		end
	)
end

function PallyPower:PerformAuraCycleBackwards(name, skipzero)
	if not PallyPower_AuraAssignments[name] then
		PallyPower_AuraAssignments[name] = 0
	end
	local cur = PallyPower_AuraAssignments[name] - 1
	if (cur < 0) or (skipzero and (cur < 1)) then
		cur = PALLYPOWER_MAXAURAS
	end
	for test = cur, 0, -1 do
		if self:HasAura(name, test) or (test == 0 and not skipzero) then
			PallyPower_AuraAssignments[name] = test
			local msgQueue
			msgQueue =
				C_Timer.NewTimer(
				2.0,
				function()
					self:SendMessage("AASSIGN " .. name .. " " .. PallyPower_AuraAssignments[name])
					self:UpdateLayout()
					msgQueue:Cancel()
				end
			)
			do
				break
			end
		end
	end
end

function PallyPower:IsAuraActive(aura)
	local bFound = false
	local bSelfCast = false
	if (aura and aura > 0) then
		local spell = self.Auras[aura]
		local j = 1
		-- 2.4.3: no caster info from UnitBuff (pos7 is nil), so bSelfCast can't be
		-- detected; loop on buffName rather than the (possibly 0/nil) timeLeft.
		local buffName, _, _, _, _, _, castBy = UnitBuff("player", j)
		while buffName do
			if buffName == spell then
				bFound = true
				bSelfCast = (castBy == "player")
				break
			end
			j = j + 1
			buffName, _, _, _, _, _, castBy = UnitBuff("player", j)
		end
	end
	return bFound, bSelfCast
end

function PallyPower:UpdateAuraButton(aura)
	local pallys = {}
	local auraBtn = _G["PallyPowerAura"]
	local auraIcon = _G["PallyPowerAuraIcon"]
	if (aura and aura > 0) then
		for name in pairs(AllPallys) do
			if (name ~= self.player) and (AllPallys[name].subgroup == AllPallys[self.player].subgroup) and (aura == PallyPower_AuraAssignments[name]) then
				tinsert(pallys, name)
			end
		end
		local name, _, icon = GetSpellInfo(self.Auras[aura])
		if (not InCombatLockdown()) then
			auraIcon:SetTexture(icon)
			auraBtn:SetAttribute("spell", name)
		end
	else
		if (not InCombatLockdown()) then
			auraIcon:SetTexture(nil)
			auraBtn:SetAttribute("spell", "")
		end
	end
	-- only support two lines of text, so only deal with the first two players in the list...
	local player1 = _G["PallyPowerAuraPlayer1"]
	if pallys[1] then
		local shortpally1 = Ambiguate(pallys[1], "short")
		player1:SetText(shortpally1)
		player1:SetTextColor(1.0, 1.0, 1.0)
	else
		player1:SetText("")
	end
	local player2 = _G["PallyPowerAuraPlayer2"]
	if pallys[2] then
		local shortpally2 = Ambiguate(pallys[2], "short")
		player2:SetText(shortpally2)
		player2:SetTextColor(1.0, 1.0, 1.0)
	else
		player2:SetText("")
	end
	local btnColour = self.opt.cBuffGood
	local active, selfCast = self:IsAuraActive(aura)
	if (active == false) then
		btnColour = self.opt.cBuffNeedAll
	elseif (selfCast == false) then
		btnColour = self.opt.cBuffNeedSome
	end
	self:ApplyBackdrop(auraBtn, btnColour)
end

function PallyPower:AutoAssignAuras(precedence)
	local pallys = {}
	for i = 1, 8 do
		pallys[("subgroup%d"):format(i)] = {}
	end
	for name in pairs(AllPallys) do
		if AllPallys[name].subgroup then
			local subgroup = "subgroup" .. AllPallys[name].subgroup
			if self:CanControl(name) then
				tinsert(pallys[subgroup], name)
			end
		end
	end
	for _, subgroup in pairs(pallys) do
		for _, aura in pairs(precedence) do
			local assignee = ""
			local testRank = 0
			local testTalent = 0
			for _, pally in pairs(subgroup) do
				if self:HasAura(pally, aura) and (AllPallys[pally].AuraInfo[aura].rank >= testRank) then
					testRank = AllPallys[pally].AuraInfo[aura].rank
					if AllPallys[pally].AuraInfo[aura].talent >= testTalent then
						testTalent = AllPallys[pally].AuraInfo[aura].talent
						assignee = pally
					end
				end
			end
			if assignee ~= "" then
				for i, name in pairs(subgroup) do
					if assignee == name then
						tremove(subgroup, i)
						PallyPower_AuraAssignments[assignee] = aura
						self:SendMessage("AASSIGN " .. assignee .. " " .. aura)
					end
				end
			end
		end
	end
end
