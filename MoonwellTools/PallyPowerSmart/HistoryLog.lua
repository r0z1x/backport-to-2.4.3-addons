local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local History = {}
NS.History = History

local msgFrame
local MAX_LINES = 200

local lastActor, lastActorAt
local COALESCE_WINDOW = 20

local function ts()
	return date("|cff888888%H:%M|r ")
end

local function rawLog(msg)
	if msgFrame then
		msgFrame:AddMessage(ts() .. msg)
	end
end

local function bName(id)
	id = tonumber(id)
	return id and (NS.Rules.BlessingNames[id] or tostring(id)) or "?"
end

local function className(classID)
	classID = tonumber(classID)
	local cls = classID and PallyPower.ClassID[classID]
	if cls == "PET" then return "Pets" end
	return cls and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls] or cls) or ("c" .. tostring(classID))
end

local function shortName(full)
	if not full then return "?" end
	return full:match("^([^%-]+)") or full
end

function History:Log(msg)
	lastActor = nil
	rawLog(msg)
end

function History:LogLine(msg)
	if msgFrame then
		msgFrame:AddMessage(msg)
	end
end

-------------------------------------------------------------------------------
-- icon helpers for compact visual log
-------------------------------------------------------------------------------

local ICON_SZ = 16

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

local function cIcon(classID)
	classID = tonumber(classID) or 0
	local cls = PallyPower and PallyPower.ClassID and PallyPower.ClassID[classID]
	local path = cls and CLASS_ICON_PATH[cls]
	if path then return ("|T%s:%d|t"):format(path, ICON_SZ) end
	return className(classID)
end

local function bIcon(id)
	id = tonumber(id) or 0
	if id == 0 then return "" end
	local path = PallyPower and PallyPower.NormalBlessingIcons
		and PallyPower.NormalBlessingIcons[id]
	if path and path ~= "" then
		return ("|T%s:%d|t"):format(path, ICON_SZ)
	end
	return bName(id)
end

-------------------------------------------------------------------------------
-- diff-based PASSIGN logging
-------------------------------------------------------------------------------

local prevAssign = {}

local function paren(name)
	return " |cff888888(" .. shortName(name) .. ")|r"
end

local function setPrev(paladin, classIdx, id)
	if not paladin or not classIdx then return end
	local maxI = PALLYPOWER_MAXCLASSES or 9
	local s = prevAssign[paladin] or ""
	if #s < maxI then s = s .. string.rep("n", maxI - #s) end
	local ch = (not id or id == 0) and "n" or tostring(id)
	prevAssign[paladin] = s:sub(1, classIdx - 1) .. ch .. s:sub(classIdx + 1)
end

local function assignHeader(actor, color)
	local now = GetTime()
	local coalesce = actor and actor == lastActor and lastActorAt
		and (now - lastActorAt) <= COALESCE_WINDOW
	if not coalesce then
		rawLog((color or "|cffd7a64b") .. shortName(actor or "?") .. "|r assigned")
	end
	lastActor = actor
	lastActorAt = now
end

local function logPASSIGN(actor, name, assign, color)
	if not name or not assign then return end
	local old = prevAssign[name] or ""
	prevAssign[name] = assign
	local maxI = PALLYPOWER_MAXCLASSES or 9
	local who = paren(name)

	local lines = {}
	for i = 1, maxI do
		local oCh = old:sub(i, i)
		local nCh = assign:sub(i, i)
		if oCh ~= nCh then
			local oID = tonumber(oCh)
			local nID = tonumber(nCh)
			local ci = cIcon(i)
			if (not oID or oID == 0) and nID and nID > 0 then
				lines[#lines + 1] = "  " .. ci .. " + " .. bIcon(nID) .. who
			elseif oID and oID > 0 and (not nID or nID == 0) then
				lines[#lines + 1] = "  " .. ci .. " " .. bIcon(oID) .. " x" .. who
			elseif oID and nID then
				lines[#lines + 1] = "  " .. ci .. " " .. bIcon(oID) .. " -> " .. bIcon(nID) .. who
			end
		end
	end

	if #lines == 0 then return end
	assignHeader(actor, color)
	for _, line in ipairs(lines) do
		History:LogLine(line)
	end
end

local function logASSIGN(actor, paladin, classIdx, value, color)
	classIdx = tonumber(classIdx)
	if not paladin or not classIdx then return end
	local oID = tonumber((prevAssign[paladin] or ""):sub(classIdx, classIdx)) or 0
	local nID = tonumber(value) or 0
	setPrev(paladin, classIdx, nID)
	if oID == nID then return end

	assignHeader(actor, color)
	local ci, who = cIcon(classIdx), paren(paladin)
	if oID == 0 then
		History:LogLine("  " .. ci .. " + " .. bIcon(nID) .. who)
	elseif nID == 0 then
		History:LogLine("  " .. ci .. " " .. bIcon(oID) .. " x" .. who)
	else
		History:LogLine("  " .. ci .. " " .. bIcon(oID) .. " -> " .. bIcon(nID) .. who)
	end
end

local function logMASSIGN(actor, paladin, value, color)
	if not paladin then return end
	local nID = tonumber(value) or 0
	local maxI = PALLYPOWER_MAXCLASSES or 9
	prevAssign[paladin] = string.rep((nID == 0) and "n" or tostring(nID), maxI)

	assignHeader(actor, color)
	local who = paren(paladin)
	if nID > 0 then
		History:LogLine("  " .. bIcon(nID) .. " -> all" .. who)
	else
		History:LogLine("  cleared all" .. who)
	end
end

local function logNASSIGN(actor, paladin, classIdx, target, value, color)
	if not paladin then return end
	local nID = tonumber(value) or 0
	assignHeader(actor, color)
	local ci, who = cIcon(classIdx), paren(paladin)
	if nID > 0 then
		History:LogLine("  " .. ci .. " " .. bIcon(nID) .. " -> " .. shortName(target) .. who)
	else
		History:LogLine("  " .. ci .. " x -> " .. shortName(target) .. who)
	end
end

-------------------------------------------------------------------------------
-- hook PallyPower comms
-------------------------------------------------------------------------------

local function hookPP()
	if not PallyPower then return end

	hooksecurefunc(PallyPower, "SendMessage", function(self, msg)
		if not msg then return end
		local actor, color = PallyPower.player, "|cffd7a64b"
		if msg:find("^CLEAR") then
			wipe(prevAssign)
			History:Log(color .. shortName(actor) .. "|r cleared all")
		elseif msg:find("^PASSIGN") then
			local name, assign = msg:match("^PASSIGN (.-)@([0-9n]*)")
			logPASSIGN(actor, name, assign, color)
		elseif msg:find("^NASSIGN") then
			for pname, class, tname, skill in string.gmatch(msg:sub(9), "([^@]*) ([^@]*) ([^@]*) ([^@]*)") do
				logNASSIGN(actor, pname, class, tname, skill, color)
			end
		elseif msg:find("^MASSIGN") then
			local name, skill = msg:match("^MASSIGN (%S+) (%S+)")
			logMASSIGN(actor, name, skill, color)
		elseif msg:find("^ASSIGN ") then
			local name, cls, skill = msg:match("^ASSIGN (%S+) (%S+) (%S+)")
			logASSIGN(actor, name, cls, skill, color)
		end
	end)

	hooksecurefunc(PallyPower, "ParseMessage", function(self, sender, msg)
		if not msg or sender == PallyPower.player then return end
		local color = "|cffaaaaaa"
		if msg:find("^CLEAR") then
			wipe(prevAssign)
			History:Log(color .. shortName(sender) .. "|r cleared all")
		elseif msg:find("^PASSIGN") then
			local name, assign = msg:match("^PASSIGN (.-)@([0-9n]*)")
			logPASSIGN(sender, name, assign, color)
		elseif msg:find("^NASSIGN") then
			for pname, class, tname, skill in string.gmatch(msg:sub(9), "([^@]*) ([^@]*) ([^@]*) ([^@]*)") do
				logNASSIGN(sender, pname, class, tname, skill, color)
			end
		elseif msg:find("^MASSIGN") then
			local name, skill = msg:match("^MASSIGN (%S+) (%S+)")
			logMASSIGN(sender, name, skill, color)
		elseif msg:find("^ASSIGN ") then
			local name, cls, skill = msg:match("^ASSIGN (%S+) (%S+) (%S+)")
			logASSIGN(sender, name, cls, skill, color)
		end
	end)
end

-------------------------------------------------------------------------------
-- content (lives inside InfoPanel "history" tab)
-------------------------------------------------------------------------------

local function createContent(parent)
	if not parent then return end

	local clearBtn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
	clearBtn:SetSize(50, 16)
	clearBtn:SetPoint("TOPRIGHT", -2, -2)
	clearBtn:SetText("Clear")
	clearBtn:SetNormalFontObject("GameFontNormalSmall")
	clearBtn:SetHighlightFontObject("GameFontHighlightSmall")
	clearBtn:SetScript("OnClick", function()
		if msgFrame then msgFrame:Clear() end
	end)

	msgFrame = CreateFrame("ScrollingMessageFrame", nil, parent)
	msgFrame:SetPoint("TOPLEFT", 2, -20)
	msgFrame:SetPoint("BOTTOMRIGHT", -2, 2)
	msgFrame:SetFontObject("GameFontNormalSmall")
	msgFrame:SetJustifyH("LEFT")
	msgFrame:SetFading(false)
	msgFrame:SetMaxLines(MAX_LINES)
	msgFrame:SetInsertMode("BOTTOM")
	msgFrame:EnableMouseWheel(true)
	msgFrame:SetScript("OnMouseWheel", function(self, delta)
		if delta > 0 then
			self:ScrollUp()
		else
			self:ScrollDown()
		end
	end)
	if msgFrame.SetHyperlinksEnabled then
		msgFrame:SetHyperlinksEnabled(false)
	end
end

-------------------------------------------------------------------------------
-- public API (delegates to InfoPanel for visibility)
-------------------------------------------------------------------------------

function History:Toggle()
	if NS.InfoPanel:IsShown() and NS.InfoPanel:GetActiveTab() == "history" then
		NS.InfoPanel:Toggle()
	else
		NS.InfoPanel:ShowTab("history")
	end
end

function History:IsShown()
	return NS.InfoPanel:IsShown() and NS.InfoPanel:GetActiveTab() == "history"
end

function History:OnPPShow() end
function History:OnPPHide() end
function History:Anchor() end
function History:Create() end

function History:Init()
	local parent = NS.InfoPanel:AddTab("history", "History")
	createContent(parent)
	hookPP()
end
