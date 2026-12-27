local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Report = {}
NS.Report = Report

local tinsert, tsort, tconcat = table.insert, table.sort, table.concat

-------------------------------------------------------------------------------
-- name / icon helpers (mirror HistoryLog conventions)
-------------------------------------------------------------------------------

local ICON_SZ = 14

local CLASS_ICON_PATH = {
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
	PET         = "Interface\\Icons\\Ability_Hunter_Pet_Bear",
}

local CLASS_ABBR = {
	WARRIOR = "War", ROGUE = "Rog", PRIEST = "Pri", DRUID = "Dru",
	PALADIN = "Pal", HUNTER = "Hun", MAGE = "Mag", WARLOCK = "Wlk",
	SHAMAN = "Sha", DEATHKNIGHT = "DK", PET = "Pet",
}

local COL = {
	header = "|cffffd200",
	sub    = "|cff888888",
	warn   = "|cffff6060",
	ok     = "|cff60c060",
	tenmin = "|cff66bbff",
	white  = "|cffffffff",
}

local SALV = PallyPower.isWrath and nil or 4

local function shortName(full)
	if not full then return "?" end
	return full:match("^([^%-]+)") or full
end

local function bName(id)
	id = tonumber(id)
	return id and (NS.Rules.BlessingNames[id] or tostring(id)) or "?"
end

local function bShort(id)
	id = tonumber(id)
	return id and (NS.Rules.BlessingShort[id] or tostring(id)) or "?"
end

local function classToken(classID)
	return PallyPower.ClassID[classID]
end

local function classDisplay(classID)
	local cls = classToken(classID)
	if cls == "PET" then return "Pets" end
	return cls and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls] or cls)
		or ("c" .. tostring(classID))
end

local function classAbbr(classID)
	local cls = classToken(classID)
	return (cls and CLASS_ABBR[cls]) or classDisplay(classID)
end

local function cIcon(classID)
	local cls = classToken(classID)
	local path = cls and CLASS_ICON_PATH[cls]
	if path then return ("|T%s:%d|t"):format(path, ICON_SZ) end
	return ""
end

-- normal=true picks PallyPower's 10-min (seal-style) icon; otherwise the greater
-- icon. The two icon sets are visually distinct, so callers differentiate a
-- greater vs a 10-min normal blessing purely by which table we pull from.
local function bIcon(id, normal)
	id = tonumber(id) or 0
	if id <= 0 then return "" end
	local tbl = normal and PallyPower.NormalBlessingIcons or PallyPower.BlessingIcons
	local path = tbl and tbl[id]
	if path and path ~= "" then return ("|T%s:%d|t"):format(path, ICON_SZ) end
	return bShort(id)
end

local function classColor(cls)
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	if c then return ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) end
	return COL.white
end

-------------------------------------------------------------------------------
-- data: read PallyPower's assignment tables into a report model
-------------------------------------------------------------------------------

local function unitIsTank(guid, raidIndex, class)
	local spec, src, role = NS.Registry:Resolve(guid)
	if role == "TANK" then return true end
	if role == "DPS" then return false end
	if raidIndex then
		local r = select(10, GetRaidRosterInfo(raidIndex))
		if r == "MAINTANK" then return true end
		if r == "MAINASSIST" and NS.opts.mainAssistIsTank then return true end
	end
	return NS.Rules:SpecCountsAsTank(class, spec, src)
end

local function normalFor(palName, classID, recName)
	local n = PallyPower_NormalAssignments[palName]
	n = n and n[classID]
	if not n then return nil end
	return n[recName] or n[shortName(recName)]
end

function Report:Compute()
	local data = {
		paladins = {},
		recipients = {},
		warnings = {unbuffed = {}, emptyCols = {}, dupes = {}, waste = {}},
		palCount = 0, memberCount = 0,
	}

	-- Build group units first (needed for paladin filtering AND recipients)
	local units = {}
	if IsInRaid() then
		for i = 1, 40 do units[#units + 1] = {unit = "raid" .. i, raidIndex = i} end
	else
		units[#units + 1] = {unit = "player"}
		for i = 1, 4 do units[#units + 1] = {unit = "party" .. i} end
	end

	-- Build current-group name set (both full and short forms, since AllPallys
	-- keys may be short-name via PallyPower:RemoveRealmName on cross-realm)
	local inGroup = {}
	for _, u in ipairs(units) do
		if UnitExists(u.unit) and UnitIsPlayer(u.unit) then
			local name = GetUnitName(u.unit, true)
			if name then
				inGroup[name] = true
				inGroup[shortName(name)] = true
			end
		end
	end

	-- 1) paladins: only those actually in the current group
	local palNames = {}
	for name in pairs(AllPallys) do
		if inGroup[name] then palNames[#palNames + 1] = name end
	end
	tsort(palNames)
	for _, name in ipairs(palNames) do
		local entry = {name = name, greaters = {}, normals = {}}
		local g = PallyPower_Assignments[name]
		if g then
			for cid = 1, PALLYPOWER_MAXCLASSES do
				if g[cid] and g[cid] > 0 then entry.greaters[cid] = g[cid] end
			end
		end
		local n = PallyPower_NormalAssignments[name]
		if n then
			for cid, targets in pairs(n) do
				for target, bid in pairs(targets) do
					if bid and bid > 0 then
						entry.normals[#entry.normals + 1] = {cid = cid, target = target, bid = bid}
					end
				end
			end
			tsort(entry.normals, function(a, b)
				if a.cid ~= b.cid then return a.cid < b.cid end
				return a.target < b.target
			end)
		end
		data.paladins[#data.paladins + 1] = entry
	end
	data.palCount = #data.paladins

	-- 2) recipients
	local classHasMember = {}
	for _, u in ipairs(units) do
		local unit = u.unit
		if UnitExists(unit) and UnitIsPlayer(unit) then
			local class = select(2, UnitClass(unit))
			local classID = class and PallyPower.ClassToID[class]
			local guid = UnitGUID(unit)
			if classID and classID > 0 and guid then
				local name = GetUnitName(unit, true)
				local spec, src, role = NS.Registry:Resolve(guid)
				local rec = {
					name = name, class = class, classID = classID,
					spec = spec, src = src, role = role,
					isTank = unitIsTank(guid, u.raidIndex, class), buffs = {},
				}
				classHasMember[classID] = true

				for _, pal in ipairs(data.paladins) do
					local nb = normalFor(pal.name, classID, name)
					if nb and nb > 0 then
						rec.buffs[#rec.buffs + 1] = {bid = nb, from = pal.name, normal = true}
					else
						local gb = pal.greaters[classID]
						if gb and gb > 0 then
							rec.buffs[#rec.buffs + 1] = {bid = gb, from = pal.name, normal = false}
						end
					end
				end

				data.recipients[#data.recipients + 1] = rec
				data.memberCount = data.memberCount + 1
			end
		end
	end

	tsort(data.recipients, function(a, b)
		if a.isTank ~= b.isTank then return a.isTank end
		if a.classID ~= b.classID then return a.classID < b.classID end
		return (a.name or "") < (b.name or "")
	end)

	-- 3) warnings
	for _, rec in ipairs(data.recipients) do
		if #rec.buffs == 0 then
			data.warnings.unbuffed[#data.warnings.unbuffed + 1] = rec
		else
			local seen = {}
			for _, b in ipairs(rec.buffs) do seen[b.bid] = (seen[b.bid] or 0) + 1 end
			for bid, count in pairs(seen) do
				if count > 1 then
					data.warnings.dupes[#data.warnings.dupes + 1] = {rec = rec, bid = bid, count = count}
				end
			end
			local wish = NS.Rules:WishlistForMember(rec)
			local wishSet = {}
			for _, b in ipairs(wish) do wishSet[b] = true end
			for _, b in ipairs(rec.buffs) do
				if not wishSet[b.bid] then
					data.warnings.waste[#data.warnings.waste + 1] =
						{rec = rec, bid = b.bid, from = b.from}
				end
			end
		end
	end

	local emptyCols = {}
	for cid in pairs(classHasMember) do
		local any = false
		for _, pal in ipairs(data.paladins) do
			if pal.greaters[cid] then any = true; break end
		end
		if not any then emptyCols[#emptyCols + 1] = cid end
	end
	tsort(emptyCols)
	data.warnings.emptyCols = emptyCols

	return data
end

-------------------------------------------------------------------------------
-- rendered line list
-------------------------------------------------------------------------------

function Report:BuildLines(data)
	local out = {}
	local function add(s) out[#out + 1] = s or "" end

	add(COL.header .. "Who gets what|r  " .. COL.sub ..
		("(%d player%s, %d paladin%s)|r"):format(
			data.memberCount, data.memberCount == 1 and "" or "s",
			data.palCount, data.palCount == 1 and "" or "s"))

	if data.memberCount == 0 then
		add("  " .. COL.sub .. "Not in a group.|r")
		return out
	end
	if data.palCount == 0 then
		add("  " .. COL.warn .. "No paladins detected -- nothing is being assigned.|r")
		return out
	end

	for _, rec in ipairs(data.recipients) do
		local tag = rec.isTank and (COL.warn .. "[T]|r ") or ""
		local specStr = rec.spec and (NS.Rules.SpecNames[rec.spec] or rec.spec)
		local who = cIcon(rec.classID) .. " " .. tag ..
			classColor(rec.class) .. shortName(rec.name) .. "|r"
		if specStr then who = who .. " " .. COL.sub .. "(" .. specStr .. ")|r" end

		if #rec.buffs == 0 then
			add("  " .. who .. "  " .. COL.warn .. "NO BLESSING|r")
		else
			local parts = {}
			for _, b in ipairs(rec.buffs) do
				-- greater vs normal is shown by the icon alone (see bIcon)
				parts[#parts + 1] = bIcon(b.bid, b.normal) ..
					" " .. COL.sub .. "(" .. shortName(b.from) .. ")|r"
			end
			add("  " .. who .. "   " .. tconcat(parts, "  "))
		end
	end

	add("")
	add(COL.header .. "By paladin|r")
	for _, pal in ipairs(data.paladins) do
		add("  " .. COL.white .. shortName(pal.name) .. "|r")

		local byBless, order = {}, {}
		for cid = 1, PALLYPOWER_MAXCLASSES do
			local bid = pal.greaters[cid]
			if bid then
				if not byBless[bid] then byBless[bid] = {}; order[#order + 1] = bid end
				tinsert(byBless[bid], cid)
			end
		end
		if #order > 0 then
			-- one line per greater blessing: icon, name, then the class icons it
			-- covers. bIcon defaults to the greater texture (correct level here).
			for _, bid in ipairs(order) do
				local icons = {}
				for _, cid in ipairs(byBless[bid]) do icons[#icons + 1] = cIcon(cid) end
				add("    " .. bIcon(bid) .. " " .. bName(bid) ..
					"  " .. tconcat(icons, " "))
			end
		else
			add("    " .. COL.sub .. "no greater blessings|r")
		end

		if #pal.normals > 0 then
			local nsegs = {}
			for _, nrm in ipairs(pal.normals) do
				nsegs[#nsegs + 1] = bIcon(nrm.bid, true) .. " " .. bName(nrm.bid) ..
					COL.sub .. " > " .. shortName(nrm.target) .. "|r"
			end
			add("    " .. COL.tenmin .. "10m:|r " .. tconcat(nsegs, "    "))
		end
	end

	local w = data.warnings
	local hasWarn = #w.unbuffed > 0 or #w.emptyCols > 0 or #w.dupes > 0 or #w.waste > 0
	add("")
	if not hasWarn then
		add(COL.ok .. "No problems detected.|r")
		return out
	end

	add(COL.warn .. "Warnings|r")
	if #w.emptyCols > 0 then
		local names = {}
		for _, cid in ipairs(w.emptyCols) do names[#names + 1] = classDisplay(cid) end
		add("  " .. COL.warn .. "No paladin assigned:|r " .. tconcat(names, ", "))
	end
	if #w.unbuffed > 0 then
		local names = {}
		for _, rec in ipairs(w.unbuffed) do names[#names + 1] = shortName(rec.name) end
		add("  " .. COL.warn .. "Unbuffed:|r " .. tconcat(names, ", "))
	end
	for _, d in ipairs(w.dupes) do
		add("  " .. COL.warn .. "Duplicate:|r " .. shortName(d.rec.name) ..
			" gets " .. bName(d.bid) .. " x" .. d.count)
	end
	for _, d in ipairs(w.waste) do
		local reason = (SALV and d.bid == SALV and d.rec.isTank) and "Salv on tank" or "off-priority"
		add("  " .. COL.warn .. "Waste:|r " .. shortName(d.rec.name) .. " has " ..
			bName(d.bid) .. " " .. COL.sub .. "(" .. reason .. ", " .. shortName(d.from) .. ")|r")
	end

	return out
end

-------------------------------------------------------------------------------
-- content (lives inside InfoPanel "blessings" tab)
-------------------------------------------------------------------------------

local contentFS, scroll, announceBtn
local TEXT_W = 320

local function chatTarget()
	-- 2.4.3: no "INSTANCE_CHAT" chat type and no instance groups on this client
	if IsInRaid() then
		return "RAID"
	elseif IsInGroup() then
		return "PARTY"
	end
	return nil
end

local function announceLabel()
	if PallyPower.opt and PallyPower.opt.ReportChannel and PallyPower.opt.ReportChannel > 0 then
		return "Announce to channel"
	end
	local t = chatTarget()
	if t == "RAID" or t == "INSTANCE_CHAT" then return "Announce to raid" end
	if t == "PARTY" then return "Announce to party" end
	return "Announce"
end

local function createContent(parent)
	if not parent then return end

	announceBtn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
	announceBtn:SetSize(140, 20)
	announceBtn:SetPoint("TOPLEFT", 2, -2)
	announceBtn:SetText(announceLabel())
	announceBtn:SetNormalFontObject("GameFontNormalSmall")
	announceBtn:SetHighlightFontObject("GameFontHighlightSmall")
	announceBtn:SetScript("OnClick", function() Report:Announce() end)

	local refreshBtn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
	refreshBtn:SetSize(70, 20)
	refreshBtn:SetPoint("LEFT", announceBtn, "RIGHT", 6, 0)
	refreshBtn:SetText("Refresh")
	refreshBtn:SetNormalFontObject("GameFontNormalSmall")
	refreshBtn:SetHighlightFontObject("GameFontHighlightSmall")
	refreshBtn:SetScript("OnClick", function() Report:Render() end)

	-- toggle for the on-grid 10-min override badges (OverrideBadges module).
	-- Stored on NS.db.showGridOverrides; nil == on (default).
	local gridCB = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	gridCB:SetSize(20, 20)
	gridCB:SetPoint("TOPLEFT", 2, -26)
	gridCB:SetChecked(not (NS.db and NS.db.showGridOverrides == false))
	local gridLbl = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	gridLbl:SetPoint("LEFT", gridCB, "RIGHT", 2, 0)
	gridLbl:SetText("Show 10min buffs on grid")
	-- Extend the checkbox's clickable/hover area rightward over the label (negative
	-- right inset grows the hit rect) so clicking the text toggles it too. 2px gap
	-- to the label + its string width + a little padding.
	gridCB:SetHitRectInsets(0, -(gridLbl:GetStringWidth() + 6), 0, 0)
	gridCB:SetScript("OnClick", function(self)
		if NS.db then NS.db.showGridOverrides = self:GetChecked() and true or false end
		NS.OverrideBadges:Refresh()
	end)
	gridCB:SetScript("OnEnter", function(self)
		if PallyPower.opt and not PallyPower.opt.ShowTooltips then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Show 10-min buffs on grid", 1, 1, 1)
		GameTooltip:AddLine("Draws each paladin's 10-min override targets in their row of the assignment grid.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	gridCB:SetScript("OnLeave", function() GameTooltip:Hide() end)

	scroll = CreateFrame("ScrollFrame", "PallyPowerSmartReportScroll", parent,
		"UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 2, -48)
	scroll:SetPoint("BOTTOMRIGHT", -24, 2)

	local contentFrame = CreateFrame("Frame", nil, scroll)
	contentFrame:SetSize(TEXT_W, 1)
	scroll:SetScrollChild(contentFrame)

	contentFS = contentFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	contentFS:SetPoint("TOPLEFT", 0, 0)
	contentFS:SetWidth(TEXT_W)
	contentFS:SetJustifyH("LEFT")
	contentFS:SetJustifyV("TOP")
	contentFS:SetSpacing(2)
end

function Report:Render()
	if not contentFS then return end
	if announceBtn then announceBtn:SetText(announceLabel()) end
	local data = self:Compute()
	local text = tconcat(self:BuildLines(data), "\n")
	contentFS:SetText(text)
	local h = contentFS:GetStringHeight() + 8
	contentFS:GetParent():SetHeight(h)
	if scroll then
		scroll:UpdateScrollChildRect()
		scroll:SetVerticalScroll(0)
	end
end

function Report:Show()
	NS.InfoPanel:ShowTab("blessings")
	self:Render()
end

function Report:Toggle()
	if NS.InfoPanel:IsShown() and NS.InfoPanel:GetActiveTab() == "blessings" then
		NS.InfoPanel:Toggle()
	else
		self:Show()
	end
end

function Report:IsShown()
	return NS.InfoPanel:IsShown() and NS.InfoPanel:GetActiveTab() == "blessings"
end

function Report:OnPPHide() end
function Report:Create() end

-------------------------------------------------------------------------------
-- concise chat broadcast
-------------------------------------------------------------------------------

local function clip(line)
	if #line > 255 then return line:sub(1, 252) .. "..." end
	return line
end

function Report:Announce()
	local data = self:Compute()
	if data.memberCount == 0 then
		NS.Print("Not in a group.")
		return
	end
	if data.palCount == 0 then
		NS.Print("No paladins to report on.")
		return
	end

	local channel, chanNum = chatTarget(), nil
	if PallyPower.opt and PallyPower.opt.ReportChannel and PallyPower.opt.ReportChannel > 0 then
		channel, chanNum = "CHANNEL", PallyPower.opt.ReportChannel
	end
	if not channel then
		NS.Print("Not in a group to announce to.")
		return
	end

	local function send(line) SendChatMessage(clip(line), channel, nil, chanNum) end

	send("--- Blessing assignments ---")
	for _, pal in ipairs(data.paladins) do
		local byBless, order = {}, {}
		for cid = 1, PALLYPOWER_MAXCLASSES do
			local bid = pal.greaters[cid]
			if bid then
				if not byBless[bid] then byBless[bid] = {}; order[#order + 1] = bid end
				tinsert(byBless[bid], classAbbr(cid))
			end
		end
		local segs = {}
		for _, bid in ipairs(order) do
			segs[#segs + 1] = bName(bid) .. ">" .. tconcat(byBless[bid], "/")
		end
		if #pal.normals > 0 then
			local nsegs = {}
			for _, nrm in ipairs(pal.normals) do
				nsegs[#nsegs + 1] = bName(nrm.bid) .. ">" .. shortName(nrm.target)
			end
			segs[#segs + 1] = "10m: " .. tconcat(nsegs, ", ")
		end
		send(shortName(pal.name) .. ": " .. (#segs > 0 and tconcat(segs, "; ") or "nothing"))
	end

	if #data.warnings.unbuffed > 0 then
		local names = {}
		for _, rec in ipairs(data.warnings.unbuffed) do names[#names + 1] = shortName(rec.name) end
		send("Unbuffed: " .. tconcat(names, ", "))
	end
	send("--- End of assignments ---")

	NS.History:Log("|cffd7a64bBlessing report|r announced to " ..
		(chanNum and ("channel " .. chanNum) or channel:lower()))
end

-------------------------------------------------------------------------------
-- hook PallyPower's Report button + init
-------------------------------------------------------------------------------

local function vanillaReport()
	if PallyPower.opt and PallyPower.opt.ReportChannel and PallyPower.opt.ReportChannel > 0 then
		PallyPower:Report("CHANNEL", PallyPower.opt.ReportChannel)
	else
		PallyPower:Report()
	end
end

local function fixReportAnchor()
	local report = _G["PallyPowerBlessingsFrameReport"]
	local options = _G["PallyPowerBlessingsFrameOptions"]
	if not report or not options then return end
	if PallyPower:CheckLeader(PallyPower.player) then return end
	report:ClearAllPoints()
	report:SetPoint("BOTTOMRIGHT", options, "BOTTOMLEFT", -7, 0)
end

function Report:Init()
	local parent = NS.InfoPanel:AddTab("blessings", "Blessings", function()
		Report:Render()
	end)
	createContent(parent)

	if PallyPower.UpdateLayout then
		hooksecurefunc(PallyPower, "UpdateLayout", fixReportAnchor)
	end
	fixReportAnchor()

	local btn = _G["PallyPowerBlessingsFrameReport"]
	if not btn then return end

	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "RightButton" then
			vanillaReport()
			return
		end
		if IsShiftKeyDown() then
			Report:Announce()
		else
			Report:Toggle()
		end
	end)

	btn:HookScript("OnEnter", function(self)
		if PallyPower.opt and not PallyPower.opt.ShowTooltips then return end
		if not GameTooltip:IsOwned(self) then
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:SetText(_G.PALLYPOWER_REPORT_DESC or "Blessings Report")
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("SmartAssign:", 0.84, 0.65, 0.29)
		GameTooltip:AddLine("Left-click: detailed report window", 0.5, 0.8, 0.5)
		GameTooltip:AddLine("Shift-click: " .. announceLabel():lower(), 0.5, 0.8, 0.5)
		GameTooltip:AddLine("Right-click: original PallyPower report", 0.5, 0.8, 0.5)
		GameTooltip:Show()
	end)
end
