-- BisTooltipNG — TooltipRU.lua
-- Russian item tooltips on the English (enGB) client. The client renders the
-- tooltip in English; when the addon language is Russian every line is
-- replaced in place using TooltipData_ruRU.lua:
--   * exact strings: item/set/enchant/gem names, subclasses, fixed labels;
--   * "Equip: / Use: / Chance on hit:" lines: the item's spell description
--     template (English pattern -> Russian text, numbers carried over);
--   * GlobalStrings formats: "+20 Stamina", "Durability 100 / 100", ...
-- Lines that match nothing (e.g. added by other addons) stay as they are.

-- Durations rendered by the English client ("10 sec", "2 hrs"); the Russian
-- templates carry their own punctuation, so no trailing dot here.
local RU_UNITS = {
    {"(%d) secs?", "%1 сек"}, {"(%d) mins?", "%1 мин"}, {"(%d) hours?", "%1 ч"}, {"(%d) hrs?", "%1 ч"},
    {"(%d) to (%d)", "%1-%2"},
}

local function units(v)
    for _, u in ipairs(RU_UNITS) do v = v:gsub(u[1], u[2]) end
    return v
end

-- Russian plural escape "|4form1:form2:form3;" after a number
local function ruPlural(n, forms)
    local f = {}
    for x in (forms .. ":"):gmatch("([^:]*):") do f[#f + 1] = x end
    n = tonumber(n) or 0
    local m10, m100 = n % 10, n % 100
    if m10 == 1 and m100 ~= 11 then return f[1] or "" end
    if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return f[2] or f[1] or "" end
    return f[3] or f[2] or f[1] or ""
end

local function plurals(s)
    return (s:gsub("(%d+)(%s*)|4([^;]*);", function(n, sp, forms) return n .. sp .. ruPlural(n, forms) end))
end

local triggers  -- {en prefix, ru prefix}, built on first use

local function getTriggers(names)
    if triggers then return triggers end
    triggers = {}
    for _, key in ipairs({"ITEM_SPELL_TRIGGER_ONEQUIP", "ITEM_SPELL_TRIGGER_ONUSE", "ITEM_SPELL_TRIGGER_ONPROC"}) do
        local en = _G[key]
        if en and names[en] then table.insert(triggers, {en, names[en]}) end
    end
    return triggers
end

-- Spell description (any item effect) -> Russian. Templates are indexed by
-- their first literal words: try two words, one word, then those starting
-- with a number token.
local function fill(t, res)
    return (t:gsub("{(%d+)}", function(i) return units(res[tonumber(i)] or "") end))
end

local function trSpell(RT, text)
    local exact = RT.names[text]
    if exact then return exact end
    local lower = text:lower()
    local w1, w2 = lower:match("^(%S+) (%S+)")
    w1 = w1 or lower:match("^(%S+)")
    local keys = { w1 and w2 and (w1 .. " " .. w2), w1, "" }
    for k = 1, 3 do
        local bucket = keys[k] and RT.spellIndex[keys[k]]
        if bucket then
            for _, t in ipairs(bucket) do
                local res = {text:match(t[1])}
                if res[1] ~= nil then return fill(t[2], res) end
            end
        end
    end
    return nil
end

local trLine, trFormat

-- Captured %s values: names, spell descriptions, comma lists
local function trInner(RT, v)
    local r = RT.names[v] or trSpell(RT, v)
    if r then return r end
    if v:find(", ") then
        local parts, ok = {}, true
        for p in v:gmatch("[^,]+") do
            p = p:gsub("^ +", "")
            local t = RT.names[p]
            if not t then ok = false; break end
            table.insert(parts, t)
        end
        if ok then return table.concat(parts, ", ") end
    end
    return v
end

-- Lines that other tooltip addons commonly add (item level, sell price, ...)
local EXTRA = {
    {"^Item Level (%d+)$", "Уровень предмета %1"},
    {"^iLvl:? ?(%d+)$", "Уровень предмета %1"},
    {"^Count (%d+)$", "Количество %1"},
    {"^Sale Price:?$", "Цена продажи:"},
    {"^Sell Price:?$", "Цена продажи:"},
    {"^Vendor$", "Торговец"},
}

-- GlobalStrings tooltip formats ("+20 Stamina", "Improves hit rating by 10.")
trFormat = function(RT, text)
    for _, e in ipairs(EXTRA) do
        if text:match(e[1]) then return (text:gsub(e[1], e[2])) end
    end
    for _, f in ipairs(RT.formats) do
        local res = {text:match(f[1])}
        if res[1] ~= nil then
            local kinds = f[3]
            return plurals((f[2]:gsub("{(%d+)}", function(i)
                i = tonumber(i)
                local v = res[i] or ""
                if kinds:sub(i, i) == "s" then v = trInner(RT, v) end
                return v
            end)))
        end
    end
    return nil
end

trLine = function(RT, text, isName)
    if not text or text == "" then return nil end
    local r = RT.names[text]
    if r then return r end
    -- set pieces are indented
    local indent, body = text:match("^( +)(.+)$")
    if indent then
        r = RT.names[body]
        if r then return indent .. r end
    end
    for _, tg in ipairs(getTriggers(RT.names)) do
        local en = tg[1] .. " "
        if text:sub(1, #en) == en then
            local rest = text:sub(#en + 1)
            -- spell description, or an item stat format: the client builds
            -- "Equip: " .. ITEM_MOD_HIT_RATING ("Improves hit rating by %d.")
            r = trSpell(RT, rest) or trFormat(RT, rest)
            if r then return tg[2] .. " " .. r end
            break
        end
    end
    -- "Netherblade (2/5)" (set name; pure format, not in GlobalStrings data)
    local setName, have, total = text:match("^(.-) %((%d+)/(%d+)%)$")
    if setName and RT.names[setName] then
        return RT.names[setName] .. " (" .. have .. "/" .. total .. ")"
    end
    -- "Speed 2.60"
    local speed = text:match("^" .. (SPEED or "Speed") .. " ([%d%.]+)$")
    if speed and RT.names[SPEED or "Speed"] then
        return RT.names[SPEED or "Speed"] .. " " .. speed
    end
    r = trFormat(RT, text)
    if r then return r end
    -- item name with a random suffix: "<base> of <suffix>"
    if isName then
        for en, ru in pairs(RT.suffixes) do
            local base = text:match("^(.-) " .. en:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1") .. "$")
            if base and RT.names[base] then return RT.names[base] .. " " .. ru end
        end
    end
    return nil
end

-- Translates every line of `tooltip` showing item `itemId`.
function BisTooltipNG:TranslateItemTooltip(tooltip, itemId)
    local RT = BisTooltipNG_RUTip
    if not RT or self:GetLanguage() ~= "ruRU" then return end
    local name = tooltip:GetName()
    for i = 1, tooltip:NumLines() do
        for _, side in ipairs({"TextLeft", "TextRight"}) do
            local fs = _G[name .. side .. i]
            if fs and fs:IsShown() then
                local t = fs:GetText()
                local r = trLine(RT, t, i == 1 and side == "TextLeft")
                if r then fs:SetText(r) end
            end
        end
    end
end

-- Exposed for tests (lua5.1 harness)
BisTooltipNG._TrTooltipLine = function(text, itemId)
    local RT = BisTooltipNG_RUTip
    return trLine(RT, text, true)
end
