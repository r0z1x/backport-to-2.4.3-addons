-- PallyPower SmartAssign
-- Spec/role-aware blessing assignment layered on top of PallyPower.

local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Smart = LibStub("AceAddon-3.0"):NewAddon("PallyPowerSmart", "AceEvent-3.0", "AceComm-3.0", "AceConsole-3.0")
NS.Addon = Smart
NS.VERSION = "0.12.0"

NS.CONFIDENCE = {
	default = 0,
	proxy = 1,
	heuristic = 2,
	broadcast = 3,
	inspect = 4,
	manual = 5,
}

NS.SOURCE_LABEL = {
	default = "unknown",
	proxy = "talent-proxy",
	heuristic = "heuristic",
	broadcast = "broadcast",
	inspect = "inspected",
	manual = "manual",
}

local DEFAULT_OPTS = {
	enabled = true,
	mainAssistIsTank = true,
	feralIsTank = true,
	useHeuristics = true,
	useInspect = true,
	broadcast = true,
}

function Smart:OnInitialize()
	PallyPowerSmartDB = PallyPowerSmartDB or {}
	NS.db = PallyPowerSmartDB
	NS.db.specs = NS.db.specs or {}
	NS.db.opts = NS.db.opts or {}
	NS.db.priorities = NS.db.priorities or {}
	for k, v in pairs(DEFAULT_OPTS) do
		if NS.db.opts[k] == nil then
			NS.db.opts[k] = v
		end
	end
	NS.opts = NS.db.opts

	-- hygiene: drop saved spec labels that aren't valid for their class (e.g. a
	-- hunter "PROT" from a bad broadcast or an old version) — nothing ever
	-- re-detects single-profile classes, so bad labels would stick forever
	for _, entry in pairs(NS.db.specs) do
		if entry.spec and entry.class and not NS.Rules:IsSpecValid(entry.class, entry.spec) then
			entry.spec, entry.src = nil, "default"
		end
	end

	self:RegisterChatCommand("ppsmart", function(input) NS.UI:SlashCommand(input) end)
end

-- PallyPower beta/latest made AllPallys and PP_Leader file-local.
-- AllPallys: intercept PP's SELF comm messages to build our own global mirror.
-- PP_Leader: track PPLEADER messages ourselves.
-- Both shims are skipped when AllPallys is already a global (old PP).
local ppLeaderDetected = false

local function installPPCompat()
	if AllPallys ~= nil then return end

	AllPallys = {}

	local strsub, tonumber, find = string.sub, tonumber, string.find

	local function parseSelfInto(name, msg)
		local numbers = msg:match("^SELF ([0-9a-fn]*)@")
		if not numbers then return end
		local entry = AllPallys[name] or {}
		for i = 1, 6 do entry[i] = nil end
		for i = 1, 6 do
			local r = strsub(numbers, (i - 1) * 2 + 1, (i - 1) * 2 + 1)
			local t = strsub(numbers, (i - 1) * 2 + 2, (i - 1) * 2 + 2)
			if r ~= "n" then
				entry[i] = { rank = tonumber(r, 16), talent = tonumber(t) }
			end
		end
		AllPallys[name] = entry
	end

	local origSend = PallyPower.SendMessage
	PallyPower.SendMessage = function(self, msg, ...)
		if msg and find(msg, "^SELF ") then
			parseSelfInto(self.player, msg)
		end
		return origSend(self, msg, ...)
	end

	local origParse = PallyPower.ParseMessage
	PallyPower.ParseMessage = function(self, sender, msg, ...)
		if sender and msg then
			if find(msg, "^SELF ") then
				parseSelfInto(sender, msg)
			elseif find(msg, "^PPLEADER") then
				local name = msg:match("^PPLEADER (.*)")
				if name then
					name = self:RemoveRealmName(name)
					if self:CheckLeader(name) then
						ppLeaderDetected = true
					end
				end
			end
		end
		return origParse(self, sender, msg, ...)
	end

	hooksecurefunc(PallyPower, "ScanSpells", function()
		AllPallys[PallyPower.player] = AllPallys[PallyPower.player] or {}
	end)

	-- Seed from PallyPower_Assignments (global SavedVar) so that after a
	-- /reload in a raid, paladin names are available immediately even before
	-- remote SELF messages re-arrive.
	if PallyPower_Assignments then
		for name in pairs(PallyPower_Assignments) do
			AllPallys[name] = AllPallys[name] or {}
		end
	end

	-- LoadPreset replaces PallyPower_Assignments wholesale; prune AllPallys
	-- entries not present in the new table to prevent nil BuffInfo crash (PP:3909).
	if PallyPower.LoadPreset then
		hooksecurefunc(PallyPower, "LoadPreset", function()
			for name in pairs(AllPallys) do
				if not PallyPower_Assignments[name] then
					AllPallys[name] = nil
				end
			end
		end)
	end

	if PallyPower.GROUP_JOINED then
		hooksecurefunc(PallyPower, "GROUP_JOINED", function()
			wipe(AllPallys)
			ppLeaderDetected = false
		end)
	end
	if PallyPower.GROUP_LEFT then
		hooksecurefunc(PallyPower, "GROUP_LEFT", function()
			wipe(AllPallys)
			ppLeaderDetected = false
		end)
	end
	if PallyPower.PLAYER_ROLES_ASSIGNED then
		hooksecurefunc(PallyPower, "PLAYER_ROLES_ASSIGNED", function()
			C_Timer.After(2.5, function() ppLeaderDetected = false end)
		end)
	end
end

function NS.GetPPLeader()
	if PP_Leader ~= nil then return PP_Leader end
	return ppLeaderDetected
end

function Smart:OnEnable()
	if not PallyPower then
		self:Print("PallyPower not found - SmartAssign disabled.")
		return
	end

	-- InspectEngine runs on C_Timer tickers. Without them OnEnable used to die
	-- half way and left a bare PallyPower with no word about it.
	if not (C_Timer and C_Timer.NewTicker) then
		self:Print("SmartAssign is off: C_Timer.NewTicker is missing. Update MoonwellTools and !Compatibility, then restart the game.")
		return
	end

	installPPCompat()

	-- 2.4.3: GROUP_ROSTER_UPDATE/INSPECT_READY/ACTIVE_TALENT_GROUP_CHANGED are
	-- WotLK+ events; use the TBC-era equivalents.
	self:RegisterEvent("PARTY_MEMBERS_CHANGED", "OnRosterUpdate")
	self:RegisterEvent("RAID_ROSTER_UPDATE", "OnRosterUpdate")
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnRosterUpdate")
	self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", "OnCLEU")
	self:RegisterEvent("INSPECT_TALENT_READY", "OnInspectReady")
	self:RegisterEvent("CHARACTER_POINTS_CHANGED", "OnTalentsChanged")

	NS.Broadcast:Init()
	NS.Inspect:Init()
	NS.UI:Init()

	self:OnRosterUpdate()
end

local rosterPending = false
function Smart:OnRosterUpdate()
	if rosterPending then return end
	rosterPending = true
	C_Timer.After(2, function()
		rosterPending = false
		self:RegisterSelfSpec()
		NS.Heuristics:RebuildGroupIndex()
		if NS.opts.useHeuristics then
			NS.Heuristics:SweepGroup()
		end
		NS.Inspect:RefreshQueue()
		NS.Broadcast:OnGroupChanged()
		if NS.PriorityPanel and NS.PriorityPanel.IsShown and NS.PriorityPanel:IsShown() then
			NS.PriorityPanel:RefreshCounts()
		end
		if NS.InfoPanel and NS.InfoPanel.IsShown and NS.InfoPanel:IsShown() then
			local tab = NS.InfoPanel:GetActiveTab()
			if tab == "specs" and NS.SpecPanel and NS.SpecPanel.Render then
				NS.SpecPanel:Render()
			end
		end
		NS.UI:UpdateButton()
	end)
end

function Smart:OnCLEU(event, ...)
	if NS.opts.useHeuristics then
		-- 2.4.3: no CombatLogGetCurrentEventInfo(); the event delivers the
		-- combat-log fields as its own arguments.
		if CombatLogGetCurrentEventInfo then
			NS.Heuristics:OnCLEU(CombatLogGetCurrentEventInfo())
		else
			NS.Heuristics:OnCLEU(...)
		end
	end
end

function Smart:OnInspectReady(_, guid)
	NS.Inspect:OnInspectReady(guid)
end

-- Register the local player's own spec from their own (always-readable) talents.
-- Called at login/roster settle, on talent changes, and at the start of every
-- Smart-Assign run — without this, a fresh login left even the local player
-- "unknown" until some external event happened to land (talent respec, remote
-- broadcast, LCI self-scan), which skewed the first run after a /reload.
function Smart:RegisterSelfSpec()
	local guid = UnitGUID("player")
	local class = select(2, UnitClass("player"))
	local name = GetUnitName("player", true)
	if not (guid and class) then return end
	local t1 = NS.Inspect.TabPoints(1, false)
	local t2 = NS.Inspect.TabPoints(2, false)
	local t3 = NS.Inspect.TabPoints(3, false)
	if (t1 + t2 + t3) > 0 then
		local spec = NS.Rules:SpecFromTabs(class, t1, t2, t3)
		if spec then
			NS.Registry:SetSpec(guid, name, class, spec, "inspect")
		end
	end
end

function Smart:OnTalentsChanged()
	self:RegisterSelfSpec()
	NS.Broadcast:SendSelf()
	NS.UI:UpdateButton()
end

function NS.Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffd7a64bSmartAssign:|r " .. tostring(msg))
end
