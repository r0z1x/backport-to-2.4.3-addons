setfenv(1, MRT243.env) local GlobalAddonName, ExRT = "MRT", MRT243.addon

local UnitName, GetRaidTargetIndex, SetRaidTargetIcon = UnitName, GetRaidTargetIndex, SetRaidTargetIcon

local VMRT = nil

if ExRT.isMN then
	return
end

local module = ExRT:New("Marks",ExRT.L.Marks)
local ELib,L = ExRT.lib,ExRT.L

function module.main:ADDON_LOADED()
	VMRT = _G.VMRT
	VMRT.Marks = VMRT.Marks or {}
	VMRT.Marks.list = VMRT.Marks.list or {}
end

function module:Enable()
	module:RegisterTimer()
	module.Enabled = true
end
function module:Disable()
	module:UnregisterTimer()
	module.Enabled = nil
end

do
	local tmr = 0
	function module:timer(elapsed)
		tmr = tmr + elapsed
		if tmr > .5 then
			tmr = 0
			for i=1,8 do
				local name = VMRT.Marks.list[i]
				if name and name:find("[, ]") then
					for subname in name:gmatch("[^, ]+") do
						if UnitName(subname) then
							if GetRaidTargetIndex(subname)~=i then
								SetRaidTargetIcon(subname, i)
							end
							break
						end
					end
				elseif name and UnitName(name) and GetRaidTargetIndex(name)~=i then
					SetRaidTargetIcon(name, i)
				end
			end
		end
	end
end

function module:SetName(markNum,name)
	if name == "" then
		name = nil
	end
	VMRT.Marks.list[markNum] = name
end

function module:GetName(markNum)
	return VMRT.Marks.list[markNum]
end

function module:ClearNames()
	for i=1,8 do
		VMRT.Marks.list[i] = nil
	end
end


function module.options:Load()
	self:CreateTilte()

	local function MarksEditBoxTextChanged(self,isUser)
		if not isUser then
			return
		end
		local i = self._i
		local name = self:GetText()
		if name == "" then
			name = nil
		end
		VMRT.Marks.list[i] = name
	end

	-- The list of the group under the box in focus, as in RaidSwap: a click puts the name, typing filters the list.
	-- A box holds several names (the first of them in the group gets the mark): a click with Shift adds one more,
	-- and after typing only the unfinished name is replaced
	local PICK_ROWS, PICK_W, PICK_H = 10, 118, 16
	local picker = CreateFrame("Frame",nil,self)
	picker:Hide()
	picker:SetFrameStrata("FULLSCREEN_DIALOG")
	picker:EnableMouse(true)
	picker:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",tile = true,tileSize = 16,edgeSize = 12,insets = {left = 3,right = 3,top = 3,bottom = 3}})
	picker:SetBackdropColor(0.05,0.05,0.05,1)
	picker.buttons = {}
	local CLEAR = GetLocale() == "ruRU" and "Очистить" or "Clear"

	local function SaveBox(box)
		local name = box:GetText()
		if name == "" then
			name = nil
		end
		VMRT.Marks.list[box._i] = name
	end
	-- the text before the name being typed and that name
	local function LastName(text)
		local head, tail = text:match("^(.*[, ])([^, ]*)$")
		if not head then
			return "", text
		end
		return head, tail
	end
	local function PickerClick(self)
		local box = picker.box
		if not box then
			return
		end
		local text = box:GetText()
		if self.name == "" then
			text = ""
		elseif text ~= picker.openText then
			text = LastName(text)..self.name
		elseif IsShiftKeyDown() and text ~= "" then
			text = text..", "..self.name
		else
			text = self.name
		end
		box:SetText(text)
		SaveBox(box)
		box:ClearFocus()
	end
	local function PickerButton(i)
		local b = picker.buttons[i]
		if b then
			return b
		end
		b = CreateFrame("Button",nil,picker)
		b:SetWidth(PICK_W)
		b:SetHeight(PICK_H)
		b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
		b.label = b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
		b.label:SetPoint("LEFT",4,0)
		b.label:SetJustifyH("LEFT")
		b:SetPoint("TOPLEFT",picker,"TOPLEFT",6 + floor((i - 1) / PICK_ROWS) * PICK_W,-6 - ((i - 1) % PICK_ROWS) * PICK_H)
		b:SetScript("OnClick",PickerClick)
		picker.buttons[i] = b
		return b
	end
	local function FillPicker()
		local box = picker.box
		local text = box:GetText()
		local filter
		if text ~= picker.openText then
			local _, typed = LastName(text)
			if typed ~= "" then
				filter = typed
			end
		end

		local list = {}
		local function Add(name,group,class)
			if name and (not filter or strlower(name):find(strlower(filter),1,true) == 1 or name:find(filter,1,true)) then
				list[#list + 1] = {name = name,group = group,class = class}
			end
		end
		local raid = GetNumRaidMembers()
		if raid > 0 then
			for i=1,raid do
				local name, _, group, _, _, class = GetRaidRosterInfo(i)
				Add(name,group,class)
			end
		else
			Add(UnitName("player"),1,select(2,UnitClass("player")))
			for i=1,GetNumPartyMembers() do
				Add(UnitName("party"..i),1,select(2,UnitClass("party"..i)))
			end
		end
		sort(list,function(x,y)
			if x.group ~= y.group then
				return x.group < y.group
			end
			return x.name < y.name
		end)
		if not filter and text ~= "" then
			list[#list + 1] = {name = ""}
		end

		for i,p in ipairs(list) do
			local b = PickerButton(i)
			b.name = p.name
			if p.name == "" then
				b.label:SetText("|cff999999"..CLEAR.."|r")
			else
				local c = RAID_CLASS_COLORS[p.class] or {r = 1,g = 1,b = 1}
				b.label:SetText(format("|cff999999%d|r |cff%02x%02x%02x%s|r",p.group,c.r * 255,c.g * 255,c.b * 255,p.name))
			end
			b:Show()
		end
		for i=#list + 1,#picker.buttons do
			picker.buttons[i]:Hide()
		end
		if #list == 0 then
			picker:Hide()
			return
		end
		picker:SetWidth(12 + ceil(#list / PICK_ROWS) * PICK_W)
		picker:SetHeight(12 + min(#list,PICK_ROWS) * PICK_H)
		picker:Show()
	end
	local function OpenPicker(box)
		picker.box, picker.openText = box, box:GetText()
		picker:ClearAllPoints()
		picker:SetPoint("TOPLEFT",box,"BOTTOMLEFT",0,-2)
		FillPicker()
	end
	local function ClosePicker(box)
		if picker.box == box then
			picker.box = nil
			picker:Hide()
		end
	end
	local function BoxEnter(box)
		box:ClearFocus()
	end

	self.namesEditBox = {}
	for i=1,8 do
		self.namesEditBox[i] = ELib:Edit(self):Size(600,20):Point(45,-65-(i-1)*24):Text(VMRT.Marks.list[i]):OnChange(function(box,isUser)
			MarksEditBoxTextChanged(box,isUser)
			if isUser and picker.box == box then
				FillPicker()
			end
		end):OnFocus(OpenPicker,ClosePicker):Tooltip(L.MarksMultiplyNames)
		self.namesEditBox[i]:SetScript("OnEnterPressed",BoxEnter)
		self.namesEditBox[i]._i = i
		self.namesEditBox[i].icon = ELib:Icon(self.namesEditBox[i],"Interface\\TargetingFrame\\UI-RaidTargetingIcon_"..i,22):Point("RIGHT",self.namesEditBox[i],"LEFT",-5,0)
	end

	self.showButton = ELib:Button(self,L.Enable):Size(632,20):Point("TOP",0,-35):Tooltip(L.MarksTooltip):OnClick(function (self)
		if not module.Enabled then
			self:SetText(L.MarksDisable)
			module:Enable()
		else
			self:SetText(L.Enable)
			module:Disable()
		end
	end)
	if module.Enabled then
		self.showButton:SetText(L.MarksDisable)
	end
	self.showButton:SetScript("OnShow",function (self)
		if module.Enabled then
			self:SetText(L.MarksDisable)
		else
			self:SetText(L.Enable)
		end
	end)
	
	self.clearButton = ELib:Button(self,L.MarksClear):Size(632,20):Point("TOP",0,-265):OnClick(function ()
		module:ClearNames()
		for i=1,8 do
			self.namesEditBox[i]:SetText("")
		end
	end)
end