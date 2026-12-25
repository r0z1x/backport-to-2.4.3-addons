local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local UI = {}
NS.UI = UI

-- Optional UI modules (PriorityPanel, HistoryLog) live in their own files. If one
-- ever fails to load, fall back to inert stubs so the core Smart-Assign button
-- still works instead of taking the whole addon down.
local function ensureStub(field, methods)
	if NS[field] then return end
	local stub = {}
	for _, m in ipairs(methods) do
		stub[m] = function() return false end
	end
	NS[field] = stub
	NS.Print(field .. " module did not load; its panel is unavailable (assignment still works).")
end
ensureStub("InfoPanel", {"Init", "Create", "CreateToggle", "AddTab", "ShowTab", "SelectTab", "Toggle", "IsShown", "GetActiveTab", "RefreshActive", "Anchor", "OnPPShow", "OnPPHide"})
ensureStub("PriorityPanel", {"Init", "Toggle", "IsShown", "RefreshAllColumns", "RefreshColumn", "RefreshCounts", "OnPPShow", "OnPPHide", "Anchor", "Create"})
ensureStub("History", {"Init", "Toggle", "IsShown", "Log", "LogLine", "OnPPShow", "OnPPHide", "Anchor", "Create"})
ensureStub("Report", {"Init", "Toggle", "Show", "IsShown", "Render", "Announce", "Compute", "OnPPHide", "Create"})
ensureStub("SpecPanel", {"Init", "Toggle", "Show", "IsShown", "Render", "OnPPHide", "Create"})
ensureStub("DebugPanel", {"Init", "Render"})
ensureStub("OverrideBadges", {"Init", "Refresh"})

local LUIDDM = LibStub("LibUIDropDownMenu-4.0", true)
local menuFrame
local button
local originalText

local function findAutoAssignButton()
	local direct = _G["PallyPowerBlessingsFrameAutoAssign"]
	if direct then return direct end
	local parent = _G["PallyPowerBlessingsFrame"]
	if not parent then return nil end
	local function scan(f, depth)
		if depth > 3 then return nil end
		for _, child in ipairs({f:GetChildren()}) do
			local name = child.GetName and child:GetName()
			if name and name:find("AutoAssign$") then return child end
			local found = scan(child, depth + 1)
			if found then return found end
		end
		return nil
	end
	return scan(parent, 1)
end

-------------------------------------------------------------------------------
-- coverage info
-------------------------------------------------------------------------------

local function coverage()
	local total, known, bySrc, unknowns = 0, 0, {}, {}
	local units
	if IsInRaid() then
		units = {}; for i = 1, 40 do units[i] = "raid" .. i end
	else
		units = {"player"}; for i = 1, 4 do units[#units + 1] = "party" .. i end
	end
	for _, unit in ipairs(units) do
		if UnitExists(unit) and UnitIsPlayer(unit) and not unit:find("pet") then
			local guid = UnitGUID(unit)
			local class = select(2, UnitClass(unit))
			if guid and class then
				total = total + 1
				local spec, src = NS.Registry:Resolve(guid)
				if spec then
					known = known + 1
					bySrc[src] = (bySrc[src] or 0) + 1
				elseif NS.Rules.SpecGroups[class] and #NS.Rules.SpecGroups[class] > 1 then
					table.insert(unknowns, GetUnitName(unit, true) or "?")
				else
					known = known + 1
				end
			end
		end
	end
	return total, known, bySrc, unknowns
end

-------------------------------------------------------------------------------
-- manual spec override (set & remember)
--
-- Writes with confidence "manual" (highest), so it beats every auto-detection
-- source and NeedsInspect never re-checks it. Persists in SavedVariables by GUID,
-- so it's remembered across sessions until cleared. Target must be in the group
-- (we need their GUID); clearing reverts to auto-detection.
-------------------------------------------------------------------------------

-- friendly spec words -> canonical registry spec keys
local SPEC_ALIASES = {
	arms = "ARMS", fury = "FURY", prot = "PROT", protection = "PROT",
	holy = "HOLY", ret = "RET", retribution = "RET",
	disc = "DISC", discipline = "DISC", shadow = "SHADOW",
	balance = "BALANCE", moonkin = "BALANCE", boomkin = "BALANCE",
	feral = "FERAL", cat = "FERAL",
	feraltank = "FERAL_TANK", bear = "FERAL_TANK",
	resto = "RESTO", restoration = "RESTO",
	ele = "ELE", elemental = "ELE",
	enh = "ENH", enhance = "ENH", enhancement = "ENH",
	blood = "BLOOD", frost = "FROST", unholy = "UNHOLY",
}

-- the spec keys this class actually distinguishes (from Rules.SpecGroups)
local function classSpecKeys(class)
	local keys = {}
	local groups = class and NS.Rules.SpecGroups[class]
	if groups then
		for _, g in ipairs(groups) do
			if g.specs then
				for _, sp in ipairs(g.specs) do keys[#keys + 1] = sp end
			end
		end
	end
	return keys
end

local function validSpecList(class)
	local keys = classSpecKeys(class)
	if #keys == 0 then return "(only one blessing profile for this class)" end
	local names = {}
	for _, sp in ipairs(keys) do names[#names + 1] = NS.Rules.SpecNames[sp] or sp end
	return table.concat(names, ", ")
end

-- map user input -> a spec key valid for `class`, or nil
local function resolveSpecInput(s, class)
	if not s then return nil end
	local key = SPEC_ALIASES[s:lower()] or s:upper()
	for _, sp in ipairs(classSpecKeys(class)) do
		if sp == key then return key end
	end
	return nil
end

-- find a player currently in the group by (short or full) name -> guid, class, full
local function findGroupMemberByName(query)
	if not query or query == "" then return nil end
	local q = query:lower()
	local qShort = (Ambiguate and Ambiguate(query, "short") or query:match("^([^%-]+)") or query):lower()
	for _, unit in ipairs(NS.Heuristics:GroupUnits()) do
		if UnitExists(unit) and UnitIsPlayer(unit) then
			local full = GetUnitName(unit, true)
			local short = UnitName(unit)
			if (full and full:lower() == q)
				or (short and (short:lower() == qShort or short:lower() == q)) then
				return UnitGUID(unit), select(2, UnitClass(unit)), full
			end
		end
	end
	return nil
end

function UI:SetSpecCmd(rest)
	local name, specStr = (rest or ""):match("^(%S+)%s+(%S+)$")
	if not name then
		NS.Print("Usage: /ppsmart setspec <name> <spec>  (e.g. setspec Silkzen holy)")
		return
	end
	local guid, class, full = findGroupMemberByName(name)
	if not guid or not class then
		NS.Print("Couldn't find '" .. name .. "' in your group.")
		return
	end
	local key = resolveSpecInput(specStr, class)
	if not key then
		NS.Print(("'%s' isn't a spec for %s. Valid: %s"):format(specStr, class, validSpecList(class)))
		return
	end
	NS.Registry:SetSpec(guid, full, class, key, "manual")
	local shortFull = (Ambiguate and Ambiguate(full, "short")) or full
	NS.Print(("Locked %s = %s (manual; won't be auto-overwritten — /ppsmart clearspec %s to undo)."):format(
		full or name, NS.Rules.SpecNames[key] or key, shortFull))
	NS.PriorityPanel:RefreshCounts()
	UI:UpdateButton()
end

function UI:ClearSpecCmd(rest)
	local name = (rest or ""):match("^(%S+)$")
	if not name then
		NS.Print("Usage: /ppsmart clearspec <name>")
		return
	end
	local guid, _, full = findGroupMemberByName(name)
	if not guid then
		NS.Print("Couldn't find '" .. name .. "' in your group.")
		return
	end
	NS.Registry:ClearSpec(guid)
	NS.Print(("Cleared %s — back to auto-detection (run /ppsmart rescan to re-detect now)."):format(full or name))
	NS.PriorityPanel:RefreshCounts()
end

-------------------------------------------------------------------------------
-- right-click menu (simplified - deep settings only)
-------------------------------------------------------------------------------

local function toggleItem(label, key)
	return {
		text = label,
		checked = function() return NS.opts[key] end,
		func = function() NS.opts[key] = not NS.opts[key]; UI:UpdateButton() end,
		isNotRadio = true, keepShownOnClick = true,
	}
end


-------------------------------------------------------------------------------
-- improved-blessing overrides (see Rules:SetImproved)
-------------------------------------------------------------------------------

local IMPROVED_SLOTS = { {1, "Wisdom"}, {2, "Might"} }

local function improvedState(name, slot)
	local v = NS.Rules:GetImproved(name, slot)
	if v == true then return "improved" end
	if v == false then return "not improved" end
	return ("auto (%d)"):format(NS.Rules:Talent(name, slot))
end

local function setImproved(name, slot, label, value)
	NS.Rules:SetImproved(name, slot, value)
	local what = value == true and "improved" or value == false and "not improved" or "auto"
	NS.Print(("%s: %s set to %s. Run Smart-Assign to apply."):format(name, label, what))
end

local function sortedPallys()
	local list = {}
	for name in pairs(AllPallys or {}) do list[#list + 1] = name end
	table.sort(list)
	return list
end

local function improvedMenu()
	local items = {}
	for _, name in ipairs(sortedPallys()) do
		local sub = {}
		for _, s in ipairs(IMPROVED_SLOTS) do
			local slot, label = s[1], s[2]
			sub[#sub + 1] = {text = label, isTitle = true, notCheckable = 1}
			local choices = {
				{"Auto (from addon)", nil},
				{"Improved", true},
				{"Not improved", false},
			}
			for _, c in ipairs(choices) do
				local text, value = c[1], c[2]
				sub[#sub + 1] = {
					text = text,
					checked = function() return NS.Rules:GetImproved(name, slot) == value end,
					func = function() setImproved(name, slot, label, value) end,
					keepShownOnClick = true,
				}
			end
		end
		items[#items + 1] = {
			text = ("%s  |cff999999W: %s, M: %s|r"):format(name,
				improvedState(name, 1), improvedState(name, 2)),
			hasArrow = true, notCheckable = 1, menuList = sub,
		}
	end
	if #items == 0 then
		items[1] = {text = "No paladins known", isTitle = true, notCheckable = 1}
	end
	return items
end

function UI:ImprovedCmd(rest)
	local name, which, state = (rest or ""):match("^(%S+)%s+(%S+)%s+(%S+)$")
	if not name then
		NS.Print("Usage: /ppsmart improved <paladin> wisdom|might on|off|auto")
		for _, p in ipairs(sortedPallys()) do
			DEFAULT_CHAT_FRAME:AddMessage(("  %s - Wisdom: %s, Might: %s"):format(
				p, improvedState(p, 1), improvedState(p, 2)))
		end
		return
	end
	local found
	for _, p in ipairs(sortedPallys()) do
		if p:lower() == name:lower() or (p:match("^([^%-]+)") or p):lower() == name:lower() then
			found = p
			break
		end
	end
	if not found then
		NS.Print("Unknown paladin '" .. name .. "'. Known: " .. table.concat(sortedPallys(), ", "))
		return
	end
	which = which:lower()
	local slot, label
	if which == "wisdom" or which == "wis" or which == "mp5" then
		slot, label = 1, "Wisdom"
	elseif which == "might" or which == "mgt" then
		slot, label = 2, "Might"
	else
		NS.Print("Blessing must be wisdom or might.")
		return
	end
	state = state:lower()
	local value
	if state == "on" or state == "yes" or state == "improved" then
		value = true
	elseif state == "off" or state == "no" then
		value = false
	elseif state ~= "auto" then
		NS.Print("State must be on, off or auto.")
		return
	end
	setImproved(found, slot, label, value)
end

local function buildMenu()
	return {
		{text = "PallyPower SmartAssign", isTitle = true, notCheckable = 1},
		toggleItem("Smart mode enabled", "enabled"),
		{text = " ", isTitle = true, notCheckable = 1},
		{text = "Panels", isTitle = true, notCheckable = 1},
		{text = "Change history",
		 checked = function() return NS.History:IsShown() end,
		 isNotRadio = true,
		 func = function() NS.History:Toggle() end},
		{text = "Blessing report",
		 checked = function() return NS.Report:IsShown() end,
		 isNotRadio = true,
		 func = function() NS.Report:Toggle() end},
		{text = "Spec overview",
		 checked = function() return NS.SpecPanel:IsShown() end,
		 isNotRadio = true,
		 func = function() NS.SpecPanel:Toggle() end},
		{text = "Priority panel",
		 checked = function() return NS.PriorityPanel:IsShown() end,
		 isNotRadio = true,
		 func = function() NS.PriorityPanel:Toggle() end},
		{text = " ", isTitle = true, notCheckable = 1},
		{text = "Rules", isTitle = true, notCheckable = 1},
		toggleItem("Count Main Assist as tank", "mainAssistIsTank"),
		toggleItem("Spec heuristics", "useHeuristics"),
		toggleItem("Inspect scanning", "useInspect"),
		toggleItem("Broadcast my talents", "broadcast"),
		{text = "Improved blessings per paladin", notCheckable = 1,
		 hasArrow = true, menuList = improvedMenu()},
		{text = " ", isTitle = true, notCheckable = 1},
		{text = "Actions", isTitle = true, notCheckable = 1},
		{text = "PvP assign (Salvation last)", notCheckable = 1,
		 func = function() if NS.opts.enabled then NS.Assigner:Run(true) else PallyPower:AutoAssign() end end},
		{text = "No Salvation Heals assign (healers: Kings + Wisdom)", notCheckable = 1,
		 func = function() UI:RunNoSalvHeals() end},
		{text = "Hunters: Salvation assign (Salvation, Kings, Might)", notCheckable = 1,
		 func = function() UI:RunHunterSalv() end},
		{text = "Melee: Kings assign (1-2 paladins: Kings instead of Might)", notCheckable = 1,
		 func = function() UI:RunMeleeKings() end},
		{text = "Rescan specs", notCheckable = 1, func = function() UI:Rescan() end},
		{text = "Announce blessings to chat", notCheckable = 1, func = function() NS.Report:Announce() end},
		{text = "Spec report (chat)", notCheckable = 1, func = function() UI:PrintReport() end},
		{text = "Reset all priorities", notCheckable = 1, func = function()
			NS.Rules:ResetAll()
			NS.PriorityPanel:RefreshAllColumns()
			NS.Print("All priorities reset to defaults.")
		end},
		{text = _G.CANCEL or "Cancel", notCheckable = 1, func = function() end},
	}
end

function UI:OpenMenu()
	if not LUIDDM then
		NS.Print("Menu library unavailable; use /ppsmart commands instead.")
		return
	end
	if not menuFrame then
		menuFrame = LUIDDM:Create_UIDropDownMenu("PallyPowerSmartMenuFrame", UIParent)
	end
	LUIDDM:EasyMenu(buildMenu(), menuFrame, "cursor", 0, 0, "MENU")
end

-------------------------------------------------------------------------------
-- spec report
-------------------------------------------------------------------------------

function UI:PrintReport()
	local units
	if IsInRaid() then
		units = {}; for i = 1, 40 do units[i] = "raid" .. i end
	else
		units = {"player"}; for i = 1, 4 do units[#units + 1] = "party" .. i end
	end
	local players = {}
	for _, unit in ipairs(units) do
		if UnitExists(unit) and UnitIsPlayer(unit) and not unit:find("pet") then
			local guid = UnitGUID(unit)
			local class = select(2, UnitClass(unit))
			if guid and class then
				local spec, src, role = NS.Registry:Resolve(guid)
				table.insert(players, {
					name = GetUnitName(unit, true), class = class,
					spec = spec, src = src, role = role,
				})
			end
		end
	end
	table.sort(players, function(a, b)
		if a.class == b.class then return (a.name or "") < (b.name or "") end
		return a.class < b.class
	end)
	if #players == 0 then
		NS.Print("Not in a group.")
		return
	end
	NS.Print("Spec report:")
	for _, p in ipairs(players) do
		local spec = p.spec and (NS.Rules.SpecNames[p.spec] or p.spec) or "?"
		local src = NS.SOURCE_LABEL[p.src] or p.src
		local role = ""
		if p.role == "TANK" then role = " |cffc41f3b[TANK]|r" end
		if p.role == "DPS" then role = " |cff999999[not tank]|r" end
		local cls = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[p.class]) or p.class
		DEFAULT_CHAT_FRAME:AddMessage(("  %s - %s - %s |cff999999(%s)|r%s")
			:format(p.name or "?", cls, spec, src, role))
	end
end

function UI:Rescan()
	NS.Heuristics:RebuildGroupIndex()
	NS.Heuristics:SweepGroup()
	NS.Inspect:RefreshQueue()
	NS.Broadcast:RequestAll()
	NS.PriorityPanel:RefreshCounts()
	NS.Print("Rescanning: heuristics swept, inspect queue reset, broadcast requested.")
end

-------------------------------------------------------------------------------
-- button takeover
-------------------------------------------------------------------------------

function UI:UpdateButton()
	if not button then return end
	if NS.opts.enabled then
		local canRaid = NS.Assigner:CanAssignRaid()
		button:SetText(canRaid and "Smart-Assign" or "Smart (self)")
	else
		button:SetText(originalText or _G.PALLYPOWER_AUTOASSIGN or "Auto-Assign")
	end
end

local function onClick(self, mouseButton)
	if mouseButton == "RightButton" then
		UI:OpenMenu()
		return
	end
	if InCombatLockdown() then return end
	if not NS.opts.enabled then
		PallyPower:AutoAssign()
		return
	end
	-- Shift = PvP mode: same SmartAssign, but Salvation demoted to last (no threat
	-- to shed against players).
	NS.Assigner:Run(IsShiftKeyDown())
end

local function onEnter(self)
	if PallyPower.opt and not PallyPower.opt.ShowTooltips then return end
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	if NS.opts.enabled then
		local canRaid = NS.Assigner:CanAssignRaid()
		GameTooltip:SetText(canRaid and "Smart-Assign (raid)" or "Smart-Assign (self only)", 1, 1, 1)
		if not canRaid then
			GameTooltip:AddLine("Not leader/assistant - only your own blessings will change.", 0.9, 0.6, 0.3, true)
		end
		GameTooltip:AddLine("Spec/role-aware assignment by SmartAssign.", nil, nil, nil, true)
		local total, known, bySrc, unknowns = coverage()
		if total > 0 then
			GameTooltip:AddLine(("Specs known: %d/%d"):format(known, total), 0.9, 0.8, 0.4)
			for src, n in pairs(bySrc) do
				GameTooltip:AddLine(("  %s: %d"):format(NS.SOURCE_LABEL[src] or src, n), 0.7, 0.7, 0.7)
			end
			if #unknowns > 0 then
				local shown = {}
				for i = 1, math.min(5, #unknowns) do shown[i] = unknowns[i] end
				GameTooltip:AddLine("Unknown: " .. table.concat(shown, ", ")
					.. (#unknowns > 5 and (" +" .. (#unknowns - 5)) or ""), 0.8, 0.4, 0.4, true)
			end
		end
		local last = NS.Assigner:LastSummary()
		if last then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("Last: " .. last, 0.6, 0.6, 0.6, true)
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Left-click: Smart-Assign  |  Shift: PvP mode", 0.5, 0.8, 0.5)
		GameTooltip:AddLine("Right-click: options menu", 0.5, 0.8, 0.5)
	else
		GameTooltip:SetText(_G.PALLYPOWER_AUTOASSIGN_DESC or "Auto-Assign")
		GameTooltip:AddLine("SmartAssign is off. Right-click to enable.", 0.8, 0.6, 0.3)
	end
	GameTooltip:Show()
end

-- Smart-Assign in "No Salvation Heals" mode (see Rules.noSalvHealsMode). Shift adds the
-- PvP rule, same as on the main button.
function UI:RunNoSalvHeals()
	if InCombatLockdown() then return end
	if not NS.opts.enabled then
		NS.Print("Smart mode is off; enable it to use No Salvation Heals assign.")
		return
	end
	NS.Assigner:Run(IsShiftKeyDown(), true)
end

-- Separate button on the blessings frame, in the free gap between the Info
-- toggle and PallyPower's own bottom-row buttons.
function UI:CreateNoSalvHealsButton()
	local pp = PallyPowerBlessingsFrame
	if not pp or _G["PallyPowerSmartNoSalvHealsBtn"] then return end
	local btn = CreateFrame("Button", "PallyPowerSmartNoSalvHealsBtn", pp, "GameMenuButtonTemplate")
	btn:SetWidth(140)
	btn:SetHeight(20)
	btn:SetText("No Salvation Heals")
	btn:SetNormalFontObject("GameFontNormalSmall")
	btn:SetHighlightFontObject("GameFontHighlightSmall")
	btn:SetPoint("BOTTOMLEFT", pp, "BOTTOMLEFT", 227, 7)
	btn:SetScript("OnClick", function() UI:RunNoSalvHeals() end)
	btn:SetScript("OnEnter", function(self)
		if PallyPower.opt and not PallyPower.opt.ShowTooltips then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Smart-Assign: No Salvation Heals", 1, 1, 1)
		GameTooltip:AddLine("Same as Smart-Assign, but healers never get Salvation.", nil, nil, nil, true)
		GameTooltip:AddLine("With two paladins: healers get Kings + Wisdom instead of Kings + Salvation.", 0.9, 0.8, 0.4, true)
		GameTooltip:AddLine("Shift: PvP mode", 0.5, 0.8, 0.5)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Smart-Assign in "Hunters: Salvation" mode (see Rules.hunterSalvMode). Ctrl adds the
-- No Salvation Heals rule, so both modes can be used in one run.
function UI:RunHunterSalv()
	if InCombatLockdown() then return end
	if not NS.opts.enabled then
		NS.Print("Smart mode is off; enable it to use Hunters: Salvation assign.")
		return
	end
	NS.Assigner:Run(false, IsControlKeyDown(), true)
end

-- Sits right above the No Salvation Heals button; the blessings frame grows by one
-- button row (PallyPower.extraBottomHeight) so it does not cover the last paladin.
function UI:CreateHunterSalvButton()
	local below = _G["PallyPowerSmartNoSalvHealsBtn"]
	if not below or _G["PallyPowerSmartHunterSalvBtn"] then return end
	local btn = CreateFrame("Button", "PallyPowerSmartHunterSalvBtn", PallyPowerBlessingsFrame, "GameMenuButtonTemplate")
	btn:SetWidth(140)
	btn:SetHeight(20)
	btn:SetText("Hunters: Salvation")
	btn:SetNormalFontObject("GameFontNormalSmall")
	btn:SetHighlightFontObject("GameFontHighlightSmall")
	btn:SetPoint("BOTTOMLEFT", below, "TOPLEFT", 0, 2)
	btn:SetScript("OnClick", function() UI:RunHunterSalv() end)
	btn:SetScript("OnEnter", function(self)
		if PallyPower.opt and not PallyPower.opt.ShowTooltips then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Smart-Assign: Hunters with Salvation", 1, 1, 1)
		GameTooltip:AddLine("Same as Smart-Assign, but hunters get Salvation first, then Kings, then Might.", nil, nil, nil, true)
		GameTooltip:AddLine("One paladin: Salvation. Two: + Kings. Three: + Might.", 0.9, 0.8, 0.4, true)
		GameTooltip:AddLine("Ctrl: also No Salvation Heals", 0.5, 0.8, 0.5)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	PallyPower.extraBottomHeight = 22
end

-- Smart-Assign in "Melee: Kings" mode (see Rules.meleeKingsMode). Ctrl adds the
-- No Salvation Heals rule, Shift adds Hunters: Salvation.
function UI:RunMeleeKings()
	if InCombatLockdown() then return end
	if not NS.opts.enabled then
		NS.Print("Smart mode is off; enable it to use Melee: Kings assign.")
		return
	end
	NS.Assigner:Run(false, IsControlKeyDown(), IsShiftKeyDown(), true)
end

-- Sits above the Hunters: Salvation button; the frame grows by one more row.
function UI:CreateMeleeKingsButton()
	local below = _G["PallyPowerSmartHunterSalvBtn"]
	if not below or _G["PallyPowerSmartMeleeKingsBtn"] then return end
	local btn = CreateFrame("Button", "PallyPowerSmartMeleeKingsBtn", PallyPowerBlessingsFrame, "GameMenuButtonTemplate")
	btn:SetWidth(140)
	btn:SetHeight(20)
	btn:SetText("Melee: Kings")
	btn:SetNormalFontObject("GameFontNormalSmall")
	btn:SetHighlightFontObject("GameFontHighlightSmall")
	btn:SetPoint("BOTTOMLEFT", below, "TOPLEFT", 0, 2)
	btn:SetScript("OnClick", function() UI:RunMeleeKings() end)
	btn:SetScript("OnEnter", function(self)
		if PallyPower.opt and not PallyPower.opt.ShowTooltips then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Smart-Assign: Kings for melee", 1, 1, 1)
		GameTooltip:AddLine("Same as Smart-Assign, but with one or two paladins the melee damage dealers get Kings instead of Might.", nil, nil, nil, true)
		GameTooltip:AddLine("Warriors, rogues, enhancement shamans, feral druids, retribution paladins. With three paladins or more nothing changes.", 0.9, 0.8, 0.4, true)
		GameTooltip:AddLine("Ctrl: also No Salvation Heals  |  Shift: also Hunters: Salvation", 0.5, 0.8, 0.5)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	PallyPower.extraBottomHeight = 44
end

function UI:Init()
	button = findAutoAssignButton()
	if not button then
		NS.Print("Could not find PallyPower's Auto-Assign button. Use /ppsmart assign instead.")
		return
	end
	local okC, errC = pcall(function() UI:CreateNoSalvHealsButton() end)
	if not okC then NS.Print("No Salvation Heals button init failed: " .. tostring(errC)) end
	local okHS, errHS = pcall(function() UI:CreateHunterSalvButton() end)
	if not okHS then NS.Print("Hunters: Salvation button init failed: " .. tostring(errHS)) end
	local okMK, errMK = pcall(function() UI:CreateMeleeKingsButton() end)
	if not okMK then NS.Print("Melee: Kings button init failed: " .. tostring(errMK)) end
	originalText = button:GetText()
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", onEnter)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	-- hook PP's Refresh button so it also resets our inspect/spec data
	local refresh = _G["PallyPowerBlessingsFrameRefresh"]
	if refresh then
		refresh:HookScript("OnClick", function()
			NS.Heuristics:SweepGroup()
			NS.Inspect:RefreshQueue()
			NS.Broadcast:SendSelf()
			NS.Broadcast:RequestAll()
			NS.PriorityPanel:RefreshCounts()
		end)
	end

	-- panels are non-essential; never let one abort button setup
	local okI, errI = pcall(function() NS.InfoPanel:Init() end)
	if not okI then NS.Print("Info panel init failed: " .. tostring(errI)) end
	local okH, errH = pcall(function() NS.History:Init() end)
	if not okH then NS.Print("History init failed: " .. tostring(errH)) end
	local okR, errR = pcall(function() NS.Report:Init() end)
	if not okR then NS.Print("Blessing report init failed: " .. tostring(errR)) end
	local okS, errS = pcall(function() NS.SpecPanel:Init() end)
	if not okS then NS.Print("Spec panel init failed: " .. tostring(errS)) end
	local okD, errD = pcall(function() NS.DebugPanel:Init() end)
	if not okD then NS.Print("Debug panel init failed: " .. tostring(errD)) end
	local okP, errP = pcall(function() NS.PriorityPanel:Init() end)
	if not okP then NS.Print("Priority panel init failed: " .. tostring(errP)) end
	local okB, errB = pcall(function() NS.OverrideBadges:Init() end)
	if not okB then NS.Print("Override badges init failed: " .. tostring(errB)) end
	self:UpdateButton()
end

-------------------------------------------------------------------------------
-- slash commands
-------------------------------------------------------------------------------

function UI:SlashCommand(input)
	local cmd, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	if cmd == "assign" then
		if not NS.opts.enabled then
			PallyPower:AutoAssign()
		else
			NS.Assigner:Run(rest:lower() == "pvp")
		end
	elseif cmd == "pvp" then
		if not NS.opts.enabled then
			PallyPower:AutoAssign()
		else
			NS.Assigner:Run(true)
		end
	elseif cmd == "improved" or cmd == "imp" then
		self:ImprovedCmd(rest)
	elseif cmd == "nosalv" then
		self:RunNoSalvHeals()
	elseif cmd == "huntersalv" then
		self:RunHunterSalv()
	elseif cmd == "meleekings" then
		self:RunMeleeKings()
	elseif cmd == "report" then
		self:PrintReport()
	elseif cmd == "blessings" or cmd == "buffs" then
		NS.Report:Toggle()
	elseif cmd == "announce" then
		NS.Report:Announce()
	elseif cmd == "setspec" then
		self:SetSpecCmd(rest)
	elseif cmd == "clearspec" then
		self:ClearSpecCmd(rest)
	elseif cmd == "rescan" then
		self:Rescan()
	elseif cmd == "toggle" then
		NS.opts.enabled = not NS.opts.enabled
		self:UpdateButton()
		NS.Print("Smart mode " .. (NS.opts.enabled and "enabled" or "disabled") .. ".")
	elseif cmd == "menu" then
		self:OpenMenu()
	elseif cmd == "panel" then
		NS.PriorityPanel:Toggle()
	elseif cmd == "specs" then
		NS.SpecPanel:Toggle()
	elseif cmd == "log" or cmd == "history" then
		NS.History:Toggle()
	elseif cmd == "debug" then
		local on = not NS.Assigner:IsDebug()
		NS.Assigner:SetDebug(on)
		NS.Print("Debug logging " .. (on and "|cff44ff44ON|r — run Smart-Assign, then see the Info panel's Debug tab" or "|cffff4444OFF|r"))
	elseif cmd == "reset" then
		NS.Rules:ResetAll()
		NS.PriorityPanel:RefreshAllColumns()
		NS.Print("All priorities reset to defaults.")
	else
		NS.Print("Commands: assign | pvp | nosalv | huntersalv | meleekings | improved | specs | setspec <name> <spec> | clearspec <name> | blessings | announce | report | rescan | toggle | menu | panel | log | debug | reset")
	end
end
