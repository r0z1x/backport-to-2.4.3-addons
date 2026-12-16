local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local SpecPanel = {}
NS.SpecPanel = SpecPanel

local LUIDDM = LibStub("LibUIDropDownMenu-4.0", true)

local scroll, content, statsText, specMenuFrame
local rowFrames, hdrFrames = {}, {}

local ROW_H = 18
local HDR_H = 22
local ICON_SZ = 16
local CONTENT_W = 320

local SRC_DISPLAY = {
	manual    = "pinned",
	inspect   = "inspected",
	broadcast = "broadcast",
	heuristic = "detected",
	proxy     = "inferred",
}

local TIER_RGB = {
	high   = {0.30, 0.90, 0.30},
	medium = {0.95, 0.75, 0.20},
	low    = {0.85, 0.35, 0.20},
}

local CLASS_ICON = {
	WARRIOR     = "Interface\\Icons\\ClassIcon_Warrior",
	ROGUE       = "Interface\\Icons\\ClassIcon_Rogue",
	PRIEST      = "Interface\\Icons\\ClassIcon_Priest",
	DRUID       = "Interface\\Icons\\ClassIcon_Druid",
	PALADIN     = "Interface\\Icons\\ClassIcon_Paladin",
	HUNTER      = "Interface\\Icons\\ClassIcon_Hunter",
	MAGE        = "Interface\\Icons\\ClassIcon_Mage",
	WARLOCK     = "Interface\\Icons\\ClassIcon_Warlock",
	SHAMAN      = "Interface\\Icons\\ClassIcon_Shaman",
	DEATHKNIGHT = "Interface\\Icons\\Spell_Deathknight_ClassIcon",
}

local function shortName(full)
	if not full then return "?" end
	return full:match("^([^%-]+)") or full
end

local function classRGB(cls)
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	if c then return c.r, c.g, c.b end
	return 0.8, 0.8, 0.8
end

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

local function isMultiSpec(class)
	local groups = class and NS.Rules.SpecGroups[class]
	return groups and #groups > 1
end

local function memberTier(m)
	if not m.spec and m.multi then return "low" end
	if not m.multi then return "high" end
	if m.src == "manual" or m.src == "inspect" then return "high" end
	return "medium"
end

local function tierRGB(tier)
	local c = TIER_RGB[tier] or TIER_RGB.low
	return c[1], c[2], c[3]
end

-------------------------------------------------------------------------------
-- data: group members by class, alphabetical within each class
-------------------------------------------------------------------------------

function SpecPanel:GatherData()
	local byClass = {}
	local units
	if IsInRaid() then
		units = {}
		for i = 1, 40 do units[i] = "raid" .. i end
	else
		units = {"player"}
		for i = 1, 4 do units[#units + 1] = "party" .. i end
	end

	local total, known, unknown = 0, 0, 0
	for _, unit in ipairs(units) do
		if UnitExists(unit) and UnitIsPlayer(unit) and not unit:find("pet") then
			local guid = UnitGUID(unit)
			local class = select(2, UnitClass(unit))
			if guid and class then
				local classID = PallyPower.ClassToID and PallyPower.ClassToID[class]
				if classID and classID > 0 then
					local name = GetUnitName(unit, true)
					local spec, src, role = NS.Registry:Resolve(guid)
					local multi = isMultiSpec(class)
					total = total + 1
					if spec or not multi then
						known = known + 1
					else
						unknown = unknown + 1
					end
					if not byClass[classID] then byClass[classID] = {} end
					byClass[classID][#byClass[classID] + 1] = {
						name = name, guid = guid, class = class,
						classID = classID, spec = spec, src = src or "default",
						role = role, multi = multi,
					}
				end
			end
		end
	end

	for _, members in pairs(byClass) do
		table.sort(members, function(a, b)
			return (a.name or "") < (b.name or "")
		end)
	end

	local sections = {}
	for classID = 1, (PALLYPOWER_MAXCLASSES or 9) do
		if byClass[classID] and #byClass[classID] > 0 then
			sections[#sections + 1] = {
				classID = classID,
				class = PallyPower.ClassID and PallyPower.ClassID[classID] or ("CLASS" .. classID),
				members = byClass[classID],
			}
		end
	end

	return sections, total, known, unknown
end

-------------------------------------------------------------------------------
-- spec selection dropdown
-------------------------------------------------------------------------------

local function openSpecMenu(memberData)
	if not LUIDDM or not memberData or not memberData.multi then return end
	local m = memberData
	local items = {}
	for _, sp in ipairs(classSpecKeys(m.class)) do
		items[#items + 1] = {
			text = NS.Rules.SpecNames[sp] or sp,
			checked = function() return NS.Registry:Resolve(m.guid) == sp end,
			func = function()
				NS.Registry:SetSpec(m.guid, m.name, m.class, sp, "manual")
				NS.Print(("Pinned %s = %s."):format(shortName(m.name), NS.Rules.SpecNames[sp] or sp))
				SpecPanel:Render()
				if NS.PriorityPanel and NS.PriorityPanel.RefreshCounts then
					NS.PriorityPanel:RefreshCounts()
				end
				if NS.UI and NS.UI.UpdateButton then NS.UI:UpdateButton() end
			end,
		}
	end
	items[#items + 1] = {text = " ", isTitle = true, notCheckable = 1}
	items[#items + 1] = {
		text = "Clear (auto-detect)", notCheckable = 1,
		func = function()
			NS.Registry:ClearSpec(m.guid)
			NS.Registry:SetRoleOverride(m.guid, m.name, m.class, nil)
			NS.Print(("Cleared %s — auto-detect."):format(shortName(m.name)))
			SpecPanel:Render()
			if NS.PriorityPanel and NS.PriorityPanel.RefreshCounts then
				NS.PriorityPanel:RefreshCounts()
			end
		end,
	}
	if not specMenuFrame then
		specMenuFrame = LUIDDM:Create_UIDropDownMenu("PallyPowerSmartSpecMenu", UIParent)
	end
	LUIDDM:EasyMenu(items, specMenuFrame, "cursor", 0, 0, "MENU")
end

-------------------------------------------------------------------------------
-- frame pool helpers
-------------------------------------------------------------------------------

local function hideAllRows()
	for _, r in ipairs(rowFrames) do r:Hide() end
	for _, h in ipairs(hdrFrames) do h:Hide() end
end

local function ensureRow(idx)
	if rowFrames[idx] then return rowFrames[idx] end
	local row = CreateFrame("Button", nil, content)
	row:SetHeight(ROW_H)
	row:RegisterForClicks("LeftButtonUp")

	row.nameFS = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.nameFS:SetPoint("LEFT", 16, 0)
	row.nameFS:SetWidth(110)
	row.nameFS:SetJustifyH("LEFT")
	row.nameFS:SetWordWrap(false)

	row.specFS = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.specFS:SetPoint("LEFT", row.nameFS, "RIGHT", 4, 0)
	row.specFS:SetPoint("RIGHT", row, "RIGHT", -4, 0)
	row.specFS:SetJustifyH("LEFT")
	row.specFS:SetWordWrap(false)

	row.hl = row:CreateTexture(nil, "HIGHLIGHT")
	row.hl:SetAllPoints()
	row.hl:SetColorTexture(1, 1, 1, 0.06)

	row:SetScript("OnClick", function(self)
		if self.memberData and self.memberData.multi then
			openSpecMenu(self.memberData)
		end
	end)

	row:SetScript("OnEnter", function(self)
		local m = self.memberData
		if not m then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(m.name or "?", 1, 1, 1)
		local specName = m.spec and (NS.Rules.SpecNames[m.spec] or m.spec) or "Unknown"
		local tier = memberTier(m)
		GameTooltip:AddLine("Spec: " .. specName, tierRGB(tier))
		GameTooltip:AddLine("Source: " .. (NS.SOURCE_LABEL[m.src] or m.src), 0.7, 0.7, 0.7)
		if m.role == "TANK" then
			GameTooltip:AddLine("Role override: Tank", 0.78, 0.12, 0.23)
		elseif m.role == "DPS" then
			GameTooltip:AddLine("Role override: Not tank", 0.6, 0.6, 0.6)
		end
		if m.multi then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("Click to set or change spec", 0.5, 0.8, 0.5)
		end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)

	rowFrames[idx] = row
	return row
end

local function ensureHeader(idx)
	if hdrFrames[idx] then return hdrFrames[idx] end
	local hdr = CreateFrame("Frame", nil, content)
	hdr:SetHeight(HDR_H)

	hdr.icon = hdr:CreateTexture(nil, "ARTWORK")
	hdr.icon:SetSize(ICON_SZ, ICON_SZ)
	hdr.icon:SetPoint("LEFT", 2, 0)

	hdr.text = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	hdr.text:SetPoint("LEFT", hdr.icon, "RIGHT", 4, 0)

	hdr.countFS = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	hdr.countFS:SetPoint("LEFT", hdr.text, "RIGHT", 6, 0)

	local line = hdr:CreateTexture(nil, "ARTWORK")
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT", 2, 0)
	line:SetPoint("BOTTOMRIGHT", -2, 0)
	line:SetColorTexture(0.3, 0.3, 0.3, 0.5)

	hdrFrames[idx] = hdr
	return hdr
end

-------------------------------------------------------------------------------
-- render
-------------------------------------------------------------------------------

function SpecPanel:Render()
	if not content then return end
	hideAllRows()

	local sections, total, known, unknown = self:GatherData()

	if statsText then
		if unknown > 0 then
			statsText:SetText(("|cffff9900%d/%d known|r"):format(known, total))
		elseif total > 0 then
			statsText:SetText(("|cff60c060%d/%d known|r"):format(known, total))
		else
			statsText:SetText("")
		end
	end

	local y = 0
	local hIdx, rIdx = 0, 0

	for _, sec in ipairs(sections) do
		hIdx = hIdx + 1
		local hdr = ensureHeader(hIdx)
		hdr:ClearAllPoints()
		hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
		hdr:SetPoint("RIGHT", content, "RIGHT")

		local cls = sec.class
		local iconPath = cls and CLASS_ICON[cls]
		if iconPath then hdr.icon:SetTexture(iconPath); hdr.icon:Show()
		else hdr.icon:Hide() end

		local displayName = cls
		if LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls] then
			displayName = LOCALIZED_CLASS_NAMES_MALE[cls]
		end
		if cls == "PET" then displayName = "Pets" end
		hdr.text:SetText(displayName or "?")
		hdr.text:SetTextColor(classRGB(cls or "PRIEST"))

		local secUnk = 0
		for _, m in ipairs(sec.members) do
			if m.multi and not m.spec then secUnk = secUnk + 1 end
		end
		if secUnk > 0 then
			hdr.countFS:SetText(secUnk .. " unknown")
			hdr.countFS:SetTextColor(0.85, 0.35, 0.2)
		else
			hdr.countFS:SetText("")
		end

		hdr:Show()
		y = y - HDR_H

		for _, m in ipairs(sec.members) do
			rIdx = rIdx + 1
			local row = ensureRow(rIdx)
			row.memberData = m
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
			row:SetPoint("RIGHT", content, "RIGHT")

			row.nameFS:SetText(shortName(m.name))
			row.nameFS:SetTextColor(classRGB(m.class))

			local tier = memberTier(m)
			local tr, tg, tb = tierRGB(tier)

			if m.spec then
				local specName = NS.Rules.SpecNames[m.spec] or m.spec
				local srcLabel = SRC_DISPLAY[m.src]
				if srcLabel then
					row.specFS:SetText(specName .. "  |cff888888(" .. srcLabel .. ")|r")
				else
					row.specFS:SetText(specName)
				end
				row.specFS:SetTextColor(tr, tg, tb)
			elseif not m.multi then
				local groups = NS.Rules.SpecGroups[m.class]
				local label = groups and groups[1] and groups[1].label or "—"
				row.specFS:SetText("|cff888888" .. label .. "|r")
				row.specFS:SetTextColor(0.5, 0.5, 0.5)
			else
				row.specFS:SetText("Unknown")
				row.specFS:SetTextColor(tr, tg, tb)
			end

			if m.multi then
				row.hl:SetColorTexture(1, 1, 1, 0.06)
			else
				row.hl:SetColorTexture(0, 0, 0, 0)
			end

			row:Show()
			y = y - ROW_H
		end

		y = y - 4
	end

	if total == 0 then
		rIdx = rIdx + 1
		local row = ensureRow(rIdx)
		row.memberData = nil
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
		row:SetPoint("RIGHT", content, "RIGHT")
		row.nameFS:SetText("Not in a group.")
		row.nameFS:SetTextColor(0.6, 0.6, 0.6)
		row.specFS:SetText("")
		row.hl:SetColorTexture(0, 0, 0, 0)
		row:Show()
		y = y - ROW_H
	end

	content:SetHeight(math.max(-y + 8, 1))
	if scroll then
		scroll:UpdateScrollChildRect()
		scroll:SetVerticalScroll(0)
	end
end

-------------------------------------------------------------------------------
-- content (lives inside InfoPanel "specs" tab)
-------------------------------------------------------------------------------

local function createContent(parent)
	if not parent then return end

	local rescanBtn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
	rescanBtn:SetSize(60, 20)
	rescanBtn:SetPoint("TOPLEFT", 2, -2)
	rescanBtn:SetText("Rescan")
	rescanBtn:SetNormalFontObject("GameFontNormalSmall")
	rescanBtn:SetHighlightFontObject("GameFontHighlightSmall")
	rescanBtn:SetScript("OnClick", function()
		if NS.UI and NS.UI.Rescan then NS.UI:Rescan() end
		C_Timer.After(0.5, function() SpecPanel:Render() end)
	end)
	rescanBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Re-run heuristics, inspect queue, and broadcast", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	rescanBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local refreshBtn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
	refreshBtn:SetSize(60, 20)
	refreshBtn:SetPoint("LEFT", rescanBtn, "RIGHT", 4, 0)
	refreshBtn:SetText("Refresh")
	refreshBtn:SetNormalFontObject("GameFontNormalSmall")
	refreshBtn:SetHighlightFontObject("GameFontHighlightSmall")
	refreshBtn:SetScript("OnClick", function() SpecPanel:Render() end)

	local legend = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	legend:SetPoint("LEFT", refreshBtn, "RIGHT", 10, 0)
	legend:SetJustifyH("LEFT")
	local hr, hg, hb = tierRGB("high")
	local mr, mg, mb = tierRGB("medium")
	local lr, lg, lb = tierRGB("low")
	legend:SetText(
		("|cff%02x%02x%02xOK|r  "):format(hr*255, hg*255, hb*255) ..
		("|cff%02x%02x%02xDetected|r  "):format(mr*255, mg*255, mb*255) ..
		("|cff%02x%02x%02xUnknown|r"):format(lr*255, lg*255, lb*255)
	)

	statsText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	statsText:SetPoint("TOPRIGHT", -2, -6)

	scroll = CreateFrame("ScrollFrame", "PallyPowerSmartSpecScroll", parent,
		"UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 2, -26)
	scroll:SetPoint("BOTTOMRIGHT", -24, 2)

	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(CONTENT_W, 1)
	scroll:SetScrollChild(content)
end

-------------------------------------------------------------------------------
-- public API (delegates to InfoPanel)
-------------------------------------------------------------------------------

function SpecPanel:Show()
	NS.InfoPanel:ShowTab("specs")
	self:Render()
end

function SpecPanel:Toggle()
	if NS.InfoPanel:IsShown() and NS.InfoPanel:GetActiveTab() == "specs" then
		NS.InfoPanel:Toggle()
	else
		self:Show()
	end
end

function SpecPanel:IsShown()
	return NS.InfoPanel:IsShown() and NS.InfoPanel:GetActiveTab() == "specs"
end

function SpecPanel:OnPPHide() end
function SpecPanel:Create() end

function SpecPanel:Init()
	local parent = NS.InfoPanel:AddTab("specs", "Specs", function()
		SpecPanel:Render()
	end)
	createContent(parent)
end
