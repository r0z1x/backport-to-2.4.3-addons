-- BisTooltipNG — Core.lua
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

BisTooltipNG = LibStub("AceAddon-3.0"):NewAddon("BiS-Tooltip-NG","AceConsole-3.0")
BisTooltipNG.VERSION = "2.0.0"
BisTooltipNG.PHASES  = {"PR","T4","T5","T6","ZA","SWP"}

-- Token → items depuis AtlasLoot TBC (Token.lua)
BisTooltipNG.TOKEN_TO_ITEMS = {
    [29753] = {29012, 29019, 29050, 29056, 29087, 29091, 29096},
    [29754] = {29071, 29066, 29062, 29045, 29038, 29033, 29029},
    [29755] = {29082, 29077, 28964},
    [29756] = {29085, 29080, 28968},
    [29757] = {29065, 29067, 29072, 29048, 29032, 29034, 29039},
    [29758] = {29017, 29020, 29055, 29057, 29090, 29092, 29097},
    [29759] = {29081, 29076, 28963},
    [29760] = {29061, 29068, 29073, 29044, 29028, 29035, 29040},
    [29761] = {29011, 29021, 29049, 29058, 29086, 29093, 29098},
    [29762] = {29084, 29079, 28967},
    [29763] = {29064, 29070, 29075, 29047, 29037, 29031, 29043},
    [29764] = {29016, 29023, 29054, 29060, 29100, 29095, 29089},
    [29765] = {29083, 29078, 28966},
    [29766] = {29074, 29063, 29069, 29046, 29030, 29036, 29042},
    [29767] = {29022, 29015, 29059, 29053, 29094, 29099, 29088},
    [30236] = {30123, 30129, 30134, 30144, 30164, 30169, 30185},
    [30237] = {30113, 30118, 30150, 30159, 30216, 30222, 30231},
    [30238] = {30139, 30196, 30214},
    [30239] = {30130, 30135, 30124, 30145, 30189, 30165, 30170},
    [30240] = {30114, 30119, 30160, 30151, 30223, 30217, 30232},
    [30241] = {30140, 30205, 30211},
    [30242] = {30125, 30136, 30131, 30146, 30166, 30171, 30190},
    [30243] = {30120, 30115, 30161, 30152, 30228, 30219, 30233},
    [30244] = {30141, 30206, 30212},
    [30245] = {30132, 30137, 30126, 30148, 30172, 30167, 30192},
    [30246] = {30121, 30116, 30153, 30162, 30229, 30220, 30234},
    [30247] = {30142, 30207, 30213},
    [30248] = {30127, 30133, 30138, 30149, 30168, 30173, 30194},
    [30249] = {30117, 30122, 30154, 30163, 30221, 30230, 30235},
    [30250] = {30143, 30210, 30215},
    [31089] = {30990, 30991, 30992, 31065, 31066, 31052},
    [31090] = {31028, 31057, 31041, 31042, 31043},
    [31091] = {30975, 30976, 31004, 31016, 31017, 31018},
    [31092] = {30982, 30983, 30985, 31060, 31061, 31050},
    [31093] = {31026, 31055, 31032, 31034, 31035},
    [31094] = {30969, 30970, 31001, 31007, 31008, 31011},
    [31095] = {30972, 30974, 31003, 31012, 31014, 31015},
    [31096] = {31027, 31056, 31037, 31040, 31039},
    [31097] = {30987, 30988, 30989, 31063, 31064, 31051},
    [31098] = {30993, 30994, 30995, 31067, 31068, 31053},
    [31099] = {31029, 31058, 31044, 31045, 31046},
    [31100] = {30977, 30978, 31005, 31019, 31020, 31021},
    [31101] = {30996, 30997, 30998, 31069, 31070, 31054},
    [31102] = {31030, 31059, 31047, 31048, 31049},
    [31103] = {30979, 30980, 31006, 31022, 31023, 31024},
    [34848] = {34431, 34432, 34433, 34434, 34435, 34436},
    [34851] = {34441, 34442, 34443, 34437, 34438, 34439},
    [34852] = {34448, 34447, 34444, 34445, 34446},
    [34853] = {34485, 34487, 34488, 34527, 34528, 34541},
    [34854] = {34546, 34547, 34549, 34542, 34543, 34545},
    [34855] = {34558, 34557, 34554, 34555, 34556},
    [34856] = {34559, 34560, 34561, 34562, 34563, 34564},
    [34857] = {34568, 34569, 34570, 34565, 34566, 34567},
    [34858] = {34575, 34574, 34571, 34572, 34573},
    -- Quêtes TBC
    [32385] = {28791, 28790, 28793, 28792},  -- Magtheridon's Head
    [32405] = {30018, 30017, 30007, 30015},  -- Verdant Sphere (Kael'thas)
}

-- Récupérer les entrées BiS pour tous les items d'un token
function BisTooltipNG:GetEntriesForToken(tokenId)
    local items = self.TOKEN_TO_ITEMS and self.TOKEN_TO_ITEMS[tokenId]
    if not items then return {} end
    local results = {}
    for _,itemId in ipairs(items) do
        local entries = self:GetEntriesForItem(itemId)
        for _,e in ipairs(entries) do
            table.insert(results, e)
        end
    end
    -- Trier par classe puis spec
    local CLASS_ORDER = {"Druid","Hunter","Mage","Paladin","Priest","Rogue","Shaman","Warlock","Warrior"}
    local classIdx = {}
    for i,cn in ipairs(CLASS_ORDER) do classIdx[cn]=i end
    table.sort(results, function(a,b)
        local ca = classIdx[a.class_name] or 99
        local cb = classIdx[b.class_name] or 99
        if ca ~= cb then return ca < cb end
        return (a.spec_name or "") < (b.spec_name or "")
    end)
    return results
end



-- Mapping plan itemId -> item BiS itemId
BisTooltipNG.RECIPE_TO_ITEM = {
    [13517] = 13503,
    [21908] = 21846,
    [21909] = 21847,
    [21910] = 21848,
    [21912] = 21869,
    [21913] = 21871,
    [21914] = 21870,
    [21916] = 21873,
    [21917] = 21875,
    [21918] = 21874,
    [23596] = 23507,
    [23605] = 23517,
    [23606] = 23518,
    [23607] = 23519,
    [23611] = 23520,
    [23612] = 23521,
    [23613] = 23522,
    [23617] = 23527,
    [23621] = 23532,
    [23624] = 23535,
    [23625] = 23536,
    [23626] = 23537,
    [23627] = 23538,
    [23628] = 23539,
    [23629] = 23540,
    [23632] = 23543,
    [23633] = 23544,
    [23635] = 23554,
    [23636] = 23555,
    [23637] = 23556,
    [23802] = 23748,
    [24297] = 24250,
    [24299] = 24252,
    [24300] = 24253,
    [24301] = 24254,
    [24303] = 24256,
    [24305] = 24258,
    [24306] = 24259,
    [24308] = 24261,
    [24309] = 24262,
    [24311] = 24264,
    [24312] = 24266,
    [25732] = 25685,
    [25733] = 25686,
    [25734] = 25687,
    [25735] = 25689,
    [25736] = 25690,
    [25737] = 25691,
    [29213] = 25695,
    [29214] = 25697,
    [29215] = 25696,
    [29723] = 29502,
    [29726] = 29505,
    [29728] = 29507,
    [29729] = 29508,
    [30280] = 30038,
    [30281] = 30036,
    [30282] = 30037,
    [30283] = 30035,
    [30301] = 30042,
    [30302] = 30040,
    [30303] = 30046,
    [30304] = 30044,
    [30305] = 30041,
    [30306] = 30039,
    [30307] = 30045,
    [30308] = 30043,
    [30321] = 30034,
    [30322] = 30032,
    [30323] = 30033,
    [30324] = 30031,
    [32736] = 32568,
    [32737] = 32570,
    [32738] = 32571,
    [32744] = 32582,
    [32746] = 32580,
    [32747] = 32581,
    [32748] = 32574,
    [32749] = 32575,
    [32750] = 32577,
    [32751] = 32579,
    [32752] = 32584,
    [32753] = 32585,
    [32754] = 32586,
    [32755] = 32587,
    [33124] = 33122,
    [33174] = 33173,
    [35186] = 34847,
    [35187] = 35185,
    [35189] = 35181,
    [35190] = 35182,
    [35191] = 35183,
    [35192] = 35184,
    [35193] = 34355,
    [35194] = 34356,
    [35195] = 34354,
    [35196] = 34357,
    [35197] = 34353,
    [35204] = 34366,
    [35206] = 34364,
    [35207] = 34365,
    [35209] = 34378,
    [35211] = 34377,
    [35212] = 34372,
    [35213] = 34374,
    [35215] = 34376,
    [35216] = 34371,
    [35217] = 34373,
    [35218] = 34369,
    [35219] = 34375,
    [35300] = 29509,
    [35302] = 29503,
    [35303] = 29506,
    [35309] = 24255,
    [35754] = 35750,
}

BisTooltipNG.CLASS_COLORS = {
    ["Druid"]={r=1.00,g=0.49,b=0.04},["Hunter"]={r=0.67,g=0.83,b=0.45},
    ["Mage"]={r=0.41,g=0.80,b=0.94},["Paladin"]={r=0.96,g=0.55,b=0.73},
    ["Priest"]={r=1.00,g=1.00,b=1.00},["Rogue"]={r=1.00,g=0.96,b=0.41},
    ["Shaman"]={r=0.00,g=0.44,b=0.87},["Warlock"]={r=0.58,g=0.51,b=0.79},
    ["Warrior"]={r=0.78,g=0.61,b=0.43},
}

-- 2.4.3 has no texture file ids and no per-class icon files: class-themed
-- ability/item icons that ship with the TBC client stand in.
BisTooltipNG.CLASS_ICONS = {
    ["Druid"]="Interface\\Icons\\Ability_Druid_Maul",["Hunter"]="Interface\\Icons\\INV_Weapon_Bow_07",
    ["Mage"]="Interface\\Icons\\INV_Staff_13",["Paladin"]="Interface\\Icons\\INV_Hammer_01",
    ["Priest"]="Interface\\Icons\\INV_Staff_30",["Rogue"]="Interface\\Icons\\INV_ThrowingKnife_04",
    ["Shaman"]="Interface\\Icons\\Spell_Nature_BloodLust",["Warlock"]="Interface\\Icons\\Spell_Shadow_ShadowBolt",
    ["Warrior"]="Interface\\Icons\\INV_Sword_27",
}

BisTooltipNG.SPEC_ICON_MAP = {
    ["Feral DPS"]="Feral dps",["Feral Tank"]="Feral tank",
    ["Beast Mastery"]="Beast mastery",["Destruction Fire"]="Destruction fire",
}

BisTooltipNG.SPEC_ICONS = {
    ["Druid"]={["Balance"]="Interface\\Icons\\Spell_Nature_StarFall",["Feral dps"]="Interface\\Icons\\Ability_Druid_CatForm",["Feral tank"]="Interface\\Icons\\Ability_Racial_BearForm",["Restoration"]="Interface\\Icons\\Spell_Nature_HealingTouch"},
    ["Hunter"]={["Beast mastery"]="Interface\\Icons\\Ability_Hunter_BeastTaming",["Marksmanship"]="Interface\\Icons\\Ability_Marksmanship",["Survival"]="Interface\\Icons\\Ability_Hunter_SwiftStrike"},
    ["Mage"]={["Arcane"]="Interface\\Icons\\Spell_Holy_MagicalSentry",["Fire"]="Interface\\Icons\\Spell_Fire_FireBolt02",["Frost"]="Interface\\Icons\\Spell_Frost_FrostBolt02"},
    ["Paladin"]={["Holy"]="Interface\\Icons\\Spell_Holy_HolyBolt",["Protection"]="Interface\\Icons\\Spell_Holy_DevotionAura",["Retribution"]="Interface\\Icons\\Spell_Holy_AuraOfLight"},
    ["Priest"]={["Holy"]="Interface\\Icons\\Spell_Holy_GreaterHeal",["Shadow"]="Interface\\Icons\\Spell_Shadow_ShadowWordPain"},
    ["Rogue"]={["Assassination"]="Interface\\Icons\\Ability_Rogue_Eviscerate",["Combat"]="Interface\\Icons\\Ability_BackStab",["Subtlety"]="Interface\\Icons\\Ability_Stealth"},
    ["Shaman"]={["Elemental"]="Interface\\Icons\\Spell_Nature_Lightning",["Enhancement"]="Interface\\Icons\\Spell_Nature_LightningShield",["Restoration"]="Interface\\Icons\\Spell_Nature_MagicImmunity"},
    ["Warlock"]={["Affliction"]="Interface\\Icons\\Spell_Shadow_DeathCoil",["Demonology"]="Interface\\Icons\\Spell_Shadow_Metamorphosis",["Destruction"]="Interface\\Icons\\Spell_Shadow_RainOfFire",["Destruction fire"]="Interface\\Icons\\Spell_Fire_Fireball02"},
    ["Warrior"]={["Arms"]="Interface\\Icons\\Ability_Warrior_SavageBlow",["Fury"]="Interface\\Icons\\Ability_Warrior_InnerRage",["Protection"]="Interface\\Icons\\INV_Shield_06"},
}



function BisTooltipNG:GetSpecIcon(cn, sn)
    local specIcons = self.SPEC_ICONS[cn]
    if not specIcons then return nil end
    local mapped = self.SPEC_ICON_MAP[sn] or sn
    return specIcons[mapped] or specIcons[sn]
end


-- Mapping (classe, nom_arbre_talent) → spec_name dans nos données
BisTooltipNG.TALENT_TO_SPEC = {
    ["Druid"] = {["Balance"]="Balance",["Feral Combat"]="Feral DPS",["Restoration"]="Restoration"},
    ["Hunter"] = {["Beast Mastery"]="Beast Mastery",["Marksmanship"]="Marksmanship",["Survival"]="Survival"},
    ["Mage"] = {["Arcane"]="Arcane",["Fire"]="Fire",["Frost"]="Frost"},
    ["Paladin"] = {["Holy"]="Holy",["Protection"]="Protection",["Retribution"]="Retribution"},
    ["Priest"] = {["Discipline"]="Holy",["Holy"]="Holy",["Shadow"]="Shadow"},
    ["Rogue"] = {["Assassination"]="Assassination",["Combat"]="Combat",["Subtlety"]="Subtlety"},
    ["Shaman"] = {["Elemental"]="Elemental",["Enhancement"]="Enhancement",["Restoration"]="Restoration"},
    ["Warlock"] = {["Affliction"]="Affliction",["Demonology"]="Demonology",["Destruction"]="Destruction"},
    ["Warrior"] = {["Arms"]="Arms",["Fury"]="Fury",["Protection"]="Protection"},
}

-- Détecter la spec du joueur depuis ses talents
function BisTooltipNG:DetectPlayerSpec()
    local _, classEn = UnitClass("player")
    if not classEn then return nil, nil end
    local cn = classEn:sub(1,1):upper()..classEn:sub(2):lower()

    -- 2.4.3: GetTalentTabInfo(tab) returns name, icon, pointsSpent.
    local bestTab, bestPoints, totalPoints = 1, 0, 0
    local numTabs = GetNumTalentTabs() or 3
    for tab = 1, numTabs do
        local pts = BisTooltipNG_Compat.GetTalentTabPoints(tab, false)
        totalPoints = totalPoints + pts
        if pts > bestPoints then
            bestPoints = pts
            bestTab = tab
        end
    end

    -- Aucun point dépensé (perso bas niveau) : pas de spec fiable
    if totalPoints == 0 then return cn, nil end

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
    local tabSpecs = TAB_INDEX_TO_SPEC[cn]
    local sn = tabSpecs and tabSpecs[bestTab] or nil

    return cn, sn
end

function BisTooltipNG:GetClassIcon(cn)
    return self.CLASS_ICONS[cn]
end

-- Index itemId
BisTooltipNG._byItemId = nil

-- Slots à fusionner (finger1+2 → finger, trinket1+2 → trinket)
local SLOT_MERGE = {
    ["finger 1"]="finger",["finger 2"]="finger",
    ["trinket 1"]="trinket",["trinket 2"]="trinket",
}
-- Slots armes: afficher le slot dans le spec name "(weapon)" / "(off hand)"
local WEAPON_SLOTS = {["weapon"]=true,["off hand"]=true,["main hand"]=true}

function BisTooltipNG:BuildIndex()
    if self._byItemId then return end
    self._byItemId = {}
    if not BisTooltipData then return end
    for cn,specs in pairs(BisTooltipData) do
        for sn,phases in pairs(specs) do
            for ph,slots in pairs(phases) do
                local tempIndex = {}
                for _,slotEntry in ipairs(slots) do
                    local rawSlot = slotEntry.slot
                    local slotKey = SLOT_MERGE[rawSlot] or rawSlot
                    for _,item in ipairs(slotEntry.items or {}) do
                        local id=item.itemId
                        if id and id>0 then
                            -- Pour les armes, clé unique par slot pour ne pas fusionner weapon+offhand
                            local key = cn.."|"..sn.."|"..ph.."|"..id.."|"..slotKey
                            if not tempIndex[key] then
                                -- Fix bug 1 : spec_name reste INCHANGÉ (ex: "Holy")
                                -- pour que IsHighlighted() fonctionne sur les armes.
                                -- Le slot d'arme est stocké dans slot_display pour l'affichage.
                                local slotDisplay = nil
                                if WEAPON_SLOTS[rawSlot] then
                                    slotDisplay = rawSlot == "weapon" and "main hand" or rawSlot
                                end
                                tempIndex[key] = {
                                    class_name=cn, spec_name=sn, spec_key=sn, phase=ph,
                                    slot=slotKey, slot_display=slotDisplay, rank=item.rank,
                                    source=item.source or "",
                                    source_type=item.source_type or "",
                                    drop_chance=item.drop_chance or 0,
                                    enchant=item.enchant, gems=item.gems or {},
                                    itemId=id, item_name=item.name,
                                }
                            else
                                if item.rank < tempIndex[key].rank then
                                    tempIndex[key].rank = item.rank
                                    tempIndex[key].enchant = item.enchant
                                    tempIndex[key].gems = item.gems or {}
                                end
                            end
                        end
                    end
                end
                for _,entry in pairs(tempIndex) do
                    local id = entry.itemId
                    if not self._byItemId[id] then self._byItemId[id]={} end
                    table.insert(self._byItemId[id], entry)
                end
            end
        end
    end
end

function BisTooltipNG:GetEntriesForItem(itemId)
    self:BuildIndex()
    if not itemId or itemId==0 then return {} end
    return self._byItemId[itemId] or {}
end

local function addMapIcon()
    local LDB=LibStub("LibDataBroker-1.1",true)
    local LDBIcon=LDB and LibStub("LibDBIcon-1.0",true)
    if not LDB or not LDBIcon then return end
    local obj=LDB:NewDataObject("BisTooltipNG",{
        type="launcher",text="TBC Best In Slot Tooltip",
        icon="Interface\\Icons\\INV_Misc_Book_11",
        OnClick=function(_,btn)
            if btn=="LeftButton" then BisTooltipNG:ToggleBislist()
            else AceConfigDialog:Open("BiS-Tooltip-NG") end
        end,
        OnTooltipShow=function(tt)
            tt:AddLine("|cffffd700TBC Best In Slot Tooltip|r")
            tt:AddLine(BisTooltipNG:L("mm_left"))
            tt:AddLine(BisTooltipNG:L("mm_right"))
        end,
    })
    LDBIcon:Register("BisTooltipNG",obj,BisTooltipNG.db.global)
end


-- Rangs Top 1..6 = lettres de tier du serveur (GearScoreMgr, couleurs tiermaker)
BisTooltipNG.TIERS = {
    {letter="S", hex="ff7f7f", r=1.000, g=0.498, b=0.498},
    {letter="A", hex="ffbf7f", r=1.000, g=0.749, b=0.498},
    {letter="B", hex="ffc890", r=1.000, g=0.784, b=0.565},
    {letter="C", hex="ffffa0", r=1.000, g=1.000, b=0.627},
    {letter="D", hex="bfff7f", r=0.749, g=1.000, b=0.498},
    {letter="E", hex="7fbfff", r=0.498, g=0.749, b=1.000},
}

-- ── Positions des fenêtres (par personnage) ─────────────────────────────────
function BisTooltipNG:SaveFramePos(key, f)
    local point, _, relPoint, x, y = f:GetPoint(1)
    if not point then return end
    self.db.char.positions = self.db.char.positions or {}
    self.db.char.positions[key] = {point, relPoint, x, y}
end

-- Pose la fenêtre à sa position mémorisée ; sinon au centre. true si restaurée.
function BisTooltipNG:RestoreFramePos(key, f)
    local pos = self.db.char.positions and self.db.char.positions[key]
    f:ClearAllPoints()
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        return true
    end
    f:SetPoint("CENTER")
    return false
end

-- Fenêtre déplaçable dont la position est mémorisée sous `key`.
function BisTooltipNG:MakeMovable(f, key)
    f:SetMovable(true); f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        BisTooltipNG:SaveFramePos(key, self)
    end)
end

-- ── Objets possédés : sacs (direct) et banque (dernière visite) ─────────────
-- La banque n'est lisible que pendant qu'elle est ouverte : son contenu est
-- relevé à chaque visite et mémorisé par personnage.
local BANK_CONTAINERS = {-1, 5, 6, 7, 8, 9, 10, 11}

local function scanContainers(list, into)
    for _, bag in ipairs(list) do
        for slot = 1, (GetContainerNumSlots(bag) or 0) do
            local link = GetContainerItemLink(bag, slot)
            local id = link and tonumber(link:match("item:(%d+)"))
            if id then into[id] = true end
        end
    end
end

local bagItems = {}
local bankOpen = false

local function rescanBags()
    for k in pairs(bagItems) do bagItems[k] = nil end
    scanContainers({0, 1, 2, 3, 4}, bagItems)
end

local function rescanBank()
    local items = {}
    scanContainers(BANK_CONTAINERS, items)
    BisTooltipNG.db.char.bankItems = items
end

-- "equipped", "bags", "bank" ou nil
function BisTooltipNG:GetOwnedState(itemId)
    for slot = 1, 19 do
        if BisTooltipNG_Compat.GetInventoryItemID("player", slot) == itemId then return "equipped" end
    end
    if bagItems[itemId] then return "bags" end
    local bank = self.db and self.db.char.bankItems
    if bank and bank[itemId] then return "bank" end
    return nil
end

local ownFrame = CreateFrame("Frame")
ownFrame:RegisterEvent("PLAYER_LOGIN")
ownFrame:RegisterEvent("BAG_UPDATE")
ownFrame:RegisterEvent("BANKFRAME_OPENED")
ownFrame:RegisterEvent("BANKFRAME_CLOSED")
ownFrame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
ownFrame:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        rescanBank()
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = false
    elseif bankOpen and BisTooltipNG.db then
        rescanBank()
    end
    rescanBags()
    if BisTooltipNG.OnInventoryChanged then BisTooltipNG:OnInventoryChanged() end
end)

function BisTooltipNG:OnInitialize()
    -- Commandes en premier : une erreur plus loin ne doit pas les faire disparaître
    self:RegisterChatCommand("bisng",function() self:ToggleBislist() end)
    self:RegisterChatCommand("bis",function() self:ToggleBislist() end)
    self:initConfig()
    addMapIcon()
    self:initTooltip()
    self:initBislist()
end
