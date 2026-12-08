local MINOR_VERSION = tonumber(("$Revision: 78700 $"):match("%d+"))
if MINOR_VERSION > MoonwellThreatMeter.MINOR_VERSION then MoonwellThreatMeter.MINOR_VERSION = MINOR_VERSION end

local L = LibStub("AceLocale-3.0"):GetLocale("MoonwellThreatMeter")
local module_icons = {}
local Threat = LibStub("Threat-2.0")
local math_abs = math.abs
local Media = LibStub("LibSharedMedia-3.0")

local table_sort = _G.table.sort

local sizing = function()
	if MoonwellThreatMeter.activeModule then MoonwellThreatMeter.activeModule:UpdateLayout() end
	MoonwellThreatMeter:ResizeBars()
end

function MoonwellThreatMeter:CreateFrame()
	self.Anchor = CreateFrame("Frame", "MoonwellThreatMeterAnchor", UIParent)
	self.Anchor:SetResizable(true)
	self.Anchor:SetMinResize(90, 120)
	self.Anchor:SetMovable(true)
	self.Anchor:SetPoint("CENTER", UIParent, "CENTER")
	self.Anchor:SetWidth(225)
	self.Anchor:SetHeight(150)
	self.Anchor:SetScript("OnSizeChanged", nil)
	
	------------------------------------------------------------------
	-- Title
	------------------------------------------------------------------
	self.Title = CreateFrame("Frame", "MoonwellThreatMeterTitle", self.Anchor)
	self.Title:SetPoint("TOPLEFT", self.Anchor, "TOPLEFT")
	self.Title:SetPoint("TOPRIGHT", self.Anchor, "TOPRIGHT")
	self.Title:SetHeight(self.Options["Skin.Title.Height"])
	self.Title:EnableMouse(true)
	
	self.TitleText = self.Title:CreateFontString(nil, nil, "GameFontNormal")
	self.TitleText:SetPoint("LEFT", self.Title, "LEFT", 10, 0)
	self.defaultTitle = "MoonwellThreatMeter"
	self:SetTitle()
	-- self:ScheduleRepeatingTimer("SetTitleInternal", 10)
	self.TitleText:SetJustifyH("LEFT")
	self.TitleText:SetTextColor(1,1,1,0.95)

	self.VersionText = self.Title:CreateFontString(nil, nil, "GameFontNormal")
	self.VersionText:SetPoint("TOPRIGHT", self.Title, "TOPRIGHT", -6, -4)
	self.VersionText:SetText("|cffffffffv1.0|r")
	local f, s, p = self.VersionText:GetFont()
	self.VersionText:SetFont(f, 8, p)

	self.OutOfDateText = self.Title:CreateFontString(nil, nil, "GameFontNormal")
	self.OutOfDateText:SetPoint("TOPRIGHT", self.VersionText, "BOTTOMRIGHT", 0, 0)
	self.OutOfDateText:SetText("")
	
	local f, s, p = self.VersionText:GetFont()
	self.OutOfDateText:SetFont(f, 8, p)
	
	self.TitleText:SetPoint("RIGHT", self.VersionText, "LEFT", -5, 0)
	
	self.Title:SetScript("OnMouseDown", function() if not MoonwellThreatMeter.Options["Lock"] then MoonwellThreatMeter.Anchor:StartMoving(); end end)
	self.Title:SetScript("OnMouseUp", function()
		MoonwellThreatMeter.Anchor:StopMovingOrSizing();		
		MoonwellThreatMeter:SetAnchors()
	end)
	MoonwellThreatMeter:InjectFrameOptions("Title", MoonwellThreatMeter.configOptions.args.display.args.title)
	
	------------------------------------------------------------------
	-- BarList
	------------------------------------------------------------------
	-- Bottom footer panel (ModuleList) and its "Configure" wrench button removed.
	-- Kept as a hidden, zero-size frame so the remaining code that still refers to
	-- it (options injection, layout, display) keeps working without a visible strip.
	self.ModuleList = CreateFrame("Frame", "MoonwellThreatMeterModuleButtons", self.Anchor)
	self.ModuleList:SetHeight(1)
	self.ModuleList:SetPoint("BOTTOMLEFT", self.Anchor, "BOTTOMLEFT")
	self.ModuleList:SetPoint("BOTTOMRIGHT", self.Anchor, "BOTTOMRIGHT")
	self.ModuleList:Hide()

	MoonwellThreatMeter:InjectFrameOptions("ModuleList", MoonwellThreatMeter.configOptions.args.display.args.moduleList)
	
	------------------------------------------------------------------
	-- BarList
	------------------------------------------------------------------
	self.BarList = CreateFrame("Frame", "MoonwellThreatMeterBarList", self.Anchor)
	self.BarList:SetResizable(true)
	self.BarList:EnableMouse(true)
	self.BarList:SetPoint("TOPLEFT", self.Title, "BOTTOMLEFT")
	self.BarList:SetPoint("TOPRIGHT", self.Title, "BOTTOMRIGHT")
	self.BarList:SetPoint("BOTTOMLEFT", self.Anchor, "BOTTOMLEFT")
	self.BarList:SetPoint("BOTTOMRIGHT", self.Anchor, "BOTTOMRIGHT")
	self.BarList:SetScript("OnMouseDown", function() if not MoonwellThreatMeter.Options["Lock"] then MoonwellThreatMeter.Anchor:StartMoving(); end end)
	self.BarList:SetScript("OnMouseUp", function()
		MoonwellThreatMeter.Anchor:StopMovingOrSizing();		
		MoonwellThreatMeter:SetAnchors()
	end)
	
	MoonwellThreatMeter:InjectFrameOptions("BarList", MoonwellThreatMeter.configOptions.args.display.args.barList)
	
	MoonwellThreatMeter:InjectFrameOptions("Frames", MoonwellThreatMeter.configOptions.args.display.args.defaults)
	
	------------------------------------------------------------------
	-- Grip
	------------------------------------------------------------------
	local grip = CreateFrame("Button", "MoonwellThreatMeterResizeGrip", self.BarList)
	grip:SetNormalTexture("Interface\\AddOns\\MoonwellTools\\MoonwellThreatMeter\\ResizeGrip")
	grip:SetHighlightTexture("Interface\\AddOns\\MoonwellTools\\MoonwellThreatMeter\\ResizeGrip")
	grip:SetWidth(16)
	grip:SetHeight(16)
	grip:SetScript("OnMouseDown", function()
		if not MoonwellThreatMeter.db.profile.Locked then
			this:GetParent():GetParent().IsMovingOrSizing = true
			MoonwellThreatMeter.Anchor:SetScript("OnSizeChanged", sizing)
			this:GetParent():GetParent():StartSizing()
		end
	end)
	grip:SetScript("OnMouseUp", function()
		MoonwellThreatMeter.Anchor:SetScript("OnSizeChanged", nil)
		this:GetParent():GetParent():StopMovingOrSizing()
		MoonwellThreatMeter:SetAnchors()
		sizing()
		this:GetParent():GetParent().IsMovingOrSizing = nil
	end)
	grip:SetPoint("BOTTOMRIGHT", self.BarList, "BOTTOMRIGHT", 0, 1)
	self.Grip = grip
	self:UpdateVisible()	
	self:UpdateDisplay()
	
	Threat.RegisterCallback(self, "OutOfDateNotice", "SetOutOfDate")
end

function MoonwellThreatMeter:SetAnchors(useDB)
	local t = MoonwellThreatMeter.Options["Skin.Bars.GrowUp"]
	local x, y, w, h

	-- Set the scale, since the scaling affects the position
	self.Anchor:SetScale(MoonwellThreatMeter.Options["Skin.Scale"] / 100.0)

	-- Get position
	if useDB then
		x, y = self.db.profile.PositionX, self.db.profile.PositionY
		if not x and not y then
			MoonwellThreatMeter.Anchor:ClearAllPoints()
			MoonwellThreatMeter.Anchor:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
			if t then
				x, y = self.Anchor:GetLeft(), self.Anchor:GetBottom()
			else
				x, y = self.Anchor:GetLeft(), self.Anchor:GetTop()
			end
		end
	elseif t then
		x, y = self.Anchor:GetLeft(), self.Anchor:GetBottom()
	else
		x, y = self.Anchor:GetLeft(), self.Anchor:GetTop()
	end

	-- Get width/height
	if useDB then
		w = self.db.profile.PositionW or MoonwellThreatMeter.Anchor:GetWidth()
		h = self.db.profile.PositionH or MoonwellThreatMeter.Anchor:GetHeight()
	else
		w, h = MoonwellThreatMeter.Anchor:GetWidth(), MoonwellThreatMeter.Anchor:GetHeight()
	end

	-- Set the anchors and size
	MoonwellThreatMeter.Anchor:ClearAllPoints()
	if t then
		MoonwellThreatMeter.Anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
	else
		MoonwellThreatMeter.Anchor:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	end
	MoonwellThreatMeter.Anchor:SetWidth(w)
	MoonwellThreatMeter.Anchor:SetHeight(h)

	-- Save the data
	self.db.profile.PositionX, self.db.profile.PositionY = x, y
	self.db.profile.PositionW, self.db.profile.PositionH = w, h
end

function MoonwellThreatMeter:SetTitle(t)
	self.currentTitle = t and strlen(t) > 0 and t or self.defaultTitle
	-- self:SetTitleInternal()
	self.TitleText:SetText(self.currentTitle)
end

local lastUsageUpdate = 0
function MoonwellThreatMeter:SetTitleInternal()
	-- self.TitleText:SetText(("%s"):format(self.currentTitle, GetAddOnMemoryUsage("MoonwellThreatMeter")))
	if GetTime() - lastUsageUpdate > 8 then
		UpdateAddOnMemoryUsage()
		lastUsageUpdate = GetTime()
	end
	local a, b = Threat:TableStats()
	self.TitleText:SetText(("%s [%2.1fkb, %2.1fkb, %s/%s t used/alloc]"):format(self.currentTitle, GetAddOnMemoryUsage("MoonwellThreatMeter"), GetAddOnMemoryUsage("Threat-2.0"), a, b))
end

local frames = {"BarList", "Title"}

local bgFrame = {
	tile = true,
	tileSize = 16,
	edgeSize = 16,
	insets = {left = 4, right = 4, top = 4, bottom = 4}
}

function MoonwellThreatMeter:_SetFrameBackdrop(frame, optionPrefix)
	frame:SetAlpha(self.Options["Skin.".. optionPrefix .. ".Opacity"] or self.Options["Skin.Frames.Opacity"])
	
	bgFrame.bgFile = Media:Fetch("background", self.Options["Skin." .. optionPrefix .. ".Background.Texture"] or self.Options["Skin.Frames.Background.Texture"])
	bgFrame.edgeFile = Media:Fetch("border", self.Options["Skin." .. optionPrefix .. ".Border.Texture"] or self.Options["Skin.Frames.Border.Texture"])
	frame:SetBackdrop(bgFrame)
	
	local c = self.Options["Skin." .. optionPrefix .. ".Background.Color"] or self.Options["Skin.Frames.Background.Color"]
	frame:SetBackdropColor(c.r, c.g, c.b, c.a)
	local c = self.Options["Skin." .. optionPrefix .. ".Border.Color"] or self.Options["Skin.Frames.Border.Color"]
	frame:SetBackdropBorderColor(c.r, c.g, c.b, c.a)
end

function MoonwellThreatMeter:UpdateDisplay()
	-- UpdateDisplay() is the SML registration callback. make sure we're set up before attempting to do anything
	if not self.Anchor then return end

	self.Anchor:SetScale(MoonwellThreatMeter.Options["Skin.Scale"] / 100.0)
	
	for _, f in pairs(frames) do
		self:_SetFrameBackdrop(self[f], f)
	end

	local clamp = self.Options["Skin.Clamp"]
	self.BarList:SetClampedToScreen(clamp)
	self.BarList:Show()

	-- Title
	if self.Options["Skin.Title.Hide"] then
		self.Title:Hide()
		self.Title:SetClampedToScreen(false)
	else
		self.Title:SetHeight(self.Options["Skin.Title.Height"])
		self.Title:SetClampedToScreen(clamp)
		if self.Options["Skin.Title.HideVersion"] then
			self.VersionText:Hide()
		else
			self.VersionText:Show()
		end
		local p, s, v = self.TitleText:GetFont()
		self.TitleText:SetFont(Media:Fetch("font", MoonwellThreatMeter.Options["Skin.Title.Font"]), s, v)
		self.Title:Show()
	end
	
	-- footer panel removed: keep it hidden regardless of the skin option
	self.ModuleList:Hide()
	self.ModuleList:SetClampedToScreen(false)

	self:UpdateBarLayouts()
	
	if self.Options["Lock"] then
		self.Grip:Hide()
	else
		self.Grip:Show()
	end
	
	if self.activeModule then self.activeModule:UpdateLayout() end
	self:ResizeBars()
end

function MoonwellThreatMeter:LayoutModuleIcons()
	-- Mode-switch icons and the config wrench are removed and the footer panel is
	-- hidden, so there is nothing to lay out here.
	for k, v in self:IterateModules() do
		v.button = nil
	end
end

function MoonwellThreatMeter:UpdateVisible()
	if self.Options["Standby"] then
		self.Anchor:Hide()
		return
	end
	local inInstance, instanceType = IsInInstance()
	local show
	if (not MoonwellThreatMeter.Options["ShowWith.Resting"] and IsResting()) then
		show = false
	end
	if (not MoonwellThreatMeter.Options["ShowWith.PVP"] and inInstance and (instanceType == "pvp" or instanceType == "arena")) then
		show = false
	end
	if (not MoonwellThreatMeter.Options["ShowWith.Dungeon"] and inInstance and (instanceType == "party" or instanceType == "raid")) then
		show = false
	end
	if show == nil then
		show =	(MoonwellThreatMeter.Options["ShowWith.Pet"] and UnitExists("pet")) or
				(MoonwellThreatMeter.Options["ShowWith.Alone"] and GetNumPartyMembers() + GetNumRaidMembers() == 0 and not UnitExists("pet")) or
				(MoonwellThreatMeter.Options["ShowWith.Party"] and GetNumPartyMembers() > 0) or
				(MoonwellThreatMeter.Options["ShowWith.Raid"] and GetNumRaidMembers() > 0)
	end
	if self.Options["ShowWith.Alone"] then
		Threat:RequestActiveOnSolo(true)
	end
	if show and not MoonwellThreatMeter.Options["HardOff"] then
		self.Anchor:Show()
	else
		self.Anchor:Hide()
	end
end

function MoonwellThreatMeter:SetOutOfDate(callback, minor, revision, sender, incompatible)
	self.OutOfDateText:SetFormattedText("|cffff0000new!|r r|cffffffff%s|r%s", revision, incompatible and " |cffff0000incompatible!|r" or "")
end
