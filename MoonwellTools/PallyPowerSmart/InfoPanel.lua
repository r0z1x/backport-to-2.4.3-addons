local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local InfoPanel = {}
NS.InfoPanel = InfoPanel

local frame
local tabs = {}
local tabOrder = {}
local activeTab

local PANEL_W = 370
local TAB_BTN_W = 85
local TAB_BTN_H = 20
local TAB_TOP = 6
local CONTENT_TOP = 30

local function selectTab(name)
	if not tabs[name] then return end
	activeTab = name
	for n, t in pairs(tabs) do
		local active = (n == name)
		t.content:SetShown(active)
		t.btn.text:SetTextColor(
			active and 0.95 or 0.55,
			active and 0.85 or 0.55,
			active and 0.45 or 0.55)
		t.underline:SetShown(active)
		if active and t.onSelect then t.onSelect() end
	end
	if NS.db then NS.db.infoTab = name end
end

function InfoPanel:AddTab(name, label, onSelect)
	if not frame then return nil end
	if tabs[name] then return tabs[name].content end
	tabOrder[#tabOrder + 1] = name
	local idx = #tabOrder

	local btn = CreateFrame("Button", nil, frame)
	btn:SetSize(TAB_BTN_W, TAB_BTN_H)
	btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 6 + (idx - 1) * (TAB_BTN_W + 2), -TAB_TOP)

	btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	btn.text:SetPoint("CENTER")
	btn.text:SetText(label)
	btn.text:SetTextColor(0.55, 0.55, 0.55)

	local hl = btn:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.04)

	local underline = btn:CreateTexture(nil, "ARTWORK")
	underline:SetHeight(2)
	underline:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 0)
	underline:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 0)
	underline:SetColorTexture(0.85, 0.75, 0.45, 0.8)
	underline:Hide()

	btn:SetScript("OnClick", function() selectTab(name) end)

	local content = CreateFrame("Frame", nil, frame)
	content:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -CONTENT_TOP)
	content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 6)
	content:Hide()

	tabs[name] = {btn = btn, content = content, underline = underline, onSelect = onSelect}
	return content
end

function InfoPanel:ShowTab(name)
	if not frame then return end
	if not frame:IsShown() then
		self:Anchor()
		frame:Show()
		if NS.db then NS.db.showInfoPanel = true end
	end
	selectTab(name)
end

function InfoPanel:Toggle()
	if not frame then return end
	if frame:IsShown() then
		frame:Hide()
		if NS.db then NS.db.showInfoPanel = false end
	else
		self:Anchor()
		frame:Show()
		if NS.db then NS.db.showInfoPanel = true end
		selectTab(activeTab or (NS.db and NS.db.infoTab) or tabOrder[1] or "history")
	end
end

function InfoPanel:IsShown()
	return frame and frame:IsShown() or false
end

-- Re-run the active tab's onSelect (its render). Used by the post-Smart-Assign
-- auto-refresh. No-op for tabs without an onSelect (e.g. History, which is live
-- via comm hooks) and when the panel is hidden.
function InfoPanel:RefreshActive()
	if not frame or not frame:IsShown() then return end
	local t = activeTab and tabs[activeTab]
	if t and t.onSelect then t.onSelect() end
end

function InfoPanel:GetActiveTab()
	return activeTab
end

function InfoPanel:Anchor()
	if not frame then return end
	frame:ClearAllPoints()
	local parent = PallyPowerBlessingsFrame
	if parent then
		frame:SetPoint("TOPLEFT", parent, "TOPRIGHT", 2, 0)
		-- When the priority (bottom-expansion) panel is open, extend the flyout
		-- down to its bottom so it spans the main frame PLUS that panel. The
		-- priority frame shares the main frame's left edge and width, so its
		-- BOTTOMRIGHT sits at the same x as the main frame's -> no skew. Its
		-- bottom is tracked live, so accordion resize / grid growth just follow.
		local prio = _G.PallyPowerSmartPriorityFrame
		if prio and NS.PriorityPanel and NS.PriorityPanel:IsShown() then
			frame:SetPoint("BOTTOMLEFT", prio, "BOTTOMRIGHT", 2, 0)
		else
			frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", 2, 0)
		end
	else
		frame:SetHeight(400)
		frame:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
	end
end

function InfoPanel:OnPPShow()
	if not frame then return end
	if not NS.db or NS.db.showInfoPanel ~= false then
		self:Anchor()
		frame:Show()
		selectTab(activeTab or (NS.db and NS.db.infoTab) or tabOrder[1] or "history")
	end
end

function InfoPanel:OnPPHide()
	if frame then frame:Hide() end
end

function InfoPanel:Create()
	if frame then return end
	frame = CreateFrame("Frame", "PallyPowerSmartInfoFrame",
		PallyPowerBlessingsFrame or UIParent,
		BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetWidth(PANEL_W)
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
	frame:Hide()
end

function InfoPanel:CreateToggle()
	local pp = PallyPowerBlessingsFrame
	if not pp then return end
	local btn = CreateFrame("Button", "PallyPowerSmartInfoBtn", pp, "GameMenuButtonTemplate")
	btn:SetSize(70, 20)
	btn:SetText("Info")
	btn:SetNormalFontObject("GameFontNormalSmall")
	btn:SetHighlightFontObject("GameFontHighlightSmall")
	btn:SetPoint("BOTTOMLEFT", pp, "BOTTOMLEFT", 150, 7)
	btn:SetScript("OnClick", function() InfoPanel:Toggle() end)
	btn:SetScript("OnEnter", function(self)
		if PallyPower.opt and PallyPower.opt.ShowTooltips then
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:SetText("Toggle info panel (History / Blessings / Specs)", 1, 1, 1)
			GameTooltip:Show()
		end
	end)
	btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function InfoPanel:Init()
	self:Create()
	self:CreateToggle()
	local pp = PallyPowerBlessingsFrame
	if pp then
		pp:HookScript("OnShow", function() InfoPanel:OnPPShow() end)
		pp:HookScript("OnHide", function() InfoPanel:OnPPHide() end)
	end
	activeTab = NS.db and NS.db.infoTab or "history"
end
