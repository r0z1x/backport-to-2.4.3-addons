local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

-- DebugPanel: an InfoPanel tab that surfaces the Assigner's [SA-DBG] trace of the
-- last Smart-Assign as selectable, copyable text. WoW gives addons no clipboard
-- write API, so "copy" = a multiline EditBox the user can Ctrl+A / Ctrl+C from
-- (the standard export-box recipe). A checkbox toggles trace capture; it's kept
-- in sync with `/ppsmart debug` by re-reading the flag on every Render.

local DebugPanel = {}
NS.DebugPanel = DebugPanel

local editBox, scroll, cb

local EMPTY_MSG =
	"No trace captured yet.\n\n" ..
	"Tick \"Capture debug trace\" above (or /ppsmart debug), then run Smart-Assign.\n" ..
	"The trace appears here ~1s after; click the text and Ctrl+A, Ctrl+C to copy."

local function createContent(parent)
	if not parent then return end

	-- toggle [SA-DBG] trace capture (shared state with /ppsmart debug)
	cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(20, 20)
	cb:SetPoint("TOPLEFT", 2, -2)
	cb:SetChecked(NS.Assigner and NS.Assigner:IsDebug() or false)
	local cbLbl = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	cbLbl:SetPoint("LEFT", cb, "RIGHT", 2, 0)
	cbLbl:SetText("Capture debug trace")
	-- extend the click/hover area over the label too
	cb:SetHitRectInsets(0, -(cbLbl:GetStringWidth() + 6), 0, 0)
	cb:SetScript("OnClick", function(self)
		if NS.Assigner then NS.Assigner:SetDebug(self:GetChecked() and true or false) end
	end)

	local refreshBtn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
	refreshBtn:SetSize(70, 20)
	refreshBtn:SetPoint("TOPRIGHT", -24, -2)
	refreshBtn:SetText("Refresh")
	refreshBtn:SetNormalFontObject("GameFontNormalSmall")
	refreshBtn:SetHighlightFontObject("GameFontHighlightSmall")
	refreshBtn:SetScript("OnClick", function() DebugPanel:Render() end)

	local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("TOPLEFT", 4, -24)
	hint:SetText("Click text \194\183 Ctrl+A \194\183 Ctrl+C to copy")

	scroll = CreateFrame("ScrollFrame", "PallyPowerSmartDebugScroll", parent,
		"UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 2, -40)
	scroll:SetPoint("BOTTOMRIGHT", -24, 2)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local newv = self:GetVerticalScroll() - delta * 24
		if newv < 0 then newv = 0 end
		local maxv = self:GetVerticalScrollRange()
		if newv > maxv then newv = maxv end
		self:SetVerticalScroll(newv)
	end)

	editBox = CreateFrame("EditBox", nil, scroll)
	editBox:SetMultiLine(true)
	editBox:SetAutoFocus(false)
	editBox:SetFontObject(GameFontHighlightSmall)
	editBox:SetWidth(320)
	editBox:SetJustifyH("LEFT")
	editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	scroll:SetScrollChild(editBox)
end

function DebugPanel:Render()
	-- keep the checkbox in step with /ppsmart debug (flag may have flipped
	-- outside this tab since it was created)
	if cb then cb:SetChecked(NS.Assigner and NS.Assigner:IsDebug() or false) end
	if not editBox then return end
	local text = (NS.Assigner and NS.Assigner:DebugText()) or ""
	if text == "" then text = EMPTY_MSG end
	editBox:SetText(text)
	editBox:SetCursorPosition(0)
	if scroll then scroll:SetVerticalScroll(0) end
end

function DebugPanel:Init()
	local parent = NS.InfoPanel:AddTab("debug", "Debug", function() DebugPanel:Render() end)
	createContent(parent)
end
