setfenv(1, MRT243.env) local GlobalAddonName, ExRT = "MRT", MRT243.addon

BINDING_HEADER_ExRT = "Moonwell Raid Tools"
BINDING_NAME_EXRT_FIGHTLOG_OPEN = ExRT.L.BossWatcher
BINDING_NAME_EXRT_OPEN = ExRT.L.minimapmenu

local function make(name, command, description)
	_G["BINDING_NAME_CLICK "..name..":LeftButton"] = description
	local btn = CreateFrame("Button", name, nil, "SecureActionButtonTemplate")
	btn:SetAttribute("type", "macro")
	btn:SetAttribute("macrotext", command)
	btn:RegisterForClicks("AnyUp", "AnyDown")
end

-- there are no world markers on 2.4.3
for i=1,WORLD_MARKER1 and 8 or 0 do
	make("EXRTWM"..i, _G["SLASH_CLEAR_WORLD_MARKER1"].." "..i.."\n".._G["SLASH_WORLD_MARKER1"].." "..i, _G["WORLD_MARKER"..i])
end
if WORLD_MARKER1 then make("EXRTCWM", _G["SLASH_CLEAR_WORLD_MARKER1"].." 0", REMOVE_WORLD_MARKERS) end
make("EXRTTOGGLENOTE", "/rt note", ExRT.L.message)
for i=1,WORLD_MARKER1 and 8 or 0 do
	make("EXRTWM"..i.."CURSOR", _G["SLASH_WORLD_MARKER1"].." [@cursor] "..i, _G["WORLD_MARKER"..i].." @ ".._G["MOUSE_LABEL"])
end