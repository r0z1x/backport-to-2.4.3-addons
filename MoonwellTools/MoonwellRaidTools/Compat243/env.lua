-- The 2.4.3 (build 8606) layer of MRT.
--
-- MRT is written for the modern client. Its files run in their own environment (MRT243.env): what is put
-- there answers the modern calls, everything else falls through to the real globals, and what MRT itself
-- writes as a global (VMRT, SLASH_*, BINDING_*) lands in the real globals. Nothing here is visible to
-- another addon.
--
-- This file: the environment and the Lua helpers. widgets.lua - the frames, api.lua - the functions,
-- events.lua - the events and the combat log.

local G = _G
MRT243 = { env = {}, addon = {} }
-- MRT is a part of Moonwell Tools: the addon that loads it, and the folder of its files under Interface\AddOns
MRT243.HOST = "MoonwellTools"
MRT243.DIR = "MoonwellTools\\MoonwellRaidTools"
local E = MRT243.env
E._G = E

local type, pairs, select, unpack, tonumber, tostring, setmetatable = type, pairs, select, unpack, tonumber, tostring, setmetatable
local floor = math.floor
local strfind, strmatch, gsub, format = string.find, string.match, string.gsub, string.format

MRT243.QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
MRT243.MEDIA = "Interface\\AddOns\\"..MRT243.DIR.."\\Compat243\\media\\"
local QUESTION, MEDIA = MRT243.QUESTION, MRT243.MEDIA

--------------------------------------------------------------------------------
-- Lua
--------------------------------------------------------------------------------
-- the 5.1 xpcall takes no arguments for the function
function E.xpcall(func, handler, ...)
	local n = select("#", ...)
	if n == 0 then
		return xpcall(func, handler)
	end
	local args = { ... }
	return xpcall(function() return func(unpack(args, 1, n)) end, handler)
end

function E.loadstring(text, name)
	local func, err = loadstring(text, name)
	if func then
		setfenv(func, E)
	end
	return func, err
end

function E.debugstack(first, ...)
	if type(first) == "thread" then
		return ""
	elseif first == nil then
		return debugstack(2)
	end
	return debugstack(first, ...)
end

-- the limit of pieces is done here: the strsplit of 2.4.3 may not know it
local nativeSplit = strsplit
function E.strsplit(sep, text, limit)
	if not limit then
		return nativeSplit(sep, text)
	end
	local res, n, pos = {}, 0, 1
	while n < limit - 1 do
		local at
		for i = pos, #text do
			if strfind(sep, text:sub(i, i), 1, true) then
				at = i
				break
			end
		end
		if not at then
			break
		end
		n = n + 1
		res[n] = text:sub(pos, at - 1)
		pos = at + 1
	end
	n = n + 1
	res[n] = text:sub(pos)
	return unpack(res, 1, n)
end

E.table = setmetatable({ wipe = wipe }, { __index = table })
E.string = setmetatable({ split = E.strsplit, trim = strtrim, join = strjoin }, { __index = string })

function E.CopyTable(t)
	local res = {}
	for k, v in pairs(t) do
		res[k] = type(v) == "table" and E.CopyTable(v) or v
	end
	return res
end

function E.MergeTable(dest, source)
	for k, v in pairs(source) do
		dest[k] = v
	end
end

function E.tInvert(t)
	local res = {}
	for k, v in pairs(t) do
		res[v] = k
	end
	return res
end

function E.fastrandom(...)
	return math.random(...)
end

--------------------------------------------------------------------------------
-- Textures and texts
--------------------------------------------------------------------------------
-- files of the later clients and what stands for them here
local NOFILE = {
	["interface\\dialogframe\\ui-dialogbox-background-dark"] = "Interface\\DialogFrame\\UI-DialogBox-Background",
	["interface\\dialogframe\\ui-dialog-icon-alertnew"] = "Interface\\DialogFrame\\DialogAlertIcon",
	["interface\\paperdollinfoframe\\ui-gearmanager-border"] = "Interface\\DialogFrame\\UI-DialogBox-Border",
	["interface\\paperdollinfoframe\\ui-gearmanager-title-background"] = "Interface\\DialogFrame\\UI-DialogBox-Background",
	["interface\\common\\ui-searchbox-icon"] = "Interface\\Icons\\INV_Misc_Spyglass_02",
	["interface\\cursor\\ui-cursor-move"] = "Interface\\Cursor\\Point",
	["interface\\spellactivationoverlay\\iconalert"] = "Interface\\AddOns\\"..MRT243.DIR.."\\libs\\LibCustomGlow-1.0\\IconAlert",
	["interface\\raidframe\\raid-bar-hp-fill"] = "Interface\\TargetingFrame\\UI-StatusBar",
}
-- a path of the time MRT was an addon of its own (kept in the saved settings) leads into Moonwell Tools
-- and so does the short MoonwellTools\MRT of the first install, before the folder got the full name
local OLD_DIR = "^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Aa][Dd][Dd][Oo][Nn][Ss]\\[Mm][Rr][Tt]\\"
local SHORT_DIR = "^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Aa][Dd][Dd][Oo][Nn][Ss]\\[Mm][Oo][Oo][Nn][Ww][Ee][Ll][Ll][Tt][Oo][Oo][Ll][Ss]\\[Mm][Rr][Tt]\\"
function MRT243.MovedPath(path)
	if type(path) ~= "string" then
		return path
	end
	path = gsub(path, "/", "\\")		-- the client finds no file by a path with the other slash
	local to = "Interface\\AddOns\\"..gsub(MRT243.DIR, "%%", "%%%%").."\\"
	path = gsub(path, OLD_DIR, to)
	return (gsub(path, SHORT_DIR, to))
end
-- the saved settings themselves: the options show the path of a chosen sound as it is kept
function MRT243.MoveSaved(t, seen)
	seen = seen or {}
	if type(t) ~= "table" or seen[t] then
		return
	end
	seen[t] = true
	for k, v in pairs(t) do
		if type(v) == "table" then
			MRT243.MoveSaved(v, seen)
		elseif type(v) == "string" and strfind(v, "^[Ii]nterface[\\/][Aa]dd[Oo]ns[\\/]") then
			t[k] = MRT243.MovedPath(v)
		end
	end
end
local function fileOf(tex)
	if type(tex) == "string" then
		local id = strmatch(tex, "^%d+$")
		if not id then
			tex = MRT243.MovedPath(tex)
			return NOFILE[tex:lower()] or tex
		end
		tex = tonumber(id)
	end
	if type(tex) ~= "number" then
		return tex
	end
	return MRT243.icons[tex] or QUESTION
end
MRT243.FileOf = fileOf

local ATLAS = {
	["groupfinder-icon-role-large-tank"] = { MEDIA .. "role_tank" },
	["groupfinder-icon-role-large-heal"] = { MEDIA .. "role_healer" },
	["groupfinder-icon-role-large-dps"] = { MEDIA .. "role_damager" },
	["roleicon-tiny-tank"] = { MEDIA .. "role_tank" },
	["roleicon-tiny-healer"] = { MEDIA .. "role_healer" },
	["roleicon-tiny-dps"] = { MEDIA .. "role_damager" },
	["None"] = { "Interface\\Buttons\\UI-GroupLoot-Pass-Up" },
	["lootroll-icon-pass"] = { "Interface\\Buttons\\UI-GroupLoot-Pass-Up" },
	["lootroll-rollicon-yourolled-greed"] = { "Interface\\Buttons\\UI-GroupLoot-Coin-Up" },
	["lootroll-rollicon-yourolled-need"] = { "Interface\\Buttons\\UI-GroupLoot-Dice-Up" },
	["questlog-questtypeicon-raid"] = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" },
	["unitframeicon-chromietime"] = { "Interface\\Icons\\INV_Misc_PocketWatch_01" },
	["shipmissionicon-bonus-mapbadge"] = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" },
	["charactercreate-newlabel"] = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" },
	["ping_chat_warning"] = { "Interface\\DialogFrame\\DialogAlertIcon" },
	["challengemode-chest"] = { "Interface\\Icons\\INV_Box_02" },
	["npe_arrowdown"] = { "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up" },
	["_collections-background-line"] = { 1, 1, 1, 0.15 },
	-- the soft shadows of the collections window have no file here
	["collections-background-shadow-large"] = { 0, 0, 0, 0 },
	["collections-background-shadow-small"] = { 0, 0, 0, 0 },
}
for _, class in pairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
	ATLAS["classicon-" .. class:lower()] = { MEDIA .. "class_" .. class }
end
local function atlasOf(name)
	if type(name) ~= "string" then
		return
	end
	return ATLAS[name] or ATLAS[name:lower()]
end
MRT243.AtlasOf = atlasOf

-- In a text |T123456:16|t names a file by number and |A:name:16:16|a an atlas, and a crop inside |T would draw the
-- whole file: all of them are brought to |Tfile:size|t.
local CLASS_CROP = {}
for class, c in pairs(CLASS_ICON_TCOORDS) do
	CLASS_CROP[floor(c[1] * 256) .. ":" .. floor(c[3] * 256)] = class
end
local function fixT(path, rest)
	path = fileOf(path)
	if rest == "" then
		rest = ":0"
	end
	local h, w, _, _, tw, th, l, _, t = nativeSplit(":", rest:sub(2))
	if tonumber(tw) and tonumber(th) and tonumber(l) and tonumber(t) then
		local low = path:lower()
		if strfind(low, "ui%-charactercreate%-classes") then
			local class = CLASS_CROP[l .. ":" .. t]
			if class then
				path = MEDIA .. "class_" .. class
			end
		elseif strfind(low, "ui%-raidtargetingicons$") then
			path = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. (floor(l / tw * 4 + 0.5) + floor(t / th * 4 + 0.5) * 4 + 1)
		end
		rest = ":" .. h .. ":" .. w
	end
	return "|T" .. path .. rest .. "|t"
end
local function fixA(name, rest)
	local tex = atlasOf(name)
	if not tex or type(tex[1]) ~= "string" then
		return ""
	end
	return "|T" .. tex[1] .. ":" .. (strmatch(rest, "^:(%d+)") or "0") .. "|t"
end
function MRT243.FixText(text)
	if type(text) ~= "string" then
		return text
	end
	if strfind(text, "|T", 1, true) then
		text = gsub(text, "|T([^:|]*)([^|]*)|t", fixT)
	end
	if strfind(text, "|A", 1, true) then
		text = gsub(text, "|A:([^:|]*)([^|]*)|a", fixA)
	end
	return text
end

--------------------------------------------------------------------------------
-- Colours
--------------------------------------------------------------------------------
local Color = {}
Color.__index = Color
function Color:GetRGB() return self.r, self.g, self.b end
function Color:GetRGBA() return self.r, self.g, self.b, self.a end
function Color:SetRGBA(r, g, b, a) self.r, self.g, self.b, self.a = r, g, b, a or 1 end
function Color:GenerateHexColor()
	return format("ff%02x%02x%02x", floor(self.r * 255 + 0.5), floor(self.g * 255 + 0.5), floor(self.b * 255 + 0.5))
end
function Color:WrapTextInColorCode(text) return "|c" .. self:GenerateHexColor() .. text .. "|r" end
function E.CreateColor(r, g, b, a)
	return setmetatable({ r = r, g = g, b = b, a = a or 1 }, Color)
end

E.RAID_CLASS_COLORS = {}
for class, c in pairs(RAID_CLASS_COLORS) do
	local color = E.CreateColor(c.r, c.g, c.b)
	color.colorStr = color:GenerateHexColor()
	E.RAID_CLASS_COLORS[class] = color
end
