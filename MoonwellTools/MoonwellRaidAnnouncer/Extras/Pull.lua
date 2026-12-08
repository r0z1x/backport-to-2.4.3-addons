assert(MoonwellRaidAnnouncer, "MoonwellRaidAnnouncer not found!")

--[[-----------------------------------------------------------------------------
Pull.lua  --  DBM-style /pull <N> countdown.

  /pull 10     start a 10 second pull countdown
  /pull        start a countdown with the configured default time
  /pull stop   cancel a running countdown   (also: cancel / отмена / 0)

N is chosen by the player and is capped at 30 seconds. Only the raid leader,
a raid assistant, or (in a 5-man) the party leader may start or cancel a pull.

The countdown is shown to everyone as:
  * a timer bar (Bars plugin)
  * on-screen number flashes + sounds for the last 5 seconds (Messages/Sound)
  * a chat countdown that even players WITHOUT the addon can see -- raid
    warning in a raid, party chat in a 5-man. Only the initiator writes to chat.

Addon users in the group are kept in sync through a tiny CHAT_MSG_ADDON
broadcast ("MWRAPull"), so the bar/flashes line up on every screen. It works in
both raid and party (unlike the RAID-only core SendSync), and a client ignores
its own echo so nothing is doubled.
-------------------------------------------------------------------------------]]

----------------------------
--      Localization      --
----------------------------

local L = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncerPull")

L:RegisterTranslations("enUS", function() return {
	["Pull Timer"] = true,
	["Starts a raid-wide pull countdown, like DBM's /pull. Raid leader, assistant or party leader only."] = true,

	["Pull"] = true,
	["Pull in %d sec"] = true,
	["PULL!"] = true,
	["Pull cancelled"] = true,

	["You must be the raid leader, an assistant, or the party leader to start a pull."] = true,
	["There is no active pull to cancel."] = true,
	["Maximum pull time is 30 seconds - capped to 30."] = true,
	["Usage: /pull <1-30>  or  /pull stop"] = true,
	["The Pull Timer module is disabled."] = true,

	["Default time"] = true,
	["Default pull time (in seconds) used when /pull is typed without a number."] = true,
	["Start"] = true,
	["Start a pull countdown with the default time."] = true,
	["Cancel"] = true,
	["Cancel the running pull countdown."] = true,
} end)

L:RegisterTranslations("ruRU", function() return {
	["Pull Timer"] = "Таймер пулла",
	["Starts a raid-wide pull countdown, like DBM's /pull. Raid leader, assistant or party leader only."] = "Запускает отсчёт до пулла на весь рейд, как /pull в DBM. Только лидер рейда, помощник или лидер группы.",

	["Pull"] = "Пулл",
	["Pull in %d sec"] = "Пулл через %d сек",
	["PULL!"] = "ПУЛЛ!",
	["Pull cancelled"] = "Пулл отменён",

	["You must be the raid leader, an assistant, or the party leader to start a pull."] = "Запускать отсчёт пулла может только лидер рейда, помощник или лидер группы.",
	["There is no active pull to cancel."] = "Нет активного отсчёта для отмены.",
	["Maximum pull time is 30 seconds - capped to 30."] = "Максимум 30 секунд — ограничено до 30.",
	["Usage: /pull <1-30>  or  /pull stop"] = "Использование: /pull <1-30>  или  /pull stop",
	["The Pull Timer module is disabled."] = "Модуль «Таймер пулла» выключен.",

	["Default time"] = "Время по умолчанию",
	["Default pull time (in seconds) used when /pull is typed without a number."] = "Время пулла (в секундах), используемое при вводе /pull без числа.",
	["Start"] = "Запустить",
	["Start a pull countdown with the default time."] = "Запустить отсчёт пулла со временем по умолчанию.",
	["Cancel"] = "Отменить",
	["Cancel the running pull countdown."] = "Отменить текущий отсчёт пулла.",
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local mod = MoonwellRaidAnnouncer:NewModule("Pull Timer")
mod.revision = tonumber(("$Revision: 1 $"):sub(12, -3))
mod.external = true
mod.consoleCmd = L["Pull Timer"]
mod.defaultDB = {
	time = 10,
}

local MAX_TIME = 30
local PREFIX = "MWRAPull"
local PULL_ICON = "Interface\\Icons\\Ability_Warrior_Charge"
local fmt = string.format

------------------------------
--      Permissions         --
------------------------------

-- Returns: allowed, warnChannel, normalChannel, addonChannel
--   warnChannel   is used for the last 10 seconds (prominent),
--   normalChannel is used while more than 10 seconds remain.
--   raid  : leader/assistant -> RAID_WARNING / RAID  / RAID
--   party : party leader     -> PARTY        / PARTY / PARTY
--   solo  : always allowed   -> nil          / nil   / nil
local function GetPullChannel()
	if GetNumRaidMembers() > 0 then
		if IsRaidLeader() or IsRaidOfficer() then
			return true, "RAID_WARNING", "RAID", "RAID"
		end
		return false
	elseif GetNumPartyMembers() > 0 then
		if IsPartyLeader() then
			return true, "PARTY", "PARTY", "PARTY"
		end
		return false
	end
	return true, nil, nil, nil
end

-- True if a raid member with the given name is the leader or an assistant.
-- Used to only trust pull syncs coming from someone allowed to start them.
local function SenderIsPromoted(sender)
	if not UnitInRaid("player") then return true end
	for i = 1, GetNumRaidMembers() do
		local name, rank = GetRaidRosterInfo(i)
		if name == sender then
			return rank and rank > 0
		end
	end
	return false
end

------------------------------
--      Initialization      --
------------------------------

function mod:OnEnable()
	self.enabled = true
	self.sched = {}
	self.counting = false
	self.warnChannel = nil
	self.normalChannel = nil
	self:RegisterEvent("CHAT_MSG_ADDON")
end

function mod:OnDisable()
	self:CancelCountdown(true)
	self.enabled = false
end

------------------------------
--      Countdown           --
------------------------------

-- Send a countdown line to chat, routed by how much time is left: the raid
-- warning channel for the last 10 seconds, plain raid/party chat before that.
-- No-op with no channels (solo, or a remote receiver whose channels are nil).
function mod:Announce(text, remaining)
	local ch = (remaining <= 10) and self.warnChannel or self.normalChannel
	if ch then
		SendChatMessage(text, ch)
	end
end

function mod:StartCountdown(seconds, who, remote)
	self:CancelCountdown(true)      -- silently clear any previous pull

	seconds = math.floor(seconds)
	if seconds < 1 then return end
	if seconds > MAX_TIME then seconds = MAX_TIME end

	self.counting = true
	self.barText = L["Pull"] .. (who and (" (" .. who .. ")") or "")

	-- Red timer bar for the whole duration (otherc=true forces our colour past
	-- the Colors module's per-duration colouring).
	self:TriggerEvent("MoonwellRaidAnnouncer_StartBar", self, self.barText, seconds, PULL_ICON, true, 0.8, 0.1, 0.1)

	-- Opening: the countdown TEXT is sent to chat by the initiator only (so even
	-- players without the addon see it), plus a local "get ready" sound for
	-- everyone. We deliberately do NOT also fire MoonwellRaidAnnouncer_Message:
	-- the Messages plugin defaults to outputting on the Raid Warning frame, so
	-- that plus the raid warning we send here would print every line twice. The
	-- on-screen visual is the timer bar.
	self:TriggerEvent("MoonwellRaidAnnouncer_Sound", "Long")
	if not remote then
		self:Announce(fmt(L["Pull in %d sec"], seconds), seconds)
	end

	-- Per-second tick (sound + chat number) for EVERY remaining second, from
	-- seconds-1 down to 1, so the whole N-second countdown is announced.
	for s = 1, seconds - 1 do
		local handle = PREFIX .. s
		self:ScheduleEvent(handle, self.Tick, seconds - s, self, s, remote)
		self.sched[#self.sched + 1] = handle
	end

	-- The pull itself.
	self:ScheduleEvent(PREFIX .. "End", self.Finish, seconds, self, remote)
	self.sched[#self.sched + 1] = PREFIX .. "End"
end

function mod:Tick(s, remote)
	-- Bip only for the last 5 seconds.
	if s <= 5 then
		self:TriggerEvent("MoonwellRaidAnnouncer_Sound", "Info")
	end
	-- Number every second; Announce() routes it to the raid-warning channel for
	-- the last 10 seconds and to plain raid/party chat while more time remains.
	if not remote then
		self:Announce(tostring(s), s)
	end
end

function mod:Finish(remote)
	self:TriggerEvent("MoonwellRaidAnnouncer_Sound", "Alarm")
	if not remote then
		self:Announce(L["PULL!"], 0)
	end
	-- The bar expires on its own; just drop our state.
	self.counting = false
	self.barText = nil
	self.sched = {}
end

function mod:CancelCountdown(silent)
	if self.sched then
		for _, handle in ipairs(self.sched) do
			self:CancelScheduledEvent(handle)
		end
	end
	self.sched = {}

	if self.barText then
		self:TriggerEvent("MoonwellRaidAnnouncer_StopBar", self, self.barText)
		self.barText = nil
	end

	local wasCounting = self.counting
	self.counting = false

	if not silent and wasCounting then
		self:TriggerEvent("MoonwellRaidAnnouncer_Sound", "Info")
		self:Announce(L["Pull cancelled"], 0)
	end
end

------------------------------
--      Public actions      --
------------------------------

function mod:DoPull(n)
	if not self.enabled then
		MoonwellRaidAnnouncer:Print(L["The Pull Timer module is disabled."])
		return
	end
	local allowed, warnChannel, normalChannel, addonChannel = GetPullChannel()
	if not allowed then
		MoonwellRaidAnnouncer:Print(L["You must be the raid leader, an assistant, or the party leader to start a pull."])
		return
	end

	n = math.floor(tonumber(n) or 0)
	if n < 1 then
		MoonwellRaidAnnouncer:Print(L["Usage: /pull <1-30>  or  /pull stop"])
		return
	end
	local capped = false
	if n > MAX_TIME then n = MAX_TIME; capped = true end

	self.warnChannel = warnChannel
	self.normalChannel = normalChannel
	self:StartCountdown(n, UnitName("player"), false)
	if addonChannel then
		SendAddonMessage(PREFIX, "S " .. n, addonChannel)
	end
	if capped then
		MoonwellRaidAnnouncer:Print(L["Maximum pull time is 30 seconds - capped to 30."])
	end
end

function mod:DoCancel()
	if not self.enabled then return end
	local allowed, warnChannel, normalChannel, addonChannel = GetPullChannel()
	if not allowed then
		MoonwellRaidAnnouncer:Print(L["You must be the raid leader, an assistant, or the party leader to start a pull."])
		return
	end
	if not self.counting then
		MoonwellRaidAnnouncer:Print(L["There is no active pull to cancel."])
		return
	end
	self.warnChannel = warnChannel
	self.normalChannel = normalChannel
	self:CancelCountdown(false)
	if addonChannel then
		SendAddonMessage(PREFIX, "X", addonChannel)
	end
end

------------------------------
--      Sync (network)      --
------------------------------

function mod:CHAT_MSG_ADDON(prefix, message, channel, sender)
	if prefix ~= PREFIX or not self.enabled then return end
	-- Ignore our own echo: the initiator already ran everything locally.
	if sender == UnitName("player") then return end
	-- Only obey pulls from someone allowed to start them.
	if not SenderIsPromoted(sender) then return end

	local cmd, val = message:match("^(%S+)%s*(.*)$")
	if cmd == "S" then
		local n = tonumber(val)
		if n and n >= 1 then
			-- receivers never write to chat (StartCountdown is called with remote=true)
			self.warnChannel = nil
			self.normalChannel = nil
			self:StartCountdown(n, sender, true)
		end
	elseif cmd == "X" then
		self.warnChannel = nil
		self.normalChannel = nil
		self:CancelCountdown(false)
	end
end

------------------------------
--      Config options      --
------------------------------

mod.consoleOptions = {
	type = "group",
	name = L["Pull Timer"],
	desc = L["Starts a raid-wide pull countdown, like DBM's /pull. Raid leader, assistant or party leader only."],
	args = {
		time = {
			type = "range",
			name = L["Default time"],
			desc = L["Default pull time (in seconds) used when /pull is typed without a number."],
			min = 1,
			max = MAX_TIME,
			step = 1,
			order = 1,
			get = function() return mod.db.profile.time end,
			set = function(v) mod.db.profile.time = v end,
		},
		start = {
			type = "execute",
			name = L["Start"],
			desc = L["Start a pull countdown with the default time."],
			order = 2,
			func = function() mod:DoPull(mod.db.profile.time) end,
		},
		cancel = {
			type = "execute",
			name = L["Cancel"],
			desc = L["Cancel the running pull countdown."],
			order = 3,
			func = function() mod:DoCancel() end,
		},
	},
}

------------------------------
--      Slash command       --
------------------------------

SlashCmdList["MOONWELLRAIDANNOUNCER_PULL"] = function(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local lower = msg:lower()

	if msg == "0" or lower == "stop" or lower == "cancel" or lower == "отмена" then
		mod:DoCancel()
		return
	end

	local n = tonumber(msg)
	if not n then n = mod.db and mod.db.profile.time or 10 end
	mod:DoPull(n)
end
SLASH_MOONWELLRAIDANNOUNCER_PULL1 = "/pull"
SLASH_MOONWELLRAIDANNOUNCER_PULL2 = "/pt"
