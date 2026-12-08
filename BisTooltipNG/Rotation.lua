-- BisTooltipNG — Rotation.lua
-- Fenêtre de rotation de raid par classe/spec (créée une seule fois, étapes
-- réutilisées, défilement à la molette).
-- Chaque étape = icônes des sorts à gauche + texte avec les sorts en couleur

local function L(key) return BisTooltipNG:L(key) end

-- L'ID du sort est directement dans les données (seg.id)
-- 2.4.3 : GetSpellTexture prend un index du grimoire et GetSpellInfo n'existe
-- pas → icône depuis la table générée à partir de Spell.dbc (SpellIcons.lua)
local function GetSkillIcon(id)
    return BisTooltipNG_Compat.GetSpellIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local RF_W = 560        -- largeur de la fenêtre
local RF_MAX_H = 600    -- hauteur max, défilement au-delà
local ICON_SIZE = 24
local ICON_GAP = 3
local LINE_H = 14       -- GameFontHighlight (12 px) + interligne

local rotFrame, scroll, content
local curCn, curSn
local steps, headers = {}, {}   -- widgets réutilisés
local nSteps, nHeaders = 0, 0

-- ── Étape (réutilisée) ────────────────────────────────────────────────────────
-- 2.4.3 : une icône inline (|T) n'est pas plus haute que la ligne de texte,
-- elle reste donc minuscule. Les icônes sont de vraies textures (avec le nom du
-- sort au survol) et le texte garde les noms de sorts en couleur.
local function iconOnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.spellName, 1, 0.82, 0)
    GameTooltip:Show()
end

local function getStep(i)
    if steps[i] then return steps[i] end
    local row = CreateFrame("Frame", nil, content)
    row:SetWidth(RF_W - 24)
    row.num = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.num:SetPoint("TOPLEFT", 0, -6)
    row.num:SetTextColor(1, 0.84, 0)
    -- 2.4.3 : une FontString à largeur fixe centre ses lignes par défaut
    row.body = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.body:SetJustifyH("LEFT")
    row.body:SetJustifyV("TOP")
    row.body:SetNonSpaceWrap(false)  -- coupure aux espaces, pas au milieu des mots
    row.body:SetSpacing(2)
    row.icons = {}
    steps[i] = row
    return row
end

local function getIcon(row, k)
    if row.icons[k] then return row.icons[k] end
    local btn = CreateFrame("Button", nil, row)
    btn:SetWidth(ICON_SIZE); btn:SetHeight(ICON_SIZE)
    btn:SetPoint("TOPLEFT", row, "TOPLEFT", 22 + (k - 1) * (ICON_SIZE + ICON_GAP), 0)
    btn.tex = btn:CreateTexture(nil, "ARTWORK")
    btn.tex:SetAllPoints()
    btn.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn:SetScript("OnEnter", iconOnEnter)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.icons[k] = btn
    return btn
end

local function fillStep(row, yOff, segments, idx)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -yOff)
    row.num:SetText(idx..".")

    -- Texte (sorts en couleur) + sorts distincts pour les icônes
    local textLine = ""
    local nIcons, seen = 0, {}
    for _, seg in ipairs(segments) do
        if seg.t == "skill" or seg.t == "consume" then
            local spellName = BisTooltipNG:TrSpell(seg.id, seg.v)
            textLine = textLine .. "|cffffd000" .. spellName .. "|r"
            if not seen[seg.v] then
                seen[seg.v] = true
                nIcons = nIcons + 1
                local btn = getIcon(row, nIcons)
                btn.tex:SetTexture(GetSkillIcon(seg.id))
                btn.spellName = spellName
                btn:Show()
            end
        else
            textLine = textLine .. BisTooltipNG:TrRotation(seg.v):gsub("%s+", " ")
        end
    end
    for k = nIcons + 1, #row.icons do row.icons[k]:Hide() end

    local xOff = 22 + nIcons * (ICON_SIZE + ICON_GAP) + 4
    local body = row.body
    body:SetWidth(RF_W - 24 - xOff - 4)
    body:SetText(textLine)
    -- Hauteur : GetStringHeight peut manquer en 2.4.3 ; estimation par la
    -- largeur du texte sur une ligne en garde-fou
    local lines = math.ceil((body:GetStringWidth() or 0) / math.max(body:GetWidth(), 1))
    local textH = math.max(body:GetStringHeight() or 0, math.max(lines, 1) * LINE_H)
    -- une seule ligne : centrée verticalement sur les icônes
    local topPad = (nIcons > 0 and textH < ICON_SIZE) and math.floor((ICON_SIZE - textH) / 2) or 2
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", row, "TOPLEFT", xOff, -topPad)
    body:SetHeight(textH)
    local rowH = math.max(ICON_SIZE, textH + topPad) + 4
    row:SetHeight(rowH)
    row:Show()
    return rowH + 2
end

local function getHeader(i)
    if headers[i] then return headers[i] end
    local h = {}
    h.text = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h.line = content:CreateTexture(nil, "ARTWORK")
    h.line:SetHeight(1)
    headers[i] = h
    return h
end

-- Titre de section + trait : retourne le nouvel y
local function addHeader(y, text, r, g, b, withLine, small)
    nHeaders = nHeaders + 1
    local h = getHeader(nHeaders)
    h.text:SetFontObject(small and GameFontNormalSmall or GameFontNormal)
    h.text:ClearAllPoints()
    h.text:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    h.text:SetTextColor(r, g, b)
    h.text:SetText(text)
    h.text:Show()
    y = y + (small and 18 or 20)
    if withLine then
        h.line:ClearAllPoints()
        h.line:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        h.line:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y)
        h.line:SetColorTexture(r, g, b, 0.4)
        h.line:Show()
        y = y + 8
    else
        h.line:Hide()
    end
    return y
end

-- ── Fenêtre ───────────────────────────────────────────────────────────────────
local function CreateRotationFrame()
    local f = CreateFrame("Frame", "BisTooltipNGRotationFrame", UIParent)
    rotFrame = f
    f:SetWidth(RF_W)
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(110)
    BisTooltipNG:MakeMovable(f, "rotation")
    BisTooltipNG:RestoreFramePos("rotation", f)
    BisTooltipNG_Compat.SetPanelBackdrop(f)
    -- Échap via UISpecialFrames (2.4.3 : pas de clavier propagé)
    BisTooltipNG_Compat.CloseOnEscape(f)

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -10)
    f.title:SetTextColor(1, 0.84, 0)

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", 4, 4)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -38)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 10)
    content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(RF_W - 40)
    content:SetHeight(1)
    scroll:SetScrollChild(content)

    -- Défilement à la molette (rotations plus hautes que la fenêtre).
    -- 2.4.3 : delta en paramètre ou dans arg1 selon le chemin d'appel.
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        delta = delta or arg1
        local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
        local v = self:GetVerticalScroll() - delta * 40
        self:SetVerticalScroll(math.min(maxScroll, math.max(0, v)))
    end)
end

local function RenderRotation(cn, sn, specData)
    curCn, curSn = cn, sn
    rotFrame.title:SetText(string.format(L("r_title"), BisTooltipNG:SpecName(sn), BisTooltipNG:ClassName(cn)))
    for i = 1, #steps do steps[i]:Hide() end
    for i = 1, #headers do headers[i].text:Hide(); headers[i].line:Hide() end
    nSteps, nHeaders = 0, 0

    local y = 16
    y = addHeader(y, L("r_priority"), 0.4, 0.8, 1, true)
    for i, segs in ipairs(specData.steps) do
        nSteps = nSteps + 1
        y = y + fillStep(getStep(nSteps), y, segs, i)
    end

    -- Section AoE si présente
    if specData.aoe and #specData.aoe > 0 then
        y = addHeader(y + 8, L("r_aoe"), 0.4, 1, 0.4, true)
        local aoeIdx = 1
        for _, entry in ipairs(specData.aoe) do
            if entry.t == "header" then
                -- Sous-titre de catégorie AoE (ex: "2-3 targets:")
                y = addHeader(y, BisTooltipNG:TrHeader(entry.v), 0.8, 0.8, 0.8, false, true)
            else
                nSteps = nSteps + 1
                y = y + fillStep(getStep(nSteps), y, entry, aoeIdx)
                aoeIdx = aoeIdx + 1
            end
        end
    end

    content:SetHeight(y + 12)
    rotFrame:SetHeight(math.min(y + 70, RF_MAX_H))  -- défilement si plus long
    scroll:SetVerticalScroll(0)
end

local function OpenRotationFrame(forceClass, forceSpec)
    -- Déterminer la classe/spec
    local cn, sn
    if forceClass and forceSpec then
        cn, sn = forceClass, forceSpec
    else
        cn, sn = BisTooltipNG:DetectPlayerSpec()
    end
    if not cn or not sn then
        print("|cFFFF6600BisTooltipNG|r: "..L("no_spec"))
        return
    end
    local specData = RotationData[cn] and RotationData[cn][sn]
    if not specData or not specData.steps or #specData.steps == 0 then
        print("|cFFFF6600BisTooltipNG|r: "..string.format(L("r_no_data"),
            BisTooltipNG:SpecName(sn), BisTooltipNG:ClassName(cn)))
        return
    end
    if not rotFrame then CreateRotationFrame() end
    RenderRotation(cn, sn, specData)
    rotFrame:Show()
end

-- ── API publique ───────────────────────────────────────────────────────────
function BisTooltipNG:OpenRotationFrame()
    OpenRotationFrame()
end

function BisTooltipNG:OpenRotationFrameForSpec(cn, sn)
    OpenRotationFrame(cn, sn)
end

-- Fenêtre ouverte : suit la classe/spec choisie dans la liste BiS
function BisTooltipNG:RefreshRotationFrameForSpec(cn, sn)
    if not (rotFrame and rotFrame:IsShown()) then return end
    local specData = cn and sn and RotationData[cn] and RotationData[cn][sn]
    if specData and specData.steps and #specData.steps > 0 then
        RenderRotation(cn, sn, specData)
    else
        rotFrame:Hide()
    end
end

-- Langue changée : la fenêtre ouverte est redessinée
BisTooltipNG:OnLanguageChanged(function()
    if rotFrame and rotFrame:IsShown() and curCn then
        RenderRotation(curCn, curSn, RotationData[curCn][curSn])
    end
end)

-- Commandes slash
SLASH_BISROTATION1 = "/bisrot"
SLASH_BISROTATION2 = "/bisrotation"
SlashCmdList["BISROTATION"] = function() OpenRotationFrame() end
