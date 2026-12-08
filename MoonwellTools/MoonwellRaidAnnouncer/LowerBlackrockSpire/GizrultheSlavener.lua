-- Auto-generated server-driven boss registration.
-- Cast bars, phase changes and pull timers are pushed by the Moonwell server
-- and rendered by the ServerEvents plugin. This file only registers the
-- encounter so it shows up in the addon options and zone menu.

local boss = "Gizrul the Slavener"
local L = AceLibrary("AceLocale-2.2"):new("MoonwellRaidAnnouncer"..boss)
L:RegisterTranslations("enUS", function() return {
	cmd = boss,
} end)

local mod = MoonwellRaidAnnouncer:NewModule(boss)
mod.zonename = "Lower Blackrock Spire"
mod.enabletrigger = boss
mod.toggleoptions = {"bosskill"}
mod.revision = 1

function mod:OnEnable()
end
