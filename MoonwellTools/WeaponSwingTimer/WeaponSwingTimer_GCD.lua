local addon_name, addon_data = ...
addon_name = addon_name or "WeaponSwingTimer"
addon_data = addon_data or _G.WeaponSwingTimer_NS or {}
_G.WeaponSwingTimer_NS = addon_data
local L = addon_data.localization_table

addon_data.gcd = {}

-- Nothing the client reports as a cooldown longer than this is a global cooldown.
local GCD_MAX = 1.5

-- The GCD is not exposed by any API, so it has to be read off a spell that has no
-- cooldown of its own: whatever the client reports for such a spell IS the current
-- GCD, already shortened by spell haste.
--
-- Rather than hard-coding one spell per class (2.4.3's GetSpellInfo/GetSpellCooldown
-- do not take spell ids, only spellbook indices), find the probe by watching the
-- spellbook: the first spell seen on a cooldown short enough to be a GCD is one, and
-- from then on it is polled directly. Language-independent and needs no spell table.
local BOOKTYPE = BOOKTYPE_SPELL or "spell"
local probe_index, probe_name = nil, nil
local scanned_at = 0

local function ProbeCooldown()
    if probe_index then
        -- Learning a spell reshuffles the spellbook, so make sure the index still
        -- points at the spell it was resolved for before trusting it.
        if GetSpellName(probe_index, BOOKTYPE) == probe_name then
            return GetSpellCooldown(probe_index, BOOKTYPE)
        end
        probe_index, probe_name = nil, nil
    end
    -- No probe yet: sweep the spellbook, but not on every single frame.
    local now = GetTime()
    if now - scanned_at < 0.05 then
        return nil
    end
    scanned_at = now
    local i = 1
    while true do
        local name = GetSpellName(i, BOOKTYPE)
        if not name then
            break
        end
        local start, duration = GetSpellCooldown(i, BOOKTYPE)
        if start and start > 0 and duration and duration > 0 and duration <= GCD_MAX then
            probe_index, probe_name = i, name
            return start, duration
        end
        i = i + 1
    end
    return nil
end

--[[============================================================================================]]--
--[[===================================== SETTINGS RELATED =====================================]]--
--[[============================================================================================]]--

addon_data.gcd.default_settings = {
    enabled = false,
    width = 300,
    height = 8,
    fontsize = 10,
    point = "CENTER",
    rel_point = "CENTER",
    x_offset = 0,
    y_offset = -225,
    in_combat_alpha = 1.0,
    ooc_alpha = 0.25,
    backplane_alpha = 0.5,
    is_locked = false,
    show_border = false,
    classic_bars = true,
    fill_empty = true,
    show_text = true,
    hide_when_ready = true,
    -- The bar while a global cooldown is running, and while it is ready.
    bar_r = 1.0, bar_g = 0.82, bar_b = 0.0, bar_a = 1.0,
    ready_r = 0.1, ready_g = 0.9, ready_b = 0.1, ready_a = 1.0,
    text_r = 1.0, text_g = 1.0, text_b = 1.0, text_a = 1.0,
}

-- Seconds left on the GCD, and how long the GCD that is running lasts. The duration
-- comes from the client every frame, so haste changes it without any bookkeeping here.
addon_data.gcd.remaining = 0
addon_data.gcd.duration = GCD_MAX

addon_data.gcd.LoadSettings = function()
    if not character_gcd_settings then
        character_gcd_settings = {}
    end
    for setting, value in pairs(addon_data.gcd.default_settings) do
        if character_gcd_settings[setting] == nil then
            character_gcd_settings[setting] = value
        end
    end
end

addon_data.gcd.RestoreDefaults = function()
    for setting, value in pairs(addon_data.gcd.default_settings) do
        character_gcd_settings[setting] = value
    end
    addon_data.gcd.UpdateVisualsOnSettingsChange()
    addon_data.gcd.UpdateConfigPanelValues()
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--

local function UpdateGCDState()
    local start, duration = ProbeCooldown()
    -- A duration over GCD_MAX is a real cooldown on the probe (a server-side custom
    -- one, say), not the GCD, so it must not be drawn as one.
    if start and duration and start > 0 and duration > 0 and duration <= GCD_MAX then
        local remaining = start + duration - GetTime()
        if remaining > 0 then
            addon_data.gcd.duration = duration
            addon_data.gcd.remaining = remaining
            return
        end
    end
    addon_data.gcd.remaining = 0
end

addon_data.gcd.OnUpdate = function(elapsed)
    if character_gcd_settings.enabled then
        UpdateGCDState()
        addon_data.gcd.UpdateVisualsOnUpdate()
    end
end

--[[============================================================================================]]--
--[[===================================== VISUALS RELATED ======================================]]--
--[[============================================================================================]]--

addon_data.gcd.UpdateVisualsOnUpdate = function()
    local settings = character_gcd_settings
    local frame = addon_data.gcd.frame
    if not settings.enabled then
        return
    end
    local remaining = addon_data.gcd.remaining
    local duration = addon_data.gcd.duration
    if duration <= 0 then
        duration = GCD_MAX
    end
    if remaining <= 0 then
        -- Off the global cooldown: either get out of the way or sit there full.
        if settings.hide_when_ready and settings.is_locked then
            frame.bar:Hide()
            frame.spark:Hide()
            frame.text:Hide()
        else
            frame.bar:Show()
            frame.bar:SetVertexColor(settings.ready_r, settings.ready_g, settings.ready_b, settings.ready_a)
            frame.bar:SetWidth(settings.fill_empty and settings.width or 0.001)
            frame.spark:Hide()
            frame.text:Hide()
        end
    else
        local bar_width = settings.width * (1 - (remaining / duration))
        if not settings.fill_empty then
            bar_width = settings.width - bar_width + 0.001
        end
        bar_width = math.max(math.min(bar_width, settings.width), 0.001)
        frame.bar:Show()
        frame.bar:SetVertexColor(settings.bar_r, settings.bar_g, settings.bar_b, settings.bar_a)
        frame.bar:SetWidth(bar_width)
        frame.spark:SetPoint('TOPLEFT', bar_width - 8, 0)
        if settings.classic_bars and bar_width > 0.001 and bar_width < settings.width then
            frame.spark:Show()
        else
            frame.spark:Hide()
        end
        if settings.show_text then
            frame.text:SetText(tostring(addon_data.utils.SimpleRound(remaining, 0.1)))
            frame.text:Show()
        else
            frame.text:Hide()
        end
    end
    if addon_data.core.in_combat then
        frame:SetAlpha(settings.in_combat_alpha)
    else
        frame:SetAlpha(settings.ooc_alpha)
    end
end

addon_data.gcd.UpdateVisualsOnSettingsChange = function()
    local frame = addon_data.gcd.frame
    local settings = character_gcd_settings
    if not settings.enabled then
        frame:Hide()
        return
    end
    frame:Show()
    frame:ClearAllPoints()
    frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)
    frame:SetWidth(settings.width)
    frame:SetHeight(settings.height)
    frame:EnableMouse(not settings.is_locked)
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
    frame.backplane:SetBackdropColor(0, 0, 0, settings.backplane_alpha)
    frame.bar:SetPoint("TOPLEFT", 0, 0)
    frame.bar:SetHeight(settings.height)
    if settings.classic_bars then
        frame.bar:SetTexture('Interface/TargetingFrame/UI-StatusBar')
    else
        frame.bar:SetTexture('Interface/Tooltips/UI-Tooltip-Background')
    end
    frame.bar:SetVertexColor(settings.bar_r, settings.bar_g, settings.bar_b, settings.bar_a)
    frame.spark:SetSize(16, settings.height)
    frame.text:SetPoint("TOPRIGHT", -5, -(settings.height / 2) + (settings.fontsize / 2))
    frame.text:SetTextColor(settings.text_r, settings.text_g, settings.text_b, settings.text_a)
    frame.text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    addon_data.gcd.UpdateVisualsOnUpdate()
end

addon_data.gcd.OnFrameDragStart = function()
    if not character_gcd_settings.is_locked then
        addon_data.gcd.frame:StartMoving()
    end
end

addon_data.gcd.OnFrameDragStop = function()
    local frame = addon_data.gcd.frame
    local settings = character_gcd_settings
    frame:StopMovingOrSizing()
    local point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset < 20 and x_offset > -20 then
        x_offset = 0
    end
    settings.point = point
    settings.rel_point = rel_point
    settings.x_offset = addon_data.utils.SimpleRound(x_offset, 1)
    settings.y_offset = addon_data.utils.SimpleRound(y_offset, 1)
    addon_data.gcd.UpdateVisualsOnSettingsChange()
    addon_data.gcd.UpdateConfigPanelValues()
end

addon_data.gcd.InitializeVisuals = function()
    local settings = character_gcd_settings
    addon_data.gcd.frame = CreateFrame("Frame", addon_name .. "GCDFrame", UIParent)
    local frame = addon_data.gcd.frame
    frame:SetMovable(true)
    frame:EnableMouse(not settings.is_locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", addon_data.gcd.OnFrameDragStart)
    frame:SetScript("OnDragStop", addon_data.gcd.OnFrameDragStop)
    frame.backplane = CreateFrame("Frame", addon_name .. "GCDBackdropFrame", frame)
    frame.backplane:SetPoint('TOPLEFT', -9, 9)
    frame.backplane:SetPoint('BOTTOMRIGHT', 9, -9)
    frame.backplane:SetFrameStrata('BACKGROUND')
    frame.bar = frame:CreateTexture(nil, "ARTWORK")
    frame.spark = frame:CreateTexture(nil, "OVERLAY")
    frame.spark:SetTexture('Interface/CastingBar/UI-CastingBar-Spark')
    frame.text = frame:CreateFontString(nil, "OVERLAY")
    frame.text:SetFont("Fonts/FRIZQT__.ttf", settings.fontsize)
    frame.text:SetJustifyV("CENTER")
    frame.text:SetJustifyH("RIGHT")
    addon_data.gcd.UpdateVisualsOnSettingsChange()
    addon_data.gcd.UpdateVisualsOnUpdate()
end

--[[============================================================================================]]--
--[[================================== CONFIG WINDOW RELATED ===================================]]--
--[[============================================================================================]]--

addon_data.gcd.UpdateConfigPanelValues = function()
    local panel = addon_data.gcd.config_frame
    local settings = character_gcd_settings
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.show_border_checkbox:SetChecked(settings.show_border)
    panel.classic_bars_checkbox:SetChecked(settings.classic_bars)
    panel.fill_empty_checkbox:SetChecked(settings.fill_empty)
    panel.show_text_checkbox:SetChecked(settings.show_text)
    panel.hide_when_ready_checkbox:SetChecked(settings.hide_when_ready)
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
    panel.bar_color_picker.foreground:SetColorTexture(
        settings.bar_r, settings.bar_g, settings.bar_b, settings.bar_a)
    panel.ready_color_picker.foreground:SetColorTexture(
        settings.ready_r, settings.ready_g, settings.ready_b, settings.ready_a)
    panel.text_color_picker.foreground:SetColorTexture(
        settings.text_r, settings.text_g, settings.text_b, settings.text_a)
    panel.in_combat_alpha_slider:SetValue(settings.in_combat_alpha)
    panel.in_combat_alpha_slider.editbox:SetCursorPosition(0)
    panel.ooc_alpha_slider:SetValue(settings.ooc_alpha)
    panel.ooc_alpha_slider.editbox:SetCursorPosition(0)
    panel.backplane_alpha_slider:SetValue(settings.backplane_alpha)
    panel.backplane_alpha_slider.editbox:SetCursorPosition(0)
end

addon_data.gcd.EnabledCheckBoxOnClick = function(self)
    character_gcd_settings.enabled = self:GetChecked() and true or false
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.ShowBorderCheckBoxOnClick = function(self)
    character_gcd_settings.show_border = self:GetChecked() and true or false
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.ClassicBarsCheckBoxOnClick = function(self)
    character_gcd_settings.classic_bars = self:GetChecked() and true or false
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.FillEmptyCheckBoxOnClick = function(self)
    character_gcd_settings.fill_empty = self:GetChecked() and true or false
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.ShowTextCheckBoxOnClick = function(self)
    character_gcd_settings.show_text = self:GetChecked() and true or false
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.HideWhenReadyCheckBoxOnClick = function(self)
    character_gcd_settings.hide_when_ready = self:GetChecked() and true or false
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.WidthEditBoxOnEnter = function(self)
    character_gcd_settings.width = tonumber(self:GetText())
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.HeightEditBoxOnEnter = function(self)
    character_gcd_settings.height = tonumber(self:GetText())
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.FontSizeEditBoxOnEnter = function(self)
    character_gcd_settings.fontsize = tonumber(self:GetText())
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.XOffsetEditBoxOnEnter = function(self)
    character_gcd_settings.x_offset = tonumber(self:GetText())
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.YOffsetEditBoxOnEnter = function(self)
    character_gcd_settings.y_offset = tonumber(self:GetText())
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.BarColorPickerOnClick = function()
    local settings = character_gcd_settings
    local function OnColorChanged()
        local new_r, new_g, new_b = ColorPickerFrame:GetColorRGB()
        local new_a = 1.0 - OpacitySliderFrame:GetValue()
        settings.bar_r, settings.bar_g, settings.bar_b, settings.bar_a = new_r, new_g, new_b, new_a
        addon_data.gcd.frame.bar:SetVertexColor(new_r, new_g, new_b, new_a)
        addon_data.gcd.config_frame.bar_color_picker.foreground:SetColorTexture(new_r, new_g, new_b, new_a)
    end
    ColorPickerFrame.func = OnColorChanged
    ColorPickerFrame.opacityFunc = OnColorChanged
    ColorPickerFrame.cancelFunc = OnColorChanged
    ColorPickerFrame.hasOpacity = true
    ColorPickerFrame.opacity = 1.0 - settings.bar_a
    ColorPickerFrame:SetColorRGB(settings.bar_r, settings.bar_g, settings.bar_b)
    ColorPickerFrame:Hide()
    ColorPickerFrame:Show()
end

addon_data.gcd.ReadyColorPickerOnClick = function()
    local settings = character_gcd_settings
    local function OnColorChanged()
        local new_r, new_g, new_b = ColorPickerFrame:GetColorRGB()
        local new_a = 1.0 - OpacitySliderFrame:GetValue()
        settings.ready_r, settings.ready_g, settings.ready_b, settings.ready_a = new_r, new_g, new_b, new_a
        addon_data.gcd.config_frame.ready_color_picker.foreground:SetColorTexture(new_r, new_g, new_b, new_a)
    end
    ColorPickerFrame.func = OnColorChanged
    ColorPickerFrame.opacityFunc = OnColorChanged
    ColorPickerFrame.cancelFunc = OnColorChanged
    ColorPickerFrame.hasOpacity = true
    ColorPickerFrame.opacity = 1.0 - settings.ready_a
    ColorPickerFrame:SetColorRGB(settings.ready_r, settings.ready_g, settings.ready_b)
    ColorPickerFrame:Hide()
    ColorPickerFrame:Show()
end

addon_data.gcd.TextColorPickerOnClick = function()
    local settings = character_gcd_settings
    local function OnColorChanged()
        local new_r, new_g, new_b = ColorPickerFrame:GetColorRGB()
        local new_a = 1.0 - OpacitySliderFrame:GetValue()
        settings.text_r, settings.text_g, settings.text_b, settings.text_a = new_r, new_g, new_b, new_a
        addon_data.gcd.frame.text:SetTextColor(new_r, new_g, new_b, new_a)
        addon_data.gcd.config_frame.text_color_picker.foreground:SetColorTexture(new_r, new_g, new_b, new_a)
    end
    ColorPickerFrame.func = OnColorChanged
    ColorPickerFrame.opacityFunc = OnColorChanged
    ColorPickerFrame.cancelFunc = OnColorChanged
    ColorPickerFrame.hasOpacity = true
    ColorPickerFrame.opacity = 1.0 - settings.text_a
    ColorPickerFrame:SetColorRGB(settings.text_r, settings.text_g, settings.text_b)
    ColorPickerFrame:Hide()
    ColorPickerFrame:Show()
end

addon_data.gcd.CombatAlphaOnValChange = function(self)
    character_gcd_settings.in_combat_alpha = addon_data.utils.SimpleRound(self:GetValue(), 0.05)
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.OOCAlphaOnValChange = function(self)
    character_gcd_settings.ooc_alpha = addon_data.utils.SimpleRound(self:GetValue(), 0.05)
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.BackplaneAlphaOnValChange = function(self)
    character_gcd_settings.backplane_alpha = addon_data.utils.SimpleRound(self:GetValue(), 0.05)
    addon_data.gcd.UpdateVisualsOnSettingsChange()
end

addon_data.gcd.CreateConfigPanel = function(parent_panel)
    addon_data.gcd.config_frame = CreateFrame("Frame", addon_name .. "GCDConfigPanel", parent_panel)
    local panel = addon_data.gcd.config_frame
    local settings = character_gcd_settings

    panel.title_text = addon_data.config.TextFactory(panel, "GCD Bar Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -10)
    panel.title_text:SetTextColor(1, 0.9, 0, 1)

    panel.enabled_checkbox = addon_data.config.CheckBoxFactory(
        "GCDEnabledCheckBox",
        panel,
        "Enabled",
        "Shows a bar that tracks the global cooldown. Its length follows spell haste, so the bar rescales itself.",
        addon_data.gcd.EnabledCheckBoxOnClick)
    panel.enabled_checkbox:SetPoint("TOPLEFT", 10, -40)

    panel.show_border_checkbox = addon_data.config.CheckBoxFactory(
        "GCDShowBorderCheckBox",
        panel,
        "Show Border",
        "Draws a border around the GCD bar's backplane.",
        addon_data.gcd.ShowBorderCheckBoxOnClick)
    panel.show_border_checkbox:SetPoint("TOPLEFT", 10, -60)

    panel.classic_bars_checkbox = addon_data.config.CheckBoxFactory(
        "GCDClassicBarsCheckBox",
        panel,
        "Classic Bars",
        "Uses the classic bar texture and shows a spark at the leading edge.",
        addon_data.gcd.ClassicBarsCheckBoxOnClick)
    panel.classic_bars_checkbox:SetPoint("TOPLEFT", 10, -80)

    panel.fill_empty_checkbox = addon_data.config.CheckBoxFactory(
        "GCDFillEmptyCheckBox",
        panel,
        "Fill Bar",
        "Fills the bar as the global cooldown runs out instead of emptying it.",
        addon_data.gcd.FillEmptyCheckBoxOnClick)
    panel.fill_empty_checkbox:SetPoint("TOPLEFT", 10, -100)

    panel.show_text_checkbox = addon_data.config.CheckBoxFactory(
        "GCDShowTextCheckBox",
        panel,
        "Show Text",
        "Shows the seconds left on the global cooldown.",
        addon_data.gcd.ShowTextCheckBoxOnClick)
    panel.show_text_checkbox:SetPoint("TOPLEFT", 10, -120)

    panel.hide_when_ready_checkbox = addon_data.config.CheckBoxFactory(
        "GCDHideWhenReadyCheckBox",
        panel,
        "Hide When Ready",
        "Hides the bar while no global cooldown is running. It stays visible while the bars are unlocked so it can be dragged.",
        addon_data.gcd.HideWhenReadyCheckBoxOnClick)
    panel.hide_when_ready_checkbox:SetPoint("TOPLEFT", 10, -140)

    panel.fontsize_editbox = addon_data.config.EditBoxFactory(
        "GCDFontSizeEditBox",
        panel,
        "Font Size",
        75,
        25,
        addon_data.gcd.FontSizeEditBoxOnEnter)
    panel.fontsize_editbox:SetPoint("TOPLEFT", 160, -60)

    panel.width_editbox = addon_data.config.EditBoxFactory(
        "GCDWidthEditBox",
        panel,
        L["Bar Width"],
        75,
        25,
        addon_data.gcd.WidthEditBoxOnEnter)
    panel.width_editbox:SetPoint("TOPLEFT", 240, -60)

    panel.height_editbox = addon_data.config.EditBoxFactory(
        "GCDHeightEditBox",
        panel,
        L["Bar Height"],
        75,
        25,
        addon_data.gcd.HeightEditBoxOnEnter)
    panel.height_editbox:SetPoint("TOPLEFT", 320, -60)

    panel.x_offset_editbox = addon_data.config.EditBoxFactory(
        "GCDXOffsetEditBox",
        panel,
        L["X Offset"],
        75,
        25,
        addon_data.gcd.XOffsetEditBoxOnEnter)
    panel.x_offset_editbox:SetPoint("TOPLEFT", 200, -110)

    panel.y_offset_editbox = addon_data.config.EditBoxFactory(
        "GCDYOffsetEditBox",
        panel,
        L["Y Offset"],
        75,
        25,
        addon_data.gcd.YOffsetEditBoxOnEnter)
    panel.y_offset_editbox:SetPoint("TOPLEFT", 280, -110)

    panel.bar_color_picker = addon_data.config.color_picker_factory(
        'GCDBarColorPicker',
        panel,
        settings.bar_r, settings.bar_g, settings.bar_b, settings.bar_a,
        "GCD Bar Color",
        addon_data.gcd.BarColorPickerOnClick)
    panel.bar_color_picker:SetPoint('TOPLEFT', 205, -150)

    panel.ready_color_picker = addon_data.config.color_picker_factory(
        'GCDReadyColorPicker',
        panel,
        settings.ready_r, settings.ready_g, settings.ready_b, settings.ready_a,
        "GCD Ready Color",
        addon_data.gcd.ReadyColorPickerOnClick)
    panel.ready_color_picker:SetPoint('TOPLEFT', 205, -170)

    panel.text_color_picker = addon_data.config.color_picker_factory(
        'GCDTextColorPicker',
        panel,
        settings.text_r, settings.text_g, settings.text_b, settings.text_a,
        "GCD Bar Text Color",
        addon_data.gcd.TextColorPickerOnClick)
    panel.text_color_picker:SetPoint('TOPLEFT', 205, -190)

    panel.in_combat_alpha_slider = addon_data.config.SliderFactory(
        "GCDInCombatAlphaSlider",
        panel,
        L["In Combat Alpha"],
        0,
        1,
        0.05,
        addon_data.gcd.CombatAlphaOnValChange)
    panel.in_combat_alpha_slider:SetPoint("TOPLEFT", 405, -60)

    panel.ooc_alpha_slider = addon_data.config.SliderFactory(
        "GCDOOCAlphaSlider",
        panel,
        L["Out of Combat Alpha"],
        0,
        1,
        0.05,
        addon_data.gcd.OOCAlphaOnValChange)
    panel.ooc_alpha_slider:SetPoint("TOPLEFT", 405, -110)

    panel.backplane_alpha_slider = addon_data.config.SliderFactory(
        "GCDBackplaneAlphaSlider",
        panel,
        L["Backplane Alpha"],
        0,
        1,
        0.05,
        addon_data.gcd.BackplaneAlphaOnValChange)
    panel.backplane_alpha_slider:SetPoint("TOPLEFT", 405, -160)

    addon_data.gcd.UpdateConfigPanelValues()
    return panel
end
