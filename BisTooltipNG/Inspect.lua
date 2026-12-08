-- BisTooltipNG — Inspect.lua
-- v1.7.0 : bouton "BiS List" dans la fenêtre d'inspection
-- - Détecte la classe/spec du joueur inspecté (talents, flag inspect)
-- - Surligne en bleu dans la Bislist les items BiS qu'il porte déjà
-- - Attend INSPECT_READY si les données ne sont pas encore chargées

local inspectBisBtn   = nil
local lastReadyGuid   = nil   -- GUID du dernier INSPECT_READY reçu
local pendingOpen     = false -- ouverture différée en attente de INSPECT_READY

local TAB_INDEX_TO_SPEC = {
    ["Druid"]   = {"Balance","Feral DPS","Restoration"},
    ["Hunter"]  = {"Beast Mastery","Marksmanship","Survival"},
    ["Mage"]    = {"Arcane","Fire","Frost"},
    ["Paladin"] = {"Holy","Protection","Retribution"},
    ["Priest"]  = {"Discipline","Holy","Shadow"},
    ["Rogue"]   = {"Assassination","Combat","Subtlety"},
    ["Shaman"]  = {"Elemental","Enhancement","Restoration"},
    ["Warlock"] = {"Affliction","Demonology","Destruction"},
    ["Warrior"] = {"Arms","Fury","Protection"},
}

local function GetInspectUnit()
    return (InspectFrame and InspectFrame.unit) or "target"
end

-- Détecte classe + spec du joueur inspecté en comptant les points
-- de chaque arbre (l'arbre dominant donne la spec)
local function DetectInspectedSpec()
    local unit = GetInspectUnit()
    if not UnitExists(unit) or not UnitIsPlayer(unit) then return nil, nil end

    local _, classEn = UnitClass(unit)
    if not classEn then return nil, nil end
    local cn = classEn:sub(1,1):upper()..classEn:sub(2):lower()

    -- 2.4.3: GetTalentTabInfo(tab, true) returns the inspected tree's points.
    local bestTab, bestPoints, totalPoints = 1, 0, 0
    local numTabs = GetNumTalentTabs(true) or 3
    for tab = 1, numTabs do
        local pts = BisTooltipNG_Compat.GetTalentTabPoints(tab, true)
        totalPoints = totalPoints + pts
        if pts > bestPoints then
            bestPoints = pts
            bestTab = tab
        end
    end

    if totalPoints == 0 then
        if BisTooltipNG.db and BisTooltipNG.db.char and BisTooltipNG.db.char.inspectDebug then
            print("|cFFFF6600BiS Debug|r: "..cn.." totalPoints=0 (talents pas chargés)")
        end
        return cn, nil
    end
    local tabSpecs = TAB_INDEX_TO_SPEC[cn]
    local sn = tabSpecs and tabSpecs[bestTab] or nil
    if BisTooltipNG.db and BisTooltipNG.db.char and BisTooltipNG.db.char.inspectDebug then
        print(string.format("|cFFFF6600BiS Debug|r: %s | tab gagnant=%d (%d pts) | total=%d | spec=%s",
            cn, bestTab, bestPoints, totalPoints, tostring(sn)))
    end
    return cn, sn
end

-- Commande pour activer/désactiver le debug d'inspection
SLASH_BISINSPECTDEBUG1 = "/bisdebug"
SlashCmdList["BISINSPECTDEBUG"] = function()
    if not BisTooltipNG.db or not BisTooltipNG.db.char then return end
    BisTooltipNG.db.char.inspectDebug = not BisTooltipNG.db.char.inspectDebug
    print("|cFFFF6600BisTooltipNG|r : debug inspection "..(BisTooltipNG.db.char.inspectDebug and "ACTIVÉ" or "désactivé"))
end

-- Scanne les 19 slots d'équipement du joueur inspecté
local function ScanInspectedItems()
    local unit = GetInspectUnit()
    if not UnitExists(unit) then return nil end
    local items = {}
    local found = false
    for slot = 1, 19 do
        local id = BisTooltipNG_Compat.GetInventoryItemID(unit, slot)
        if id then items[id] = true; found = true end
    end
    return found and items or nil
end

local function DoOpenBislist()
    local cn, sn = DetectInspectedSpec()
    if not cn then
        print("|cFFFF6600BisTooltipNG|r: "..BisTooltipNG:L("no_inspect"))
        return
    end
    -- Items équipés du joueur inspecté -> bordures bleues dans la liste
    -- (remplace la sélection précédente : reset automatique entre inspections)
    if BisTooltipNG.SetInspectedItems then
        BisTooltipNG:SetInspectedItems(ScanInspectedItems())
    end
    if BisTooltipNG.OpenBislistForSpec then
        BisTooltipNG:OpenBislistForSpec(cn, sn)
    end
end

local function OnInspectBisClick()
    local unit = GetInspectUnit()
    if not UnitExists(unit) or not UnitIsPlayer(unit) then
        print("|cFFFF6600BisTooltipNG|r: "..BisTooltipNG:L("no_inspect"))
        return
    end
    -- Si les données d'inspection ne correspondent pas au joueur affiché,
    -- relancer une inspection et ouvrir quand INSPECT_READY arrive
    if UnitGUID(unit) ~= lastReadyGuid then
        pendingOpen = true
        if CanInspect(unit) then
            NotifyInspect(unit)
            -- Sécurité : abandonner après 2s si rien ne revient
            BisTooltipNG_Compat.After(2, function()
                if pendingOpen then
                    pendingOpen = false
                    DoOpenBislist() -- tenter quand même avec ce qu'on a
                end
            end)
        else
            pendingOpen = false
            DoOpenBislist()
        end
    else
        DoOpenBislist()
    end
end

local function CreateInspectBisButton()
    if inspectBisBtn then return end
    if not InspectFrame then return end

    inspectBisBtn = CreateFrame("Button", "BisTooltipNGInspectBtn", UIParent, "UIPanelButtonTemplate")
    inspectBisBtn:SetSize(90, 22)
    inspectBisBtn:SetText(BisTooltipNG:L("bis_list"))
    inspectBisBtn:SetFrameStrata("DIALOG")
    inspectBisBtn:SetFrameLevel(100)
    inspectBisBtn:SetPoint("BOTTOMRIGHT", InspectFrame, "TOPRIGHT", 0, -2)
    inspectBisBtn:SetScript("OnClick", OnInspectBisClick)

    hooksecurefunc(InspectFrame, "Show", function()
        inspectBisBtn:Show()
    end)
    hooksecurefunc(InspectFrame, "Hide", function()
        inspectBisBtn:Hide()
        pendingOpen = false
        -- Fin d'inspection : retirer les bordures bleues et re-render la liste
        if BisTooltipNG.HasInspectedItems and BisTooltipNG:HasInspectedItems() then
            BisTooltipNG:ClearInspectedItems()
            if BisTooltipNG.RefreshBislist then
                BisTooltipNG:RefreshBislist()
            end
        end
    end)
    if not InspectFrame:IsShown() then
        inspectBisBtn:Hide()
    end
end

-- 2.4.3 has no INSPECT_READY(guid); inspected talents arrive with
-- INSPECT_TALENT_READY (no args), registered guarded in case the client lacks it.
local evtFrame = CreateFrame("Frame")
evtFrame:RegisterEvent("ADDON_LOADED")
evtFrame:RegisterEvent("PLAYER_LOGIN")
pcall(evtFrame.RegisterEvent, evtFrame, "INSPECT_TALENT_READY")
evtFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "Blizzard_InspectUI" then
        CreateInspectBisButton()
    elseif event == "PLAYER_LOGIN" then
        if InspectFrame then CreateInspectBisButton() end
    elseif event == "INSPECT_TALENT_READY" then
        lastReadyGuid = UnitGUID(GetInspectUnit())
        if pendingOpen then
            pendingOpen = false
            DoOpenBislist()
        end
    end
end)

-- Langue changée : libellé du bouton
BisTooltipNG:OnLanguageChanged(function()
    if inspectBisBtn then inspectBisBtn:SetText(BisTooltipNG:L("bis_list")) end
end)
