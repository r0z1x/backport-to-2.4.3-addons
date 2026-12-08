if (not ShadowsightTimer) then return end

local SST = ShadowsightTimer
local L = SST.L
local math_floor = floor
local str_format = format

local function CreateTimerFrame()
	local f = CreateFrame("frame",nil,UIParent)
	f:Hide()

	local backdrop = {
		bgFile = "Interface/Tooltips/UI-Tooltip-Background",
		edgeFile = "",
		tile = true, tileSize = 16, edgeSize = 10,
		insets = {left = 0, right = 0, top = 0, bottom = 0}
	}

	f:SetBackdrop(backdrop)
	f:SetBackdropColor(0,0,0,0.8)
	f:SetHeight(17)

	f:SetMovable(true)
	f:EnableMouse(true)

	local t = f:CreateTexture(nil,"OVERLAY")
	t:SetWidth(16)
	t:SetHeight(16)
	t:SetTexture("Interface\\Icons\\Spell_Shadow_EvilEye")
	t:SetTexCoord(0.125,0.875,0.125,0.875)
	t:SetPoint("TOPLEFT",0,-1)

	local fs = f:CreateFontString(nil,"OVERLAY","GameFontNormal")
	fs:SetPoint("TOPLEFT",20,-3)
	fs:SetJustifyH("LEFT")

	f.fs = fs
	return f
end

local Timer = CreateTimerFrame()
SST.timer = Timer

Timer:SetScript("OnMouseDown",function(self) self:StartMoving() end)
Timer:SetScript("OnMouseUp",function(self)
	self:StopMovingOrSizing()
	_,_,self.db.relPoint,self.db.x,self.db.y = self:GetPoint()
end)

-- green while far, through yellow to red as the eye comes
local function ColorCode(current,max)
	local r,g
	if current/max < 0.5 then
		r,g = 1,2*current/max
	elseif current/max < 1 then
		r,g = 2-(2*current/max),1
	else
		r,g = 0,1
	end
	return str_format("|cFF%02X%02X00", math_floor(r*255), math_floor(g*255))
end

local noDecimal,withDecimal = "%.2d","%.1f"
local function TimeText(db, seconds)
	if db.blizzardStyle then
		return SecondsToTime(seconds)
	end
	local min = math_floor(seconds/60)
	local sec = seconds%60
	local secString
	if db.showTenths then
		secString = (((sec < 10) and "0") or "")..str_format(withDecimal,sec)
	else
		secString = str_format(noDecimal,sec)
	end
	return str_format(noDecimal,min)..":"..secString
end

function Timer:SetLines(lines)
	self.fs:SetText(table.concat(lines, "\n"))
	local width = self.fs:GetStringWidth() + 30
	if width < 90 then width = 90 end
	self:SetWidth(width)
	self:SetHeight(self.fs:GetHeight() + 6)
end

function Timer:Render()
	local now = GetTime()
	local lines = {}
	for i, eye in ipairs(SST.eyes) do
		local left = eye.readyAt - now
		local text
		if left > 0 then
			local max = eye.first and (SST.is1v1 and 30 or 90) or SST.respawn
			text = ColorCode(left, max)..TimeText(self.db, left).."|r"
		else
			text = "|cFF00FF00"..L["READY"].."|r"
		end
		tinsert(lines, str_format(L["EYE"], i)..": "..text)
	end
	for key, holder in pairs(SST.holders) do
		local left = holder.expires - now
		if left > 0 then
			tinsert(lines, (holder.hostile and "|cFFFF4040" or "|cFF40FF40")..holder.name.."|r "..str_format("%d", left + 0.99))
		else
			SST.holders[key] = nil
		end
	end
	self:SetLines(lines)
end

-- before the gates: the eyes are still to be counted
function Timer:ShowWaiting()
	if SST.running then return end
	local spawn = (SST:GetBracket() == 1) and 30 or 90
	local lines = {}
	for i = 1, 2 do
		tinsert(lines, str_format(L["EYE"], i)..": "..TimeText(self.db, spawn))
	end
	self:SetLines(lines)
	self:Show()
end

function Timer:StopAndReset()
	self:Hide()
	self:SetScript("OnUpdate",nil)
end

function Timer:Start()
	self:Show()
	self.elapsed = 0
	self:SetScript("OnUpdate",function(self,elapsed)
		self.elapsed = self.elapsed + elapsed
		if self.elapsed < 0.05 then return end
		self.elapsed = 0
		SST:SendWarnings(GetTime())
		self:Render()
	end)
end
