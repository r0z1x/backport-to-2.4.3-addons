-- BisTooltipNG — Consumables.lua
-- Consommables de raid BiS par spec

-- Item IDs des consommables
local CONSUME_IDS = {
    ["Adamantite Sharpening Stone"] = 23529,
    ["Adamantite Weightstone"] = 28421,
    ["Adept's Elixir"] = 28103,
    ["Deadly Poison VII"] = 22054,
    ["Instant Poison VII"] = 21927,
    ["Blackened Basilisk"] = 27657,
    ["Brilliant Mana Oil"] = 20748,
    ["Brilliant Wizard Oil"] = 20749,
    ["Buzzard Bites"] = 27651,
    ["Crunchy Serpent"] = 31673,
    ["Dark Rune"] = 20520,
    ["Demonic Rune"] = 12662,
    ["Destruction Potion"] = 22839,
    ["Elixir of Draenic Wisdom"] = 32067,
    ["Elixir of Healing Power"] = 22825,
    ["Elixir of Major Agility"] = 22831,
    ["Elixir of Major Defense"] = 22834,
    ["Elixir of Major Firepower"] = 22833,
    ["Elixir of Major Frost Power"] = 22827,
    ["Elixir of Major Mageblood"] = 22840,
    ["Elixir of Demonslaying"] = 9224,
    ["Elixir of Major Shadow Power"] = 22835,
    ["Elixir of the Mongoose"] = 13452,
    ["Fel Mana Potion"] = 31677,
    ["Fisherman's Feast"] = 33052,
    ["Flask of Blinding Light"] = 22861,
    ["Flask of Fortification"] = 22851,
    ["Flask of Mighty Restoration"] = 22853,
    ["Flask of Pure Death"] = 22866,
    ["Flask of Relentless Assault"] = 22854,
    ["Gift of Arthas"] = 9088,
    ["Golden Fish Sticks"] = 27666,
    ["Grilled Mudfish"] = 27664,
    ["Haste Potion"] = 22838,
    ["Insane Strength Potion"] = 22828,
    ["Ironshield Potion"] = 22849,
    ["Major Dreamless Sleep Potion"] = 22836,
    ["Poached Bluefish"] = 27665,
    ["Ravager Dog"] = 27655,
    ["Roasted Clefthoof"] = 27658,
    ["Scroll of Agility V"] = 27498,
    ["Scroll of Strength V"] = 27503,
    ["Skullfish Soup"] = 33825,
    ["Spicy Crawdad"] = 27667,
    ["Spicy Hot Talbuk"] = 33872,
    ["Super Mana Potion"] = 22832,
    ["Superior Wizard Oil"] = 22522,
    ["Talbuk Steak"] = 27660,
    ["Warp Burger"] = 27659,
}

-- Consommables par classe/spec : {bestFood, food, bestFlask, flask, bestPotion, potion, scrolls, mainHand, offHand, oil, runes, vsDemons}
local ConsumesData = {}
ConsumesData["Druid"] = {
  ["Balance"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Blinding Light"},
    flask = {"Adept's Elixir", "Elixir of Draenic Wisdom"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Destruction Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
  ["Feral DPS"] = {
    bestFood = {"Grilled Mudfish", "Warp Burger"},
    food = {"Roasted Clefthoof", "Ravager Dog", "Spicy Hot Talbuk"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of Major Agility"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Haste Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    runes = {"Demonic Rune", "Dark Rune"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
  ["Feral Tank"] = {
    bestFood = {"Fisherman's Feast", "Spicy Crawdad", "Grilled Mudfish", "Warp Burger"},
    food = {"Spicy Hot Talbuk", "Talbuk Steak", "Buzzard Bites"},
    bestFlask = {"Elixir of Major Agility", "Gift of Arthas"},
    flask = {"Elixir of Major Defense"},
    bestPotion = {"Ironshield Potion"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
  ["Restoration"] = {
    bestFood = {"Golden Fish Sticks"},
    food = {"Skullfish Soup"},
    bestFlask = {"Elixir of Healing Power", "Elixir of Draenic Wisdom"},
    flask = {"Flask of Mighty Restoration"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Major Dreamless Sleep Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Mana Oil"},
  },
}

ConsumesData["Hunter"] = {
  ["Beast Mastery"] = {
    bestFood = {"Grilled Mudfish", "Warp Burger"},
    food = {"Spicy Hot Talbuk", "Ravager Dog"},
    bestFlask = {"Elixir of Major Agility", "Elixir of Major Mageblood"},
    flask = {"Flask of Relentless Assault"},
    bestPotion = {"Haste Potion"},
    potion = {"Fel Mana Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    runes = {"Demonic Rune", "Dark Rune"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
  ["Marksmanship"] = {
    bestFood = {"Grilled Mudfish", "Warp Burger"},
    food = {"Spicy Hot Talbuk", "Ravager Dog"},
    bestFlask = {"Elixir of Major Agility", "Elixir of Major Mageblood"},
    flask = {"Flask of Relentless Assault"},
    bestPotion = {"Haste Potion"},
    potion = {"Fel Mana Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    runes = {"Demonic Rune", "Dark Rune"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
  ["Survival"] = {
    bestFood = {"Grilled Mudfish", "Warp Burger"},
    food = {"Spicy Hot Talbuk", "Ravager Dog"},
    bestFlask = {"Elixir of Major Agility", "Elixir of Major Mageblood"},
    flask = {"Flask of Relentless Assault"},
    bestPotion = {"Haste Potion"},
    potion = {"Fel Mana Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    runes = {"Demonic Rune", "Dark Rune"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
}

ConsumesData["Mage"] = {
  ["Arcane"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Adept's Elixir", "Elixir of Draenic Wisdom"},
    flask = {"Flask of Blinding Light"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Destruction Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
  ["Fire"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Pure Death"},
    flask = {"Elixir of Major Firepower", "Elixir of Draenic Wisdom"},
    bestPotion = {"Destruction Potion"},
    potion = {"Super Mana Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
  ["Frost"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Pure Death"},
    flask = {"Elixir of Major Frost Power", "Elixir of Draenic Wisdom"},
    bestPotion = {"Destruction Potion"},
    potion = {"Super Mana Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
}

ConsumesData["Paladin"] = {
  ["Holy"] = {
    bestFood = {"Golden Fish Sticks"},
    food = {"Skullfish Soup"},
    bestFlask = {"Elixir of Healing Power", "Elixir of Draenic Wisdom"},
    flask = {"Flask of Mighty Restoration"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Major Dreamless Sleep Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Mana Oil"},
  },
  ["Protection"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    food = {"Fisherman's Feast", "Spicy Crawdad", "Talbuk Steak", "Buzzard Bites"},
    bestFlask = {"Flask of Blinding Light"},
    flask = {"Flask of Fortification"},
    bestPotion = {"Ironshield Potion"},
    potion = {"Destruction Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    mainHand = {"Superior Wizard Oil", "Windfury Totem"},
  },
  ["Retribution"] = {
    bestFood = {"Roasted Clefthoof"},
    food = {"Spicy Hot Talbuk", "Ravager Dog", "Warp Burger", "Grilled Mudfish"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of Major Agility", "Elixir of Major Mageblood"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Haste Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    runes = {"Demonic Rune", "Dark Rune"},
    mainHand = {"Windfury Totem", "Adamantite Sharpening Stone", "Adamantite Weightstone"},
    scrolls = {"Scroll of Strength V", "Scroll of Agility V"},
  },
}

ConsumesData["Priest"] = {
  ["Holy"] = {
    bestFood = {"Golden Fish Sticks"},
    food = {"Skullfish Soup"},
    bestFlask = {"Elixir of Healing Power", "Elixir of Draenic Wisdom"},
    flask = {"Flask of Mighty Restoration"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Major Dreamless Sleep Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Mana Oil"},
  },
  ["Shadow"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Pure Death"},
    flask = {"Elixir of Major Shadow Power", "Elixir of Draenic Wisdom"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Destruction Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Superior Wizard Oil"},
  },
}

ConsumesData["Rogue"] = {
  ["Assassination"] = {
    bestFood = {"Spicy Hot Talbuk"},
    food = {"Grilled Mudfish", "Warp Burger"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of Major Agility"},
    bestPotion = {"Haste Potion"},
    potion = {"Insane Strength Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    mainHand = {"Windfury Totem", "Instant Poison VII"},
    offHand = {"Deadly Poison VII", "Instant Poison VII"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
  ["Combat"] = {
    bestFood = {"Spicy Hot Talbuk"},
    food = {"Grilled Mudfish", "Warp Burger"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of Major Agility"},
    bestPotion = {"Haste Potion"},
    potion = {"Insane Strength Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    mainHand = {"Windfury Totem", "Instant Poison VII"},
    offHand = {"Deadly Poison VII", "Instant Poison VII"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
  ["Subtlety"] = {
    bestFood = {"Spicy Hot Talbuk"},
    food = {"Grilled Mudfish", "Warp Burger"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of Major Agility"},
    bestPotion = {"Haste Potion"},
    potion = {"Insane Strength Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    mainHand = {"Windfury Totem", "Instant Poison VII"},
    offHand = {"Deadly Poison VII", "Instant Poison VII"},
    scrolls = {"Scroll of Agility V", "Scroll of Strength V"},
  },
}

ConsumesData["Shaman"] = {
  ["Elemental"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Blinding Light"},
    flask = {"Adept's Elixir", "Elixir of Draenic Wisdom"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Destruction Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
  ["Enhancement"] = {
    bestFood = {"Roasted Clefthoof"},
    food = {"Ravager Dog", "Warp Burger", "Grilled Mudfish", "Spicy Hot Talbuk"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of Major Agility", "Elixir of Major Mageblood"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Haste Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    runes = {"Demonic Rune", "Dark Rune"},
    mainHand = {"Windfury Weapon"},
    offHand = {"Windfury Weapon"},
    scrolls = {"Scroll of Strength V", "Scroll of Agility V"},
  },
  ["Restoration"] = {
    bestFood = {"Golden Fish Sticks"},
    food = {"Skullfish Soup"},
    bestFlask = {"Elixir of Healing Power", "Elixir of Draenic Wisdom"},
    flask = {"Flask of Mighty Restoration"},
    bestPotion = {"Super Mana Potion"},
    potion = {"Major Dreamless Sleep Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Mana Oil"},
  },
}

ConsumesData["Warlock"] = {
  ["Affliction"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Pure Death"},
    flask = {"Elixir of Major Shadow Power", "Elixir of Draenic Wisdom"},
    bestPotion = {"Destruction Potion"},
    potion = {"Super Mana Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
  ["Demonology"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Pure Death"},
    flask = {"Elixir of Major Shadow Power", "Elixir of Draenic Wisdom"},
    bestPotion = {"Destruction Potion"},
    potion = {"Super Mana Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
  ["Destruction"] = {
    bestFood = {"Blackened Basilisk", "Crunchy Serpent", "Poached Bluefish"},
    bestFlask = {"Flask of Pure Death"},
    flask = {"Elixir of Major Shadow Power", "Elixir of Draenic Wisdom"},
    bestPotion = {"Destruction Potion"},
    potion = {"Super Mana Potion"},
    runes = {"Demonic Rune", "Dark Rune"},
    oil = {"Brilliant Wizard Oil"},
  },
}

ConsumesData["Warrior"] = {
  ["Arms"] = {
    bestFood = {"Roasted Clefthoof"},
    food = {"Ravager Dog", "Spicy Hot Talbuk", "Warp Burger", "Grilled Mudfish"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of the Mongoose"},
    bestPotion = {"Haste Potion"},
    potion = {"Insane Strength Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    mainHand = {"Windfury Totem", "Adamantite Sharpening Stone", "Adamantite Weightstone"},
    scrolls = {"Scroll of Strength V", "Scroll of Agility V"},
  },
  ["Fury"] = {
    bestFood = {"Roasted Clefthoof"},
    food = {"Ravager Dog", "Spicy Hot Talbuk", "Warp Burger", "Grilled Mudfish"},
    bestFlask = {"Flask of Relentless Assault"},
    flask = {"Elixir of the Mongoose"},
    bestPotion = {"Haste Potion"},
    potion = {"Insane Strength Potion"},
    vsDemons = {"Elixir of Demonslaying"},
    mainHand = {"Windfury Totem", "Adamantite Sharpening Stone", "Adamantite Weightstone"},
    offHand = {"Adamantite Sharpening Stone", "Adamantite Weightstone"},
    scrolls = {"Scroll of Strength V", "Scroll of Agility V"},
  },
  ["Protection"] = {
    bestFood = {"Fisherman's Feast", "Spicy Crawdad"},
    food = {"Grilled Mudfish", "Warp Burger", "Spicy Hot Talbuk", "Talbuk Steak", "Buzzard Bites"},
    bestFlask = {"Elixir of Major Agility", "Gift of Arthas"},
    flask = {"Flask of Fortification"},
    bestPotion = {"Ironshield Potion"},
    mainHand = {"Windfury Totem", "Adamantite Sharpening Stone", "Adamantite Weightstone"},
    scrolls = {"Scroll of Strength V", "Scroll of Agility V"},
  },
}

-- ============================================================
-- FRAME CONSOMMABLES (créée une seule fois, lignes réutilisées)
-- ============================================================
local function L(key) return BisTooltipNG:L(key) end

local consumeFrame = nil
local CF_W = 420
local curCn, curSn = nil, nil
local headers, rows = {}, {}     -- widgets réutilisés
local nHeaders, nRows = 0, 0

local function GetPlayerSpecForConsumes()
    if BisTooltipNG and BisTooltipNG.DetectPlayerSpec then
        local cn, sn = BisTooltipNG:DetectPlayerSpec()
        if cn and sn then return cn, sn end
    end
    return nil, nil
end

-- Buffs d'arme de chaman : des sorts, pas des objets (icônes de Spell.dbc)
local CONSUME_SPELLS = {
    ["Windfury Totem"]  = {id=25587, icon="Interface\\Icons\\Spell_Nature_Windfury", note="c_shaman_totem"},
    ["Windfury Weapon"] = {id=25505, icon="Interface\\Icons\\Spell_Nature_Cyclone",  note="c_shaman_imbue"},
}

-- Ordre des sections : {champ de données, clé de libellé}
local SECTIONS = {
    {"bestFood", "c_best_food"}, {"food", "c_alt_food"},
    {"bestFlask", "c_best_flask"}, {"flask", "c_alt_flask"},
    {"bestPotion", "c_best_potion"}, {"potion", "c_alt_potion"},
    {"scrolls", "c_scrolls"},
    {"mainHand", "c_main_hand"}, {"offHand", "c_off_hand"},
    {"oil", "c_weapon_oil"}, {"runes", "c_mana_runes"}, {"vsDemons", "c_vs_demons"},
}

-- Quantité dans les sacs : verte si présente, rouge si absente
local function updateCount(row)
    if not row.itemId then row.count:SetText(""); return end
    local n = GetItemCount(row.itemId) or 0
    if n > 0 then row.count:SetText("|cff40ff40x"..n.."|r")
    else row.count:SetText("|cffff4040x0|r") end
end

local function updateItemLabel(row)
    local localName,_,quality,_,_,_,_,_,_,tex = GetItemInfo(row.itemId)
    if localName then
        row.label:SetText(BisTooltipNG:TrItem(row.itemId, localName))
        if quality then
            local r,g,b = GetItemQualityColor(quality)
            row.label:SetTextColor(r,g,b)
        end
    end
    if tex then row.icon:SetTexture(tex) end
end

local function rowOnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.itemId then
        GameTooltip:SetHyperlink("item:"..self.itemId..":0:0:0:0:0:0:0")
    elseif self.spell then
        GameTooltip:AddLine(BisTooltipNG:TrSpell(self.spell.id, self.name), 1, 1, 1)
        GameTooltip:AddLine(L(self.spell.note), 0.6, 0.6, 0.6)
    else
        GameTooltip:AddLine(self.name, 1, 1, 1)
    end
    GameTooltip:Show()
end

local function rowOnClick(self, mouseBtn)
    if mouseBtn ~= "LeftButton" then return end
    if self.itemId then
        local link = select(2, GetItemInfo(self.itemId))
        if link and not HandleModifiedItemClick(link) then
            ChatEdit_InsertLink(link)
        end
    else
        ChatEdit_InsertLink(self.spell and BisTooltipNG:TrSpell(self.spell.id, self.name) or self.name)
    end
end

local function getHeader(i)
    if not headers[i] then
        local h = consumeFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        h:SetTextColor(1, 0.84, 0)
        headers[i] = h
    end
    return headers[i]
end

local function getRow(i)
    if not rows[i] then
        local row = CreateFrame("Button", nil, consumeFrame)
        row:SetSize(CF_W - 40, 24)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 0, 0)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.count = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.count:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.1)
        row:SetScript("OnEnter", rowOnEnter)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:SetScript("OnClick", rowOnClick)
        rows[i] = row
    end
    return rows[i]
end

local function fillRow(row, name)
    row.name = name
    row.itemId = CONSUME_IDS[name]
    row.spell = not row.itemId and CONSUME_SPELLS[name] or nil
    row.label:SetText(row.itemId and BisTooltipNG:TrItem(row.itemId, name)
        or (row.spell and BisTooltipNG:TrSpell(row.spell.id, name)) or name)
    row.label:SetTextColor(1, 1, 1)
    row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    if row.itemId then
        updateItemLabel(row)
        -- 2.4.3 : pas de GET_ITEM_INFO_RECEIVED, chargement à la demande
        local id = row.itemId
        BisTooltipNG_Compat.OnItemInfo(id, function()
            if row.itemId == id then updateItemLabel(row) end
        end)
    elseif row.spell then
        row.icon:SetTexture(row.spell.icon)
        row.label:SetTextColor(0.4, 0.8, 1)
    end
    updateCount(row)
    row:Show()
end

local function CreateConsumeFrame()
    local f = CreateFrame("Frame", "BisTooltipNGConsumeFrame", UIParent)
    consumeFrame = f
    f:SetWidth(CF_W)
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(110)
    BisTooltipNG:MakeMovable(f, "consumables")
    BisTooltipNG:RestoreFramePos("consumables", f)
    BisTooltipNG_Compat.SetPanelBackdrop(f)
    -- Fermeture par Échap via UISpecialFrames (2.4.3 : pas de clavier propagé)
    BisTooltipNG_Compat.CloseOnEscape(f)

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -10)
    f.title:SetTextColor(1, 0.84, 0)

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", 4, 4)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    -- quantités à jour pendant que la fenêtre est ouverte
    f:RegisterEvent("BAG_UPDATE")
    f:SetScript("OnEvent", function()
        for i = 1, nRows do updateCount(rows[i]) end
    end)
end

local function RenderConsumes(cn, sn, specData)
    curCn, curSn = cn, sn
    consumeFrame.title:SetText(L("c_title").." — "..BisTooltipNG:SpecName(sn).." "..BisTooltipNG:ClassName(cn))
    for i = 1, #headers do headers[i]:Hide() end
    for i = 1, #rows do rows[i]:Hide() end
    nHeaders, nRows = 0, 0
    local y = 40
    for _, sec in ipairs(SECTIONS) do
        local names = specData[sec[1]]
        if names and #names > 0 then
            nHeaders = nHeaders + 1
            local h = getHeader(nHeaders)
            local key = sec[2]
            if sec[1] == "scrolls" and cn == "Hunter" then key = "c_scrolls_pet" end
            h:ClearAllPoints(); h:SetPoint("TOPLEFT", 16, -y)
            h:SetText(L(key)); h:Show()
            y = y + 20
            for _, name in ipairs(names) do
                nRows = nRows + 1
                local row = getRow(nRows)
                row:ClearAllPoints(); row:SetPoint("TOPLEFT", 24, -y)
                fillRow(row, name)
                y = y + 26
            end
            y = y + 6
        end
    end
    -- Ajuster la hauteur au contenu
    consumeFrame:SetHeight(y + 14)
end

local function OpenConsumeFrame(forceClass, forceSpec)
    local cn, sn
    if forceClass and forceSpec then
        cn, sn = forceClass, forceSpec
    else
        cn, sn = GetPlayerSpecForConsumes()
    end
    if not cn or not sn then
        print("|cFFFF6600BisTooltipNG|r: "..L("no_spec"))
        return
    end
    local specData = ConsumesData[cn] and ConsumesData[cn][sn]
    if not specData then
        print("|cFFFF6600BisTooltipNG|r: "..string.format(L("c_no_data"),
            BisTooltipNG:SpecName(sn), BisTooltipNG:ClassName(cn)))
        return
    end
    if not consumeFrame then CreateConsumeFrame() end
    RenderConsumes(cn, sn, specData)
    consumeFrame:Show()
end

-- ============================================================
-- COMMANDES & INTÉGRATION
-- ============================================================
SLASH_BISCONSUMES1 = "/bisconso"
SLASH_BISCONSUMES2 = "/bisconsumes"
SlashCmdList["BISCONSUMES"] = function() OpenConsumeFrame() end

function BisTooltipNG:OpenConsumeFrame()
    OpenConsumeFrame()
end

function BisTooltipNG:OpenConsumeFrameForSpec(cn, sn)
    OpenConsumeFrame(cn, sn)
end

-- Fenêtre ouverte : suit la classe/spec choisie dans la liste BiS
function BisTooltipNG:RefreshConsumeFrameForSpec(cn, sn)
    if not (consumeFrame and consumeFrame:IsShown()) then return end
    if cn and sn and ConsumesData[cn] and ConsumesData[cn][sn] then
        RenderConsumes(cn, sn, ConsumesData[cn][sn])
    else
        consumeFrame:Hide()
    end
end

-- Langue changée : la fenêtre ouverte est redessinée
BisTooltipNG:OnLanguageChanged(function()
    if consumeFrame and consumeFrame:IsShown() and curCn then
        RenderConsumes(curCn, curSn, ConsumesData[curCn][curSn])
    end
end)
