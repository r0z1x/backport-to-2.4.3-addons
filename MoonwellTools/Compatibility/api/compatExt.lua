-- compatExt.lua
-- Extra retail/Classic-era API shims for backported addons on the genuine
-- 2.4.3 (build 8606) client. Loaded by !Compatibility, so every addon that
-- lists !Compatibility as a dependency (or simply loads after it) sees these.
--
-- Only functions/tables that DO NOT already exist on 8606 are defined, so we
-- never clobber a native implementation. Anything that exists natively on
-- 2.4.3 with different semantics (e.g. GetSpellCooldown, which takes a
-- spellbook index) is deliberately NOT touched here and must be handled inside
-- the consuming addon.

local _G = _G

--------------------------------------------------------------------------------
-- Client-flavor constants
--------------------------------------------------------------------------------
-- Ported Classic addons branch on WOW_PROJECT_ID. On 8606 all of these globals
-- are nil, so `WOW_PROJECT_ID == WOW_PROJECT_CLASSIC` -> nil == nil -> true, and
-- the addon mis-detects itself as Vanilla (and often Wrath too, since every
-- comparison is nil==nil). We give each flavor a distinct value and pin the
-- current project to Burning Crusade, so exactly one comparison is true and the
-- TBC code path is selected.
WOW_PROJECT_MAINLINE = WOW_PROJECT_MAINLINE or 1
WOW_PROJECT_CLASSIC = WOW_PROJECT_CLASSIC or 2
WOW_PROJECT_BURNING_CRUSADE_CLASSIC = WOW_PROJECT_BURNING_CRUSADE_CLASSIC or 5
WOW_PROJECT_WRATH_CLASSIC = WOW_PROJECT_WRATH_CLASSIC or 11
WOW_PROJECT_CATACLYSM_CLASSIC = WOW_PROJECT_CATACLYSM_CLASSIC or 14
if WOW_PROJECT_ID == nil then
	WOW_PROJECT_ID = WOW_PROJECT_BURNING_CRUSADE_CLASSIC
end

--------------------------------------------------------------------------------
-- C_Timer (OnUpdate-driven scheduler)
--------------------------------------------------------------------------------
if not C_Timer then
	C_Timer = {}
	local scheduler = CreateFrame("Frame")
	local active = {}         -- [ticker] = true
	local GetTime = GetTime

	local due = {}
	local function tick(_, elapsed)
		local now = GetTime()
		-- Collect due tickers first: a callback may schedule new timers, and
		-- adding keys to `active` while iterating it with pairs() would raise
		-- "invalid key to 'next'". Removing (cancelled) keys is safe.
		local n = 0
		for ticker in pairs(active) do
			if ticker._cancelled then
				active[ticker] = nil
			elseif now >= ticker._at then
				n = n + 1
				due[n] = ticker
			end
		end
		for i = 1, n do
			local ticker = due[i]
			due[i] = nil
			if not ticker._cancelled and active[ticker] then
				-- schedule next fire (or retire) BEFORE calling back, so a
				-- callback that cancels/reschedules wins.
				if ticker._iterations then
					ticker._iterations = ticker._iterations - 1
					if ticker._iterations <= 0 then
						active[ticker] = nil
						ticker._cancelled = true
					else
						ticker._at = now + ticker._interval
					end
				else
					active[ticker] = nil
					ticker._cancelled = true
				end
				local ok, err = pcall(ticker._callback, ticker)
				if not ok then geterrorhandler()(err) end
			end
		end
	end
	scheduler:SetScript("OnUpdate", tick)

	local tickerMeta = {
		__index = {
			Cancel = function(self) self._cancelled = true; active[self] = nil end,
			IsCancelled = function(self) return self._cancelled == true end,
		}
	}

	local function newTicker(duration, callback, iterations, interval)
		local ticker = setmetatable({
			_callback = callback,
			_at = GetTime() + duration,
			_interval = interval,
			_iterations = iterations,
			_cancelled = false,
		}, tickerMeta)
		active[ticker] = true
		return ticker
	end

	function C_Timer.After(duration, callback)
		newTicker(duration or 0, callback, nil, nil)
	end

	function C_Timer.NewTimer(duration, callback)
		return newTicker(duration or 0, callback, nil, nil)
	end

	function C_Timer.NewTicker(interval, callback, iterations)
		return newTicker(interval or 0, callback, iterations, interval or 0)
	end
end

--------------------------------------------------------------------------------
-- Group / raid helpers
--------------------------------------------------------------------------------
LE_PARTY_CATEGORY_HOME = LE_PARTY_CATEGORY_HOME or 1
LE_PARTY_CATEGORY_INSTANCE = LE_PARTY_CATEGORY_INSTANCE or 2

if not GetNumGroupMembers then
	function GetNumGroupMembers()
		local raid = GetNumRaidMembers()
		if raid and raid > 0 then
			return raid
		end
		return GetNumPartyMembers()
	end
end

if not IsGuildMember then
	-- Retail/3.x API absent on 2.4.3 (PallyPowerBlessings_Clear uses it). Resolve via
	-- the guild roster; realm suffix stripped. Like the real API it returns false when
	-- the roster hasn't been fetched yet (GetNumGuildMembers == 0).
	function IsGuildMember(name)
		if not name or not IsInGuild() then return false end
		name = string.match(name, "^([^%-]+)") or name
		local n = GetNumGuildMembers and GetNumGuildMembers() or 0
		for i = 1, n do
			local gname = GetGuildRosterInfo(i)
			if gname then
				gname = string.match(gname, "^([^%-]+)") or gname
				if gname == name then return true end
			end
		end
		return false
	end
end

if not IsInRaid then
	function IsInRaid()
		-- category arg ignored: no instance-group concept in TBC
		return GetNumRaidMembers() > 0
	end
end

if not IsInGroup then
	function IsInGroup(category)
		if category == LE_PARTY_CATEGORY_INSTANCE then
			return false
		end
		return GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0
	end
end

if not UnitIsGroupLeader then
	function UnitIsGroupLeader(unit)
		unit = unit or "player"
		if GetNumRaidMembers() > 0 then
			local name = UnitName(unit)
			if not name then return false end
			for i = 1, GetNumRaidMembers() do
				local rname, rank = GetRaidRosterInfo(i)
				if rname == name then return rank == 2 end
			end
			return false
		end
		if UnitIsPartyLeader then
			return UnitIsPartyLeader(unit) and true or false
		end
		if unit == "player" then
			return IsPartyLeader() and true or false
		end
		local idx = GetPartyLeaderIndex and GetPartyLeaderIndex() or 0
		if idx == 0 then return unit == "player" end
		return unit == ("party" .. idx)
	end
end

if not UnitIsGroupAssistant then
	function UnitIsGroupAssistant(unit)
		unit = unit or "player"
		if GetNumRaidMembers() > 0 then
			local name = UnitName(unit)
			if not name then return false end
			for i = 1, GetNumRaidMembers() do
				local rname, rank = GetRaidRosterInfo(i)
				if rname == name then return rank == 1 end
			end
		end
		return false
	end
end

--------------------------------------------------------------------------------
-- Name / realm helpers
--------------------------------------------------------------------------------
if not Ambiguate then
	-- Strip a "-Realm" suffix; there is no cross-realm on 8606.
	function Ambiguate(name, _)
		if type(name) ~= "string" then return name end
		local base = name:match("^([^%-]+)")
		return base or name
	end
end

if not GetNormalizedRealmName then
	function GetNormalizedRealmName()
		local realm = GetRealmName and GetRealmName() or ""
		return (realm:gsub("%s", ""))
	end
end

do
	-- Some 8606 cores expose a native UnitClassBase that returns the localized
	-- class name ("Paladin") instead of the uppercase token ("PALADIN"), which
	-- breaks token comparisons (PallyPower's roster keys off ClassID = "PALADIN").
	-- Always override: prefer UnitClass's 2nd return (english token), and
	-- normalize to upper-case, space-stripped form as a safety net.
	local nativeUCB = UnitClassBase
	function UnitClassBase(unit)
		local _, token = UnitClass(unit)
		if not token and nativeUCB then token = nativeUCB(unit) end
		if type(token) == "string" then
			token = token:upper():gsub("%s", "")
		end
		return token
	end
end

--------------------------------------------------------------------------------
-- Namespaced tables that ported addons assume exist
--------------------------------------------------------------------------------
-- Addon-message prefix registration is a no-op in 2.4.3 (no prefix gating).
-- ChatThrottleLib also secure-hooks C_ChatInfo.SendAddonMessage(Logged)
-- unconditionally, so those must resolve to real functions or hooksecurefunc
-- errors. Map them onto the 2.4.3 global SendAddonMessage. (The core may supply
-- a partial C_ChatInfo natively; we only fill the gaps.)
C_ChatInfo = C_ChatInfo or {}
if not C_ChatInfo.RegisterAddonMessagePrefix then
	function C_ChatInfo.RegisterAddonMessagePrefix() return true end
end
if not C_ChatInfo.IsAddonMessagePrefixRegistered then
	function C_ChatInfo.IsAddonMessagePrefixRegistered() return true end
end
if not C_ChatInfo.SendAddonMessage then
	function C_ChatInfo.SendAddonMessage(...) return SendAddonMessage(...) end
end
if not C_ChatInfo.SendAddonMessageLogged then
	function C_ChatInfo.SendAddonMessageLogged(...) return SendAddonMessage(...) end
end

-- C_Texture: atlas API is absent on 8606; return nil so `if C_Texture.GetAtlasInfo(x)`
-- style guards simply fall through instead of erroring on a nil namespace.
C_Texture = C_Texture or {}
if not C_Texture.GetAtlasInfo then
	function C_Texture.GetAtlasInfo() return nil end
end

-- Enum: modern enum namespace. ChatThrottleLib reads Enum.SendAddonMessageResult
-- with an `or {...}` fallback, so an empty table is enough; keep it non-nil so
-- `Enum.Foo` never errors.
Enum = Enum or {}

-- EventRegistry: retail callback bus used by LibUIDropDownMenu (Show/Hide). Absent
-- on 8606; provide a stub whose every method is a harmless no-op.
if not EventRegistry then
	EventRegistry = setmetatable({}, { __index = function() return function() end end })
end

-- Settings: retail options-registration namespace. Bridge the handful of methods
-- AceConfigDialog:AddToBlizOptions uses onto the 2.4.3 Interface Options API
-- (InterfaceOptions_AddCategory). Its failure previously aborted OnInitialize
-- before CreateLayout, leaving classButtons nil.
if not Settings then
	Settings = {}
	local categories = {}
	function Settings.RegisterCanvasLayoutCategory(frame, name)
		frame.name = name
		local cat = { ID = name, name = name, frame = frame }
		categories[name] = cat
		return cat
	end
	function Settings.RegisterCanvasLayoutSubcategory(parent, frame, name)
		frame.name = name
		frame.parent = parent and (parent.name or parent.ID) or nil
		local cat = { ID = name, name = name, frame = frame, parentID = parent and parent.ID }
		categories[name] = cat
		return cat
	end
	function Settings.GetCategory(id)
		return categories[id]
	end
	function Settings.RegisterAddOnCategory(cat)
		if cat and cat.frame and InterfaceOptions_AddCategory then
			InterfaceOptions_AddCategory(cat.frame)
		end
	end
	function Settings.OpenToCategory(id)
		local cat = categories[id]
		if InterfaceOptionsFrame_OpenToCategory then
			InterfaceOptionsFrame_OpenToCategory(cat and cat.frame or id)
		end
	end
end

-- Font-object aliases: the left-justified "*SmallLeft" font objects don't exist
-- on 8606, so ported UIs (LibUIDropDownMenu) that SetNormalFontObject(them) end
-- up fontless and render invisible text. Point them at the existing small fonts.
GameFontHighlightSmallLeft = GameFontHighlightSmallLeft or GameFontHighlightSmall
GameFontNormalSmallLeft = GameFontNormalSmallLeft or GameFontNormalSmall
GameFontDisableSmallLeft = GameFontDisableSmallLeft or GameFontDisableSmall or GameFontHighlightSmall

-- Sound-kit ids: on 8606 PlaySound takes a string name, so map the ids that
-- ported addons reference to their 2.4.3 string equivalents.
SOUNDKIT = SOUNDKIT or {}
SOUNDKIT.IG_SPELLBOOK_OPEN = SOUNDKIT.IG_SPELLBOOK_OPEN or "igSpellBookOpen"
SOUNDKIT.IG_SPELLBOOK_CLOSE = SOUNDKIT.IG_SPELLBOOK_CLOSE or "igSpellBookClose"
SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON = SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or "igMainMenuOptionCheckBoxOn"
SOUNDKIT.U_CHAT_SCROLL_BUTTON = SOUNDKIT.U_CHAT_SCROLL_BUTTON or "igChatScrollUp"

--------------------------------------------------------------------------------
-- Widget methods added in later clients, injected onto every widget type so
-- ported code that calls them doesn't error on 8606 (mirrors widgetAPI.lua).
--------------------------------------------------------------------------------
do
	local function SetShown(self, shown)
		if shown then self:Show() else self:Hide() end
	end
	local function SetEnabled(self, enabled)
		-- retail SetEnabled -> 2.4.3 Enable()/Disable() (only on interactive widgets)
		if enabled then
			if self.Enable then self:Enable() end
		else
			if self.Disable then self:Disable() end
		end
	end
	local function noop() end
	local function retzero() return 0 end

	local function addapi(object)
		local mt = getmetatable(object) and getmetatable(object).__index
		if not mt then return end
		if not object.SetShown then mt.SetShown = SetShown end
		if not object.SetEnabled then mt.SetEnabled = SetEnabled end
		if not object.SetMotionScriptsWhileDisabled then mt.SetMotionScriptsWhileDisabled = noop end
		if not object.SetWordWrap then mt.SetWordWrap = noop end
		-- EditBox: invisible-letter counting is a 3.3.5+ feature; AceGUI's
		-- MultiLineEditBox widget calls Set/GetCountInvisibleLetters, so stub them.
		if not object.SetCountInvisibleLetters then mt.SetCountInvisibleLetters = noop end
		if not object.GetCountInvisibleLetters then mt.GetCountInvisibleLetters = retzero end
	end

	local handled = {}
	local frame = CreateFrame("Frame")
	addapi(frame)
	addapi(frame:CreateTexture())
	addapi(frame:CreateFontString())
	addapi(CreateFrame("Button"))
	addapi(CreateFrame("CheckButton"))
	-- A bare EditBox defaults to AutoFocus=true and is shown on creation, so it
	-- would instantly steal keyboard focus and swallow all key input. We only need
	-- its metatable, so neutralize the throwaway instance immediately.
	local probeEdit = CreateFrame("EditBox")
	probeEdit:SetAutoFocus(false)
	probeEdit:ClearFocus()
	probeEdit:Hide()
	addapi(probeEdit)
	local obj = EnumerateFrames()
	while obj do
		local t = obj:GetObjectType()
		if not handled[t] then
			addapi(obj)
			handled[t] = true
		end
		obj = EnumerateFrames(obj)
	end
end

--------------------------------------------------------------------------------
-- EasyMenu: 3.x helper that builds a dropdown from a table. Missing on 2.4.3
-- (the bundled LibUIDropDownMenu ships it commented-out under an L_ prefix), so
-- WeakAuras' right-click menu on aura buttons calls a nil global and silently
-- dies. Back-port it onto the native 2.4.3 UIDropDownMenu API, which exists.
--------------------------------------------------------------------------------
if not EasyMenu then
	-- On 2.4.3 UIDropDownMenu_Initialize invokes the init function as
	-- initFunc(frame, level) and does NOT forward menuList (that arrived in 3.x),
	-- so we close over menuList instead of taking it as a parameter.
	function EasyMenu(menuList, menuFrame, anchor, x, y, displayMode, autoHideDelay)
		if displayMode == "MENU" then
			menuFrame.displayMode = displayMode
		end
		UIDropDownMenu_Initialize(menuFrame, function(frame, level)
			for index = 1, #menuList do
				local value = menuList[index]
				if value.text then
					value.index = index
					UIDropDownMenu_AddButton(value, level)
				end
			end
		end, displayMode, nil, menuList)
		ToggleDropDownMenu(1, nil, menuFrame, anchor, x, y, menuList, nil, autoHideDelay)
	end
end

--------------------------------------------------------------------------------
-- Spell lookup by global spellID
--------------------------------------------------------------------------------
-- 2.4.3 has NO API to resolve an arbitrary spell by its global id. We recover
-- the (localized) name via a hidden tooltip + spell hyperlink, reading the
-- client's own Spell.dbc. Casting is done by name ("/cast <Name>" auto-selects
-- the highest known rank), so name is the critical field; icon is not available
-- by id and is returned as nil (addons that need icons use static paths).
--
-- GetSpellInfo / GetSpellSubtext / IsSpellKnown do not exist on 8606, so
-- defining them globally is safe. GetSpellCooldown DOES exist natively (index
-- based) and is intentionally left alone.
do
	local scanTip = CreateFrame("GameTooltip", "PPCompatScanTooltip", UIParent, "GameTooltipTemplate")
	scanTip:SetOwner(UIParent, "ANCHOR_NONE")

	local function tipText(i)
		local fs = _G["PPCompatScanTooltipTextLeft" .. i]
		return fs and fs:GetText()
	end

	-- Fallback name table (enUS) for the spell ids ported paladin addons rely on.
	-- Used only when the spell-hyperlink tooltip yields nothing (some 8606 cores
	-- don't resolve "spell:id" links). Names are rank-independent — casting by
	-- name auto-selects the highest known rank — so every rank id maps to the
	-- same base name.
	local KNOWN_SPELL_NAMES = {}
	local KNOWN_NAME_TO_ID = {}   -- name -> a representative spellID (for icon lookup)
	do
		local function add(name, ...)
			for i = 1, select("#", ...) do
				local id = select(i, ...)
				KNOWN_SPELL_NAMES[id] = name
				if not KNOWN_NAME_TO_ID[name] then KNOWN_NAME_TO_ID[name] = id end
			end
		end
		-- Blessings (all ranks)
		add("Blessing of Wisdom", 19742, 19850, 19852, 19853, 19854, 25290, 27142)
		add("Blessing of Might", 19740, 19834, 19835, 19836, 19837, 19838, 25291, 27140)
		add("Blessing of Kings", 20217)
		add("Blessing of Salvation", 1038)
		add("Blessing of Light", 19977, 19978, 19979, 27144)
		add("Blessing of Sanctuary", 20911, 20912, 20913, 20914, 27168)
		add("Blessing of Sacrifice", 6940, 20729, 27147, 27148)
		-- Greater Blessings (all ranks)
		add("Greater Blessing of Wisdom", 25894, 25918, 27143)
		add("Greater Blessing of Might", 25782, 25916, 27141)
		add("Greater Blessing of Kings", 25898)
		add("Greater Blessing of Salvation", 25895)
		add("Greater Blessing of Light", 25890, 27145)
		add("Greater Blessing of Sanctuary", 25899, 27169)
		-- Righteous Fury / Holy Light
		add("Righteous Fury", 25780, 20468, 20469, 20470)
		add("Holy Light", 635)
		-- Seals
		add("Seal of Justice", 20164)
		add("Seal of Light", 20165)
		add("Seal of Wisdom", 20166)
		add("Seal of Righteousness", 21084)
		add("Seal of the Crusader", 21082)
		add("Seal of Command", 20375)
		add("Seal of Vengeance", 31801)
		add("Seal of Blood", 31892)
		-- Auras
		add("Devotion Aura", 465)
		add("Retribution Aura", 7294)
		add("Concentration Aura", 19746)
		add("Shadow Resistance Aura", 19876)
		add("Frost Resistance Aura", 19888)
		add("Fire Resistance Aura", 19891)
		add("Sanctity Aura", 20218)
		add("Crusader Aura", 32223)
		-- Cooldown spells
		add("Lay on Hands", 633, 2800, 10310, 27154, 48788)
		add("Divine Intervention", 19752)
	end

	-- name -> rank string parsed from a spell tooltip, if the client exposes it.
	-- Memoized by spellID (only successful lookups) — this can be called on hot
	-- paths (e.g. per spellcast event), and the tooltip scan is comparatively
	-- expensive.
	local nameCache, rankCache = {}, {}
	local function readSpellTooltip(spellID)
		if nameCache[spellID] ~= nil then
			return nameCache[spellID], rankCache[spellID]
		end
		local name, rank
		scanTip:ClearLines()
		local ok = pcall(scanTip.SetHyperlink, scanTip, "spell:" .. spellID)
		if ok then
			name = tipText(1)
			-- A rank line ("Rank N") usually sits on the right of line 1.
			local right1 = _G["PPCompatScanTooltipTextRight1"]
			if right1 then rank = right1:GetText() end
		end
		if not name or name == "" then
			-- tooltip resolution unavailable; fall back to the known-name table
			name = KNOWN_SPELL_NAMES[spellID]
			rank = nil
		end
		if not name or name == "" then return nil end
		nameCache[spellID], rankCache[spellID] = name, rank
		return name, rank
	end

	-- GetSpellInfo is wrapped, never reshaped: the native 2.4.3 answer goes through
	-- as is (see the wrapper below), because the addons written for 2.4.3 share this
	-- global with the ported ones. The wrapper adds what ported code needs on top:
	-- numeric-string ids, a name echoed back for a spell the client does not resolve
	-- (with the icon from the known-name table or the spellbook), the name from the
	-- spell tooltip for an unresolved id, and a guard for a foreign (name, icon, ...)
	-- layout. Ported code that wants retail-only slots (castTime at 4, spellID at 7)
	-- must not read them from here.
	do
		local nativeGSI = GetSpellInfo
		local function looksLikePath(v)
			return type(v) == "string" and v:find("\\") ~= nil
		end
		-- pull name+icon for a numeric id out of the native call (icon = whichever
		-- return looks like a texture path).
		local function nativeInfo(id)
			if not nativeGSI then return nil end
			local r1, r2, r3 = nativeGSI(id)
			local name = type(r1) == "string" and r1 or nil
			local icon = (looksLikePath(r2) and r2) or (looksLikePath(r3) and r3) or nil
			return name, icon
		end

		-- Player spellbook name(lower) -> icon. This core's GetSpellInfo yields no
		-- icon for most spells (by id or by name), but the player's own spellbook
		-- exposes both name and texture. Auras that track the player's own casts
		-- (e.g. GCD history) look their icon up here. Rebuilt on SPELLS_CHANGED.
		local bookIcons = {}
		local function rebuildBookIcons()
			for k in pairs(bookIcons) do bookIcons[k] = nil end
			local bt = BOOKTYPE_SPELL or "spell"
			local i = 1
			while true do
				local nm = GetSpellName(i, bt)
				if not nm then break end
				local tex = GetSpellTexture(i, bt)
				if tex then bookIcons[nm:lower()] = tex end
				i = i + 1
			end
		end
		local function bookIconByName(name)
			if type(name) ~= "string" then return nil end
			return bookIcons[name:lower()]
		end
		do
			local f = CreateFrame("Frame")
			f:RegisterEvent("SPELLS_CHANGED")
			f:RegisterEvent("PLAYER_LOGIN")
			f:SetScript("OnEvent", rebuildBookIcons)
			rebuildBookIcons()
		end

		-- Profession rank names for the Alchemy spells AtlasLoot 4.06 reads through
		-- GetSpellInfo's rank slot. This wrapper has no other rank source, and a nil
		-- rank aborts AtlasLoot's loot tables at load (string concatenation).
		local PROF_RANKS = {
			[2259] = "Apprentice",
			[3101] = "Journeyman",
			[3464] = "Expert",
			[11611] = "Artisan",
			[28596] = "Master",
		}

		-- The wrapper keeps the NATIVE 2.4.3 return order
		--     name, rank, icon, cost, isFunnel, powerType, castTime, minRange, maxRange
		-- for every spell the client resolves: addons written for 2.4.3 read the cost
		-- at slot 4, the cast time at slot 7 and the ranges at 8-9, and a retail-shaped
		-- answer (castTime at 4, spellID at 7) silently feeds them garbage. On top of the
		-- native answer it only fills holes: numeric strings, a missing icon or rank, and
		-- numbers (0) in the cost and cast time slots where the client gives nothing.
		local function fromNative(spell, rank)
			if not nativeGSI then return nil end
			-- never pass an explicit nil rank: the C function counts arguments, and a
			-- second (nil) one sends an id lookup down the name+rank path -> nil.
			local name, r, icon, cost, isFunnel, powerType, castTime, minRange, maxRange
			if rank ~= nil then
				name, r, icon, cost, isFunnel, powerType, castTime, minRange, maxRange = nativeGSI(spell, rank)
			else
				name, r, icon, cost, isFunnel, powerType, castTime, minRange, maxRange = nativeGSI(spell)
			end
			if type(name) ~= "string" then return nil end
			if looksLikePath(r) then
				-- a foreign layout (name, icon, ...): only the name and the icon are trusted
				return name, nil, r, 0, nil, nil, 0
			end
			return name, r, icon, cost or 0, isFunnel, powerType, castTime or 0, minRange, maxRange
		end

		function GetSpellInfo(spell, rank)
			-- AtlasLoot passes spell ids as numeric strings ("12345").
			spell = tonumber(spell) or spell
			if type(spell) == "string" then
				local name, r, icon, cost, isFunnel, powerType, castTime, minRange, maxRange = fromNative(spell, rank)
				if name then
					return name, r, icon or bookIconByName(name), cost, isFunnel, powerType, castTime, minRange, maxRange
				end
				-- a name the client does not resolve (a spell the player has not got):
				-- ported code calls GetSpellInfo(<name>) expecting the name and the icon
				-- back; recover the icon via the known name->id map, then the spellbook.
				local id = KNOWN_NAME_TO_ID[spell]
				icon = (id and select(2, nativeInfo(id))) or bookIconByName(spell)
				return spell, nil, icon, 0, nil, nil, 0
			end
			-- non-number (incl. nil, e.g. GetSpellInfo(nil) from a combat-log id this
			-- core doesn't provide): no name, but numbers in the cost and cast time
			-- slots so `castTime > 0` compares a number.
			if type(spell) ~= "number" then return nil, nil, nil, 0, nil, nil, 0 end

			local name, r, icon, cost, isFunnel, powerType, castTime, minRange, maxRange = fromNative(spell)
			if name then
				-- profession ranks: AtlasLoot concatenates the rank slot, nil aborts it
				if r == nil or r == "" then r = PROF_RANKS[spell] or r end
				return name, r, icon or bookIconByName(name), cost, isFunnel, powerType, castTime, minRange, maxRange
			end

			-- the client does not resolve the id: the name from the spell tooltip or the
			-- known-name table; no name at all keeps `if GetSpellInfo(id)` checks failing.
			name = readSpellTooltip(spell)
			if not name then return nil, nil, nil, 0, nil, nil, 0 end
			return name, PROF_RANKS[spell], bookIconByName(name), 0, nil, nil, 0
		end
	end

	-- Override so a spell-name string (ScanSpells passes one) never reaches a
	-- native GetSpellSubtext that might error; return the rank only for numbers.
	do
		local nativeGSS = GetSpellSubtext
		function GetSpellSubtext(spell)
			if type(spell) ~= "number" then return nil end
			if nativeGSS then
				local ok, rank = pcall(nativeGSS, spell)
				if ok and rank and rank ~= "" then return rank end
			end
			local _, rank = readSpellTooltip(spell)
			return rank
		end
	end

	-- Build a lowercase name set of everything in the player's spellbook so we
	-- can answer IsSpellKnown(spellID) by resolving id -> name -> membership.
	local BOOKTYPE_SPELL = BOOKTYPE_SPELL or "spell"
	local function isNameKnown(name)
		if not name then return false end
		name = name:lower()
		local i = 1
		while true do
			local spellName = GetSpellName(i, BOOKTYPE_SPELL)
			if not spellName then break end
			if spellName:lower() == name then return true end
			i = i + 1
		end
		return false
	end

	if not IsSpellKnown then
		function IsSpellKnown(spellID)
			if type(spellID) == "number" then
				local name = GetSpellInfo(spellID)
				return isNameKnown(name)
			end
			return isNameKnown(spellID)
		end
	end
end

--------------------------------------------------------------------------------
-- Mixin (kept minimal; most ported call sites guard on BackdropTemplateMixin,
-- which stays nil on 8606, so their bodies never run).
--------------------------------------------------------------------------------
if not Mixin then
	function Mixin(object, ...)
		for i = 1, select("#", ...) do
			local mixin = select(i, ...)
			if type(mixin) == "table" then
				for k, v in pairs(mixin) do
					object[k] = v
				end
			end
		end
		return object
	end
end
if not CreateFromMixins then
	function CreateFromMixins(...)
		return Mixin({}, ...)
	end
end

--------------------------------------------------------------------------------
-- securecallfunction: retail helper some CallbackHandler builds call per event.
--------------------------------------------------------------------------------
if not securecallfunction then
	function securecallfunction(func, ...)
		return func(...)
	end
end

-- strlenutf8: the length of a string in UTF-8 characters. AceDB-3.0 (r33+) measures profile names with
-- it; a newer AceDB embedded by one addon replaces the older copies of every other through LibStub.
if not strlenutf8 then
	function strlenutf8(s)
		local _, continuation = string.gsub(s, "[\128-\191]", "")
		return #s - continuation
	end
end

-- string.trim: retail/Classic alias for the 2.4.3 global strtrim.
if not string.trim then
	string.trim = strtrim
end
