---@diagnostic disable: undefined-global, undefined-field
--[[-----------------------------------------------------------------------------
WeaponSwingTimer_MoonwellServer.lua

Feeds the player swing bars with the EXACT main/off-hand swing timing sent by
the Moonwell (mwcore) server instead of the client-side combat-log estimation
the addon normally does. The client never sees a per-hand swing event, so the
stock addon has to guess the off-hand swing moment from SWING_DAMAGE damage
lines -- which is imprecise and skips entirely on a 0-damage / fully-absorbed
hit. The server knows the real timer for both hands, so it just tells us.

Loaded LAST (after WeaponSwingTimer_Core.lua) so addon_data.player exists.

The server streams to the player themselves through CHAT_MSG_ADDON
(language ADDON). On this 2.4.3 client the "PREFIX\tbody" text is split for us,
so the event arrives as (prefix, message):

    SMSG_SWING       hand/remainingMs/totalMs   (hand 0 = main, 1 = off, 2 = ranged)
    SMSG_SWING_STOP  (empty - melee auto-attack ended, clear the melee bars)

  remainingMs : time left until the next swing of that hand
  totalMs     : full swing interval, already including haste/slow

Both values come straight from Unit::m_attackTimer / GetAttackTime, so a haste
proc (Flurry, haste buffs) or a slow rescales the bar the instant it lands, and
extra attacks (Windfury) correctly do NOT reset the main-hand bar.

For ranged (hand 2 -- hunter Auto Shot / wand Shoot) we anchor the hunter
module's own timer to the exact server shot time + ranged speed, instead of
letting it estimate the shot moment from cast events (which drifts with latency).
A two-handed weapon is just the main hand with no off-hand, so it needs nothing
special.
-------------------------------------------------------------------------------]]

local addon_name, addon_data = ...
addon_name = addon_name or "WeaponSwingTimer"
addon_data = addon_data or _G.WeaponSwingTimer_NS or {}
_G.WeaponSwingTimer_NS = addon_data

local player = addon_data.player
if not player then return end
local hunter = addon_data.hunter

local tonumber, string_match = tonumber, string.match
local UnitAttackSpeed = UnitAttackSpeed
local GetTime = GetTime

------------------------------------------------------------------------
-- Make the server the source of truth for the PLAYER bars WHEN it is feeding
-- us, with automatic fallback to the addon's own client-side estimation when
-- it is not (old server build, or just no packets yet).
--
-- While server packets are arriving we suppress the player's combat-log /
-- inventory estimation so it can't fight the feed, and our OnUpdate just counts
-- the bars down locally between packets and redraws (off-hand *existence* is
-- still read from the client; only the *timing* comes from the server). If no
-- SMSG_SWING has been seen for SERVER_TIMEOUT seconds we hand control back to
-- the original functions, so the addon still works on a server that doesn't
-- send the feed. The target/hunter modules are untouched.
------------------------------------------------------------------------
local orig_OnUpdate            = player.OnUpdate
local orig_OnCombatLog         = player.OnCombatLogUnfiltered
local orig_OnInventoryChange   = player.OnInventoryChange

local last_server_msg = -1000
local SERVER_TIMEOUT = 5        -- seconds without a packet => assume no server feed

local function server_active()
    return (GetTime() - last_server_msg) < SERVER_TIMEOUT
end

player.OnCombatLogUnfiltered = function(combat_info)
    if not server_active() and orig_OnCombatLog then orig_OnCombatLog(combat_info) end
end

player.OnInventoryChange = function()
    if not server_active() and orig_OnInventoryChange then orig_OnInventoryChange() end
end

player.OnUpdate = function(elapsed)
    if not server_active() then
        -- no server feed: behave exactly like the stock addon (client estimate)
        if orig_OnUpdate then orig_OnUpdate(elapsed) end
        return
    end
    if not character_player_settings.enabled then return end
    -- off-hand presence is known accurately client-side
    local _, off_speed = UnitAttackSpeed("player")
    player.has_offhand = (off_speed ~= nil and off_speed > 0)
    -- count the bars down locally for a smooth sweep between server packets
    player.UpdateMainSwingTimer(elapsed)
    player.UpdateOffSwingTimer(elapsed)
    player.UpdateVisualsOnUpdate()
end

------------------------------------------------------------------------
-- Same treatment for the HUNTER (ranged Auto Shot) bar. The stock hunter
-- module re-estimates and *resets* the shot timer every frame from movement,
-- last_shot_time and the "auto shot failed/delayed" quiet event (it jumps the
-- timer to auto_cast_time + 0.5). With the server feeding the exact ranged
-- timing those resets fight the feed and make the bar jitter at ~0 whenever a
-- shot is delayed. While the server is live we therefore only sweep the timer
-- down smoothly between packets and redraw -- no estimation, no resets -- and
-- fall back to the stock behaviour when no feed is present.
------------------------------------------------------------------------
local UnitClass = UnitClass
local GetUnitSpeed = GetUnitSpeed
local orig_hunter_OnUpdate     = hunter and hunter.OnUpdate
local orig_hunter_FailedQuiet  = hunter and hunter.OnUnitSpellCastFailedQuiet

if hunter then
    hunter.OnUpdate = function(elapsed)
        if not server_active() then
            if orig_hunter_OnUpdate then orig_hunter_OnUpdate(elapsed) end
            return
        end
        if not character_hunter_settings.enabled then return end
        hunter.has_moved = (GetUnitSpeed and GetUnitSpeed("player") > 0) or false
        -- smooth local sweep toward the next server packet (no ResetShotTimer)
        if hunter.shot_timer and hunter.shot_timer > 0 then
            hunter.shot_timer = hunter.shot_timer - elapsed
            if hunter.shot_timer < 0 then hunter.shot_timer = 0 end
        end
        -- keep the derived ranged cast-speed / GCD values fresh (cheap, no reset)
        local _, class = UnitClass("player")
        if class == "WARLOCK" or class == "MAGE" or class == "PRIEST" then
            hunter.auto_cast_time = 0.52
        elseif hunter.UpdateRangeCastSpeedModifier then
            hunter.UpdateRangeCastSpeedModifier()
            hunter.auto_cast_time = 0.52 * (hunter.range_cast_speed_modifer or 1)
        end
        local curr_time = GetTime()
        if hunter.spell_GCD_Time and (hunter.spell_GCD_Time + 1.5) > curr_time then
            hunter.spell_GCD = 1.5 - (curr_time - hunter.spell_GCD_Time)
        end
        hunter.auto_shot_ready = hunter.shot_timer <= (hunter.auto_cast_time or 0.5)
        hunter.UpdateVisualsOnUpdate()
    end

    -- The "auto shot delayed" +0.5 hack is redundant (and conflicting) under the
    -- server feed: the server already reports the real, delayed timer.
    hunter.OnUnitSpellCastFailedQuiet = function(unit, spell_id)
        if not server_active() and orig_hunter_FailedQuiet then
            orig_hunter_FailedQuiet(unit, spell_id)
        end
    end
end

------------------------------------------------------------------------
-- Apply an authoritative swing update from the server.
------------------------------------------------------------------------
local function HandleSwing(message)
    local hand, remaining_ms, total_ms = string_match(message, "^(%d+)/(%d+)/(%d+)$")
    hand = tonumber(hand)
    remaining_ms = tonumber(remaining_ms)
    total_ms = tonumber(total_ms)
    if not hand or not remaining_ms or not total_ms or total_ms <= 0 then
        return
    end

    last_server_msg = GetTime()             -- server feed is live: take over

    local remaining = remaining_ms / 1000
    local total = total_ms / 1000

    if hand == 0 then
        player.main_weapon_speed = total
        player.main_swing_timer = remaining
    elseif hand == 1 then
        player.has_offhand = true
        player.off_weapon_speed = total
        player.off_swing_timer = remaining
    elseif hand == 2 and hunter then
        -- Ranged (Auto Shot / wand Shoot). Anchor the hunter module to the exact
        -- server data: ranged speed + the real shot moment. The packet arrives
        -- both on a fresh shot (remaining == total) and on a mid-flight haste
        -- change (remaining < total), so derive last_shot_time from how long ago
        -- the shot was -- that keeps it correct in both cases. Everything the
        -- hunter module derives from these (the auto-cast window, the GCD-tinted
        -- cooldown bar, the multi-shot clip bar) is then exact too.
        hunter.range_speed = total
        hunter.shot_timer = remaining
        hunter.last_shot_time = GetTime() - (total - remaining)
        hunter.auto_shot_ready = remaining <= (hunter.auto_cast_time or 0.5)
    end
end

local function HandleSwingStop()
    last_server_msg = GetTime()             -- still a live server signal
    -- Do NOT zero the bars. In WoW the swing timer keeps running when you stop
    -- attacking (e.g. you lost your target on Escape) -- the weapon keeps
    -- charging and the timer ticks down to ready on its own. We just stop
    -- getting fresh SMSG_SWING packets, so the bars finish counting down
    -- locally to "ready" instead of snapping there the instant you lose target.
end

------------------------------------------------------------------------
-- Event plumbing. CHAT_MSG_ADDON also still populates the legacy arg1/arg2
-- globals on 2.4.3, so we fall back to them just like MoonwellThreatMeter does.
------------------------------------------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:SetScript("OnEvent", function(self, event, prefix, message)
    prefix = prefix or arg1
    message = message or arg2
    if not prefix then return end

    if prefix == "SMSG_SWING" then
        HandleSwing(message or arg2 or "")
    elseif prefix == "SMSG_SWING_STOP" then
        HandleSwingStop()
    end
end)
