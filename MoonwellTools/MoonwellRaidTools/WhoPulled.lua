setfenv(1, MRT243.env) local GlobalAddonName, ExRT = "MRT", MRT243.addon

local VMRT = nil

if ExRT.isMN then
	return
end

local module = ExRT:New("WhoPulled",ExRT.L.WhoPulled)
local ELib,L = ExRT.lib,ExRT.L

local UnitAffectingCombat, string_find = UnitAffectingCombat, string.find

module.db.lastPull = nil
module.db.lastBossName = nil
module.db.whoPulled = nil
module.db.isPet = nil

local RU = ExRT.locale == "ruRU"
local KIND = {
	P = RU and "питомец" or "pet",
	T = RU and "тотем" or "totem",
	G = RU and "призванное существо" or "summon",
}
-- "Name" or "Name (totem: Searing Totem)": the player answers for what he has called
local function PullLine(who,class,kind,pet)
	local text = "|c"..ExRT.F.classColor(class)..who.."|r"
	if pet then
		text = text.." ("..(KIND[kind or "P"] or KIND.G)..": "..pet..")"
	end
	return text
end
function module:PullText()
	local who = module.db.whoPulled
	if not who then
		return
	end
	local _,class = UnitClass(who)
	return PullLine(who,class,module.db.kind,module.db.isPet)
end

local HISTORY_MAX = 200
-- { time, boss, player, class, kind, pet or totem }; a wipe and the next try are two lines
local function SaveHistory()
	local history = VMRT.WhoPulled.history or {}
	VMRT.WhoPulled.history = history
	local _,class = UnitClass(module.db.whoPulled)
	tinsert(history,1,{module.db.lastPull,module.db.lastBossName,module.db.whoPulled,class,module.db.kind,module.db.isPet})
	history[HISTORY_MAX + 1] = nil
end
function module:HistoryLines()
	local lines = {}
	local day
	for _,pull in ipairs(VMRT.WhoPulled.history or {}) do
		local now = date("%d.%m.%Y",pull[1])
		if now ~= day then
			day = now
			-- how many pulls each player has for the day
			local count,order = {},{}
			for _,other in ipairs(VMRT.WhoPulled.history) do
				if date("%d.%m.%Y",other[1]) == day then
					if not count[ other[3] ] then
						count[ other[3] ] = 0
						order[#order + 1] = other
					end
					count[ other[3] ] = count[ other[3] ] + 1
				end
			end
			sort(order,function(a,b)
				if count[ a[3] ] == count[ b[3] ] then
					return a[3] < b[3]
				end
				return count[ a[3] ] > count[ b[3] ]
			end)
			local top = ""
			for i=1,min(5,#order) do
				top = top..(i > 1 and ", " or "")..PullLine(order[i][3],order[i][4]).." "..count[ order[i][3] ]
			end
			lines[#lines + 1] = "|cffffd100"..day.."|r   "..top
		end
		lines[#lines + 1] = "    "..date("%H:%M:%S",pull[1]).."   "..(pull[2] or "").."   "..PullLine(pull[3],pull[4],pull[5],pull[6])
	end
	return lines
end

function module.options:Load()
	self:CreateTilte()
	
	local function UpdatePage()
		local pull = "-"
		if module.db.lastPull then
			pull = date("%d/%m/%Y %H:%M:%S",module.db.lastPull).." "..(module.db.lastBossName or "")
		end
	  	self.lastPull:SetText(L.WhoPulledlastPull..": "..pull)
		self.Name:SetText(module:PullText() or "")
		self.history.L = module:HistoryLines()
		self.history:Update()
	end

	-- the pulls of the evening, the last one on top
	ELib:Text(self,RU and "История" or "History",12):Point("TOPLEFT",15,-100):Color(1,.82,0)
	self.history = ELib:ScrollList(self):Size(660,405):Point("TOPLEFT",10,-118)
	self.clearHistory = ELib:Button(self,RU and "Очистить историю" or "Clear the history"):Size(160,20):Point("TOPLEFT",510,-95):OnClick(function()
		VMRT.WhoPulled.history = nil
		self:OnShow()
	end)
	
	self.lastPull = ELib:Text(self,"",12):Point("TOP",0,-50):Top():Color()
	self.Name = ELib:Text(self,"",18):Point("TOP",0,-65):Top():Color()
	
	self.chatCheck = ELib:Check(self,L.WhoPulledChatOption,not VMRT.WhoPulled.DisableChat):Point("BOTTOMLEFT",10,40):OnClick(function(self)
		VMRT.WhoPulled.DisableChat = not self:GetChecked()
	end)
	
	function self:OnShow()
		UpdatePage()
	end
end


function module.main:ADDON_LOADED()
	VMRT = _G.VMRT
	VMRT.WhoPulled = VMRT.WhoPulled or {}

	module:RegisterEvents('ENCOUNTER_START')
	module:RegisterEvents('ZONE_CHANGED_NEW_AREA')
	module.main:ZONE_CHANGED_NEW_AREA()
end

local affectedCombat,affectedCombatPetOwner = nil

local function WhoPulledFetch()
	local who,kind,name = MRT243.WhoPulled()
	if kind then
		module.db.whoPulled = who or (RU and "Неизвестно чей" or "Unknown owner")
		module.db.kind = kind
		module.db.isPet = kind ~= "H" and name or nil
	elseif affectedCombat and not MRT243.HasServerFeed() then
		-- nobody has told: the first of the group seen in combat
		module.db.whoPulled = affectedCombat
	else
		return
	end
	SaveHistory()
	if not VMRT.WhoPulled.DisableChat then
		print("|cffffff00MRT|r "..L.WhoPulled..": "..module:PullText())
	end
	if module.options.OnShow and module.options:IsVisible() then
		module.options:OnShow()
	end
	return true
end

function module.main:ENCOUNTER_START(encounterID, encounterName, difficultyID, groupSize)
	module.db.whoPulled = nil
	module.db.isPet = nil
	module.db.kind = nil
	module.db.lastPull = time()
	module.db.lastBossName = encounterName
	if not WhoPulledFetch() then
		C_Timer.After(1,WhoPulledFetch)
	end
end

local function ZoneNewFunction()
	local _, zoneType, difficulty, _, _, _, _, mapID = GetInstanceInfo()
	if zoneType == "raid" or zoneType == "party" then
		module:RegisterEvents('UNIT_FLAGS','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED')
	else
		module:UnregisterEvents('UNIT_FLAGS','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED')
	end
end

function module.main:ZONE_CHANGED_NEW_AREA()
	ExRT.F.ScheduleTimer(ZoneNewFunction, 2)
end

local function ClearAffectedCombat()
	affectedCombat = nil
	affectedCombatPetOwner = nil
end

function module.main:UNIT_FLAGS(unit)
	if not affectedCombat and UnitAffectingCombat(unit) and (string_find(unit,"^raid") or unit == "player" or string_find(unit,"^party")) then
		affectedCombat = UnitName(unit)
		if string_find(unit,"pet") then
			local ownerUnitID = unit:gsub("pet","")
			affectedCombatPetOwner = UnitName(ownerUnitID)
		end
		
		--print('Combat',affectedCombat)
		C_Timer.After(3,ClearAffectedCombat)
	end
end

function module.main:PLAYER_REGEN_DISABLED(unit)
	module:UnregisterEvents('UNIT_FLAGS')
end

function module.main:PLAYER_REGEN_ENABLED(unit)
	ZoneNewFunction()
end