local addon_name, addon_data = ...
addon_name = addon_name or "WeaponSwingTimer"
addon_data = addon_data or _G.WeaponSwingTimer_NS or {}
_G.WeaponSwingTimer_NS = addon_data
local L = addon_data.localization_table

addon_data.player = {}

-- How long before the swing lands the seal-twist window opens (seconds). This is
-- when Seal of Blood has to go out so it is up when the swing connects.
local SEAL_TWIST_WINDOW = 0.5

-- Seal of Blood cannot be pressed until the GCD from Seal of Command has run out,
-- so SoC has to go out one GCD before the SoB window: any later and the GCD is
-- still running when the swing lands, any earlier and the twist is wasted. These
-- pad the GCD on both sides (with a 1.5s GCD that is the familiar 1.6s .. 2.1s).
local SOC_WINDOW_LATE_PAD = 0.1
local SOC_WINDOW_EARLY_PAD = 0.6

-- Seals are spells, so spell haste (Bloodlust, Wrath of Air, haste rating) shortens
-- their GCD, down to the 1.0s floor. The API has no "current GCD" call, so learn it
-- from the last GCD the client actually reported and fall back to the 1.5s default.
local GCD_DEFAULT = 1.5
local GCD_FLOOR = 1.0
local observed_gcd = GCD_DEFAULT

-- The seal that has to be up for the twist window to count. All ranks share one
-- name, so resolve it once from the rank-1 spell id (localized) and match on that.
local SEAL_OF_COMMAND_ID = 20375
local seal_name = nil
-- UnitBuff() over 32 slots every frame is wasteful; the aura can't come and go
-- faster than a global cooldown, so a 0.1s cache is well inside the twist window.
local seal_active, seal_checked_at = false, 0

local function SealName()
    seal_name = seal_name or GetSpellInfo(SEAL_OF_COMMAND_ID) or "Seal of Command"
    return seal_name
end

local function PlayerHasSeal()
    local now = GetTime()
    if now - seal_checked_at < 0.1 then
        return seal_active
    end
    seal_checked_at = now
    local seal = SealName()
    seal_active = false
    for i = 1, 32 do
        local name = UnitBuff("player", i)
        if not name then
            break
        end
        if name == seal then
            seal_active = true
            break
        end
    end
    return seal_active
end

-- Where on the main-hand bar a given "time left on the swing" lands, honouring the
-- fill_empty setting that mirrors the bar.
local function SwingTimerToX(timer, speed, settings)
    local x = settings.width - (settings.width * (timer / speed))
    if not settings.fill_empty then
        x = settings.width - x
    end
    return x
end

-- Seals carry no cooldown of their own, so whatever GetSpellCooldown reports for one
-- is the global cooldown, haste included. Anything outside [1.0s, 1.5s] is not a GCD
-- (a real cooldown, or a stale value), so it is neither honoured nor remembered.
local function OnGlobalCooldown()
    local start, duration = GetSpellCooldown(SealName())
    if not start or start == 0 or not duration or duration == 0 then
        return false
    end
    if duration < GCD_FLOOR or duration > GCD_DEFAULT then
        return false
    end
    observed_gcd = duration
    return (GetTime() - start) < duration
end

-- The GCD the SoC window has to be placed around. Sampling it needs a GCD to be
-- running, so poll on every frame the twist markers are drawn and reuse the last
-- known value in between; haste only ever changes it between casts anyway.
local function CurrentGCD()
    OnGlobalCooldown()
    return observed_gcd
end

--[[============================================================================================]]--
--[[===================================== SETTINGS RELATED =====================================]]--
--[[============================================================================================]]--

addon_data.player.default_settings = {
	enabled = true,
	width = 300,
	height = 12,
	fontsize = 10,
    point = "CENTER",
	rel_point = "CENTER",
	x_offset = 0,
	y_offset = -200,
	in_combat_alpha = 1.0,
	ooc_alpha = 0.25,
	backplane_alpha = 0.5,
	is_locked = false,
    show_left_text = true,
    show_right_text = true,
	show_offhand = true,
    show_sync = true,
    seal_twist = false,
    show_border = false,
    classic_bars = true,
    fill_empty = true,
    main_r = 0.1, main_g = 0.1, main_b = 0.9, main_a = 1.0,
    main_text_r = 1.0, main_text_g = 1.0, main_text_b = 1.0, main_text_a = 1.0,
    off_r = 0.1, off_g = 0.1, off_b = 0.9, off_a = 1.0,
    off_text_r = 1.0, off_text_g = 1.0, off_text_b = 1.0, off_text_a = 1.0,
    sync_r = 0.2, sync_g = 1.0, sync_b = 0.2,
    sync_fontsize = 12,
}

addon_data.player.class = select(2, UnitClass("player"))
addon_data.player.guid = UnitGUID("player")

addon_data.player.main_swing_timer = 0.00001
addon_data.player.prev_main_weapon_speed = 2
addon_data.player.main_weapon_speed = 2
addon_data.player.main_weapon_id = GetInventoryItemID("player", 16)
addon_data.player.main_speed_changed = false
addon_data.player.extra_attacks_flag = false

addon_data.player.off_swing_timer = 0.00001
addon_data.player.prev_off_weapon_speed = 2
addon_data.player.off_weapon_speed = 2
addon_data.player.off_weapon_id = GetInventoryItemID("player", 17)
addon_data.player.has_offhand = false
addon_data.player.off_speed_changed = false

addon_data.player.LoadSettings = function()
    -- If the carried over settings dont exist then make them
    if not character_player_settings then
        character_player_settings = {}
    end
    -- If the carried over settings aren't set then set them to the defaults
    for setting, value in pairs(addon_data.player.default_settings) do
        if character_player_settings[setting] == nil then
            character_player_settings[setting] = value
        end
    end
    -- Update settings that dont change unless the interface is reloaded
    addon_data.player.class = select(2, UnitClass("player"))
    addon_data.player.guid = UnitGUID("player")
end

addon_data.player.RestoreDefaults = function()
    for setting, value in pairs(addon_data.player.default_settings) do
        character_player_settings[setting] = value
    end
    addon_data.player.UpdateVisualsOnSettingsChange()
    addon_data.player.UpdateConfigPanelValues()
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--
addon_data.player.OnUpdate = function(elapsed)
    if character_player_settings.enabled then
        -- Update the weapon speed
        addon_data.player.UpdateMainWeaponSpeed()
        addon_data.player.UpdateOffWeaponSpeed()
        -- FIXME: Temp fix until I can nail down the divide by zero error
        if addon_data.player.main_weapon_speed == 0 then
            addon_data.player.main_weapon_speed = 2
        end
        if addon_data.player.off_weapon_speed == 0 then
            addon_data.player.off_weapon_speed = 2
        end
		
			
        -- If the weapon speed changed for either hand then a buff occured and we need to modify the timers
        if addon_data.player.main_speed_changed or addon_data.player.off_speed_changed then
            local main_multiplier = addon_data.player.main_weapon_speed / addon_data.player.prev_main_weapon_speed
            addon_data.player.main_swing_timer = addon_data.player.main_swing_timer * main_multiplier
            if addon_data.player.has_offhand then
				if addon_data.player.prev_off_weapon_speed == 0 then
					addon_data.player.prev_off_weapon_speed = 2
				end
                local off_multiplier = addon_data.player.off_weapon_speed / addon_data.player.prev_off_weapon_speed
                addon_data.player.off_swing_timer = addon_data.player.off_swing_timer * off_multiplier
            end
        end
        -- Update the main hand swing timer
        addon_data.player.UpdateMainSwingTimer(elapsed)
        -- Update the off hand swing timer
        addon_data.player.UpdateOffSwingTimer(elapsed)
        -- Update the visuals
        addon_data.player.UpdateVisualsOnUpdate()
    end
end

addon_data.player.OnInventoryChange = function()
    local new_main_guid = GetInventoryItemID("player", 16)
    local new_off_guid = GetInventoryItemID("player", 17)
    -- Check for a main hand weapon change
    if addon_data.player.main_weapon_id ~= new_main_guid then
        addon_data.player.UpdateMainWeaponSpeed()
        addon_data.player.ResetMainSwingTimer()
    end
    addon_data.player.main_weapon_id = new_main_guid
    -- Check for an off hand weapon change
    if addon_data.player.off_weapon_id ~= new_off_guid then
        addon_data.player.UpdateOffWeaponSpeed()
        addon_data.player.ResetOffSwingTimer()
    end
    addon_data.player.off_weapon_id = new_off_guid
end

addon_data.player.OnCombatLogUnfiltered = function(combat_info)
    local _, event, _, source_guid, _, _, _, dest_guid, _, _, _, _, spell_name, _ = unpack(combat_info)
    if (source_guid == addon_data.player.guid) then
	
	-- added check for extra attacks that would accidently reset the swing timer, reset by a sucessful
		if (event == "SPELL_EXTRA_ATTACKS") then
			addon_data.player.extra_attacks_flag = true
		end
        if (event == "SWING_DAMAGE") then
            local _, _, _, _, _, _, _, _, _, is_offhand = select(12, unpack(combat_info))
            if is_offhand then
                addon_data.player.ResetOffSwingTimer()
            else
				if (addon_data.player.extra_attacks_flag == false) then
					addon_data.player.ResetMainSwingTimer()
				end
				addon_data.player.extra_attacks_flag = false
            end
        elseif (event == "SWING_MISSED") then
            local miss_type, is_offhand = select(12, unpack(combat_info))
            addon_data.core.MissHandler("player", miss_type, is_offhand)
        elseif (event == "SPELL_DAMAGE") or (event == "SPELL_MISSED") then
            local spell_id -- 2.4.3: GetSpellInfo has no spell id to give (slot 7 is the cast time)
            addon_data.core.SpellHandler("player", spell_id)
        end
    end
    
end

addon_data.player.ResetMainSwingTimer = function()
    addon_data.player.main_swing_timer = addon_data.player.main_weapon_speed
end

addon_data.player.ResetOffSwingTimer = function()
    if addon_data.player.has_offhand then
        addon_data.player.off_swing_timer = addon_data.player.off_weapon_speed
    end
end

addon_data.player.ZeroizeSwingTimers = function()
    addon_data.player.main_swing_timer = 0.0001
    addon_data.player.off_swing_timer = 0.0001
end

addon_data.player.UpdateMainSwingTimer = function(elapsed)
    if character_player_settings.enabled then
        if addon_data.player.main_swing_timer > 0 then
            addon_data.player.main_swing_timer = addon_data.player.main_swing_timer - elapsed
            if addon_data.player.main_swing_timer < 0 then
                addon_data.player.main_swing_timer = 0
            end
        end
    end
end

addon_data.player.UpdateOffSwingTimer = function(elapsed)
    if character_player_settings.enabled then
        if addon_data.player.has_offhand then
            if addon_data.player.off_swing_timer > 0 then
                addon_data.player.off_swing_timer = addon_data.player.off_swing_timer - elapsed
                if addon_data.player.off_swing_timer < 0 then
                    addon_data.player.off_swing_timer = 0
                end
            end
        end
    end
end

addon_data.player.UpdateMainWeaponSpeed = function()
    addon_data.player.prev_main_weapon_speed = addon_data.player.main_weapon_speed
    addon_data.player.main_weapon_speed, _ = UnitAttackSpeed("player")
    if addon_data.player.main_weapon_speed ~= addon_data.player.prev_main_weapon_speed then
        addon_data.player.main_speed_changed = true
    else
        addon_data.player.main_speed_changed = false
    end
end

addon_data.player.UpdateOffWeaponSpeed = function()
	if addon_data.player.off_weapon_speed == nil then
		addon_data.player.prev_off_weapon_speed = 2
	else
		addon_data.player.prev_off_weapon_speed = addon_data.player.off_weapon_speed
	end
    _, addon_data.player.off_weapon_speed = UnitAttackSpeed("player")
    -- Check to see if we have an off-hand
    if (not addon_data.player.off_weapon_speed) or (addon_data.player.off_weapon_speed == 0) then
        addon_data.player.has_offhand = false
    else
        addon_data.player.has_offhand = true
    end
    if addon_data.player.off_weapon_speed ~= addon_data.player.prev_off_weapon_speed then
        addon_data.player.off_speed_changed = true
    else
        addon_data.player.off_speed_changed = false
    end
end

--[[============================================================================================]]--
--[[===================================== VISUALS RELATED ======================================]]--
--[[============================================================================================]]--
addon_data.player.UpdateVisualsOnUpdate = function()
    local settings = character_player_settings
    local frame = addon_data.player.frame
    if settings.enabled then
        local main_speed = addon_data.player.main_weapon_speed
        local main_timer = addon_data.player.main_swing_timer
        -- FIXME: Handle divide by 0 error
        if main_speed == 0 then
            main_speed = 2
        end
        -- Update the main bars width
        main_width = math.min(settings.width - (settings.width * (main_timer / main_speed)), settings.width)
        if not settings.fill_empty then
            main_width = settings.width - main_width + 0.001
        end
        frame.main_bar:SetWidth(main_width)
        frame.main_spark:SetPoint('TOPLEFT', main_width - 8, 0)
        if main_width == settings.width or not settings.classic_bars or main_width == 0.001 then
            frame.main_spark:Hide()
        else
            frame.main_spark:Show()
        end
        -- Seal twist: put a tick where the bar stands SEAL_TWIST_WINDOW before the
        -- swing lands, and colour the bar red until the fill crosses it, green after.
        if settings.seal_twist and main_speed > SEAL_TWIST_WINDOW then
            local twist_x = SwingTimerToX(SEAL_TWIST_WINDOW, main_speed, settings)
            frame.main_twist_marker:ClearAllPoints()
            frame.main_twist_marker:SetPoint('TOPLEFT', frame, 'TOPLEFT', math.max(twist_x - 1, 0), 0)
            frame.main_twist_marker:Show()
            frame.main_twist_icon:Show()
            -- The Seal of Command window sits a GCD earlier, and haste shortens the
            -- GCD, so it slides toward the swing as the paladin speeds up. A weapon
            -- too fast to fit it leaves no room to twist, so only the tick is drawn.
            local gcd = CurrentGCD()
            local soc_early = gcd + SOC_WINDOW_EARLY_PAD
            local soc_late = gcd + SOC_WINDOW_LATE_PAD
            if main_speed > soc_early then
                local early_x = SwingTimerToX(soc_early, main_speed, settings)
                local late_x = SwingTimerToX(soc_late, main_speed, settings)
                frame.main_soc_band:ClearAllPoints()
                frame.main_soc_band:SetPoint('TOPLEFT', frame, 'TOPLEFT', math.min(early_x, late_x), 0)
                frame.main_soc_band:SetWidth(math.max(math.abs(late_x - early_x), 1))
                frame.main_soc_band:Show()
                frame.main_soc_icon:Show()
            else
                frame.main_soc_band:Hide()
                frame.main_soc_icon:Hide()
            end
            if main_timer <= 0 then
                -- Idle (no swing pending): leave the bar its configured colour.
                frame.main_bar:SetVertexColor(settings.main_r, settings.main_g, settings.main_b, settings.main_a)
            elseif main_timer <= SEAL_TWIST_WINDOW and PlayerHasSeal() and not OnGlobalCooldown() then
                frame.main_bar:SetVertexColor(0.1, 0.9, 0.1, settings.main_a)
            else
                frame.main_bar:SetVertexColor(0.9, 0.1, 0.1, settings.main_a)
            end
        elseif settings.seal_twist then
            -- Weapon swings faster than the twist window; the tick has nowhere to go.
            frame.main_twist_marker:Hide()
            frame.main_twist_icon:Hide()
            frame.main_soc_band:Hide()
            frame.main_soc_icon:Hide()
        end
        -- Update the main bars text
        frame.main_left_text:SetText(L["Main-Hand"])
        frame.main_right_text:SetText(tostring(addon_data.utils.SimpleRound(main_timer, 0.1)))
        -- Update the off hand bar
        if addon_data.player.has_offhand and settings.show_offhand then
            frame.off_bar:Show()
            if settings.show_left_text then
                frame.off_left_text:Show()
            else
                frame.off_left_text:Hide()
            end
            if settings.show_right_text then
                frame.off_right_text:Show()
            else
                frame.off_right_text:Hide()
            end
            local off_speed = addon_data.player.off_weapon_speed
            local off_timer = addon_data.player.off_swing_timer
            -- FIXME: Handle divide by 0 error
            if off_speed == 0 then
                off_speed = 2
            end
            -- Update the off-hand bar's width
            off_width = math.min(settings.width - (settings.width * (off_timer / off_speed)), settings.width)
            if not settings.fill_empty then
                off_width = settings.width - off_width + 0.001
            end
            frame.off_bar:SetWidth(off_width)
            frame.off_spark:SetPoint('BOTTOMLEFT', off_width - 8, 0)
            if off_width == settings.width or not settings.classic_bars or off_width == 0.001  then
                frame.off_spark:Hide()
            else
                frame.off_spark:Show()
            end
            -- Update the off-hand bar's text
            frame.off_left_text:SetText(L["Off-Hand"])
            frame.off_right_text:SetText(tostring(addon_data.utils.SimpleRound(off_timer, 0.1)))
        else
            frame.off_bar:Hide()
            frame.off_left_text:Hide()
            frame.off_right_text:Hide()
        end
        -- Update the frame's appearance based on settings
        if addon_data.player.has_offhand and character_player_settings.show_offhand then
            frame:SetHeight((settings.height * 2) + 2)
        else
            frame:SetHeight(settings.height)
        end
        -- "synchronized": main-hand and off-hand next swings within 0.5s of each
        -- other (only meaningful while dual-wielding and actually swinging)
        if frame.sync_text then
            -- Synchronized: shown continuously while both swing timers are running
            -- and the next main-hand and off-hand swings are within 0.5s of each
            -- other (i.e. the hands' phase offset is <= 0.5s).
            if settings.show_sync and addon_data.player.has_offhand and settings.show_offhand
               and addon_data.core.in_combat
               and addon_data.player.main_swing_timer > 0 and addon_data.player.off_swing_timer > 0
               and math.abs(addon_data.player.main_swing_timer - addon_data.player.off_swing_timer) <= 0.5 then
                frame.sync_text:Show()
            else
                frame.sync_text:Hide()
            end
        end
        -- Update the alpha
        if addon_data.core.in_combat then
            frame:SetAlpha(settings.in_combat_alpha)
        else
            frame:SetAlpha(settings.ooc_alpha)
        end
    end
end

addon_data.player.UpdateVisualsOnSettingsChange = function()
    local frame = addon_data.player.frame
    local settings = character_player_settings
    if settings.enabled then
        frame:Show()
        frame:ClearAllPoints()
        frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)
        frame:SetWidth(settings.width)
        if settings.show_border then
            frame.backplane:SetBackdrop({
                bgFile = "Interface/Tooltips/UI-Tooltip-Background", 
                edgeFile = "Interface/Tooltips/UI-Tooltip-Border", 
                tile = true, tileSize = 16, edgeSize = 12, 
                insets = { left = 8, right = 8, top = 8, bottom = 8}})
        else
            frame.backplane:SetBackdrop({
                bgFile = "Interface/Tooltips/UI-Tooltip-Background", 
                edgeFile = nil, 
                tile = true, tileSize = 16, edgeSize = 16, 
                insets = { left = 8, right = 8, top = 8, bottom = 8}})
        end
        frame.backplane:SetBackdropColor(0,0,0,settings.backplane_alpha)
        if frame.sync_text then
            -- Guard the font size: SetFont with 0/nil/garbage leaves the text
            -- unrendered (and `0 or x` keeps 0 since 0 is truthy in Lua), so
            -- validate and self-heal a bad value back to the main font size.
            local sfs = math.floor(tonumber(settings.sync_fontsize) or 0)
            if sfs < 4 then sfs = settings.fontsize or 12; settings.sync_fontsize = sfs end
            frame.sync_text:SetFont("Fonts/FRIZQT__.ttf", sfs)
            frame.sync_text:SetTextColor(settings.sync_r or 0.2, settings.sync_g or 1.0, settings.sync_b or 0.2, 1.0)
        end
        frame.main_bar:SetPoint("TOPLEFT", 0, 0)
        frame.main_bar:SetHeight(settings.height)
        if settings.classic_bars then
            frame.main_bar:SetTexture('Interface/TargetingFrame/UI-StatusBar')
        else
            frame.main_bar:SetTexture('Interface/Tooltips/UI-Tooltip-Background')
        end
        frame.main_bar:SetVertexColor(settings.main_r, settings.main_g, settings.main_b, settings.main_a)
        frame.main_spark:SetSize(16, settings.height)
        -- The seal-twist tick spans the main-hand bar; OnUpdate places and shows it.
        if frame.main_twist_marker then
            frame.main_twist_marker:SetHeight(settings.height)
            frame.main_twist_marker:SetColorTexture(1, 1, 1, 0.9)
            local icon_size = math.max(settings.height + 4, 12)
            frame.main_twist_icon:SetSize(icon_size, icon_size)
            frame.main_soc_band:SetHeight(settings.height)
            frame.main_soc_band:SetColorTexture(1, 0.82, 0, 0.35)
            frame.main_soc_icon:SetSize(icon_size, icon_size)
            -- All Seal of Command ranks share an icon. The client only knows it if the
            -- spell is in the spellbook, so keep the texture unset (invisible) otherwise.
            local soc_icon = GetSpellTexture(SealName())
            if soc_icon then
                frame.main_soc_icon:SetTexture(soc_icon)
            end
            if not settings.seal_twist then
                frame.main_twist_marker:Hide()
                frame.main_twist_icon:Hide()
                frame.main_soc_band:Hide()
                frame.main_soc_icon:Hide()
            end
        end
        frame.main_left_text:SetPoint("TOPLEFT", 2, -(settings.height / 2) + (settings.fontsize / 2))
        frame.main_left_text:SetTextColor(settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
		frame.main_left_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
	
        frame.main_right_text:SetPoint("TOPRIGHT", -5, -(settings.height / 2) + (settings.fontsize / 2))
        frame.main_right_text:SetTextColor(settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
		frame.main_right_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)

        frame.off_bar:SetPoint("BOTTOMLEFT", 0, 0)
        frame.off_bar:SetHeight(settings.height)
        if settings.classic_bars then
            frame.off_bar:SetTexture('Interface/TargetingFrame/UI-StatusBar')
        else
            frame.off_bar:SetTexture('Interface/Tooltips/UI-Tooltip-Background')
        end
        frame.off_bar:SetVertexColor(settings.off_r, settings.off_g, settings.off_b, settings.off_a)
        frame.off_spark:SetSize(16, settings.height)
        frame.off_left_text:SetPoint("BOTTOMLEFT", 2, (settings.height / 2) - (settings.fontsize / 2))
        frame.off_left_text:SetTextColor(settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
		frame.off_left_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
	
        frame.off_right_text:SetPoint("BOTTOMRIGHT", -5, (settings.height / 2) - (settings.fontsize / 2))
        frame.off_right_text:SetTextColor(settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
		frame.off_right_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
        if settings.show_left_text then
            frame.main_left_text:Show()
            frame.off_left_text:Show()
        else
            frame.main_left_text:Hide()
            frame.off_left_text:Hide()
        end
        if settings.show_right_text then
            frame.main_right_text:Show()
            frame.off_right_text:Show()
        else
            frame.main_right_text:Hide()
            frame.off_right_text:Hide()
        end
        if settings.show_offhand and addon_data.player.has_offhand then
            frame.off_bar:Show()
            if settings.show_left_text then
                frame.off_left_text:Show()
            else
                frame.off_left_text:Hide()
            end
            if settings.show_right_text then
                frame.off_right_text:Show()
            else
                frame.off_right_text:Hide()
            end
        else
            frame.off_bar:Hide()
            frame.off_left_text:Hide()
            frame.off_right_text:Hide()
        end
    else
        frame:Hide()
    end
end

addon_data.player.OnFrameDragStart = function()
    if not character_player_settings.is_locked then
        addon_data.player.frame:StartMoving()
    end
end

addon_data.player.OnFrameDragStop = function()
    local frame = addon_data.player.frame
    local settings = character_player_settings
    frame:StopMovingOrSizing()
    point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset < 20 and x_offset > -20 then
        x_offset = 0
    end
    settings.point = point
    settings.rel_point = rel_point
    settings.x_offset = addon_data.utils.SimpleRound(x_offset, 1)
    settings.y_offset = addon_data.utils.SimpleRound(y_offset, 1)
    addon_data.player.UpdateVisualsOnSettingsChange()
    addon_data.player.UpdateConfigPanelValues()
end

addon_data.player.InitializeVisuals = function()
    local settings = character_player_settings
    -- Create the frame
    addon_data.player.frame = CreateFrame("Frame", addon_name .. "PlayerFrame", UIParent)
    local frame = addon_data.player.frame
    frame:SetMovable(true)
    frame:EnableMouse(not settings.is_locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", addon_data.player.OnFrameDragStart)
    frame:SetScript("OnDragStop", addon_data.player.OnFrameDragStop)
    -- Create the backplane and border
    frame.backplane = CreateFrame("Frame", addon_name .. "PlayerBackdropFrame", frame)
    frame.backplane:SetPoint('TOPLEFT', -9, 9)
    frame.backplane:SetPoint('BOTTOMRIGHT', 9, -9)
    frame.backplane:SetFrameStrata('BACKGROUND')
    -- Create the main hand bar
    frame.main_bar = frame:CreateTexture(nil,"ARTWORK")
    -- Create the main spark
    frame.main_spark = frame:CreateTexture(nil,"OVERLAY")
    frame.main_spark:SetTexture('Interface/CastingBar/UI-CastingBar-Spark')
    -- Create the seal-twist marker: a tick on the main-hand bar sitting
    -- SEAL_TWIST_WINDOW seconds before the swing lands.
    frame.main_twist_marker = frame:CreateTexture(nil,"OVERLAY")
    frame.main_twist_marker:SetWidth(2)
    frame.main_twist_marker:Hide()
    -- The seal being twisted in, drawn sitting on top of the marker.
    frame.main_twist_icon = frame:CreateTexture(nil,"OVERLAY")
    frame.main_twist_icon:SetTexture('Interface/Icons/Spell_Holy_SealOfBlood')
    frame.main_twist_icon:SetPoint('BOTTOM', frame.main_twist_marker, 'TOP', 0, 1)
    frame.main_twist_icon:Hide()
    -- The band covering the window in which Seal of Command has to be pressed, and
    -- the seal itself drawn on top of it.
    frame.main_soc_band = frame:CreateTexture(nil,"OVERLAY")
    frame.main_soc_band:Hide()
    frame.main_soc_icon = frame:CreateTexture(nil,"OVERLAY")
    frame.main_soc_icon:SetPoint('BOTTOM', frame.main_soc_band, 'TOP', 0, 1)
    frame.main_soc_icon:Hide()
    -- Create the main hand bar left text
    frame.main_left_text = frame:CreateFontString(nil, "OVERLAY")
    frame.main_left_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    frame.main_left_text:SetJustifyV("CENTER")
    frame.main_left_text:SetJustifyH("LEFT")
    -- Create the main hand bar right text
    frame.main_right_text = frame:CreateFontString(nil, "OVERLAY")
    frame.main_right_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    frame.main_right_text:SetJustifyV("CENTER")
    frame.main_right_text:SetJustifyH("RIGHT")
    -- Create the off hand bar
    frame.off_bar = frame:CreateTexture(nil,"ARTWORK")
    -- Create the off spark
    frame.off_spark = frame:CreateTexture(nil,"OVERLAY")
    frame.off_spark:SetTexture('Interface/CastingBar/UI-CastingBar-Spark')
    -- Create the off hand bar left text
    frame.off_left_text = frame:CreateFontString(nil, "OVERLAY")
    frame.off_left_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    frame.off_left_text:SetJustifyV("CENTER")
    frame.off_left_text:SetJustifyH("LEFT")
    -- Create the off hand bar right text
    frame.off_right_text = frame:CreateFontString(nil, "OVERLAY")
    frame.off_right_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    frame.off_right_text:SetJustifyV("CENTER")
    frame.off_right_text:SetJustifyH("RIGHT")
    -- "synchronized" indicator: shown when the main-hand and off-hand swings
    -- are within 0.5s of each other (dual-wield sync)
    frame.sync_text = frame:CreateFontString(nil, "OVERLAY")
    frame.sync_text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    frame.sync_text:SetJustifyH("CENTER")
    frame.sync_text:SetPoint("BOTTOM", frame, "TOP", 0, 2)
    frame.sync_text:SetText("synchronized")
    frame.sync_text:SetTextColor(0.2, 1.0, 0.2, 1.0)
    frame.sync_text:Hide()
    -- Show it off
    addon_data.player.UpdateVisualsOnSettingsChange()
    addon_data.player.UpdateVisualsOnUpdate()
    frame:Show()
end

--[[============================================================================================]]--
--[[================================== CONFIG WINDOW RELATED ===================================]]--
--[[============================================================================================]]--

addon_data.player.UpdateConfigPanelValues = function()
    local panel = addon_data.player.config_frame
    local settings = character_player_settings
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.show_offhand_checkbox:SetChecked(settings.show_offhand)
    panel.show_sync_checkbox:SetChecked(settings.show_sync)
    panel.seal_twist_checkbox:SetChecked(settings.seal_twist)
    panel.twist_rotation_checkbox:SetChecked(settings.twist_rotation)
    panel.twist_guide_checkbox:SetChecked(settings.twist_guide)
    panel.show_border_checkbox:SetChecked(settings.show_border)
    panel.classic_bars_checkbox:SetChecked(settings.classic_bars)
    panel.fill_empty_checkbox:SetChecked(settings.fill_empty)
    panel.show_left_text_checkbox:SetChecked(settings.show_left_text)
    panel.show_right_text_checkbox:SetChecked(settings.show_right_text)
    panel.width_editbox:SetText(tostring(settings.width))
    panel.width_editbox:SetCursorPosition(0)
    panel.height_editbox:SetText(tostring(settings.height))
    panel.height_editbox:SetCursorPosition(0)
	panel.fontsize_editbox:SetText(tostring(settings.fontsize))
    panel.fontsize_editbox:SetCursorPosition(0)
    panel.x_offset_editbox:SetText(tostring(settings.x_offset))
    panel.x_offset_editbox:SetCursorPosition(0)
    panel.y_offset_editbox:SetText(tostring(settings.y_offset))
    panel.y_offset_editbox:SetCursorPosition(0)
    panel.main_color_picker.foreground:SetColorTexture(
        settings.main_r, settings.main_g, settings.main_b, settings.main_a)
    panel.main_text_color_picker.foreground:SetColorTexture(
        settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
    panel.off_color_picker.foreground:SetColorTexture(
        settings.off_r, settings.off_g, settings.off_b, settings.off_a)
    panel.off_text_color_picker.foreground:SetColorTexture(
        settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
    panel.sync_color_picker.foreground:SetColorTexture(
        settings.sync_r, settings.sync_g, settings.sync_b, 1.0)
    panel.sync_fontsize_editbox:SetText(tostring(settings.sync_fontsize))
    panel.sync_fontsize_editbox:SetCursorPosition(0)
    panel.in_combat_alpha_slider:SetValue(settings.in_combat_alpha)
    panel.in_combat_alpha_slider.editbox:SetCursorPosition(0)
    panel.ooc_alpha_slider:SetValue(settings.ooc_alpha)
    panel.ooc_alpha_slider.editbox:SetCursorPosition(0)
    panel.backplane_alpha_slider:SetValue(settings.backplane_alpha)
    panel.backplane_alpha_slider.editbox:SetCursorPosition(0)
end

addon_data.player.EnabledCheckBoxOnClick = function(self)
    character_player_settings.enabled = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.ShowOffHandCheckBoxOnClick = function(self)
    character_player_settings.show_offhand = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.SealTwistCheckBoxOnClick = function(self)
    character_player_settings.seal_twist = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.TwistRotationCheckBoxOnClick = function(self)
    character_player_settings.twist_rotation = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.TwistGuideCheckBoxOnClick = function(self)
    character_player_settings.twist_guide = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.ShowSyncCheckBoxOnClick = function(self)
    character_player_settings.show_sync = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.SyncFontSizeEditBoxOnEnter = function(self)
    local v = tonumber(self:GetText())
    if v and v >= 4 then
        character_player_settings.sync_fontsize = math.floor(v)
        addon_data.player.UpdateVisualsOnSettingsChange()
    end
end

addon_data.player.SyncColorPickerOnClick = function()
    local settings = character_player_settings
    local function SyncOnActionFunc(restore)
        local settings = character_player_settings
        local new_r, new_g, new_b
        if restore then
            new_r, new_g, new_b = unpack(restore)
        else
            new_r, new_g, new_b = ColorPickerFrame:GetColorRGB()
        end
        settings.sync_r, settings.sync_g, settings.sync_b = new_r, new_g, new_b
        addon_data.player.frame.sync_text:SetTextColor(new_r, new_g, new_b, 1.0)
        addon_data.player.config_frame.sync_color_picker.foreground:SetColorTexture(new_r, new_g, new_b, 1.0)
    end
    ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc =
        SyncOnActionFunc, SyncOnActionFunc, SyncOnActionFunc
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame:SetColorRGB(settings.sync_r, settings.sync_g, settings.sync_b)
    ColorPickerFrame.previousValues = {settings.sync_r, settings.sync_g, settings.sync_b}
    ColorPickerFrame:Show()
end

addon_data.player.ShowBorderCheckBoxOnClick = function(self)
    character_player_settings.show_border = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.ClassicBarsCheckBoxOnClick = function(self)
    character_player_settings.classic_bars = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.FillEmptyCheckBoxOnClick = function(self)
    character_player_settings.fill_empty = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.ShowLeftTextCheckBoxOnClick = function(self)
    character_player_settings.show_left_text = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.ShowRightTextCheckBoxOnClick = function(self)
    character_player_settings.show_right_text = self:GetChecked() and true or false
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.WidthEditBoxOnEnter = function(self)
    character_player_settings.width = tonumber(self:GetText())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.HeightEditBoxOnEnter = function(self)
    character_player_settings.height = tonumber(self:GetText())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.FontSizeEditBoxOnEnter = function(self)
    local settings = character_player_settings
    local new_size = tonumber(self:GetText())
    if new_size and new_size > 0 then
        -- Scale the "synchronized" text by the same factor so it grows/shrinks
        -- together with the main font size.
        local old_size = settings.fontsize
        if old_size and old_size > 0 and settings.sync_fontsize then
            settings.sync_fontsize = addon_data.utils.SimpleRound(settings.sync_fontsize * (new_size / old_size), 1)
        end
        settings.fontsize = new_size
    end
    addon_data.player.UpdateVisualsOnSettingsChange()
    addon_data.player.UpdateConfigPanelValues()
end

addon_data.player.XOffsetEditBoxOnEnter = function(self)
    character_player_settings.x_offset = tonumber(self:GetText())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.YOffsetEditBoxOnEnter = function(self)
    character_player_settings.y_offset = tonumber(self:GetText())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.MainColorPickerOnClick = function()
    local settings = character_player_settings
    local function MainOnActionFunc(restore)
        local settings = character_player_settings
        local new_r, new_g, new_b, new_a
        if restore then
            new_r, new_g, new_b, new_a = unpack(restore)
        else
            new_a, new_r, new_g, new_b = 1 - OpacitySliderFrame:GetValue(), ColorPickerFrame:GetColorRGB()
        end
        settings.main_r, settings.main_g, settings.main_b, settings.main_a = new_r, new_g, new_b, new_a
        addon_data.player.frame.main_bar:SetVertexColor(
            settings.main_r, settings.main_g, settings.main_b, settings.main_a)
        addon_data.player.config_frame.main_color_picker.foreground:SetColorTexture(
            settings.main_r, settings.main_g, settings.main_b, settings.main_a)
    end
    ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = 
        MainOnActionFunc, MainOnActionFunc, MainOnActionFunc
    ColorPickerFrame.hasOpacity = true 
    ColorPickerFrame.opacity = 1 - settings.main_a
    ColorPickerFrame:SetColorRGB(settings.main_r, settings.main_g, settings.main_b)
    ColorPickerFrame.previousValues = {settings.main_r, settings.main_g, settings.main_b, settings.main_a}
    ColorPickerFrame:Show()
end

addon_data.player.MainTextColorPickerOnClick = function()
    local settings = character_player_settings
    local function MainTextOnActionFunc(restore)
        local settings = character_player_settings
        local new_r, new_g, new_b, new_a
        if restore then
            new_r, new_g, new_b, new_a = unpack(restore)
        else
            new_a, new_r, new_g, new_b = 1 - OpacitySliderFrame:GetValue(), ColorPickerFrame:GetColorRGB()
        end
        settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a = new_r, new_g, new_b, new_a
        addon_data.player.frame.main_left_text:SetTextColor(
            settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
        addon_data.player.frame.main_right_text:SetTextColor(
            settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
        addon_data.player.config_frame.main_text_color_picker.foreground:SetColorTexture(
            settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
    end
    ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = 
        MainTextOnActionFunc, MainTextOnActionFunc, MainTextOnActionFunc
    ColorPickerFrame.hasOpacity = true 
    ColorPickerFrame.opacity = 1 - settings.main_text_a
    ColorPickerFrame:SetColorRGB(settings.main_text_r, settings.main_text_g, settings.main_text_b)
    ColorPickerFrame.previousValues = {settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a}
    ColorPickerFrame:Show()
end

addon_data.player.OffColorPickerOnClick = function()
    local settings = character_player_settings
    local function OffOnActionFunc(restore)
        local settings = character_player_settings
        local new_r, new_g, new_b, new_a
        if restore then
            new_r, new_g, new_b, new_a = unpack(restore)
        else
            new_a, new_r, new_g, new_b = 1 - OpacitySliderFrame:GetValue(), ColorPickerFrame:GetColorRGB()
        end
        settings.off_r, settings.off_g, settings.off_b, settings.off_a = new_r, new_g, new_b, new_a
        addon_data.player.frame.off_bar:SetVertexColor(
            settings.off_r, settings.off_g, settings.off_b, settings.off_a)
        addon_data.player.config_frame.off_color_picker.foreground:SetColorTexture(
            settings.off_r, settings.off_g, settings.off_b, settings.off_a)
    end
    ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = 
        OffOnActionFunc, OffOnActionFunc, OffOnActionFunc
    ColorPickerFrame.hasOpacity = true 
    ColorPickerFrame.opacity = 1 - settings.off_a
    ColorPickerFrame:SetColorRGB(settings.off_r, settings.off_g, settings.off_b)
    ColorPickerFrame.previousValues = {settings.off_r, settings.off_g, settings.off_b, settings.off_a}
    ColorPickerFrame:Show()
end

addon_data.player.OffTextColorPickerOnClick = function()
    local settings = character_player_settings
    local function OffTextOnActionFunc(restore)
        local settings = character_player_settings
        local new_r, new_g, new_b, new_a
        if restore then
            new_r, new_g, new_b, new_a = unpack(restore)
        else
            new_a, new_r, new_g, new_b = 1 - OpacitySliderFrame:GetValue(), ColorPickerFrame:GetColorRGB()
        end
        settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a = new_r, new_g, new_b, new_a
        addon_data.player.frame.off_left_text:SetTextColor(
            settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
        addon_data.player.frame.off_right_text:SetTextColor(
            settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
        addon_data.player.config_frame.off_text_color_picker.foreground:SetColorTexture(
            settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
    end
    ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = 
        OffTextOnActionFunc, OffTextOnActionFunc, OffTextOnActionFunc
    ColorPickerFrame.hasOpacity = true 
    ColorPickerFrame.opacity = 1 - settings.off_text_a
    ColorPickerFrame:SetColorRGB(settings.off_text_r, settings.off_text_g, settings.off_text_b)
    ColorPickerFrame.previousValues = {settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a}
    ColorPickerFrame:Show()
end

addon_data.player.CombatAlphaOnValChange = function(self)
    character_player_settings.in_combat_alpha = tonumber(self:GetValue())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.OOCAlphaOnValChange = function(self)
    character_player_settings.ooc_alpha = tonumber(self:GetValue())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.BackplaneAlphaOnValChange = function(self)
    character_player_settings.backplane_alpha = tonumber(self:GetValue())
    addon_data.player.UpdateVisualsOnSettingsChange()
end

addon_data.player.CreateConfigPanel = function(parent_panel)
    addon_data.player.config_frame = CreateFrame("Frame", addon_name .. "PlayerConfigPanel", parent_panel)
    local panel = addon_data.player.config_frame
    local settings = character_player_settings
    
    -- Title Text
    panel.title_text = addon_data.config.TextFactory(panel, L["Player Swing Bar Settings"], 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -10)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)
    
    -- Enabled Checkbox
    panel.enabled_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerEnabledCheckBox",
        panel,
        L["Enable"],
        L["Enables the player's swing bars."],
        addon_data.player.EnabledCheckBoxOnClick)
    panel.enabled_checkbox:SetPoint("TOPLEFT", 10, -40)
    -- Show Off-Hand Checkbox
    panel.show_offhand_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerShowOffHandCheckBox",
        panel,
        L["Show Off-Hand"],
        L["Enables the player's off-hand swing bar."],
        addon_data.player.ShowOffHandCheckBoxOnClick)
    panel.show_offhand_checkbox:SetPoint("TOPLEFT", 10, -60)
    -- Show Border Checkbox
    panel.show_border_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerShowBorderCheckBox",
        panel,
        L["Show border"],
        L["Enables the player bar's border."],
        addon_data.player.ShowBorderCheckBoxOnClick)
    panel.show_border_checkbox:SetPoint("TOPLEFT", 10, -80)
    -- Show Classic Bars Checkbox
    panel.classic_bars_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerClassicBarsCheckBox",
        panel,
        L["Classic bars"],
        L["Enables the classic texture for the player's bars."],
        addon_data.player.ClassicBarsCheckBoxOnClick)
    panel.classic_bars_checkbox:SetPoint("TOPLEFT", 10, -100)
    -- Fill/Empty Checkbox
    panel.fill_empty_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerFillEmptyCheckBox",
        panel,
        L["Fill / Empty"],
        L["Determines if the bar is full or empty when a swing is ready."],
        addon_data.player.FillEmptyCheckBoxOnClick)
    panel.fill_empty_checkbox:SetPoint("TOPLEFT", 10, -120)
    -- Show Left Text Checkbox
    panel.show_left_text_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerShowLeftTextCheckBox",
        panel,
        L["Show Left Text"],
        L["Enables the player's left side text."],
        addon_data.player.ShowLeftTextCheckBoxOnClick)
    panel.show_left_text_checkbox:SetPoint("TOPLEFT", 10, -140)
    -- Show Right Text Checkbox
    panel.show_right_text_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerShowRightTextCheckBox",
        panel,
        L["Show Right Text"],
        L["Enables the player's right side text."],
        addon_data.player.ShowRightTextCheckBoxOnClick)
    panel.show_right_text_checkbox:SetPoint("TOPLEFT", 10, -160)
    -- Show "synchronized" indicator
    panel.show_sync_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerShowSyncCheckBox",
        panel,
        "Show Synchronized",
        "Shows a \"synchronized\" label above the bars when the main-hand and off-hand swings are within 0.5s of each other.",
        addon_data.player.ShowSyncCheckBoxOnClick)
    panel.show_sync_checkbox:SetPoint("TOPLEFT", 10, -180)
    -- Seal twist marker
    panel.seal_twist_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerSealTwistCheckBox",
        panel,
        "Seal Twist",
        "Paladin: replaces the bar with the seal twisting bar. Bar in the colour of the seal, lines for the twist window, the seal cooldown and Judgement, the active seals with their time left, the rotation for your speed and the next action guide.",
        addon_data.player.SealTwistCheckBoxOnClick)
    panel.seal_twist_checkbox:SetPoint("TOPLEFT", 10, -200)
    -- Seal twist bar: rotation icons and next action guide
    panel.twist_rotation_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerTwistRotationCheckBox",
        panel,
        "Twist Rotation",
        "Seal Twist bar: shows the twist rotation for your weapon speed and haste above the bar.",
        addon_data.player.TwistRotationCheckBoxOnClick)
    panel.twist_rotation_checkbox:SetPoint("TOPLEFT", 10, -220)
    panel.twist_guide_checkbox = addon_data.config.CheckBoxFactory(
        "PlayerTwistGuideCheckBox",
        panel,
        "Next Action Guide",
        "Seal Twist bar: in combat shows what to press next (Seal of Command, Seal of Blood, twist, Crusader Strike) with HOLD, Judgement and filler cues. Drag it with the bars unlocked.",
        addon_data.player.TwistGuideCheckBoxOnClick)
    panel.twist_guide_checkbox:SetPoint("TOPLEFT", 10, -240)

    -- Width EditBox
    panel.width_editbox = addon_data.config.EditBoxFactory(
        "PlayerWidthEditBox",
        panel,
        L["Bar Width"],
        75,
        25,
        addon_data.player.WidthEditBoxOnEnter)
    panel.width_editbox:SetPoint("TOPLEFT", 240, -60, "BOTTOMRIGHT", 275, -85)
    -- Height EditBox
    panel.height_editbox = addon_data.config.EditBoxFactory(
        "PlayerHeightEditBox",
        panel,
        L["Bar Height"],
        75,
        25,
        addon_data.player.HeightEditBoxOnEnter)
    panel.height_editbox:SetPoint("TOPLEFT", 320, -60, "BOTTOMRIGHT", 355, -85)
	-- Font Size EditBox
	panel.fontsize_editbox = addon_data.config.EditBoxFactory(
        "FontSizeEditBox",
        panel,
        "Font Size",
        75,
        25,
        addon_data.player.FontSizeEditBoxOnEnter)
    panel.fontsize_editbox:SetPoint("TOPLEFT", 160, -60)
    -- X Offset EditBox
    panel.x_offset_editbox = addon_data.config.EditBoxFactory(
        "PlayerXOffsetEditBox",
        panel,
        L["X Offset"],
        75,
        25,
        addon_data.player.XOffsetEditBoxOnEnter)
    panel.x_offset_editbox:SetPoint("TOPLEFT", 200, -110, "BOTTOMRIGHT", 275, -135)
    -- Y Offset EditBox
    panel.y_offset_editbox = addon_data.config.EditBoxFactory(
        "PlayerYOffsetEditBox",
        panel,
        L["Y Offset"],
        75,
        25,
        addon_data.player.YOffsetEditBoxOnEnter)
    panel.y_offset_editbox:SetPoint("TOPLEFT", 280, -110, "BOTTOMRIGHT", 355, -135)
    
    -- Main-hand color picker
    panel.main_color_picker = addon_data.config.color_picker_factory(
        'PlayerMainColorPicker',
        panel,
        settings.main_r, settings.main_g, settings.main_b, settings.main_a,
        L["Main-hand Bar Color"],
        addon_data.player.MainColorPickerOnClick)
    panel.main_color_picker:SetPoint('TOPLEFT', 205, -150)
    -- Main-hand color text picker
    panel.main_text_color_picker = addon_data.config.color_picker_factory(
        'PlayerMainTextColorPicker',
        panel,
        settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a,
        L["Main-hand Bar Text Color"],
        addon_data.player.MainTextColorPickerOnClick)
    panel.main_text_color_picker:SetPoint('TOPLEFT', 205, -170)
    -- Off-hand color picker
    panel.off_color_picker = addon_data.config.color_picker_factory(
        'PlayerOffColorPicker',
        panel,
        settings.off_r, settings.off_g, settings.off_b, settings.off_a,
        L["Off-hand Bar Color"],
        addon_data.player.OffColorPickerOnClick)
    panel.off_color_picker:SetPoint('TOPLEFT', 205, -200)
    -- Off-hand color text picker
    panel.off_text_color_picker = addon_data.config.color_picker_factory(
        'PlayerOffTextColorPicker',
        panel,
        settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a,
        L["Off-hand Bar Text Color"],
        addon_data.player.OffTextColorPickerOnClick)
    panel.off_text_color_picker:SetPoint('TOPLEFT', 205, -220)

    -- "synchronized" text colour picker
    panel.sync_color_picker = addon_data.config.color_picker_factory(
        'PlayerSyncColorPicker',
        panel,
        settings.sync_r, settings.sync_g, settings.sync_b, 1.0,
        "Synchronized Color",
        addon_data.player.SyncColorPickerOnClick)
    panel.sync_color_picker:SetPoint('TOPLEFT', 205, -250)
    -- "synchronized" text font size
    panel.sync_fontsize_editbox = addon_data.config.EditBoxFactory(
        "PlayerSyncFontSizeEditBox",
        panel,
        "Sync Font Size",
        75,
        25,
        addon_data.player.SyncFontSizeEditBoxOnEnter)
    panel.sync_fontsize_editbox:SetPoint("TOPLEFT", 405, -215)

    -- In Combat Alpha Slider
    panel.in_combat_alpha_slider = addon_data.config.SliderFactory(
        "PlayerInCombatAlphaSlider",
        panel,
        L["In Combat Alpha"],
        0,
        1,
        0.05,
        addon_data.player.CombatAlphaOnValChange)
    panel.in_combat_alpha_slider:SetPoint("TOPLEFT", 405, -60)
    -- Out Of Combat Alpha Slider
    panel.ooc_alpha_slider = addon_data.config.SliderFactory(
        "PlayerOOCAlphaSlider",
        panel,
        L["Out of Combat Alpha"],
        0,
        1,
        0.05,
        addon_data.player.OOCAlphaOnValChange)
    panel.ooc_alpha_slider:SetPoint("TOPLEFT", 405, -110)
    -- Backplane Alpha Slider
    panel.backplane_alpha_slider = addon_data.config.SliderFactory(
        "PlayerBackplaneAlphaSlider",
        panel,
        L["Backplane Alpha"],
        0,
        1,
        0.05,
        addon_data.player.BackplaneAlphaOnValChange)
    panel.backplane_alpha_slider:SetPoint("TOPLEFT", 405, -160)
    
    -- Return the final panel
    addon_data.player.UpdateConfigPanelValues()
    return panel
end

