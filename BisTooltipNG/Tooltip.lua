-- BisTooltipNG — Tooltip.lua
-- Style BisTooltip : icône spec + classe groupée
-- 2.4.3: lines are added straight to the tooltip from its OnTooltipSetItem
-- script (LibExtraTip does not load on this client).

local C = {
    HEADER    = {r=1.00,g=1.00,b=0.00},
    HIGHLIGHT = {r=0.07,g=0.96,b=0.13},
    NORMAL    = {r=1.00,g=0.82,b=0.00},
    CLASS_SEP = {r=0.60,g=0.60,b=0.60},
    SOURCE    = {r=1.00,g=0.82,b=0.00},  -- jaune : d'où tombe l'objet
    DIM       = {r=0.35,g=0.35,b=0.35},
    PHASE_HL_NORMAL = {r=1.00,g=1.00,b=1.00},  -- blanc: phase active sur spec normale
    PHASE_HL_SPEC   = {r=0.40,g=0.80,b=1.00},  -- cyan: phase active sur spec highlightée
}

local OWN_COLOR = {r=1.00,g=0.85,b=0.00}

-- Ligne "à la banque" qui scintille (comme le halo de l'icône dans la liste) :
-- couleur pulsée entre or et jaune clair tant que le tooltip affiche la ligne.
local pulsing = {}   -- fontString -> texte attendu
local textPulse = CreateFrame("Frame")
textPulse:Hide()
textPulse:SetScript("OnUpdate", function(self)
    local t = 0.5 + 0.5 * math.sin(GetTime() * 4)
    local any = false
    for fs, text in pairs(pulsing) do
        if fs:IsVisible() and fs:GetText() == text then
            fs:SetTextColor(1, 0.75 + 0.25 * t, 0.15 + 0.6 * t)
            any = true
        else
            pulsing[fs] = nil
        end
    end
    if not any then self:Hide() end
end)

local function pulseLastLine(tooltip)
    local fs = _G[tooltip:GetName() .. "TextLeft" .. tooltip:NumLines()]
    if fs then
        pulsing[fs] = fs:GetText()
        textPulse:Show()
    end
end

local function addLine(tt,t,c) tt:AddLine(t,c.r,c.g,c.b) end
local function addDouble(tt,l,r,cl,cr)
    tt:AddDoubleLine(l,r,cl.r,cl.g,cl.b,cr.r,cr.g,cr.b)
end

local function iconStr(fileDataId)
    if not fileDataId or fileDataId==0 then return "" end
    return "|T"..fileDataId..":14|t "
end

local function groupByClass(entries, activePhase)
    -- Regroupe d'abord par class+spec, collecte les phases
    local specData = {}
    local specOrder = {}
    for _,e in ipairs(entries) do
        -- Inclure slot_display dans la clé pour garder MH et OH séparés
        local key = e.class_name.."|"..e.spec_name.."|"..(e.slot_display or "")
        if not specData[key] then
            specData[key] = {
                class_name=e.class_name, spec_name=e.spec_name,
                spec_key=e.spec_key or e.spec_name,
                slot_display=e.slot_display,
                phases={}, source="",
                itemId=e.itemId, item_name=e.item_name,
            }
            table.insert(specOrder, key)
        end
        table.insert(specData[key].phases, {phase=e.phase, rank=e.rank})
        if e.phase==activePhase or specData[key].source=="" then
            specData[key].source = e.source or ""
            specData[key].itemId = e.itemId
            specData[key].item_name = e.item_name
        end
    end

    -- Regrouper par classe
    local classData = {}
    local classOrder = {}
    for _,key in ipairs(specOrder) do
        local sd = specData[key]
        local cn = sd.class_name
        if not classData[cn] then
            classData[cn] = {}
            table.insert(classOrder, cn)
        end
        table.insert(classData[cn], sd)
    end
    table.sort(classOrder)
    return classData, classOrder
end


-- Suffixe aléatoire recommandé ("of Shadow Wrath") : le nom de la donnée moins
-- le nom de base que renvoie le client pour cet itemID.
local function recommendedSuffix(itemId, itemName)
    if not itemId or not itemName then return nil end
    local base = GetItemInfo(itemId)
    if not base or itemName == base then return nil end
    if itemName:sub(1, #base + 4) == base .. " of " then
        return itemName:sub(#base + 2)
    end
    return nil
end

local function RenderBisEntries(tooltip, entries)
    -- nom complet de l'objet survolé (avec son suffixe aléatoire)
    local nameFS = tooltip:GetName() and _G[tooltip:GetName() .. "TextLeft1"]
    local hoveredName = nameFS and nameFS:GetText() or ""
    local db=BisTooltipNG.db.char
    local activePhase=db.tooltip_phase or "T4"
    -- Tooltip compact (par défaut) : seulement la source de l'objet ; le bloc
    -- classes/specs/rangs n'est affiché qu'avec l'option "tooltip_specs"
    local showSpecs = db.tooltip_specs

    local filtered={}
    for _,e in ipairs(entries) do
        if not BisTooltipNG:IsFiltered(e.class_name,e.spec_name) then
            table.insert(filtered,e)
        end
    end
    if #filtered==0 and showSpecs then return end

    -- Trier: highlighted en premier
    table.sort(filtered,function(a,b)
        local ha=BisTooltipNG:IsHighlighted(a.class_name,a.spec_name)
        local hb=BisTooltipNG:IsHighlighted(b.class_name,b.spec_name)
        if ha~=hb then return ha end
        if a.class_name~=b.class_name then return a.class_name<b.class_name end
        return a.spec_name<b.spec_name
    end)

    local classData, classOrder = groupByClass(filtered, activePhase)

    addLine(tooltip," ",C.DIM)

    -- Afficher la source (boss + drop%) du Top 1 pour la phase highlight
    local _phaseHL = BisTooltipNG.db.char.phase_highlight or "T5"
    do
        local bestEntry = nil
        for _,e in ipairs(entries) do
            if e.phase == _phaseHL and (not bestEntry or e.rank < bestEntry.rank) then
                bestEntry = e
            end
        end
        if not bestEntry and #entries > 0 then bestEntry = entries[1] end
        if bestEntry then
            local src = BisTooltipNG:TrSource(bestEntry.source or "")
            local srcType = BisTooltipNG:TrSource(bestEntry.source_type or "")
            local drop = bestEntry.drop_chance
            local line = ""
            if src ~= "" and srcType ~= "" then
                if drop and drop > 0 then
                    line = srcType.." - "..src.." ("..math.floor(drop*100+0.5).."%)"
                else
                    line = src.." - "..srcType
                end
            elseif srcType ~= "" then
                line = srcType
            elseif src ~= "" then
                line = src
            end
            if line ~= "" then
                addLine(tooltip, line, C.SOURCE)
                if showSpecs then addLine(tooltip," ",C.DIM) end
            end
        end
    end
    if not showSpecs then return end
    local _hlEnabled = BisTooltipNG.db.char.phase_highlight_enabled
    if _hlEnabled == nil then _hlEnabled = true end
    local _hParts = {}
    for _,ph in ipairs(BisTooltipNG.PHASES) do
        if _hlEnabled and ph == _phaseHL then
            table.insert(_hParts, "|cffffffff"..ph.."|r")
        else
            table.insert(_hParts, ph)
        end
    end
    addDouble(tooltip, BisTooltipNG:L("spec_name"), table.concat(_hParts,"/"), C.HEADER, C.HEADER)

    for _,cn in ipairs(classOrder) do
        local cc = BisTooltipNG.CLASS_COLORS[cn] or {r=1,g=1,b=1}
        local classHex = string.format("|cff%02x%02x%02x",cc.r*255,cc.g*255,cc.b*255)
        local classIcon = iconStr(BisTooltipNG:GetClassIcon(cn))

        -- En-tête de classe
        addLine(tooltip, classIcon..classHex..BisTooltipNG:ClassName(cn).."|r", C.CLASS_SEP)

        for _,sd in ipairs(classData[cn]) do
            local highlighted = BisTooltipNG:IsHighlighted(cn,sd.spec_name)
            local col = highlighted and C.HIGHLIGHT or C.NORMAL
            local specIcon = iconStr(BisTooltipNG:GetSpecIcon(cn, sd.spec_key or sd.spec_name))

            -- Rangs par phase avec highlight de la phase active
            local rankByPhase={}
            for _,pe in ipairs(sd.phases) do rankByPhase[pe.phase]=pe.rank end
            local phaseHL = BisTooltipNG.db.char.phase_highlight or "T5"
            local hlEnabled = BisTooltipNG.db.char.phase_highlight_enabled
            if hlEnabled == nil then hlEnabled = true end
            -- Rang = lettre de tier du serveur (S, A, B...) dans sa couleur ;
            -- la phase choisie est encadrée de crochets blancs : [S]
            local parts={}
            for _,ph in ipairs(BisTooltipNG.PHASES) do
                local r = rankByPhase[ph]
                local t = r and BisTooltipNG.TIERS[r]
                local s = t and ("|cff"..t.hex..t.letter.."|r") or (r and tostring(r) or "-")
                if hlEnabled and ph == phaseHL then
                    s = "|cffffffff[|r"..s.."|cffffffff]|r"
                else
                    s = " "..s.." "
                end
                table.insert(parts, s)
            end

            local dispName = BisTooltipNG:SpecName(sd.spec_name)
            if sd.slot_display then
                dispName = dispName.." ("..BisTooltipNG:SlotName(sd.slot_display)..")"
            end
            -- Objet à suffixe aléatoire : suffixe recommandé, vert si c'est celui
            -- de l'objet survolé, orange sinon
            local suffix = recommendedSuffix(sd.itemId, sd.item_name)
            if suffix then
                local ok = hoveredName:find(suffix, 1, true)
                dispName = dispName..(ok and " |cff40ff40(" or " |cffff9933(")..suffix..")|r"
            end
            addDouble(tooltip,
                "  "..specIcon..dispName,
                table.concat(parts," "), col, col)
        end
    end

    if #filtered<#entries then
        addLine(tooltip," "..BisTooltipNG:L("alt_show_all"),C.DIM)
    end
end

local function OnTooltipSetItem(tooltip)
    local _,link=tooltip:GetItem()
    if not link then return end
    local itemId=tonumber(link:match("item:(%d+)"))
    if not itemId then return end

    -- Vérifier si c'est un plan de craft → utiliser le mapping direct
    local craftedId = BisTooltipNG.RECIPE_TO_ITEM and BisTooltipNG.RECIPE_TO_ITEM[itemId]
    if craftedId and craftedId > 0 then
        itemId = craftedId
    end

    -- Vérifier si c'est un token de tier → afficher les items BiS du token
    local tokenEntries = BisTooltipNG:GetEntriesForToken(itemId)
    if tokenEntries and #tokenEntries > 0 then
        RenderBisEntries(tooltip, tokenEntries)
        return
    end

    local entries=BisTooltipNG:GetEntriesForItem(itemId)
    if not entries or #entries==0 then return end
    RenderBisEntries(tooltip, entries)
    -- Objet BiS déjà possédé : sacs ou banque (dernière visite)
    local state = BisTooltipNG:GetOwnedState(itemId)
    if state == "bags" then addLine(tooltip, BisTooltipNG:L("own_bags"), OWN_COLOR)
    elseif state == "bank" then
        addLine(tooltip, BisTooltipNG:L("own_bank"), OWN_COLOR)
        pulseLastLine(tooltip)
    end
end


-- ── Proc des bijoux : "(~1 proc/min | CD: 20s)" ajouté à la ligne du proc ──
-- Données : TrinketProcs.lua (base du serveur). Taux estimé :
--   PPM + CD : un proc toutes les (CD + 60/PPM) s
--   chance + CD : un proc toutes les (CD + 1,5 s / chance), 1,5 s = un coup/sort moyen
local EVENT_INTERVAL = 1.5

local function fmtNum(v)
    local s = string.format("%.1f", v)
    return (s:gsub("%.0$", ""))
end

local function procSummary(p)
    local parts = {}
    local cd = p.cd or 0
    if p.ppm then
        table.insert(parts, string.format(BisTooltipNG:L("proc_rate"), fmtNum(60 / (cd + 60 / p.ppm))))
    elseif p.chance and cd > 0 then
        table.insert(parts, string.format(BisTooltipNG:L("proc_rate"),
            fmtNum(60 / (cd + EVENT_INTERVAL / (p.chance / 100)))))
    elseif p.chance then
        table.insert(parts, string.format(BisTooltipNG:L("proc_chance"), fmtNum(p.chance)))
    end
    if cd > 0 then table.insert(parts, string.format(BisTooltipNG:L("proc_cd"), fmtNum(cd))) end
    return "(" .. table.concat(parts, " | ") .. ")"
end

-- Ligne du proc repérée sur le texte anglais du client ("...a chance to..."),
-- AVANT la traduction russe ; la mention est ajoutée après.
local function findProcLine(tooltip, itemId)
    local procs = BisTooltipNG_TrinketProcs
    local p = itemId and procs and procs[itemId]
    if not p then return nil end
    local text = "|cff88ccff" .. procSummary(p) .. "|r"
    local name = tooltip:GetName()
    for i = 2, tooltip:NumLines() do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and fs:GetText()
        if t and t:find("chance") then return i, text end
    end
    return nil, text
end

local function tooltipItemId(tooltip)
    local _, link = tooltip:GetItem()
    return link and tonumber(link:match("item:(%d+)"))
end

-- Traduction russe + mention de proc (tous les tooltips d'objet)
local function decorate(self)
    local itemId = tooltipItemId(self)
    local procIdx, procText = findProcLine(self, itemId)
    BisTooltipNG:TranslateItemTooltip(self, itemId)
    if procIdx then
        local fs = _G[self:GetName() .. "TextLeft" .. procIdx]
        fs:SetText(fs:GetText() .. " " .. procText)
    elseif procText then
        self:AddLine(procText)
    end
end

-- OnTooltipSetItem can fire more than once for the same item before the
-- tooltip is cleared; the BiS block is added only once per fill.
local function hookTooltip(tooltip, decorateOnly)
    if not tooltip then return end
    BisTooltipNG_Compat.HookScript(tooltip, "OnTooltipSetItem", function(self)
        if self.bisTooltipNGDone then return end
        self.bisTooltipNGDone = true
        decorate(self)
        if not decorateOnly then OnTooltipSetItem(self) end
        self:Show()  -- resize to the added lines
    end)
    BisTooltipNG_Compat.HookScript(tooltip, "OnTooltipCleared", function(self)
        self.bisTooltipNGDone = nil
    end)
end

-- ALT toggles the spec filter: rebuild the hovered tooltip. 2.4.3 FrameXML
-- OnEnter handlers read the global `this`, so it is set for the call.
local function refreshTooltip()
    if not GameTooltip:IsShown() then return end
    local owner = GameTooltip:GetOwner()
    local _,link = GameTooltip:GetItem()
    if not owner or not link then return end
    local onEnter = owner.GetScript and owner:GetScript("OnEnter")
    if onEnter then
        local prevThis = this
        this = owner
        local ok, err = pcall(onEnter, owner)
        this = prevThis
        if not ok then geterrorhandler()(err) end
    else
        local itemString = link:match("(item:[%-%d:]+)")
        if itemString then GameTooltip:SetHyperlink(itemString) end
    end
end

local refreshFrame=CreateFrame("Frame")
function BisTooltipNG:initTooltip()
    hookTooltip(GameTooltip)
    hookTooltip(ItemRefTooltip)
    -- tooltips de comparaison (objet équipé) : traduction seulement
    hookTooltip(ShoppingTooltip1, true)
    hookTooltip(ShoppingTooltip2, true)
    refreshFrame:RegisterEvent("MODIFIER_STATE_CHANGED")
    refreshFrame:SetScript("OnEvent",function(_,_,key)
        if key=="LALT" or key=="RALT" then refreshTooltip() end
    end)
end
