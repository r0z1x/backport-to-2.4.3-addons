local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Panel = {}
NS.PriorityPanel = Panel

local frame
local classBlocks = {}
local ROW_H = 17
local ICON_SZ = 16
local COL_W = 82
local HEADER_H = 16

local function blessingIcon(id)
	local icons = PallyPower and PallyPower.NormalBlessingIcons
	return icons and icons[id] or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-------------------------------------------------------------------------------
-- priority manipulation
-------------------------------------------------------------------------------

local function getPrios(class, groupKey)
	local p = NS.Rules:GetPriority(class, groupKey)
	if not p or #p == 0 then
		p = {}
		for _, b in ipairs(NS.Rules.BLESSINGS) do
			p[#p + 1] = {b, true}
		end
	end
	return p
end

local function savePrios(class, groupKey, list)
	NS.Rules:SetPriority(class, groupKey, list)
end

local function promote(class, groupKey, index)
	local p = getPrios(class, groupKey)
	if index <= 1 or index > #p then return end
	p[index], p[index - 1] = p[index - 1], p[index]
	savePrios(class, groupKey, p)
end

local function demote(class, groupKey, index)
	local p = getPrios(class, groupKey)
	if index < 1 or index >= #p then return end
	p[index], p[index + 1] = p[index + 1], p[index]
	savePrios(class, groupKey, p)
end

local function toggleEnable(class, groupKey, index)
	local p = getPrios(class, groupKey)
	if not p[index] then return end
	p[index][2] = not p[index][2]
	savePrios(class, groupKey, p)
end

-------------------------------------------------------------------------------
-- blessing row
-------------------------------------------------------------------------------

local function updateRowVisual(row)
	if row.never then
		-- categorically unusable by this class (e.g. Wisdom on a warrior); shown
		-- greyed and locked, not a toggle. See Rules.NeverBless.
		row.icon:SetAlpha(0.18)
		row.label:SetAlpha(0.18)
		row.check:SetText("|cff777777-|r")
		return
	end
	local enabled = row.enabled
	local alpha = enabled and 1.0 or 0.35
	row.icon:SetAlpha(alpha)
	row.label:SetAlpha(alpha)
	row.check:SetText(enabled and "|cff44dd44+|r" or "|cffaa3333x|r")
end

local function createRow(parent, idx, blessingID, enabled, class, groupKey)
	local row = CreateFrame("Button", nil, parent)
	row:SetSize(COL_W, ROW_H)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.idx, row.blessingID, row.enabled = idx, blessingID, enabled
	row.class, row.groupKey = class, groupKey
	row.never = NS.Rules:IsNeverBless(class, blessingID)

	row.check = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.check:SetPoint("LEFT", 2, 0)
	row.check:SetWidth(10)

	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(ICON_SZ, ICON_SZ)
	row.icon:SetPoint("LEFT", 13, 0)
	row.icon:SetTexture(blessingIcon(blessingID))

	row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.label:SetPoint("LEFT", 31, 0)
	row.label:SetText(NS.Rules.BlessingShort[blessingID] or "?")

	local hl = row:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.08)

	row:SetScript("OnClick", function(self, btn)
		if self.never then return end  -- locked: unusable by this class
		if btn == "LeftButton" then
			if IsShiftKeyDown() then
				toggleEnable(self.class, self.groupKey, self.idx)
			else
				promote(self.class, self.groupKey, self.idx)
			end
		else
			demote(self.class, self.groupKey, self.idx)
		end
		Panel:RefreshBlock(self.class)
	end)

	row:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(NS.Rules.BlessingNames[self.blessingID] or "?", 1, 1, 1)
		if self.never then
			GameTooltip:AddLine("|cff777777Not usable by this class|r")
			GameTooltip:AddLine("|cff777777(no benefit - locked off)|r")
			GameTooltip:Show()
			return
		end
		GameTooltip:AddLine(self.enabled and "|cff44dd44Enabled|r" or "|cffaa3333Disabled|r")
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Left-click: move up", 0.7, 0.7, 0.7)
		GameTooltip:AddLine("Right-click: move down", 0.7, 0.7, 0.7)
		GameTooltip:AddLine("Shift-click: toggle on/off", 0.7, 0.7, 0.7)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)

	updateRowVisual(row)
	return row
end

-------------------------------------------------------------------------------
-- accordion header
-------------------------------------------------------------------------------

local function setExpanded(block, groupKey)
	block.expandedGroup = groupKey
	if NS.db then
		NS.db.expandedTab = NS.db.expandedTab or {}
		NS.db.expandedTab[block.class] = groupKey
	end
	Panel:RefreshBlock(block.class)
end

local function createAccordionHeader(parent, group, block, class)
	local hdr = CreateFrame("Button", nil, parent)
	hdr:SetSize(COL_W, HEADER_H)
	hdr:RegisterForClicks("LeftButtonUp")
	hdr.group = group
	hdr.block = block

	hdr.arrow = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	hdr.arrow:SetPoint("LEFT", 1, 0)
	hdr.arrow:SetWidth(10)

	hdr.text = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	hdr.text:SetPoint("LEFT", 11, 0)
	hdr.text:SetJustifyH("LEFT")

	hdr.countText = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	hdr.countText:SetPoint("RIGHT", 0, 0)
	hdr.countText:SetJustifyH("RIGHT")
	hdr.countText:SetTextColor(0.6, 0.6, 0.6)

	local hl = hdr:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.06)

	hdr:SetScript("OnClick", function(self)
		if IsShiftKeyDown() then
			NS.Rules:ResetPriority(class, self.group.key)
			Panel:RefreshBlock(class)
			return
		end
		if block.expandedGroup == self.group.key then
			setExpanded(block, nil)
		else
			setExpanded(block, self.group.key)
		end
	end)

	hdr:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local isCustom = NS.Rules:IsCustom(class, self.group.key)
		GameTooltip:SetText(self.group.label .. (isCustom and " |cffffd700(custom)|r" or ""), 1, 1, 1)
		local pn = block.playerNames and block.playerNames[self.group.key]
		if pn then
			for _, name in ipairs(pn) do
				GameTooltip:AddLine(name, 0.8, 0.8, 0.8)
			end
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Click to expand/collapse", 0.5, 0.8, 0.5)
		GameTooltip:AddLine("Shift+click: reset defaults", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	hdr:SetScript("OnLeave", function() GameTooltip:Hide() end)

	return hdr
end

-------------------------------------------------------------------------------
-- class block — anchored by horizontal position of PP ClassGroup, vertical to panel
-------------------------------------------------------------------------------

local function getClassGroupLeft(classID)
	local ppCol = _G["PallyPowerBlessingsFrameClassGroup" .. classID]
	local ppFrame = PallyPowerBlessingsFrame
	if ppCol and ppFrame then
		local colLeft = ppCol:GetLeft()
		local frameLeft = ppFrame:GetLeft()
		if colLeft and frameLeft then
			return colLeft - frameLeft
		end
	end
	return nil
end

local function createClassBlock(parentFrame, classID)
	local class = PallyPower.ClassID[classID]
	local groups = NS.Rules.SpecGroups[class]
	if not groups or #groups == 0 then
		groups = {{key = "DEFAULT", label = class:sub(1, 3), isDefault = true,
		           defaults = NS.Rules.SpecGroups.PET[1].defaults}}
	end

	local block = CreateFrame("Frame", nil, parentFrame)
	block.class = class
	block.classID = classID
	block.groups = groups
	block.specCounts = {}
	block.playerNames = {}
	block.headers = {}
	block.rows = {}
	block:SetSize(COL_W + 2, 10)

	local saved = NS.db and NS.db.expandedTab and NS.db.expandedTab[class]
	block.expandedGroup = saved or groups[1].key

	for gi, group in ipairs(groups) do
		block.headers[gi] = createAccordionHeader(block, group, block, class)
	end

	return block
end

-------------------------------------------------------------------------------
-- position blocks using PP column positions (called after PP is visible)
-------------------------------------------------------------------------------

function Panel:PositionBlocks()
	if not frame then return end
	for classID, block in pairs(classBlocks) do
		local xOff = getClassGroupLeft(classID)
		if xOff then
			block:ClearAllPoints()
			block:SetPoint("TOPLEFT", frame, "TOPLEFT", xOff, -6)
		end
	end
end

-------------------------------------------------------------------------------
-- refresh
-------------------------------------------------------------------------------

function Panel:RefreshBlock(class)
	local block
	for _, b in pairs(classBlocks) do
		if b.class == class then block = b; break end
	end
	if not block then return end

	for _, r in pairs(block.rows) do r:Hide(); r:SetParent(nil) end
	block.rows = {}

	local yCursor = 0
	for gi, group in ipairs(block.groups) do
		local hdr = block.headers[gi]
		hdr:SetPoint("TOPLEFT", block, "TOPLEFT", 0, yCursor)

		local expanded = (block.expandedGroup == group.key)
		local count = (block.specCounts and block.specCounts[group.key]) or 0
		local isCustom = NS.Rules:IsCustom(class, group.key)

		hdr.arrow:SetText(expanded and "v" or ">")
		hdr.arrow:SetTextColor(0.8, 0.8, 0.8)

		if isCustom then
			hdr.text:SetTextColor(1, 0.85, 0.4)
		elseif expanded then
			hdr.text:SetTextColor(0.95, 0.95, 0.95)
		elseif count > 0 then
			hdr.text:SetTextColor(0.8, 0.8, 0.8)
		else
			hdr.text:SetTextColor(0.5, 0.5, 0.5)
		end
		hdr.text:SetText(group.label)
		hdr.countText:SetText("(" .. count .. ")")
		hdr.countText:SetTextColor(count > 0 and 0.9 or 0.45, count > 0 and 0.9 or 0.45, count > 0 and 0.5 or 0.45)

		yCursor = yCursor - HEADER_H

		if expanded then
			local prios = getPrios(class, group.key)
			for i, entry in ipairs(prios) do
				local row = createRow(block, i, entry[1], entry[2], class, group.key)
				row:SetPoint("TOPLEFT", block, "TOPLEFT", 2, yCursor)
				block.rows[#block.rows + 1] = row
				yCursor = yCursor - ROW_H
			end
			yCursor = yCursor - 2
		end
	end

	block:SetHeight(-yCursor + 2)
	Panel:RecalcHeight()
end

function Panel:RecalcHeight()
	if not frame then return end
	local maxH = 0
	for _, block in pairs(classBlocks) do
		local h = block:GetHeight()
		if h > maxH then maxH = h end
	end
	frame:SetHeight(maxH + 16)
end

function Panel:RefreshColumn(class, groupKey)
	self:RefreshBlock(class)
end

function Panel:RefreshAllColumns()
	for _, block in pairs(classBlocks) do
		self:RefreshBlock(block.class)
	end
end

function Panel:RefreshCounts()
	local counts, names = {}, {}
	local units
	if IsInRaid() then
		units = {}
		for i = 1, 40 do units[i] = "raid" .. i end
	else
		units = {"player"}
		for i = 1, 4 do units[#units + 1] = "party" .. i end
	end

	for _, unit in ipairs(units) do
		if UnitExists(unit) and UnitIsPlayer(unit) then
			local cls = select(2, UnitClass(unit))
			local guid = UnitGUID(unit)
			local pname = GetUnitName(unit, true)
			local isPet = unit:find("pet")
			if cls and not isPet then
				local spec, src = NS.Registry:Resolve(guid)
				local isTank = NS.Rules:SpecCountsAsTank(cls, spec, src)
				if IsInRaid() then
					local n = select(3, unit:find("(%d+)"))
					if n then
						local role = select(10, GetRaidRosterInfo(tonumber(n)))
						if role == "MAINTANK" or (role == "MAINASSIST" and NS.opts.mainAssistIsTank) then
							isTank = true
						end
					end
				end
				local _, _, roleOverride = NS.Registry:Resolve(guid)
				if roleOverride == "TANK" then isTank = true end
				if roleOverride == "DPS" then isTank = false end

				local group = NS.Rules:MatchSpecGroup(cls, spec, isTank)
				if group then
					local key = cls .. "_" .. group.key
					counts[key] = (counts[key] or 0) + 1
					if not names[cls] then names[cls] = {} end
					if not names[cls][group.key] then names[cls][group.key] = {} end
					local label = pname or "?"
					if spec then label = label .. " (" .. (NS.Rules.SpecNames[spec] or spec) .. ")" end
					if isTank then label = label .. " |cffc41f3b[T]|r" end
					names[cls][group.key][#names[cls][group.key] + 1] = label
				end
			end
		end
	end

	for _, block in pairs(classBlocks) do
		block.specCounts = {}
		block.playerNames = names[block.class] or {}
		for _, group in ipairs(block.groups) do
			block.specCounts[group.key] = counts[block.class .. "_" .. group.key] or 0
		end
		self:RefreshBlock(block.class)
	end
end

-------------------------------------------------------------------------------
-- frame creation & visibility
-------------------------------------------------------------------------------

function Panel:Create()
	if frame then return end

	frame = CreateFrame("Frame", "PallyPowerSmartPriorityFrame", PallyPowerBlessingsFrame or UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetBackdrop({
		bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 12,
		insets = {left = 3, right = 3, top = 3, bottom = 3},
	})
	frame:SetBackdropColor(0.05, 0.05, 0.05, 0.92)
	frame:SetBackdropBorderColor(0.5, 0.45, 0.35, 0.8)
	frame:SetFrameStrata("HIGH")
	frame:SetFrameLevel(20)
	frame:SetClampedToScreen(true)

	local instr = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	instr:SetPoint("TOPLEFT", 10, -8)
	instr:SetWidth(160)
	instr:SetJustifyH("LEFT")
	instr:SetJustifyV("TOP")
	instr:SetSpacing(2)
	instr:SetTextColor(0.75, 0.70, 0.55)
	instr:SetText(
		"|cffffd700Blessing Priorities|r\n\n" ..
		"Customise per-spec blessing order. e.g. if your ferals want Kings over Might, tap the Feral heading then\n" ..
		"left-click Kings to move it up.\n\n" ..
		"|cff88cc88Left-click|r move up\n" ..
		"|cff88cc88Right-click|r move down\n" ..
		"|cff88cc88Shift-click|r toggle on/off\n" ..
		"|cff88cc88Shift-click|r heading: reset"
	)

	for classID = 1, PALLYPOWER_MAXCLASSES do
		local class = PallyPower.ClassID[classID]
		if not class then break end
		classBlocks[classID] = createClassBlock(frame, classID)
	end

	self:RefreshAllColumns()
	frame:Hide()
end

function Panel:Toggle()
	if not frame then self:Create() end
	if frame:IsShown() then
		frame:Hide()
		if NS.db then NS.db.showPanel = false end
	else
		self:Anchor()
		self:PositionBlocks()
		self:RefreshCounts()
		frame:Show()
		if NS.db then NS.db.showPanel = true end
	end
end

function Panel:Anchor()
	if not frame then return end
	frame:ClearAllPoints()
	local parent = PallyPowerBlessingsFrame
	if parent then
		local w = parent:GetWidth()
		frame:SetWidth(w)
		frame:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 0, -2)
	else
		frame:SetWidth(900)
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, -100)
	end
end

function Panel:IsShown()
	return frame and frame:IsShown()
end

function Panel:OnPPShow()
	if not frame then return end
	if NS.db and NS.db.showPanel then
		self:Anchor()
		self:PositionBlocks()
		self:RefreshCounts()
		frame:Show()
	end
end

function Panel:OnPPHide()
	if frame then frame:Hide() end
end

function Panel:Init()
	self:Create()
	-- Keep the InfoPanel flyout sized to main-frame + this panel: re-anchor it on
	-- every show/hide of this frame. One hook funnels all visibility paths (Toggle,
	-- OnPPShow, login-restore) and runs after our frame:Show(), so it also fixes
	-- the PP-open ordering case. Installed here (not InfoPanel:Init) because
	-- InfoPanel inits first, before this frame exists.
	if frame then
		frame:HookScript("OnShow", function()
			if NS.InfoPanel and NS.InfoPanel:IsShown() then NS.InfoPanel:Anchor() end
		end)
		frame:HookScript("OnHide", function()
			if NS.InfoPanel and NS.InfoPanel:IsShown() then NS.InfoPanel:Anchor() end
		end)
	end
	local pp = PallyPowerBlessingsFrame
	if pp then
		pp:HookScript("OnShow", function() Panel:OnPPShow() end)
		pp:HookScript("OnHide", function() Panel:OnPPHide() end)
		if pp:IsShown() and NS.db and NS.db.showPanel then
			self:Anchor()
			C_Timer.After(0.1, function()
				Panel:PositionBlocks()
				Panel:RefreshCounts()
			end)
			frame:Show()
		end
	end
end
