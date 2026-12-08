--[[
	Breakdown window for the "Potions used" custom display.

	Details' own detail window (AbreJanelaInfo) is unavailable to custom
	displays: it is keyed by attribute/sub-attribute, and a custom display
	stores its own index in sub_atributo, so the header lookup into
	sub_atributos[attribute].lista has nothing to find. Clicking a custom
	row reports to chat instead. This is a self-contained window that lists
	which consumables the clicked player used, and how many times.
--]]

local _detalhes = _G._detalhes
local floor = math.floor

local LINE_HEIGHT = 20
local MAX_LINES = 14
local WINDOW_WIDTH = 260

local frame

local function create_window()
	if(frame) then
		return frame
	end

	frame = CreateFrame("Frame", "DetailsPotionBreakdown", UIParent)
	frame:SetWidth(WINDOW_WIDTH)
	frame:SetHeight(80)
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	frame:SetFrameStrata("DIALOG")
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetBackdrop({
		bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]],
		edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
		tile = true, tileSize = 32, edgeSize = 32,
		insets = {left = 11, right = 12, top = 12, bottom = 11},
	})

	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -16)
	frame.title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -34, -16)
	frame.title:SetJustifyH("LEFT")

	frame.subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.subtitle:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -2)
	frame.subtitle:SetJustifyH("LEFT")

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)

	frame.lines = {}
	for i = 1, MAX_LINES do
		local line = CreateFrame("Frame", nil, frame)
		line:SetWidth(WINDOW_WIDTH - 32)
		line:SetHeight(LINE_HEIGHT)
		if(i == 1) then
			line:SetPoint("TOPLEFT", frame.subtitle, "BOTTOMLEFT", 0, -6)
		else
			line:SetPoint("TOPLEFT", frame.lines[i-1], "BOTTOMLEFT", 0, 0)
		end

		line.icon = line:CreateTexture(nil, "ARTWORK")
		line.icon:SetWidth(LINE_HEIGHT - 4)
		line.icon:SetHeight(LINE_HEIGHT - 4)
		line.icon:SetPoint("LEFT", line, "LEFT", 0, 0)
		--trim the default icon border so it sits flush at this size
		line.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

		line.name = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		line.name:SetPoint("LEFT", line.icon, "RIGHT", 5, 0)
		line.name:SetJustifyH("LEFT")

		line.count = line:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		line.count:SetPoint("RIGHT", line, "RIGHT", 0, 0)
		line.count:SetJustifyH("RIGHT")

		--the name must yield to the count, or a long consumable name
		--pushes the number off the right edge
		line.name:SetPoint("RIGHT", line.count, "LEFT", -5, 0)

		line:Hide()
		frame.lines[i] = line
	end

	tinsert(UISpecialFrames, "DetailsPotionBreakdown")
	frame:Hide()

	return frame
end

--> opens the breakdown for a player actor of the Potions display
function _detalhes:OpenPotionBreakdown(actor)
	if(not actor or not actor.consumables_used) then
		return
	end

	local sorted = {}
	local grand_total = 0
	for spellId, used in pairs(actor.consumables_used) do
		if(used and used > 0) then
			sorted[#sorted+1] = {spellId, used}
			grand_total = grand_total + used
		end
	end

	if(grand_total == 0) then
		return
	end

	table.sort(sorted, function(t1, t2)
		if(t1[2] == t2[2]) then
			return t1[1] < t2[1]
		end
		return t1[2] > t2[2]
	end)

	local window = create_window()

	--clicking the same player again closes the window, like the
	--stock detail window does
	if(window:IsShown() and window.shown_actor == actor.nome) then
		window:Hide()
		return
	end
	window.shown_actor = actor.nome

	local name = actor.nome or "?"
	local class = actor.classe
	if(class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]) then
		local color = RAID_CLASS_COLORS[class]
		window.title:SetText(format("|cff%02x%02x%02x%s|r",
			color.r * 255, color.g * 255, color.b * 255, name))
	else
		window.title:SetText(name)
	end
	window.subtitle:SetText(format("consumables used: %d", grand_total))

	local shown = 0
	for i = 1, MAX_LINES do
		local line = window.lines[i]
		local entry = sorted[i]
		if(entry) then
			local spellId, used = entry[1], entry[2]
			--the potion's own icon and name, not those of the effect it
			--triggers: every mana potion casts the same "Restore Mana"
			local itemName, itemIcon = _detalhes:GetPotionItemInfo(spellId)
			line.icon:SetTexture(itemIcon)
			line.name:SetText(itemName or ("spell " .. spellId))
			line.count:SetText(used)
			line:Show()
			shown = shown + 1
		else
			line:Hide()
		end
	end

	window:SetHeight(58 + (shown * LINE_HEIGHT) + 16)
	window:Show()
end

function _detalhes:ClosePotionBreakdown()
	if(frame) then
		frame.shown_actor = nil
		frame:Hide()
	end
end
