-- ShadowsightTimer, Moonwell edition: the Shadow Sight eyes counted the way the Moonwell server spawns them
-- (BattleGround::Update / HandleTriggerBuff):
--   * the two eyes (GOs 184663 / 184664) come 90 s after the gates actually open - 30 s in 1v1;
--   * a picked-up eye comes back 150 s after the pickup (its DB respawn time) - 60 s in 1v1;
--   * each eye has its own timer; a pickup is the Shadow Sight aura 34709 landing on anyone in the combat log;
--   * the aura lasts 15 s and the taker is shown with it.

-- Localization
local L = {}
L["ARENA_SOON"] = "until the Arena battle begins!"
L["ARENA_START"] = "The Arena battle has begun!"
L["EYE"] = "Eye %d"
L["READY"] = "READY"
L["SPAWN_IN"] = "Shadow Sight in %d seconds!"
L["SPAWNED"] = "Shadow Sight spawned!"
L["TAKEN"] = "Shadow Sight taken: %s"

if (GetLocale() == "deDE") then
	L["ARENA_SOON"] = "bis der Arenakampf beginnt!"
	L["ARENA_START"] = "Der Arenakampf hat begonnen!"
elseif (GetLocale() == "ruRU") then
	L["ARENA_SOON"] = "до начала боя на арене!"
	L["ARENA_START"] = "Бой на арене начинается!"
	L["EYE"] = "Глаз %d"
	L["READY"] = "ГОТОВ"
	L["SPAWN_IN"] = "Глаз через %d сек!"
	L["SPAWNED"] = "Глаз появился!"
	L["TAKEN"] = "Глаз взял: %s"
end

local ShadowsightTimer = CreateFrame("frame","ShadowsightTimer")
ShadowsightTimer.revision = "14"
ShadowsightTimer.L = L

ShadowsightTimer:SetScript("OnEvent",function(self,event,...) if self[event] then self[event](self,...) end end)
ShadowsightTimer:RegisterEvent("ADDON_LOADED")

function ShadowsightTimer:Print(msg,hideName) DEFAULT_CHAT_FRAME:AddMessage((not hideName and "|cFFFFFF66ShadowsightTimer: |r" or "")..tostring(msg)) end

-- Server timings (CustomDefines.h ARENA_1V1_SHADOW_SIGHT_*, BattleGround.h ARENA_SPAWN_BUFF_OBJECTS, gameobject.spawntimesecs)
local SHADOW_SIGHT_SPELL = 34709
local SPAWN_DELAY = 90
local RESPAWN = 150
local SPAWN_DELAY_1V1 = 30
local RESPAWN_1V1 = 60
local AURA_DURATION = 15
local NUM_EYES = 2
-- the full countdown goes to party chat before the first spawn, a short one before a respawn
local FIRST_WARNINGS = { 30, 15, 10, 5, 4, 3, 2, 1, 0 }
local RESPAWN_WARNINGS = { 10, 5, 0 }

SST_DB = {
	warningsEnabled = true,
	x = 0,
	y = 0,
	relPoint = "CENTER",
	startDelay = 0,
	showTenths = true,
	blizzardStyle = false,
}
local SST_DB_Default = SST_DB

function ShadowsightTimer:CheckDB(defaults,table)
	for k,v in pairs(defaults) do
		if type(table[k]) == "nil" then
			table[k] = v
		end
	end
end

function ShadowsightTimer:ADDON_LOADED(...)
	local addon = ...
	if addon == self:GetName() then
		-- the old default start delay of 2 s made up for a timer that guessed; the server counts from the gates message
		if SST_DB and SST_DB.dbVersion ~= 2 then
			SST_DB.startDelay = 0
			SST_DB.dbVersion = 2
		end
		-- Makes sure all config values are set
		self:CheckDB(SST_DB_Default,SST_DB)
		self.timer.db = SST_DB -- set db ref

		-- Set the timer to it's saved position
		self.timer:SetPoint(SST_DB.relPoint,UIParent,SST_DB.relPoint,SST_DB.x,SST_DB.y)

		self:Reset()

		-- Setup slash commands
		SLASH_ShadowsightTimer1 = "/sst"
		SlashCmdList["ShadowsightTimer"] = function(cmd) self:ChatCommand(cmd) end

		self:RegisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")
		self:RegisterEvent("PLAYER_ENTERING_WORLD")
		self:UnregisterEvent("ADDON_LOADED")
	end
end

-- 1 in the Moonwell 1v1 arena, 2/3/5 otherwise
function ShadowsightTimer:GetBracket()
	for i = 1, MAX_BATTLEFIELD_QUEUES do
		local status, _, _, _, _, teamSize = GetBattlefieldStatus(i)
		if status == "active" and teamSize and teamSize > 0 then
			return teamSize
		end
	end
end

function ShadowsightTimer:Reset()
	self.running = nil
	self.eyes = {}
	self.holders = {}
	self.sent = {}
	self.timer:StopAndReset()
end

-- The gates are open: both eyes are due after the spawn delay
function ShadowsightTimer:StartMatch()
	local bracket = self:GetBracket()
	self.is1v1 = (bracket == 1)
	self.respawn = self.is1v1 and RESPAWN_1V1 or RESPAWN
	local readyAt = GetTime() + (self.is1v1 and SPAWN_DELAY_1V1 or SPAWN_DELAY) - (SST_DB.startDelay or 0)
	self.eyes = {}
	for i = 1, NUM_EYES do
		self.eyes[i] = { readyAt = readyAt, first = true }
	end
	self.holders = {}
	self.sent = {}
	self.running = true
	self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	self.timer:Start()
end

-- An eye was taken: the log does not say which, so it is the one due earliest - an eye that is up if there is
-- one, else (a pickup the log missed before) the one coming soonest
function ShadowsightTimer:EyeTaken(now)
	local best
	for _, eye in ipairs(self.eyes) do
		if not best or eye.readyAt < best.readyAt then
			best = eye
		end
	end
	if best then
		best.readyAt = now + self.respawn
		best.first = nil
	end
end

function ShadowsightTimer:COMBAT_LOG_EVENT_UNFILTERED(timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, spellId)
	if not self.running or spellId ~= SHADOW_SIGHT_SPELL then return end
	local now = GetTime()
	if event == "SPELL_AURA_APPLIED" or event == "SPELL_AURA_REFRESH" then
		self:EyeTaken(now)
		local hostile = type(dstFlags) == "number" and bit.band(dstFlags, 0x40) > 0 -- COMBATLOG_OBJECT_REACTION_HOSTILE
		self.holders[dstGUID or dstName or "?"] = { name = dstName or "?", hostile = hostile, expires = now + AURA_DURATION }
		self:Print(format(L["TAKEN"], (hostile and "|cFFFF4040" or "|cFF40FF40")..(dstName or "?").."|r"))
	elseif event == "SPELL_AURA_REMOVED" then
		self.holders[dstGUID or dstName or "?"] = nil
	end
end

-- Party countdown for the eye due soonest
function ShadowsightTimer:SendWarnings(now)
	if not SST_DB.warningsEnabled or GetNumPartyMembers() == 0 then return end
	local eye
	for _, e in ipairs(self.eyes) do
		if e.readyAt > now - 0.5 and (not eye or e.readyAt < eye.readyAt) then
			eye = e
		end
	end
	if not eye then return end
	local left = eye.readyAt - now
	for _, sec in ipairs(eye.first and FIRST_WARNINGS or RESPAWN_WARNINGS) do
		if left <= sec and left > sec - 1 then
			local key = format("%d:%d", eye.readyAt * 10, sec)
			if not self.sent[key] then
				self.sent[key] = true
				SendChatMessage(sec == 0 and L["SPAWNED"] or format(L["SPAWN_IN"], sec), "PARTY")
			end
			break
		end
	end
end

function ShadowsightTimer:ChatCommand(cmd)
	local msg
	local YLW,RED,GRN = "|cFFFFFF66","|cFFFF0000","|cFF00FF00"
	cmd = cmd:lower()

	if cmd == "show" then
		self.timer:Show()
	elseif cmd == "hide" then
		self.timer:Hide()
	elseif cmd == "reset" then
		self.timer:ClearAllPoints()
		self.timer:SetPoint("CENTER",0,0)
		SST_DB.relPoint = "CENTER"
		SST_DB.x = 0
		SST_DB.y = 0
	elseif cmd == "warningmsg" then
		SST_DB.warningsEnabled = not SST_DB.warningsEnabled
		if SST_DB.warningsEnabled then
			self:Print("warningmsg set to ["..GRN.."On|r]")
		else
			self:Print("warningmsg set to ["..RED.."Off|r]")
		end
	elseif strsub(cmd,1,10) == "startdelay" then
		local value = strsub(cmd,12)
		if value and value ~= "" then
			local newValue = tonumber(value)
			if newValue and newValue <= 10 and newValue >= 0 then
				self:Print("startdelay set to "..YLW.."[|r"..newValue..YLW.."]|r.")
				SST_DB.startDelay = newValue
			else
				self:Print("Invalid startdelay value. Must be a number between 0 and 10.")
			end
		else
			self:Print("startdelay is currently set to "..YLW.."[|r"..SST_DB.startDelay..YLW.."]|r.")
		end
	elseif cmd == "showtenths" then
		SST_DB.showTenths = not SST_DB.showTenths
		if SST_DB.showTenths then
			self:Print("showtenths|r set to ["..GRN.."On|r]")
		else
			self:Print("showtenths|r set to ["..RED.."Off|r]")
		end
	elseif cmd == "blizzardstyle" then
		SST_DB.blizzardStyle = not SST_DB.blizzardStyle
		if SST_DB.blizzardStyle then
			self:Print("blizzardstyle|r set to ["..GRN.."On|r]")
		else
			self:Print("blizzardstyle|r set to ["..RED.."Off|r]")
		end
	else
		self:Print("Arena Shadow Sight timers: both eyes, respawns, who holds the eye.")
		self:Print(YLW.."Usage:|r /sst { show | hide | reset | startdelay | blizzardStyle | showtenths | warningmsg }",true)
		self:Print(" - "..YLW.."show:|r Shows the timer frame.",true)
		self:Print(" - "..YLW.."hide:|r Hides the timer frame.",true)
		self:Print(" - "..YLW.."reset:|r Resets the timer's position to the center of the screen.",true)
		self:Print(" - "..YLW.."startdelay: [|r"..SST_DB.startDelay..YLW.."]|r Seconds the gates message comes late (0 on Moonwell).",true)
		if SST_DB.blizzardStyle then msg = GRN.."On" else msg = RED.."Off" end
		self:Print(" - "..YLW.."blizzardstyle: ["..msg..YLW.."]|r Toggles showing time as ex 1 mins 13 seconds.",true)
		if SST_DB.showTenths then msg = GRN.."On" else msg = RED.."Off" end
		self:Print(" - "..YLW.."showtenths: ["..msg..YLW.."]|r Toggles displaying the tenths of a second on and off.",true)
		if SST_DB.warningsEnabled then msg = GRN.."On" else msg = RED.."Off" end
		self:Print(" - "..YLW.."warningmsg: ["..msg..YLW.."] |r toggles party chat warning messages on and off.",true)
	end
end

function ShadowsightTimer:CHAT_MSG_BG_SYSTEM_NEUTRAL(...)
	local msg = ...
	if not msg then return end
	if msg:find(L["ARENA_START"], 1, true) then
		self:StartMatch()
	elseif msg:find(L["ARENA_SOON"], 1, true) and select(2, IsInInstance()) == "arena" then
		self.timer:ShowWaiting()
	end
end

function ShadowsightTimer:PLAYER_ENTERING_WORLD()
	-- a new arena or leaving one: nothing of the last match is valid
	self:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	self:Reset()
end
