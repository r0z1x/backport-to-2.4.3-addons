--[[
	Breakdown window for the "Target Debuff Uptime" custom display.

	Same reason as the potion breakdown next to it: Details' own detail window
	(AbreJanelaInfo) is keyed by attribute/sub-attribute, and a custom display
	stores its own index in sub_atributo, so a custom row can never open it.
	Clicking a debuff row would just report the line to chat. This window lists
	who kept the clicked debuff up, for how long, and how many times they
	applied it.

	The attribution behind it is the cast/aura pairing described in parser.lua
	under ~debuffowner: the 2.4.3 aura events carry no caster, so the owner is
	the player whose cast landed on that target moments earlier.
--]]

local _detalhes = _G._detalhes
local floor = math.floor

local LINE_HEIGHT = 22
local MAX_LINES = 14
local WINDOW_WIDTH = 520

--The name sits in a column of its own to the left of the track, and the timing
--in one to the right: with them laid over the track they hid the very segments
--the window is there to show, and the start of the fight was wherever the text
--happened to end.
local NAME_WIDTH = 110
local VALUE_WIDTH = 96
local COUNT_WIDTH = 30

local frame

local function format_time(seconds)
	return format("%dm %ds", floor(seconds / 60), floor(seconds % 60))
end

--> lays the intervals of one player onto the full width of the fight
local function draw_segments(line, segments, fight_length, r, g, b)
	local width = line.track:GetWidth()
	local shown = 0

	if(segments and fight_length > 0) then
		for _, segment in ipairs(segments) do
			local from, to = segment[1], segment[2]

			--a fight can end before the last interval was banked, and a debuff
			--applied before the pull starts at a negative offset
			if(from < 0) then from = 0 end
			if(to > fight_length) then to = fight_length end

			if(to > from) then
				shown = shown + 1

				local texture = line.segments[shown]
				if(not texture) then
					texture = line:CreateTexture(nil, "ARTWORK")
					texture:SetTexture([[Interface\TargetingFrame\UI-StatusBar]])
					texture:SetHeight(LINE_HEIGHT - 4)
					line.segments[shown] = texture
				end

				texture:ClearAllPoints()
				texture:SetPoint("LEFT", line.track, "LEFT", width * (from / fight_length), 0)
				--a blink of a debuff still has to leave a visible mark
				texture:SetWidth(max(1, width * ((to - from) / fight_length)))
				texture:SetVertexColor(r, g, b)
				texture:SetAlpha(0.55)
				texture:Show()
			end
		end
	end

	for i = shown + 1, #line.segments do
		line.segments[i]:Hide()
	end
end

local function create_window()
	if(frame) then
		return frame
	end

	frame = CreateFrame("Frame", "DetailsDebuffBreakdown", UIParent)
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

	--hands the listing to Details' own report window, which is what picks the
	--channel and does the sending
	frame.report = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.report:SetWidth(70)
	frame.report:SetHeight(20)
	frame.report:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 14)
	frame.report:SetText("Report")
	frame.report:SetScript("OnClick", function()
		if(not frame.report_lines) then
			return
		end

		--SendReportWindow opens the channel picker and calls back on "send".
		--SendReportLines would go straight out to the last channel used, with no
		--say in where it lands.
		--The lines are rebuilt on every send: envia_relatorio appends the segment
		--time to the first line in place, so handing it the same table twice
		--would stack up "[ EF]" markers.
		--the slider argument must stay true: its false branch calls Disable() on
		--the slider, which this build's slider does not have
		_detalhes:SendReportWindow(function()
			local lines = {}
			for i, text in ipairs(frame.report_lines) do
				lines[i] = text
			end
			_detalhes:SendReportLines(lines)
		end, false, false, true)
	end)

	--A ruler over the rows: without it the bars float on an unlabelled strip and
	--there is no telling where the fight starts or ends.
	--aligned with the track below it, not with the row: the name column sits to
	--the left of both
	frame.ruler = CreateFrame("Frame", nil, frame)
	frame.ruler:SetWidth(WINDOW_WIDTH - 32 - NAME_WIDTH - VALUE_WIDTH - COUNT_WIDTH - 20)
	frame.ruler:SetHeight(12)
	frame.ruler:SetPoint("TOPLEFT", frame.subtitle, "BOTTOMLEFT", NAME_WIDTH + 6, -8)

	frame.ruler.start_label = frame.ruler:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.ruler.start_label:SetPoint("BOTTOMLEFT", frame.ruler, "BOTTOMLEFT", 0, 0)
	frame.ruler.start_label:SetText("0:00")

	--column headers, matching the Warcraft Logs debuff table
	frame.header_name = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.header_name:SetPoint("BOTTOMLEFT", frame.ruler, "BOTTOMLEFT", -(NAME_WIDTH + 6), 0)
	frame.header_name:SetText("Name")

	frame.header_count = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.header_count:SetPoint("BOTTOMRIGHT", frame.ruler, "BOTTOMRIGHT", VALUE_WIDTH + COUNT_WIDTH + 14, 0)
	frame.header_count:SetText("Uptime")

	frame.ruler.mid_label = frame.ruler:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.ruler.mid_label:SetPoint("BOTTOM", frame.ruler, "BOTTOM", 0, 0)

	frame.ruler.end_label = frame.ruler:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.ruler.end_label:SetPoint("BOTTOMRIGHT", frame.ruler, "BOTTOMRIGHT", 0, 0)

	--the gridlines are parented to the frame, not to a row, so they can run the
	--full height of the list behind the bars. Three quarter marks, plus a
	--brighter edge at each end so the extent of the fight is unmistakable.
	frame.gridlines = {}
	for i = 1, 3 do
		local gridline = frame:CreateTexture(nil, "BORDER")
		gridline:SetTexture(1, 1, 1)
		gridline:SetWidth(1)
		gridline:SetAlpha(0.15)
		frame.gridlines[i] = gridline
	end

	frame.edges = {}
	for i = 1, 2 do
		local edge = frame:CreateTexture(nil, "BORDER")
		edge:SetTexture(1, 1, 1)
		edge:SetWidth(1)
		edge:SetAlpha(0.45)
		frame.edges[i] = edge
	end

	frame.lines = {}
	for i = 1, MAX_LINES do
		local line = CreateFrame("Frame", nil, frame)
		line:SetWidth(WINDOW_WIDTH - 32)
		line:SetHeight(LINE_HEIGHT)
		if(i == 1) then
			line:SetPoint("TOPLEFT", frame.ruler, "BOTTOMLEFT", -(NAME_WIDTH + 6), -2)
		else
			line:SetPoint("TOPLEFT", frame.lines[i-1], "BOTTOMLEFT", 0, 0)
		end

		--name column, ahead of the track
		line.name = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		line.name:SetPoint("LEFT", line, "LEFT", 0, 0)
		line.name:SetWidth(NAME_WIDTH)
		line.name:SetJustifyH("LEFT")

		--how many times it was applied, in a narrow column of its own
		line.count = line:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		line.count:SetPoint("RIGHT", line, "RIGHT", 0, 0)
		line.count:SetWidth(COUNT_WIDTH)
		line.count:SetJustifyH("RIGHT")

		--timing column, past the track
		line.value = line:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		line.value:SetPoint("RIGHT", line.count, "LEFT", -8, 0)
		line.value:SetWidth(VALUE_WIDTH)
		line.value:SetJustifyH("RIGHT")

		--The track spans the whole fight, so a bar filling half of it means the
		--debuff was up for half the fight - not "half as much as the best
		--player", which is what a bar scaled to the leader would say.
		line.track = line:CreateTexture(nil, "BACKGROUND")
		line.track:SetTexture([[Interface\TargetingFrame\UI-StatusBar]])
		line.track:SetPoint("LEFT", line.name, "RIGHT", 6, 0)
		line.track:SetPoint("RIGHT", line.value, "LEFT", -6, 0)
		line.track:SetHeight(LINE_HEIGHT - 6)
		line.track:SetVertexColor(0, 0, 0)
		line.track:SetAlpha(0.4)

		--One texture per interval the debuff was actually up, laid on the track
		--at the position it happened: the gaps between them are the moments it
		--had dropped off. Created on demand, kept for reuse.
		line.segments = {}

		line:Hide()
		frame.lines[i] = line
	end

	tinsert(UISpecialFrames, "DetailsDebuffBreakdown")
	frame:Hide()

	return frame
end

--> opens the breakdown for a debuff row of the Target Debuff Uptime display.
--> actor is the row's actor table, instance the window it was clicked in.
function _detalhes:OpenDebuffBreakdown(actor, instance)
	if(not actor) then
		return
	end

	--the row is keyed by the bare spell name; the owner shown on it lives in
	--the name complement, so it is not part of the name itself
	local spellName = actor.spellname or actor.nome
	if(not spellName) then
		return
	end

	local combat = (instance and instance.showing) or _detalhes.tabela_vigente
	if(not combat) then
		return
	end

	--the segment only receives the owner table when the fight ends, so a live
	--fight has to be read from the parser directly
	local ownerUptime = combat.debuff_owner_uptime
	if(not ownerUptime and _detalhes.GetDebuffOwnerUptime) then
		ownerUptime = _detalhes:GetDebuffOwnerUptime()
	end

	if(not ownerUptime) then
		return
	end

	local sorted, total, spellIcon = {}, 0
	for casterName, byCaster in pairs(ownerUptime) do
		for spellId, entry in pairs(byCaster) do
			local name = entry.spellname or GetSpellInfo(spellId)
			if(name == spellName and (entry.uptime or 0) >= 1) then
				--a debuff that was up cannot have been applied zero times: a
				--segment recorded before the counter existed carries none
				sorted[#sorted+1] = {casterName, entry.uptime, max(entry.count or 0, 1), entry.segments}
				total = total + entry.uptime

				if(not spellIcon) then
					local _, _, icon = GetSpellInfo(spellId)
					spellIcon = icon
				end
			end
		end
	end

	if(#sorted == 0) then
		--nothing was attributed: a hidden spell nobody was seen casting, or a
		--debuff applied before the pull. Saying so beats an empty window.
		_detalhes:Msg(spellName .. ": nobody could be credited for this debuff.")
		return
	end

	table.sort(sorted, function(t1, t2) return t1[2] > t2[2] end)

	local window = create_window()

	--clicking the same row again closes the window
	if(window:IsShown() and window.shown_spell == spellName) then
		window:Hide()
		return
	end
	window.shown_spell = spellName

	--everything is drawn against the length of the fight, so a bar reads as
	--"this share of the fight" on its own, without comparing rows
	local fight_length = combat:GetCombatTime() or 0

	local iconText = spellIcon and ("|T" .. spellIcon .. ":14:14:0:0:64:64:5:59:5:59|t ") or ""
	window.title:SetText(iconText .. spellName)
	window.subtitle:SetText("when the debuff was up, over the length of the fight")

	--the ruler labels turn the strip into a timeline: pull on the left, end of
	--the fight on the right
	window.ruler.mid_label:SetText(format_time(fight_length / 2))
	window.ruler.end_label:SetText(format_time(fight_length))

	local shown = 0

	--plain text for the report: colour codes and textures would be sent
	--verbatim into the chat frame
	local report_lines = {format("Details!: %s - applied by (fight %s):", spellName, format_time(fight_length))}

	for i = 1, MAX_LINES do
		local line = window.lines[i]
		local data = sorted[i]

		if(data) then
			local casterName, uptime, count, segments = data[1], data[2], data[3], data[4]
			local percent = fight_length > 0 and min(uptime / fight_length * 100, 100) or 0

			report_lines[#report_lines+1] = format("%d. %s: %s (%.1f%%, x%d)", i, casterName, format_time(uptime), percent, count)

			local class = _detalhes:GetClass(casterName)
			local color = class and RAID_CLASS_COLORS[class]
			local r, g, b = 0.6, 0.6, 0.6
			if(color) then
				line.name:SetText(format("|cff%02x%02x%02x%s|r", color.r*255, color.g*255, color.b*255, casterName))
				r, g, b = color.r, color.g, color.b
			else
				line.name:SetText(casterName)
			end

			--laid out like the Warcraft Logs debuff table: uptime, its share of
			--the fight, and how many times it was applied
			line.value:SetText(format("%s  %.1f%%", format_time(uptime), percent))
			line.count:SetText(count)

			--the timeline when it is known, otherwise a single bar holding the
			--same share of the track: a segment list only exists for intervals
			--the pairing actually witnessed
			if(segments and #segments > 0) then
				draw_segments(line, segments, fight_length, r, g, b)
			else
				draw_segments(line, {{0, fight_length * (percent / 100)}}, fight_length, r, g, b)
			end

			line:Show()
			shown = shown + 1
		else
			line:Hide()
		end
	end

	window.report_lines = report_lines

	--the gridlines run from the ruler down across every row, so a bar can be
	--read against the quarter marks without counting pixels
	local track_width = window.ruler:GetWidth()
	local list_height = shown * LINE_HEIGHT
	for i, gridline in ipairs(window.gridlines) do
		gridline:ClearAllPoints()
		gridline:SetPoint("TOP", window.ruler, "BOTTOM", -(track_width / 2) + (track_width * (i / 4)), 0)
		gridline:SetHeight(list_height)
		if(list_height > 0) then
			gridline:Show()
		else
			gridline:Hide()
		end
	end

	for i, edge in ipairs(window.edges) do
		edge:ClearAllPoints()
		edge:SetPoint("TOP", window.ruler, "BOTTOM", i == 1 and -(track_width / 2) or (track_width / 2), 0)
		edge:SetHeight(list_height)
		if(list_height > 0) then
			edge:Show()
		else
			edge:Hide()
		end
	end

	--58 covers the title and subtitle block, 14 the ruler, 42 the report button
	window:SetHeight(58 + 14 + list_height + 42)
	window:Show()
end

function _detalhes:CloseDebuffBreakdown()
	if(frame) then
		frame.shown_spell = nil
		frame:Hide()
	end
end
