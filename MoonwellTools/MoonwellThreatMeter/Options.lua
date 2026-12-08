local MINOR_VERSION = tonumber(("$Revision: 70598 $"):match("%d+"))
if MINOR_VERSION > MoonwellThreatMeter.MINOR_VERSION then MoonwellThreatMeter.MINOR_VERSION = MINOR_VERSION end

local rawset, rawget = _G.rawset, _G.rawget
local string_split = string.split
local skinDefaults = {
	Opacity = 1,
	Scale = 100,
	Clamp = true,
	Show = true,
	Bars = {
		Height = 16,
		Spacing = 1,
		StretchTextures = false,
		Animate = true,
		Texture = "Blizzard",
		NumBars = 10,
		Background = {
			Alpha = 0.25,
			Color = 0.2
		}		
	},
	Labels = {
		Positions = {
			Name = { anchor = "LEFT", offset = 10 },
			Threat = { anchor = "RIGHT", offset = -10 },
			TPS = { anchor = "RIGHT", offset = -100 }
		},
		Font = {
			Size = 10,
			Font = "Fritz Quadrata",
			Color = {r = 1, g = 1, b = 1, a = 1},
			Flags = ""
		},
		ShortNumbers = true
	},
	Frames = {
		Background = {
			Color = {r = 0, g = 0, b = 0, a = 1},
			Texture = "Blizzard Tooltip"
		},
		Border = {
			Color = {r = 0.15, g = 0.3, b = 0.65, a = 1},
			Texture = "Blizzard Tooltip"
		},
		Opacity = 1
	},
	Modules = {
		Height = 40,
		Hide = false
	},
	Title = {
		Hide = false,
		HideVersion = false,
		Height = 25
	},
}

local optionDefaults = {
	ActiveSkinName = "Default",
	Skin = skinDefaults,
	HideWhenNotActive = true,
	Lock = false,
	ShowWith = {
		Pet = true,
		Alone = false,
		Party = true,
		Raid = true,
		Resting = false,
		PVP = false,
		Dungeon = true
	},
	Classes = {
		["DRUID"] = true, 
		["HUNTER"] = true, 
		["MAGE"] = true, 
		["PALADIN"] = true, 
		["PET"] = true, 
		["PRIEST"] = true, 
		["ROGUE"] = true, 
		["SHAMAN"] = true, 
		["WARLOCK"] = true, 
		["WARRIOR"] = true
	},
	FuBar = {
		HideMinimapButton = false
	}
}

local function lookupTableValue(t, k)
	if not t then return nil end
	local tt, sk = string_split(".", k, 2)
	local st = t[tt]
	if tt == k then
		return st
	elseif sk and type(st) == "table" then
		if st then
			return lookupTableValue(st, sk)
		else
			return nil
		end
	else
		return nil
	end
end

local function setTableValue(t, k, v)
	if not t then return end
	local tt, sk = string_split(".", k, 2)
	if not sk then
		t[tt] = v
	elseif t[tt] then
		setTableValue(t[tt], sk, v)
	else
		t[tt] = {}
		setTableValue(t[tt], sk, v)
	end
end

local optionsStub = {}
MoonwellThreatMeter.optionsStub = optionsStub
MoonwellThreatMeter.Options = setmetatable({}, {
	__index = function(t, k)
		if optionsStub[k] ~= nil then return optionsStub[k] end
		local v = MoonwellThreatMeter:GetOption(k)
		if v == nil and k:find("^Skin.") and not k:find("^Skin.Frames") then
			v = MoonwellThreatMeter:GetOption(k:gsub("^Skin%.[^.]+%.", "Skin.Frames."))
		end
		optionsStub[k] = v
		return v
	end,
	__newindex = function(t, k, v)
		rawset(optionsStub, k, v)
		setTableValue(MoonwellThreatMeter.db.profile.options, k, v)
	end
})

function MoonwellThreatMeter:RegisterConfigDefaults(n, t)
	optionDefaults[n] = t
end

function MoonwellThreatMeter:RegisterOptions(n, t)
	-- Locked to SingleTarget mode: only its config section is exposed; the other
	-- modules (AOE/Healer/Overview) never get added to the options tree.
	if n ~= "SingleTarget" then return end
	assert(MoonwellThreatMeter.configOptions.args.modules[n] == nil)
	MoonwellThreatMeter.configOptions.args.modules.args[n] = t
end

function MoonwellThreatMeter:GetOption(k)
	local opt = lookupTableValue(self.db.profile.options, k)
	if opt ~= nil then
		self.Options[k] = opt
		return opt
	end
	opt = lookupTableValue(optionDefaults, k)
	if opt ~= nil then
		return opt
	end
	return nil
end

function MoonwellThreatMeter:SetOption(k, v)
	MoonwellThreatMeter.Options[k] = v
end

function MoonwellThreatMeter:ResetMemoizations()
	for key, _ in pairs(optionsStub) do
		optionsStub[key] = nil
	end
end

function MoonwellThreatMeter:ResetOption(k)
	local lv, lt
	local t = self.db.profile.options
	for key, _ in pairs(optionsStub) do
		if key:find(k) == 1 then
			optionsStub[key] = nil
		end
	end
	for v in k:gmatch("([^.]+)") do
		lt = t
		t = t[v]
		lv = v
		if not t then return end
	end
	lt[lv] = nil
end
