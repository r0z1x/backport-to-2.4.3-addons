-- BisTooltipNG — Bislist.lua
-- Fenêtre BiS : créée une seule fois, lignes réutilisées (pas de frames
-- recréés à chaque changement de classe/spec/phase). Icônes chargées à la
-- demande (BisTooltipNG_Compat.OnItemInfo).

local FW=450; local FH=640
local ICON=36; local MINI=18; local GAP=2
local SLOT_COL=150
local ROW_H=ICON+GAP*2+4

local Compat = BisTooltipNG_Compat
local TIERS = BisTooltipNG.TIERS
local function L(key) return BisTooltipNG:L(key) end

local ENCHANT_DATA = {
    ["2H Weapon - Major Agility"]={t="spell",id=27977,tex="Interface\\Icons\\Ability_Hunter_RapidKilling"},
    ["Boots - Boar's Speed"]={t="spell",id=34008,tex="Interface\\Icons\\Ability_Warrior_Charge"},
    ["Boots - Cat's Swiftness"]={t="spell",id=34007,tex="Interface\\Icons\\Ability_Druid_CatFormAttack"},
    ["Boots - Dexterity"]={t="spell",id=27951,tex="Interface\\Icons\\Ability_Creature_Poison_06"},
    ["Boots - Fortitude"]={t="spell",id=27950,tex="Interface\\Icons\\Spell_Holy_WordFortitude"},
    ["Bracer - Assault"]={t="spell",id=34002,tex="Interface\\Icons\\INV_Bracer_07"},
    ["Bracer - Brawn"]={t="spell",id=27899,tex="Interface\\Icons\\Spell_Holy_BlessingOfStrength"},
    ["Bracer - Fortitude"]={t="spell",id=27914,tex="Interface\\Icons\\Spell_Holy_WordFortitude"},
    ["Bracer - Spellpower"]={t="spell",id=27917,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Bracer - Stats"]={t="spell",id=27905,tex="Interface\\Icons\\INV_Bracer_07"},
    ["Bracer - Superior Healing"]={t="spell",id=27911,tex="Interface\\Icons\\Spell_Holy_HolyBolt"},
    ["Chest - Exceptional Health"]={t="spell",id=27957,tex="Interface\\Icons\\Spell_Holy_WordFortitude"},
    ["Chest - Exceptional Stats"]={t="spell",id=27960,tex="Interface\\Icons\\Spell_Holy_BlessingOfAgility"},
    ["Chest - Major Spirit"]={t="spell",id=33990,tex="Interface\\Icons\\Spell_Holy_Renew"},
    ["Chest - Restore Mana Prime"]={t="spell",id=33991,tex="Interface\\Icons\\Spell_Arcane_ManaTap"},
    ["Cloak - Dodge"]={t="spell",id=25086,tex="Interface\\Icons\\Ability_Parry"},
    ["Cloak - Greater Agility"]={t="spell",id=34004,tex="Interface\\Icons\\Ability_Rogue_Sprint"},
    ["Cloak - Subtlety"]={t="spell",id=25084,tex="Interface\\Icons\\Ability_Vanish"},
    ["Gloves - Major Healing"]={t="spell",id=33999,tex="Interface\\Icons\\Spell_Holy_HolyBolt"},
    ["Gloves - Major Spellpower"]={t="spell",id=33997,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Gloves - Major Strength"]={t="spell",id=33995,tex="Interface\\Icons\\Spell_Holy_BlessingOfStrength"},
    ["Gloves - Spell Strike"]={t="spell",id=33994,tex="Interface\\Icons\\Spell_Nature_Lightning"},
    ["Gloves - Superior Agility"]={t="spell",id=25080,tex="Interface\\Icons\\Ability_Rogue_Sprint"},
    ["Gloves - Threat"]={t="spell",id=25072,tex="Interface\\Icons\\Ability_Gouge"},
    ["Glyph of Ferocity"]={t="item",id=29192,tex="Interface\\Icons\\Ability_Druid_CatFormAttack"},
    ["Glyph of Power"]={t="item",id=29191,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Glyph of Renewal"]={t="item",id=29190,tex="Interface\\Icons\\Spell_Holy_Renew"},
    ["Glyph of the Defender"]={t="item",id=29186,tex="Interface\\Icons\\Ability_Warrior_ShieldWall"},
    ["Glyph of the Outcast"]={t="item",id=30846,tex="Interface\\Icons\\Spell_Shadow_AntiShadow"},
    ["Golden Spellthread"]={t="item",id=24276,tex="Interface\\Icons\\INV_Misc_Thread_01"},
    ["Greater Inscription of Discipline"]={t="item",id=28886,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Greater Inscription of Faith"]={t="item",id=28887,tex="Interface\\Icons\\Spell_Holy_Renew"},
    ["Greater Inscription of Vengeance"]={t="item",id=28888,tex="Interface\\Icons\\Ability_Warrior_SavageBlow"},
    ["Greater Inscription of Warding"]={t="item",id=28889,tex="Interface\\Icons\\Ability_Warrior_ShieldWall"},
    ["Greater Inscription of the Blade"]={t="item",id=35728,tex="Interface\\Icons\\Ability_Ambush"},
    ["Greater Inscription of the Knight"]={t="item",id=35729,tex="Interface\\Icons\\Ability_Warrior_ShieldWall"},
    ["Greater Inscription of the Orb"]={t="item",id=35731,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Nethercleft Leg Armor"]={t="item",id=29536,tex="Interface\\Icons\\INV_Misc_Leatherscrap_11"},
    ["Nethercobra Leg Armor"]={t="item",id=29535,tex="Interface\\Icons\\INV_Misc_Leatherscrap_11"},
    ["Ring - Healing Power"]={t="spell",id=27926,tex="Interface\\Icons\\Spell_Holy_HolyBolt"},
    ["Ring - Spellpower"]={t="spell",id=27924,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Ring - Stats"]={t="spell",id=27927,tex="Interface\\Icons\\INV_Jewelry_Ring_02"},
    ["Ring - Striking"]={t="spell",id=27920,tex="Interface\\Icons\\INV_Jewelry_Ring_02"},
    ["Runic Spellthread"]={t="item",id=24274,tex="Interface\\Icons\\INV_Misc_Thread_01"},
    ["Shield - Intellect"]={t="spell",id=27945,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Shield - Major Stamina"]={t="spell",id=34009,tex="Interface\\Icons\\Spell_Holy_WordFortitude"},
    ["Shield - Shield Block"]={t="spell",id=27946,tex="Interface\\Icons\\Ability_Warrior_ShieldWall"},
    ["Stabilized Eternium Scope"]={t="item",id=23766,tex="Interface\\Icons\\INV_Misc_Spyglass_02"},
    ["Weapon - Executioner"]={t="spell",id=42976,tex="Interface\\Icons\\Ability_Warrior_BloodFrenzy"},
    ["Weapon - Major Healing"]={t="spell",id=34010,tex="Interface\\Icons\\Spell_Holy_HolyBolt"},
    ["Weapon - Major Spellpower"]={t="spell",id=27975,tex="Interface\\Icons\\Spell_Holy_MagicalSentry"},
    ["Weapon - Mongoose"]={t="spell",id=27984,tex="Interface\\Icons\\Ability_Hunter_RapidKilling"},
    ["Weapon - Soulfrost"]={t="spell",id=27982,tex="Interface\\Icons\\Spell_Frost_SummonWaterElemental"},
    ["Weapon - Sunfire"]={t="spell",id=27981,tex="Interface\\Icons\\Spell_Fire_FlameBolt"},
}

-- Gems : ITEM IDs → GetItemInfo(id) retourne l'icône
local GEM_ITEMS={
    ["Balanced Nightseye"]=31863,
    ["Balanced Shadowsong Amethyst"]=32213,
    ["Bold Crimson Spinel"]=32193,
    ["Bold Living Ruby"]=24027,
    ["Bracing Earthstorm Diamond"]=25897,
    ["Bright Crimson Spinel"]=35487,
    ["Bright Living Ruby"]=24031,
    ["Brilliant Dawnstone"]=24047,
    ["Brilliant Lionseye"]=32204,
    ["Brutal Earthstorm Diamond"]=25899,
    ["Chaotic Skyfire Diamond"]=34220,
    ["Dazzling Talasite"]=24065,
    ["Delicate Crimson Spinel"]=32194,
    ["Delicate Living Ruby"]=24028,
    ["Destructive Skyfire Diamond"]=25890,
    ["Ember Skyfire Diamond"]=35503,
    ["Enduring Seaspray Emerald"]=32223,
    ["Enduring Talasite"]=24062,
    ["Enigmatic Skyfire Diamond"]=25895,
    ["Eternal Earthstorm Diamond"]=35501,
    ["Forceful Talasite"]=35318,
    ["Gleaming Dawnstone"]=24050,
    ["Gleaming Lionseye"]=32207,
    ["Glinting Noble Topaz"]=24061,
    ["Glinting Pyrestone"]=32220,
    ["Glowing Nightseye"]=24056,
    ["Glowing Shadowsong Amethyst"]=32215,
    ["Great Dawnstone"]=31861,
    ["Great Lionseye"]=32210,
    ["Imbued Unstable Diamond"]=32641,
    ["Infused Nightseye"]=31865,
    ["Inscribed Noble Topaz"]=24058,
    ["Inscribed Pyrestone"]=32217,
    ["Insightful Earthstorm Diamond"]=25901,
    ["Jagged Seaspray Emerald"]=32226,
    ["Jagged Talasite"]=24067,
    ["Luminous Noble Topaz"]=24060,
    ["Luminous Pyrestone"]=32219,
    ["Lustrous Empyrean Sapphire"]=32202,
    ["Lustrous Star of Elune"]=24037,
    ["Mysterious Fire Opal"]=30573,
    ["Mystic Dawnstone"]=24053,
    ["Mystic Lionseye"]=32209,
    ["Mystical Skyfire Diamond"]=25893,
    ["Potent Noble Topaz"]=24059,
    ["Potent Pyrestone"]=32218,
    ["Potent Unstable Diamond"]=32640,
    ["Powerful Earthstorm Diamond"]=25896,
    ["Purified Shadow Pearl"]=32836,
    ["Purified Shadowsong Amethyst"]=37503,
    ["Quick Dawnstone"]=35315,
    ["Quick Lionseye"]=35761,
    ["Radiant Talasite"]=24066,
    ["Reckless Noble Topaz"]=35316,
    ["Reckless Pyrestone"]=35760,
    ["Regal Nightseye"]=35707,
    ["Relentless Earthstorm Diamond"]=32409,
    ["Rigid Dawnstone"]=24051,
    ["Rigid Lionseye"]=32206,
    ["Royal Nightseye"]=24057,
    ["Royal Shadowsong Amethyst"]=32216,
    ["Runed Crimson Spinel"]=35488,
    ["Runed Living Ruby"]=24030,
    ["Shifting Nightseye"]=24055,
    ["Shifting Shadowsong Amethyst"]=32212,
    ["Smooth Dawnstone"]=24048,
    ["Smooth Lionseye"]=32205,
    ["Solid Empyrean Sapphire"]=32200,
    ["Solid Star of Elune"]=24033,
    ["Sovereign Nightseye"]=24054,
    ["Sovereign Shadowsong Amethyst"]=32211,
    ["Sparkling Empyrean Sapphire"]=32201,
    ["Sparkling Star of Elune"]=24035,
    ["Steady Seaspray Emerald"]=35758,
    ["Steady Talasite"]=33782,
    ["Stormy Star of Elune"]=24039,
    ["Subtle Crimson Spinel"]=32198,
    ["Subtle Living Ruby"]=24032,
    ["Swift Skyfire Diamond"]=25894,
    ["Swift Starfire Diamond"]=28557,
    ["Swift Windfire Diamond"]=28556,
    ["Teardrop Crimson Spinel"]=35489,
    ["Teardrop Living Ruby"]=24029,
    ["Tenacious Earthstorm Diamond"]=25898,
    ["Thick Dawnstone"]=24052,
    ["Thick Lionseye"]=32208,
    ["Thundering Skyfire Diamond"]=32410,
    ["Unstable Talasite"]=32639,
    ["Veiled Noble Topaz"]=31867,
    ["Veiled Pyrestone"]=32221,
    ["Wicked Noble Topaz"]=31868,
    ["Wicked Pyrestone"]=32222,
}


-- ── Icônes ────────────────────────────────────────────────────────────────────
-- Quand GetItemInfo retourne nil, l'item est demandé au serveur et l'icône est
-- posée à l'arrivée des données (2.4.3 : pas de GET_ITEM_INFO_RECEIVED).
-- tex.wantId : les boutons étant réutilisés, une réponse tardive ne doit pas
-- écraser l'icône d'un autre objet affiché depuis.
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function setItemTexture(tex, itemId)
    tex.wantId = itemId
    if not itemId or itemId == 0 then
        tex:SetTexture(QUESTION)
        return
    end
    local _,_,_,_,_,_,_,_,_,icon = GetItemInfo(itemId)
    if icon then
        tex:SetTexture(icon)
    else
        tex:SetTexture(QUESTION)
        Compat.OnItemInfo(itemId, function()
            if tex.wantId ~= itemId then return end
            local _,_,_,_,_,_,_,_,_,loaded = GetItemInfo(itemId)
            if loaded then tex:SetTexture(loaded) end
        end)
    end
end

-- ── État ──────────────────────────────────────────────────────────────────────
local mainFrame, scrollChild, noDataFS
local rows = {}                  -- lignes réutilisées, index = position
local shownRows = 0
local lastCn, lastSn = nil, nil  -- dernière classe/spec affichée
local sel = { cn=nil, sn=nil, ph=nil }

-- Items équipés par le joueur actuellement inspecté (itemID -> true)
local inspectedItems = nil

-- Choix manuel de spec pendant la SESSION (non sauvegardé : remis à zéro à
-- chaque reload/reconnexion, ce qui fait repartir sur la spec réelle du joueur).
local sessionClass, sessionSpec = nil, nil

function BisTooltipNG:SetInspectedItems(t)
    inspectedItems = t
end

function BisTooltipNG:ClearInspectedItems()
    inspectedItems = nil
end

function BisTooltipNG:HasInspectedItems()
    return inspectedItems ~= nil
end

-- ── Bordures (4 traits de 2 px) ───────────────────────────────────────────────
local function createBorder(btn, inset)
    local t = {}
    local sides = {
        {"TOPLEFT","TOPRIGHT",true}, {"BOTTOMLEFT","BOTTOMRIGHT",true},
        {"TOPLEFT","BOTTOMLEFT",false}, {"TOPRIGHT","BOTTOMRIGHT",false},
    }
    for i, sd in ipairs(sides) do
        local b = btn:CreateTexture(nil,"OVERLAY")
        if sd[3] then b:SetHeight(2) else b:SetWidth(2) end
        local function off(p)
            local x = p:find("LEFT") and inset or -inset
            local y = p:find("TOP") and -inset or inset
            return x, y
        end
        b:SetPoint(sd[1], btn, sd[1], off(sd[1]))
        b:SetPoint(sd[2], btn, sd[2], off(sd[2]))
        b:Hide()
        t[i] = b
    end
    return t
end

local function setBorder(t, r, g, b)
    for _, x in ipairs(t) do
        if r then x:SetColorTexture(r, g, b, 1); x:Show() else x:Hide() end
    end
end

-- Équipé : vert. Dans les sacs ou à la banque (dernière visite) : jaune.
-- Équipé par le joueur inspecté : bleu, en retrait à l'intérieur.
-- À la banque (dernière visite) : halo doré pulsant autour de l'icône.
local OWNED_COLOR = { equipped={0,1,0}, bags={1,0.85,0} }

-- Pulsation des halos : 2.4.3 n'a pas d'animations, l'alpha est animé à la
-- main dans un OnUpdate qui ne tourne que tant qu'un halo est visible.
local glows = {}
local glowPulse = CreateFrame("Frame")
glowPulse:Hide()
glowPulse:SetScript("OnUpdate", function(self)
    local a = 0.55 + 0.45 * math.sin(GetTime() * 4)
    local any = false
    for g in pairs(glows) do
        if g:IsVisible() then g:SetAlpha(a); any = true end
    end
    if not any then self:Hide() end
end)

local function setGlow(btn, on)
    if on then
        btn.glow:Show()
        glows[btn.glow] = true
        glowPulse:Show()
    else
        btn.glow:Hide()
        glows[btn.glow] = nil
    end
end

local function updateItemBorders(btn)
    local state = btn.itemId and BisTooltipNG:GetOwnedState(btn.itemId)
    local c = OWNED_COLOR[state or ""]
    if c then setBorder(btn.owned, c[1], c[2], c[3]) else setBorder(btn.owned) end
    setGlow(btn, state == "bank")
    if inspectedItems and btn.itemId and inspectedItems[btn.itemId] then
        setBorder(btn.inspected, 0.2, 0.5, 1)
    else
        setBorder(btn.inspected)
    end
end

-- ── Bouton item (réutilisé) ───────────────────────────────────────────────────
-- Chaque objet est affiché avec SES gemmes et SON enchantement (données BiS) :
-- item:<id>:<enchant>:<gemme1>:<gemme2>:<gemme3>:<gemme4>:0:0, ids de
-- SpellItemEnchantment (EnchantIds.lua). Sans données : objet nu.
-- Test de bit sans bibliothèque (2.4.3 n'en a pas) : flag est une puissance de 2
local function bitHas(mask, flag)
    return math.floor(mask / flag) % 2 == 1
end

-- Gemme d'une liste pour une châsse : une gemme de cette couleur (méta ->
-- méta ; rouge -> rouge/orange/violet/prismatique...), sinon la première
-- gemme non-méta ; nil si la liste n'a rien qui convienne.
local function pickGem(socket, gems)
    local colors = BisTooltipNG_GemColors or {}
    local fallback
    for _, gid in ipairs(gems or {}) do
        local c = colors[gid] or 0
        if socket == 1 then
            if c == 1 then return gid end
        elseif c ~= 1 then
            fallback = fallback or gid
            if bitHas(c, socket) then return gid end
        end
    end
    return socket ~= 1 and fallback or nil
end

-- Châsses de l'objet à partir de `first` remplies dans `g` : chaque liste de
-- `pools` est essayée dans l'ordre (gemmes du slot, du spec, méta du rôle),
-- aucune châsse ne reste vide.
local function socketGems(itemId, g, first, pools)
    local sockets = BisTooltipNG_ItemSockets and BisTooltipNG_ItemSockets[itemId]
    for i, socket in ipairs(sockets or {}) do
        if i > 4 then break end
        if i >= first then
            local pick
            for _, pool in ipairs(pools) do
                pick = pickGem(socket, pool)
                if pick then break end
            end
            if pick then g[i] = BisTooltipNG_GemEnchantIds[pick] or 0 end
        end
    end
    return g
end

-- ── Armes : enchantement logique quand les données n'en donnent pas ─────────
-- Rôle du spec (même découpage que le panneau Stats Cap)
local SPEC_ROLE = {
    Druid   = { ["Balance"]="CASTER", ["Feral DPS"]="FERAL", ["Feral Tank"]="FERAL", ["Restoration"]="HEALER" },
    Hunter  = { ["Beast Mastery"]="HUNTER", ["Marksmanship"]="HUNTER", ["Survival"]="HUNTER" },
    Mage    = { ["Arcane"]="CASTER", ["Fire"]="CASTER", ["Frost"]="CASTER" },
    Paladin = { ["Holy"]="HEALER", ["Protection"]="TANK", ["Retribution"]="MELEE" },
    Priest  = { ["Discipline"]="HEALER", ["Holy"]="HEALER", ["Shadow"]="CASTER" },
    Rogue   = { ["Assassination"]="MELEE", ["Combat"]="MELEE", ["Subtlety"]="MELEE" },
    Shaman  = { ["Elemental"]="CASTER", ["Enhancement"]="MELEE", ["Restoration"]="HEALER" },
    Warlock = { ["Affliction"]="CASTER", ["Demonology"]="CASTER", ["Destruction"]="CASTER" },
    Warrior = { ["Arms"]="MELEE", ["Fury"]="MELEE", ["Protection"]="TANK" },
}
local WEAPON_SLOTS = { ["weapon"]=true, ["off hand"]=true, ["ranged"]=true }
local INV_SHIELD, INV_2H, INV_HOLDABLE, INV_RANGED, INV_THROWN, INV_RANGEDRIGHT, INV_RELIC = 14, 17, 23, 15, 25, 26, 28
local SCOPE_SUBCLASS = { [2]=true, [3]=true, [18]=true }  -- arc, fusil, arbalète

-- L'enchantement `name` peut-il aller sur l'objet (type d'emplacement) ?
local function enchantFits(name, inv, sub)
    if name:find("^Shield %- ") then return inv == INV_SHIELD end
    if name:find("^2H Weapon %- ") then return inv == INV_2H end
    if name == "Stabilized Eternium Scope" then
        return (inv == INV_RANGED or inv == INV_RANGEDRIGHT) and SCOPE_SUBCLASS[sub] or false
    end
    if name:find("^Weapon %- ") then
        return inv == 13 or inv == 21 or inv == 22 or inv == INV_2H
    end
    return true
end

-- Enchantement logique pour une arme/un bouclier selon le rôle du spec ;
-- nil pour ce qui ne s'enchante pas (main gauche tenue, relique, jet, baguette)
local function defaultEnchant(inv, sub, role)
    if inv == INV_HOLDABLE or inv == INV_RELIC or inv == INV_THROWN then return nil end
    if inv == INV_RANGED or inv == INV_RANGEDRIGHT then
        return SCOPE_SUBCLASS[sub] and "Stabilized Eternium Scope" or nil
    end
    if inv == INV_SHIELD then
        return role == "TANK" and "Shield - Major Stamina" or "Shield - Intellect"
    end
    if role == "CASTER" then return "Weapon - Major Spellpower" end
    if role == "HEALER" then return "Weapon - Major Healing" end
    if inv == INV_2H and (role == "HUNTER" or role == "FERAL") then return "2H Weapon - Major Agility" end
    if role == "HUNTER" then return "Weapon - Greater Agility" end
    return "Weapon - Mongoose"
end

-- Gemmes proposées pour le spec/phase affiché (toutes les lignes, de la plus
-- fréquente à la moins fréquente) : pour les objets dont le slot n'en propose pas
local SPEC_GEMS = {}

-- Méta du rôle quand le spec/phase n'en propose aucune
local ROLE_META = {
    CASTER = 34220,  -- Chaotic Skyfire Diamond
    HEALER = 25901,  -- Insightful Earthstorm Diamond
    TANK   = 35501,  -- Eternal Earthstorm Diamond
    MELEE  = 32409,  -- Relentless Earthstorm Diamond
    FERAL  = 32409,
    HUNTER = 32409,
}

local function buildSpecGems(slots)
    local count = {}
    for _, slotEntry in ipairs(slots or {}) do
        for _, item in ipairs(slotEntry.items or {}) do
            for _, gem in ipairs(item.gems or {}) do
                local gid = gem.name and GEM_ITEMS[gem.name]
                if gid then count[gid] = (count[gid] or 0) + 1 end
            end
        end
    end
    for k in pairs(SPEC_GEMS) do SPEC_GEMS[k] = nil end
    for gid in pairs(count) do table.insert(SPEC_GEMS, gid) end
    table.sort(SPEC_GEMS, function(a, b) return count[a] > count[b] end)
end

-- Chaque objet est affiché avec ses gemmes et son enchantement :
--   * les siens dans les données BiS s'il en a ;
--   * sinon ceux proposés pour le slot (objet S) : même enchantement, et ses
--     gemmes réparties par couleur de châsse.
-- item:<id>:<enchant>:<gemme1>:<gemme2>:<gemme3>:<gemme4>:0:0 (ids de
-- SpellItemEnchantment, EnchantIds.lua).
local function itemString(item, slotEnchant, slotGems, slot)
    -- EnchantIds.lua absent (ex. /reload après une mise à jour du .toc, il
    -- faut relancer le client) : objet nu plutôt qu'une erreur
    if not (BisTooltipNG_EnchantIds and BisTooltipNG_GemEnchantIds) then
        return "item:" .. item.itemId .. ":0:0:0:0:0:0:0"
    end
    local enchName = item.enchant and item.enchant.name or slotEnchant
    -- Armes : l'enchantement doit convenir à l'objet (bouclier, deux mains,
    -- lunette...) ; sinon, ou s'il n'y en a pas, enchantement logique du rôle
    local wi = WEAPON_SLOTS[slot] and BisTooltipNG_WeaponInfo and BisTooltipNG_WeaponInfo[item.itemId]
    local role = SPEC_ROLE[sel.cn or ""] and SPEC_ROLE[sel.cn][sel.sn or ""] or "MELEE"
    if wi then
        if not (enchName and enchantFits(enchName, wi[1], wi[2])) then
            enchName = defaultEnchant(wi[1], wi[2], role)
        end
    end
    local ench = enchName and BisTooltipNG_EnchantIds[enchName] or 0
    local g = {0, 0, 0, 0}
    local n = 0
    for _, gem in ipairs(item.gems or {}) do
        local gid = gem.name and GEM_ITEMS[gem.name]
        if gid and n < 4 then
            n = n + 1
            g[n] = BisTooltipNG_GemEnchantIds[gid] or 0
        end
    end
    -- châsses sans gemme dans les données (toutes, ou celles au-delà des
    -- gemmes listées) : gemmes du slot, puis du spec, puis méta du rôle
    g = socketGems(item.itemId, g, n + 1, { slotGems, SPEC_GEMS, { ROLE_META[role] } })
    return string.format("item:%d:%d:%d:%d:%d:%d:0:0", item.itemId, ench, g[1], g[2], g[3], g[4])
end

local function itemBtnOnEnter(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    -- la ligne "dans les sacs / à la banque" vient du hook de tooltip (Tooltip.lua)
    GameTooltip:SetHyperlink(self.itemString or ("item:"..self.itemId..":0:0:0:0:0:0:0"))
    GameTooltip:Show()
end

local function itemBtnOnClick(self)
    local _,link=GetItemInfo(self.itemId)
    if link then
        -- fenêtre de l'objet avec gemmes/enchant ; shift-clic = lien simple
        SetItemRef(self.itemString or ("item:"..self.itemId..":0:0:0:0:0:0:0"),link,"LeftButton")
    end
end

local function createItemBtn(row, rank, x, y)
    local tier = TIERS[rank]
    -- Fond de la cellule teinté à la couleur du rang
    local cell = row:CreateTexture(nil,"BORDER")
    cell:SetColorTexture(tier.r,tier.g,tier.b,0.30)
    cell:SetPoint("TOPLEFT",row,"TOPLEFT",x-1,-1)
    cell:SetPoint("BOTTOMRIGHT",row,"BOTTOMLEFT",x+ICON+1,1)

    local btn=CreateFrame("Button",nil,row)
    btn:SetSize(ICON,ICON)
    btn:SetPoint("TOPLEFT",row,"TOPLEFT",x,-y)
    btn.cell = cell
    -- Cadre de 2 px à la couleur du rang (S, A, B...)
    local bg=btn:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(tier.r,tier.g,tier.b,1)
    btn.tex=btn:CreateTexture(nil,"ARTWORK")
    btn.tex:SetPoint("TOPLEFT",btn,"TOPLEFT",2,-2)
    btn.tex:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",-2,2)
    btn.tex:SetTexCoord(0.08,0.92,0.08,0.92)
    btn.owned = createBorder(btn, 0)
    btn.inspected = createBorder(btn, 3)
    btn.glow = btn:CreateTexture(nil,"OVERLAY")
    btn.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    btn.glow:SetBlendMode("ADD")
    btn.glow:SetVertexColor(1, 0.85, 0.25)
    btn.glow:SetWidth(ICON*1.75); btn.glow:SetHeight(ICON*1.75)
    btn.glow:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.glow:Hide()
    btn:SetScript("OnEnter",itemBtnOnEnter)
    btn:SetScript("OnLeave",function() GameTooltip:Hide() end)
    btn:SetScript("OnClick",itemBtnOnClick)
    return btn
end

-- ── Ligne slot (réutilisée) ───────────────────────────────────────────────────
local X_SEP1 = 4+SLOT_COL
local X_ICONS = X_SEP1+5

local function createRow()
    local row=CreateFrame("Frame",nil,scrollChild)
    row:SetSize(FW-32,ROW_H)
    row.bg=row:CreateTexture(nil,"BACKGROUND"); row.bg:SetAllPoints()

    row.slotLbl=row:CreateFontString(nil,"OVERLAY","GameFontNormal")
    row.slotLbl:SetPoint("TOPLEFT",row,"TOPLEFT",4,-(ROW_H-16)/2)
    row.slotLbl:SetWidth(SLOT_COL-4); row.slotLbl:SetJustifyH("LEFT")

    local sep1=row:CreateTexture(nil,"ARTWORK"); sep1:SetColorTexture(0.3,0.3,0.3,1); sep1:SetWidth(1)
    sep1:SetPoint("TOPLEFT",row,"TOPLEFT",X_SEP1,0); sep1:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",X_SEP1,0)

    row.items={}
    local iconY=(ROW_H-ICON)/2
    for rank=1,6 do
        row.items[rank]=createItemBtn(row,rank,X_ICONS+(rank-1)*(ICON+GAP),iconY)
    end

    local sep=row:CreateTexture(nil,"ARTWORK"); sep:SetColorTexture(0.2,0.2,0.2,0.8); sep:SetHeight(1)
    sep:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT"); sep:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT")
    return row
end

local function fillRow(row, idx, slotEntry)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",0,-(idx-1)*(ROW_H+1))
    if idx%2==0 then row.bg:SetColorTexture(0.08,0.08,0.14,0.9)
    else             row.bg:SetColorTexture(0.05,0.05,0.09,0.8) end
    row.slotLbl:SetText("|cffffff88"..BisTooltipNG:SlotName(slotEntry.slot).."|r")

    local items=slotEntry.items or {}
    -- enchantement et gemmes proposés pour le slot : ceux de l'objet S
    -- (le premier objet de la ligne qui en a)
    local slotEnchant, slotGems = nil, {}
    for _,it in ipairs(items) do
        if not slotEnchant and it.enchant and it.enchant.name and it.enchant.name~="" then
            slotEnchant=it.enchant.name
        end
        if #slotGems==0 then
            for _,gem in ipairs(it.gems or {}) do
                local gid=gem.name and GEM_ITEMS[gem.name]
                if gid then table.insert(slotGems,gid) end
            end
        end
    end

    for rank=1,6 do
        local btn=row.items[rank]
        local item=items[rank]
        if item and item.itemId and item.itemId>0 then
            btn.itemId=item.itemId
            btn.itemString=itemString(item, slotEnchant, slotGems, slotEntry.slot)
            setItemTexture(btn.tex, item.itemId)
            updateItemBorders(btn)
            btn.cell:Show(); btn:Show()
        else
            btn.itemId=nil
            setGlow(btn, false)
            btn.cell:Hide(); btn:Hide()
        end
    end
    row:Show()
end

-- Rafraîchit seulement les bordures (inventaire/banque/inspection modifiés)
local function refreshBorders()
    for i=1,shownRows do
        for rank=1,6 do
            local btn=rows[i].items[rank]
            if btn:IsShown() then updateItemBorders(btn) end
        end
    end
end

-- ── Curseur "Scale" ─────────────────────────────────────────────────────────
-- Échelle de la fenêtre en direct. La grille (colonnes, icônes) est fixe, la
-- fenêtre est donc mise à l'échelle proportionnellement, coin haut-gauche figé.
-- La barre n'est PAS enfant de la fenêtre (parent UIParent) : changer l'échelle
-- du parent du curseur pendant le glisser le fait sauter sous la souris. Ancrée
-- au coin bas-gauche de la fenêtre (abscisse fixe), elle suit sa visibilité via
-- OnShow/OnHide. Boutons -/+ et molette : pas de 5 %. Mémorisée par personnage.
local MIN_SCALE, MAX_SCALE, SCALE_STEP = 0.5, 1.6, 0.05
local scaleBar, scaleSlider, scaleVal, scaleLbl

local function roundScale(v)
    v = math.floor(v / SCALE_STEP + 0.5) * SCALE_STEP
    return math.min(MAX_SCALE, math.max(MIN_SCALE, v))
end

local function applyScale(ns)
    local f=mainFrame
    ns=roundScale(ns)
    scaleVal:SetText(math.floor(ns*100+0.5).."%")
    if math.abs(ns-f:GetScale())<0.001 then return end
    local s=f:GetScale()
    local left,top=f:GetLeft(),f:GetTop()
    f:SetScale(ns)
    if left and top then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left*s/ns,top*s/ns)
        BisTooltipNG:SaveFramePos("bislist", f)
    end
    BisTooltipNG.db.char.bislist_scale=ns
end

-- déplace le curseur (et donc l'échelle) d'un nombre de pas
local function stepScale(n)
    scaleSlider:SetValue(roundScale(scaleSlider:GetValue() + n * SCALE_STEP))
end

local function createScaleBar(f)
    scaleBar=CreateFrame("Frame",nil,UIParent)
    scaleBar:SetWidth(300); scaleBar:SetHeight(22)
    scaleBar:SetFrameStrata(f:GetFrameStrata())
    scaleBar:SetFrameLevel(f:GetFrameLevel()+20)
    scaleBar:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",14,6)
    Compat.HookScript(f,"OnShow",function() scaleBar:Show() end)
    Compat.HookScript(f,"OnHide",function() scaleBar:Hide() end)
    scaleBar:EnableMouseWheel(true)
    scaleBar:SetScript("OnMouseWheel",function(_, delta)
        stepScale((delta or arg1) > 0 and 1 or -1)
    end)

    scaleLbl=scaleBar:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    scaleLbl:SetPoint("LEFT",scaleBar,"LEFT",0,0)

    local minus=CreateFrame("Button",nil,scaleBar,"UIPanelButtonTemplate")
    minus:SetSize(20,18); minus:SetText("-")
    minus:SetPoint("LEFT",scaleLbl,"RIGHT",6,0)
    minus:SetScript("OnClick",function() stepScale(-1) end)

    -- OptionsSliderTemplate (2.4.3) : frame nommé requis ($parentText/Low/High)
    scaleSlider=CreateFrame("Slider","BisTooltipNGScaleSlider",scaleBar,"OptionsSliderTemplate")
    scaleSlider:SetWidth(150); scaleSlider:SetHeight(16)
    scaleSlider:SetPoint("LEFT",minus,"RIGHT",6,0)
    scaleSlider:SetMinMaxValues(MIN_SCALE,MAX_SCALE)
    scaleSlider:SetValueStep(SCALE_STEP)
    _G["BisTooltipNGScaleSliderText"]:SetText("")
    _G["BisTooltipNGScaleSliderLow"]:SetText("")
    _G["BisTooltipNGScaleSliderHigh"]:SetText("")

    local plus=CreateFrame("Button",nil,scaleBar,"UIPanelButtonTemplate")
    plus:SetSize(20,18); plus:SetText("+")
    plus:SetPoint("LEFT",scaleSlider,"RIGHT",6,0)
    plus:SetScript("OnClick",function() stepScale(1) end)

    scaleVal=scaleBar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    scaleVal:SetPoint("LEFT",plus,"RIGHT",6,0)

    scaleSlider.syncing=true
    scaleSlider:SetValue(f:GetScale())
    scaleSlider.syncing=nil
    scaleVal:SetText(math.floor(f:GetScale()*100+0.5).."%")
    scaleSlider:SetScript("OnValueChanged",function(self)
        if not self.syncing then applyScale(self:GetValue()) end
    end)
    if not f:IsShown() then scaleBar:Hide() end
end

-- ── Rendu ─────────────────────────────────────────────────────────────────────
local function renderList()
    local cn, sn, ph = sel.cn, sel.sn, sel.ph
    -- Stats Cap ne dépend que de la classe/spec : à jour même sans objets pour la phase
    if mainFrame and mainFrame.statsPanel and mainFrame.statsPanel:IsShown() then
        mainFrame.statsPanel.refresh(cn, sn)
    end
    -- Changement de classe/spec : les fenêtres ouvertes suivent
    if cn ~= lastCn or sn ~= lastSn then
        lastCn, lastSn = cn, sn
        BisTooltipNG:RefreshConsumeFrameForSpec(cn, sn)
        BisTooltipNG:RefreshBisTalentFrameForSpec(cn, sn)
        BisTooltipNG:RefreshRotationFrameForSpec(cn, sn)
    end

    local slots = cn and sn and ph and BisTooltipData and ((BisTooltipData[cn] or {})[sn] or {})[ph]
    for i=1,#rows do rows[i]:Hide() end
    shownRows = 0
    if not slots or #slots==0 then
        noDataFS:SetText("|cffff8800"..string.format(L("no_data"),
            BisTooltipNG:ClassName(cn), BisTooltipNG:SpecName(sn), ph or "?").."|r")
        noDataFS:Show()
        return
    end
    noDataFS:Hide()
    -- On ne mémorise QUE la phase (la classe/spec suivent la détection + session)
    BisTooltipNG.db.char.bislist_phase=ph
    BisTooltipNG.db.char.phase_highlight=ph
    buildSpecGems(slots)
    for i,slotEntry in ipairs(slots) do
        if not rows[i] then rows[i]=createRow() end
        fillRow(rows[i], i, slotEntry)
    end
    shownRows = #slots
    scrollChild:SetHeight(math.max(#slots*(ROW_H+1)+20,200))
end

-- Inventaire / banque modifiés : bordures mises à jour (regroupé, BAG_UPDATE
-- arrive en rafale)
local bordersPending = false
function BisTooltipNG:OnInventoryChanged()
    if bordersPending or not (mainFrame and mainFrame:IsShown()) then return end
    bordersPending = true
    Compat.After(0.3, function()
        bordersPending = false
        if mainFrame and mainFrame:IsShown() then refreshBorders() end
    end)
end

-- ══════════════════════════════════════════════════════════════════════════
-- STATS CAP — caps de stats TBC par spec + valeurs actuelles du joueur
-- ══════════════════════════════════════════════════════════════════════════
-- API TBC Classic : CR_HIT_MELEE=6, CR_HIT_RANGED=7, CR_HIT_SPELL=8,
--                   CR_EXPERTISE=24 ; GetCombatRatingBonus(cr) -> %
local function fmtPct(v) return string.format("%.2f%%", v or 0) end

-- ── Libellés du panneau Stats Cap (Locale.lua) ───────────────────────────
local _LS = setmetatable({}, {__index=function(_, k)
    if k == "title" then return L("stats_cap") end
    return L("st_"..k)
end})
local function InitStatsLocale() end

-- Hit TOTAL = rating équipement + modificateurs (talents, raciaux, buffs)
-- GetSpellHitModifier / GetHitModifier renvoient le hit HORS rating d'équipement.
local function curSpellHit()
    local gear = GetCombatRatingBonus(8) or 0
    local extra = 0
    if GetSpellHitModifier then
        local ok, v = pcall(GetSpellHitModifier)
        if ok and v then extra = v end
    end
    return fmtPct(gear + extra)
end
local function curMeleeHit()
    local gear = GetCombatRatingBonus(6) or 0
    local extra = 0
    if GetHitModifier then
        local ok, v = pcall(GetHitModifier)
        if ok and v then extra = v end
    end
    return fmtPct(gear + extra)
end
local function curRangedHit()
    local gear = GetCombatRatingBonus(7) or 0
    local extra = 0
    -- En TBC le hit distance partage le même modificateur que la mêlée (talents/raciaux)
    if GetHitModifier then
        local ok, v = pcall(GetHitModifier)
        if ok and v then extra = v end
    end
    return fmtPct(gear + extra)
end
-- ── Raciaux d'expertise TBC ───────────────────────────────────────────────
-- +5 expertise (1.25% dodge) sur la MAIN équipée du bon type d'arme.
-- Identification par subclassID NUMÉRIQUE (classID arme = 2, stable/non localisé).
-- subclassID : 0=Hache1M 1=Hache2M 4=Masse1M 5=Masse2M 7=Épée1M 8=Épée2M 15=Dague
-- L'expertise s'applique par main (main droite slot 16, main gauche slot 17).
local RACE_WEAPON_EXP = {
    Human = { [7]=true, [8]=true, [4]=true, [5]=true },  -- épées + masses
    Orc   = { [0]=true, [1]=true },                      -- haches
}

local function weaponSubClass(slotId)
    return Compat.GetWeaponSubClass(GetInventoryItemLink("player", slotId))
end

-- Nombre de mains bénéficiant du racial (0, 1 ou 2)
-- Racial d'expertise (en POINTS) pour une main donnée selon l'arme qui s'y trouve
local function racialExpertiseForHand(slotId)
    local _, raceToken = UnitRace("player")
    local map = RACE_WEAPON_EXP[raceToken]
    if not map then return 0 end
    local sub = weaponSubClass(slotId)
    return (sub and map[sub]) and 5 or 0
end

-- Le joueur est-il ambidextre (arme en main gauche) ?
local function isDualWielding()
    return weaponSubClass(17) ~= nil
end

-- Convertit des points d'expertise en % d'esquive retirée (1 exp = 0.25%)
local function expPointsToPct(pts) return pts * 0.25 end

-- En TBC l'expertise du rating est ARRONDIE VERS LE BAS pour les calculs de combat.
-- 1 point d'expertise = 3.9423 rating et = 0.25% dodge/parry retiré.
-- On affiche le score effectif (floor, ce que le jeu utilise) avec une décimale
-- pour montrer la progression vers le point suivant.
local EXP_RATING_PER_POINT = 3.9423
local function curExpertise()
    -- GetExpertise() retourne directement le score d'expertise (TBC).
    -- Il INCLUT déjà les raciaux et talents calculés par le jeu, donc on
    -- ne ré-additionne PAS les raciaux par-dessus (sinon double comptage).
    local gearScore = nil
    if GetExpertise then
        local ok, e = pcall(GetExpertise)
        if ok and e then gearScore = e end
    end

    if gearScore then
        -- Le jeu nous donne le score total directement (gear + racial + talents)
        return string.format("%.2f%% (%.1f exp)", gearScore * 0.25, gearScore).." "..(_LS.dodge or "")
    end

    -- Fallback si GetExpertise absent : % natif + racial manuel
    local gearPct = 0
    local ok, v = pcall(GetCombatRatingBonus, 24)
    if ok and v then gearPct = v end
    local gearRaw = gearPct / 0.25
    local mhRacial = racialExpertiseForHand(16)
    local ohRacial = racialExpertiseForHand(17)
    local function line(pct, raw)
        return string.format("%.2f%% (%.1f exp)", pct, raw)
    end
    if isDualWielding() and mhRacial ~= ohRacial then
        return string.format("MH %s / OH %s",
            line(gearPct + expPointsToPct(mhRacial), gearRaw + mhRacial),
            line(gearPct + expPointsToPct(ohRacial), gearRaw + ohRacial))
    else
        return line(gearPct + expPointsToPct(mhRacial), gearRaw + mhRacial).." "..(_LS.dodge or "")
    end
end
local function curDefense()
    local base, mod = UnitDefense("player")
    return tostring((base or 0) + (mod or 0))
end
local function curAvoidance()
    local d = GetDodgeChance() or 0
    local p = GetParryChance() or 0
    local b = GetBlockChance() or 0
    return fmtPct(d + p + b + 5)
end
-- ── Raciaux de crit sur armes à distance ──────────────────────────────────
-- Nain : +1% crit armes à feu (subclassID 3). Troll : +1% crit arcs (2) et jet (16).
-- Slot distance = 18.
local function rangedCritRacialBonus()
    local _, raceToken = UnitRace("player")
    local subClassID = weaponSubClass(18)
    if not subClassID then return 0 end
    if raceToken == "Dwarf" and subClassID == 3 then return 1 end          -- armes à feu
    if raceToken == "Troll" and (subClassID == 2 or subClassID == 16) then return 1 end  -- arcs / jet
    return 0
end

-- Note : le hit draeneï (Présence inspirante, +1%) est une aura passive toujours
-- active, donc GetSpellHitModifier()/GetHitModifier() l'incluent déjà dans le hit
-- total. On ne l'ajoute pas manuellement pour éviter un double comptage.

local function curSpellCrit() return fmtPct(GetSpellCritChance(2)) end
local function curMeleeCrit()
    -- crit mêlée de base (talents/raciaux/gear inclus)
    return fmtPct(GetCritChance())
end
local function curRangedCrit()
    -- GetRangedCritChance inclut gear+talents ; on ajoute le racial nain/troll
    local base = 0
    if GetRangedCritChance then
        local ok, v = pcall(GetRangedCritChance)
        if ok and v then base = v end
    else
        base = GetCritChance() or 0
    end
    local racial = rangedCritRacialBonus()
    if racial > 0 then
        return string.format("%.2f%% (+%d%% %s)", base + racial, racial, _LS.racial)
    end
    return fmtPct(base + racial)
end

-- Les "cap" sont construits dynamiquement avec _LS (donc traduits)
-- via des fonctions qui renvoient le texte au moment du refresh.
local function capLines(kind)
    if kind == "CASTER_DPS" then
        return {
            {label=function() return _LS.hit_spell end,  cap=function() return "16% (202 rtg) — ".._LS.reduced_tal end, cur=curSpellHit},
            {label=function() return _LS.crit_spell end, cap=function() return "—" end, cur=curSpellCrit},
        }
    elseif kind == "HEALER" then
        return {
            {label=function() return _LS.hit_spell end, cap=function() return _LS.no_cap_heal end, cur=function() return "—" end},
            {label=function() return _LS.crit_spell end, cap=function() return "—" end, cur=curSpellCrit},
        }
    elseif kind == "MELEE_2H" then
        return {
            {label=function() return _LS.hit_melee end, cap=function() return "9% (142 rtg) ".._LS.specials end, cur=curMeleeHit},
            {label=function() return _LS.expertise end, cap=function() return "6.5% ".._LS.dodge.." (26)" end, cur=curExpertise},
            {label=function() return _LS.crit end, cap=function() return "—" end, cur=curMeleeCrit},
        }
    elseif kind == "MELEE_DW" then
        return {
            {label=function() return _LS.hit_melee end, cap=function() return "9% ".._LS.specials.." / 28% ".._LS.auto_dw end, cur=curMeleeHit},
            {label=function() return _LS.expertise end, cap=function() return "6.5% ".._LS.dodge.." (26)" end, cur=curExpertise},
            {label=function() return _LS.crit end, cap=function() return "—" end, cur=curMeleeCrit},
        }
    elseif kind == "HUNTER" then
        return {
            {label=function() return _LS.hit_ranged end, cap=function() return "9% (142 rtg)" end, cur=curRangedHit},
            {label=function() return _LS.crit end, cap=function() return "—" end, cur=curRangedCrit},
        }
    elseif kind == "TANK_BLOCK" then
        return {
            {label=function() return _LS.defense end, cap=function() return "490 ".._LS.anticrit end, cur=curDefense},
            {label=function() return _LS.avoidance end, cap=function() return "102.4% ".._LS.anticrush end, cur=curAvoidance},
            {label=function() return _LS.hit_melee end, cap=function() return "9% (142 rtg)" end, cur=curMeleeHit},
            {label=function() return _LS.expertise end, cap=function() return "6.5% ".._LS.dodge end, cur=curExpertise},
        }
    elseif kind == "TANK_DRUID" then
        return {
            {label=function() return _LS.defense end, cap=function() return "415 ".._LS.resi.." ("..(_LS.anticrit)..")" end, cur=curDefense},
            {label=function() return _LS.hit_melee end, cap=function() return "9% (142 rtg)" end, cur=curMeleeHit},
            {label=function() return _LS.expertise end, cap=function() return "6.5% ".._LS.dodge end, cur=curExpertise},
        }
    end
    return {}
end

local STATS_CAPS = {
    Druid   = { ["Balance"]="CASTER_DPS", ["Feral DPS"]="MELEE_DW", ["Feral Tank"]="TANK_DRUID", ["Restoration"]="HEALER" },
    Hunter  = { ["Beast Mastery"]="HUNTER", ["Marksmanship"]="HUNTER", ["Survival"]="HUNTER" },
    Mage    = { ["Arcane"]="CASTER_DPS", ["Fire"]="CASTER_DPS", ["Frost"]="CASTER_DPS" },
    Paladin = { ["Holy"]="HEALER", ["Protection"]="TANK_BLOCK", ["Retribution"]="MELEE_2H" },
    Priest  = { ["Discipline"]="HEALER", ["Holy"]="HEALER", ["Shadow"]="CASTER_DPS" },
    Rogue   = { ["Assassination"]="MELEE_DW", ["Combat"]="MELEE_DW", ["Subtlety"]="MELEE_DW" },
    Shaman  = { ["Elemental"]="CASTER_DPS", ["Enhancement"]="MELEE_DW", ["Restoration"]="HEALER" },
    Warlock = { ["Affliction"]="CASTER_DPS", ["Demonology"]="CASTER_DPS", ["Destruction"]="CASTER_DPS" },
    Warrior = { ["Arms"]="MELEE_2H", ["Fury"]="MELEE_DW", ["Protection"]="TANK_BLOCK" },
}

-- Panneau attaché au côté droit de la Bislist
local function buildStatsPanel(parentFrame)
    local p = CreateFrame("Frame", "BisTooltipNGStatsPanel", parentFrame, "BackdropTemplate")
    p:SetSize(250, 200)
    -- Ancré à droite de la liste : suit la fenêtre quand on la déplace
    p:SetPoint("TOPLEFT", parentFrame, "TOPRIGHT", 2, 0)
    p:SetBackdrop({
        bgFile="Interface\\Buttons\\WHITE8x8",
        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        tile=false, tileEdge=true, edgeSize=16,
        insets={top=4,left=4,bottom=4,right=4},
    })
    p:SetBackdropColor(0.05,0.05,0.10,0.95)
    p:SetBackdropBorderColor(1,0.84,0,0.8)
    p:Hide()

    p.title = p:CreateFontString(nil,"OVERLAY","GameFontNormal")
    p.title:SetPoint("TOP",0,-10)
    p.title:SetTextColor(1,0.84,0)

    p.lines = {}

    p.refresh = function(cn, sn)
        InitStatsLocale()
        p.title:SetText(_LS.title.." — "..BisTooltipNG:SpecName(sn))
        for _,l in ipairs(p.lines) do l.h:Hide(); l.c:Hide(); l.v:Hide() end
        local kind = (STATS_CAPS[cn] or {})[sn]
        local caps = kind and capLines(kind) or nil
        local y = 32
        if not caps or #caps == 0 then
            if not p.noData then
                p.noData = p:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                p.noData:SetPoint("TOPLEFT",12,-32)
            end
            p.noData:SetText("|cffff8800—|r")
            p.noData:Show()
            p:SetHeight(70)
            return
        end
        if p.noData then p.noData:Hide() end
        for i,entry in ipairs(caps) do
            local l = p.lines[i]
            if not l then
                l = {}
                l.h = p:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                l.c = p:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                l.v = p:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                p.lines[i] = l
            end
            l.h:ClearAllPoints(); l.h:SetPoint("TOPLEFT",12,-y)
            l.h:SetTextColor(1,0.84,0)
            l.h:SetText(entry.label())
            y = y + 14
            l.c:ClearAllPoints(); l.c:SetPoint("TOPLEFT",18,-y)
            l.c:SetTextColor(0.7,0.7,0.7)
            l.c:SetText(_LS.cap.." : "..entry.cap())
            y = y + 13
            l.v:ClearAllPoints(); l.v:SetPoint("TOPLEFT",18,-y)
            l.v:SetTextColor(0.4,1,0.4)
            l.v:SetText(_LS.current.." : "..(entry.cur() or "?"))
            y = y + 18
            l.h:Show(); l.c:Show(); l.v:Show()
        end
        p:SetHeight(y + 12)
    end

    return p
end


-- ── Fenêtre (créée une seule fois) ────────────────────────────────────────────
local ui = {}  -- widgets dont le texte dépend de la langue

local function firstSpec(cn)
    if not cn or not BisTooltipData or not BisTooltipData[cn] then return nil end
    local specs = {}
    for sn in pairs(BisTooltipData[cn]) do table.insert(specs, sn) end
    table.sort(specs)
    return specs[1]
end

-- Affichage des dropdowns selon la sélection courante
local function syncDropDowns()
    ui.classDD.setName(sel.cn and BisTooltipNG:ClassName(sel.cn) or "")
    ui.classDD.setIcon(sel.cn and BisTooltipNG:GetClassIcon(sel.cn))
    ui.specDD.setName(sel.sn and BisTooltipNG:SpecName(sel.sn) or "")
    ui.specDD.setIcon(sel.cn and sel.sn and BisTooltipNG:GetSpecIcon(sel.cn, sel.sn))
    ui.phaseDD.setName(sel.ph or "")
end

local function setSelection(cn, sn, ph)
    sel.cn, sel.sn, sel.ph = cn, sn, ph or sel.ph
    syncDropDowns()
    renderList()
end

-- Textes dépendant de la langue
local function applyLocale()
    ui.langBtn:SetText(L("lang_button"))
    ui.classLbl:SetText("|cffffff88"..L("class").."|r")
    ui.specLbl:SetText("|cffffff88"..L("spec").."|r")
    ui.phaseLbl:SetText("|cffffff88"..L("phase").."|r")
    ui.consumeBtn:SetText(L("consumables"))
    ui.talentsBtn:SetText(L("bis_talents"))
    ui.statsBtn:SetText(L("stats_cap"))
    ui.rotBtn:SetText(L("rotation"))
    ui.slotHdr:SetText("|cffffff00"..L("slot").."|r")
    scaleLbl:SetText(L("scale"))
end

-- 2.4.3 : UIDropDownMenuTemplate exige un frame nommé, et
-- UIDropDownMenu_SetWidth/SetText prennent (valeur, frame)
local function mkDD(name,x,w)
    local dd=CreateFrame("Frame",name,mainFrame,"UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT",mainFrame,"TOPLEFT",x,-42)
    UIDropDownMenu_SetWidth(w,dd)
    local fs=dd:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    fs:SetPoint("BOTTOMLEFT",dd,"TOPLEFT",20,2)
    -- 2.4.3 : une icône inline (|T) dans le texte du dropdown (10 px de haut)
    -- est rendue minuscule et décalée. L'icône est donc une vraie texture
    -- posée juste à gauche du texte (justifié à droite dans le template).
    local ddText=_G[name.."Text"]
    local ddIcon=dd:CreateTexture(nil,"OVERLAY")
    ddIcon:SetWidth(16); ddIcon:SetHeight(16)
    ddIcon:Hide()
    local function refreshDD()
        UIDropDownMenu_SetText(dd.currentName, dd)
        if dd.currentIcon then
            ddIcon:SetTexture(dd.currentIcon)
            ddIcon:ClearAllPoints()
            ddIcon:SetPoint("RIGHT",ddText,"RIGHT",-(ddText:GetStringWidth()+4),0)
            ddIcon:Show()
        else
            ddIcon:Hide()
        end
    end
    dd.currentName = ""
    dd.setIcon=function(iconPath) dd.currentIcon = iconPath; refreshDD() end
    dd.setName=function(n) dd.currentName = n or ""; refreshDD() end
    return dd, fs
end

local function mkBtn(anchorTo, point, relPoint, x, y)
    local b=CreateFrame("Button",nil,mainFrame,"UIPanelButtonTemplate")
    b:SetSize(102,22)
    b:SetPoint(point,anchorTo,relPoint,x,y)
    return b
end

local function buildFrame()
    -- Fermeture par Échap via UISpecialFrames (2.4.3 : pas de clavier propagé)
    mainFrame=Compat.CreateBasicFrame("BisTooltipNGFrame",UIParent)
    mainFrame:SetSize(FW,FH)
    mainFrame:SetFrameStrata("HIGH")
    mainFrame:SetScale(BisTooltipNG.db.char.bislist_scale or 1)
    BisTooltipNG:MakeMovable(mainFrame, "bislist")
    BisTooltipNG:RestoreFramePos("bislist", mainFrame)
    mainFrame.TitleText:SetText(L("addon_title"))
    mainFrame.CloseButton:SetScript("OnClick",function() mainFrame:Hide() end)

    createScaleBar(mainFrame)

    -- Bascule de langue EN/RU
    ui.langBtn=CreateFrame("Button",nil,mainFrame,"UIPanelButtonTemplate")
    ui.langBtn:SetSize(34,18)
    ui.langBtn:SetPoint("TOPLEFT",mainFrame,"TOPLEFT",8,-6)
    ui.langBtn:SetScript("OnClick",function()
        BisTooltipNG:SetLanguage(BisTooltipNG:GetLanguage()=="ruRU" and "enUS" or "ruRU")
    end)
    ui.langBtn:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:AddLine(L("lang_tip")); GameTooltip:Show()
    end)
    ui.langBtn:SetScript("OnLeave",function() GameTooltip:Hide() end)

    ui.classDD, ui.classLbl = mkDD("BisTooltipNGClassDropDown",6,115)
    ui.specDD,  ui.specLbl  = mkDD("BisTooltipNGSpecDropDown",150,145)
    ui.phaseDD, ui.phaseLbl = mkDD("BisTooltipNGPhaseDropDown",314,75)

    -- boutons sur une ligne sous les menus déroulants
    ui.consumeBtn=mkBtn(mainFrame,"TOPLEFT","TOPLEFT",14,-80)
    ui.consumeBtn:SetScript("OnClick",function()
        BisTooltipNG:OpenConsumeFrameForSpec(sel.cn, sel.sn)
    end)
    ui.talentsBtn=mkBtn(ui.consumeBtn,"LEFT","RIGHT",4,0)
    ui.talentsBtn:SetScript("OnClick",function()
        BisTooltipNG:OpenBisTalentFrameForSpec(sel.cn, sel.sn)
    end)
    ui.statsBtn=mkBtn(ui.talentsBtn,"LEFT","RIGHT",4,0)
    ui.statsBtn:SetScript("OnClick",function()
        if not mainFrame.statsPanel then
            mainFrame.statsPanel = buildStatsPanel(mainFrame)
        end
        local p = mainFrame.statsPanel
        if p:IsShown() then p:Hide()
        else p.refresh(sel.cn, sel.sn); p:Show() end
    end)
    ui.rotBtn=mkBtn(ui.statsBtn,"LEFT","RIGHT",4,0)
    ui.rotBtn:SetScript("OnClick",function()
        BisTooltipNG:OpenRotationFrameForSpec(sel.cn, sel.sn)
    end)

    -- En-têtes de colonnes
    local hdr=CreateFrame("Frame",nil,mainFrame)
    hdr:SetPoint("TOPLEFT",mainFrame,"TOPLEFT",10,-112); hdr:SetSize(FW-20,18)
    local function hLbl(x,w,font)
        local fs=hdr:CreateFontString(nil,"OVERLAY",font or "GameFontNormalSmall")
        fs:SetPoint("TOPLEFT",hdr,"TOPLEFT",x,0); fs:SetWidth(w)
        return fs
    end
    ui.slotHdr=hLbl(4,SLOT_COL-4)
    for i=1,6 do
        local t=TIERS[i]
        hLbl(X_ICONS+(i-1)*(ICON+GAP),ICON+GAP,"GameFontNormalLarge"):SetText("|cff"..t.hex..t.letter.."|r")
    end
    local ln=hdr:CreateTexture(nil,"ARTWORK"); ln:SetColorTexture(0.45,0.45,0.45,1); ln:SetHeight(1)
    ln:SetPoint("BOTTOMLEFT",hdr,"BOTTOMLEFT"); ln:SetPoint("BOTTOMRIGHT",hdr,"BOTTOMRIGHT")

    -- UIPanelScrollFrameTemplate (2.4.3) retrouve sa barre via son nom
    local sf=CreateFrame("ScrollFrame","BisTooltipNGFrameScroll",mainFrame,"UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT",hdr,"BOTTOMLEFT",0,-2)
    -- bas relevé : place pour le curseur "Scale"
    sf:SetPoint("BOTTOMRIGHT",mainFrame,"BOTTOMRIGHT",-28,34)
    scrollChild=CreateFrame("Frame",nil,sf)
    scrollChild:SetSize(FW-40,1000); sf:SetScrollChild(scrollChild)
    noDataFS=scrollChild:CreateFontString(nil,"OVERLAY","GameFontNormal")
    noDataFS:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",10,-10)

    UIDropDownMenu_Initialize(ui.phaseDD,function()
        for _,ph in ipairs(BisTooltipNG.PHASES) do
            local info=UIDropDownMenu_CreateInfo()
            info.text=ph; info.value=ph; info.checked=(ph==sel.ph)
            info.func=function() setSelection(sel.cn, sel.sn, ph) end
            UIDropDownMenu_AddButton(info)
        end
    end)
    UIDropDownMenu_Initialize(ui.specDD,function()
        local cn=sel.cn
        if not cn or not BisTooltipData or not BisTooltipData[cn] then return end
        local specs={}; for sn in pairs(BisTooltipData[cn]) do table.insert(specs,sn) end
        table.sort(specs)
        for _,sn in ipairs(specs) do
            local info=UIDropDownMenu_CreateInfo()
            -- 2.4.3 : icône native de l'entrée (16 px, à droite) au lieu de |T
            info.text=BisTooltipNG:SpecName(sn); info.icon=BisTooltipNG:GetSpecIcon(cn,sn)
            info.value=sn; info.checked=(sn==sel.sn)
            info.func=function()
                sessionClass, sessionSpec = cn, sn  -- choix manuel
                setSelection(cn, sn)
            end
            UIDropDownMenu_AddButton(info)
        end
    end)
    UIDropDownMenu_Initialize(ui.classDD,function()
        if not BisTooltipData then return end
        local classes={}; for cn in pairs(BisTooltipData) do table.insert(classes,cn) end
        table.sort(classes)
        for _,cn in ipairs(classes) do
            local cc=BisTooltipNG.CLASS_COLORS[cn] or {r=1,g=1,b=1}
            local hex=string.format("|cff%02x%02x%02x",cc.r*255,cc.g*255,cc.b*255)
            local info=UIDropDownMenu_CreateInfo()
            info.text=hex..BisTooltipNG:ClassName(cn).."|r"; info.icon=BisTooltipNG:GetClassIcon(cn)
            info.value=cn; info.checked=(cn==sel.cn)
            info.func=function()
                local sn=firstSpec(cn)
                sessionClass, sessionSpec = cn, sn  -- choix manuel
                setSelection(cn, sn)
            end
            UIDropDownMenu_AddButton(info)
        end
    end)

    applyLocale()
end

local function ensureFrame()
    if mainFrame then return end
    buildFrame()
    -- Première ouverture : choix de la session, sinon la spec réelle du joueur
    local cn, sn = sessionClass, sessionSpec
    if not cn then cn, sn = BisTooltipNG:DetectPlayerSpec() end
    if cn and not sn then sn = firstSpec(cn) end
    setSelection(cn, sn, BisTooltipNG.db.char.bislist_phase or "T6")
end

function BisTooltipNG:ToggleBislist()
    if mainFrame and mainFrame:IsShown() then mainFrame:Hide(); return end
    ensureFrame()
    mainFrame:Show()
end

-- Re-render (utilisé pour retirer les bordures bleues après inspection)
function BisTooltipNG:RefreshBislist()
    if mainFrame then refreshBorders() end
end

-- Ouvre la Bislist pré-filtrée sur une classe/spec (utilisé par l'inspection)
function BisTooltipNG:OpenBislistForSpec(cn, sn)
    if not cn or not BisTooltipData or not BisTooltipData[cn] then return end
    -- Valider la spec, sinon prendre la première de la classe
    if not sn or not BisTooltipData[cn][sn] then sn = firstSpec(cn) end
    ensureFrame()
    setSelection(cn, sn)
    mainFrame:Show()
end

-- Langue changée : textes statiques, dropdowns, lignes et panneau de caps
BisTooltipNG:OnLanguageChanged(function()
    if not mainFrame then return end
    mainFrame.TitleText:SetText(L("addon_title"))
    applyLocale()
    syncDropDowns()
    renderList()
end)

function BisTooltipNG:initBislist() end
