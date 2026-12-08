local E, L, V, P, G = unpack(ElvUI)
local mod = E:GetModule("NamePlates")
local LSM = E.LSM

-- Enemy cooldowns on nameplates (the job Icicle did on its own). A cooldown is started by the
-- combat log and kept by the caster's name, since a 2.4.3 nameplate has no GUID; every plate with
-- that name shows it. The client cannot see talents or glyph-free cooldown reductions, so the
-- times are the base ones from the table below.

local pairs, ipairs, next, type = pairs, ipairs, next, type
local ceil = math.ceil
local band = bit.band
local tinsert, tsort, wipe = table.insert, table.sort, table.wipe
local strmatch = string.match

local CreateFrame = CreateFrame
local GetSpellInfo = GetSpellInfo
local GetTime = GetTime
local IsInInstance = IsInInstance

local REACTION_HOSTILE = 0x00000040
local CONTROL_PLAYER = 0x00000100 -- players and their pets

-- spell ID -> cooldown in seconds (the Icicle list). Every rank of a spell shares its name, so
-- a spell is matched by name and one ID per spell is enough; the extra IDs only cover a name the
-- client fails to resolve.
local SPELLS = {
	-- Racials
	[26297] = 180,	-- Berserking
	[20594] = 180,	-- Stoneform
	[20589] = 105,	-- Escape Artist
	[7744] = 120,	-- Will of the Forsaken
	[25046] = 120,	-- Arcane Torrent
	[20549] = 120,	-- War Stomp
	-- Warlock pet
	[19647] = 24,	-- Spell Lock
	-- Druid
	[22812] = 60,	-- Barkskin
	[17116] = 180,	-- Nature's Swiftness
	[16979] = 14,	-- Feral Charge
	[22570] = 10,	-- Maim
	[18562] = 15,	-- Swiftmend
	[8983] = 60,	-- Bash
	[27009] = 60,	-- Nature's Grasp
	[29166] = 360,	-- Innervate
	-- Hunter
	[27068] = 120,	-- Wyvern Sting
	[3045] = 180,	-- Rapid Fire
	[19263] = 300,	-- Deterrence
	[19503] = 30,	-- Scatter Shot
	[23989] = 300,	-- Readiness
	[34490] = 20,	-- Silencing Shot
	[19574] = 180,	-- Bestial Wrath
	-- Mage
	[2139] = 24,	-- Counterspell
	[11958] = 384,	-- Cold Snap
	[45438] = 300,	-- Ice Block
	[12042] = 180,	-- Arcane Power
	[12472] = 144,	-- Icy Veins
	[12043] = 180,	-- Presence of Mind
	[11129] = 180,	-- Combustion
	[33043] = 20,	-- Dragon's Breath
	-- Paladin
	[1044] = 25,	-- Blessing of Freedom
	[10308] = 40,	-- Hammer of Justice
	[10278] = 180,	-- Blessing of Protection
	[642] = 300,	-- Divine Shield
	[27148] = 30,	-- Blessing of Sacrifice
	[20066] = 60,	-- Repentance
	-- Priest
	[10890] = 27,	-- Psychic Scream
	[15487] = 45,	-- Silence
	[33206] = 180,	-- Pain Suppression
	[10060] = 120,	-- Power Infusion
	[6346] = 180,	-- Fear Ward
	-- Rogue
	[2094] = 90,	-- Blind
	[1766] = 10,	-- Kick
	[2983] = 300,	-- Sprint
	[14185] = 600,	-- Preparation
	[31224] = 60,	-- Cloak of Shadows
	[26889] = 180,	-- Vanish
	[36554] = 30,	-- Shadowstep
	[26669] = 180,	-- Evasion
	[8643] = 20,	-- Kidney Shot
	-- Shaman
	[8177] = 13,	-- Grounding Totem
	[25454] = 6,	-- Earth Shock
	[32182] = 600,	-- Heroism
	[2825] = 600,	-- Bloodlust
	[16190] = 300,	-- Mana Tide Totem
	[30823] = 120,	-- Shamanistic Rage
	[16188] = 180,	-- Nature's Swiftness
	-- Warlock
	[30283] = 20,	-- Shadowfury
	[27223] = 180,	-- Death Coil
	-- Warrior
	[12292] = 180,	-- Death Wish
	[6552] = 10,	-- Pummel
	[72] = 12,	-- Shield Bash
	[23920] = 10,	-- Spell Reflection
	[676] = 60,	-- Disarm
	[5246] = 120,	-- Intimidating Shout
	[20252] = 15,	-- Intercept
	[3411] = 30,	-- Intervene
	[12975] = 480,	-- Last Stand
	[12328] = 60,	-- Sweeping Strikes
	[18499] = 30,	-- Berserker Rage
}

-- a spell that ends the cooldowns of others
local RESETS = {
	[11958] = {45438, 12472}, -- Cold Snap: Ice Block, Icy Veins
	[14185] = {2983, 26889, 36554, 26669}, -- Preparation: Sprint, Vanish, Shadowstep, Evasion
	[23989] = {27068, 3045, 19263, 19503, 34490, 19574}, -- Readiness: every other hunter cooldown
}

-- interrupts get a coloured border
local INTERRUPTS = {2139, 15487, 1766, 6552, 72, 19647, 34490, 25454}

local TEST = {30283, 20252, 3411, 6552} -- Shadowfury, Intercept, Intervene, Pummel

local byName -- spell name -> {cd, icon, interrupt, resets}
local byID = {}

local function BuildSpells()
	byName = {}
	for id, cd in pairs(SPELLS) do
		local name, _, icon = GetSpellInfo(id)
		local info = {cd = cd, icon = icon or [[Interface\Icons\INV_Misc_QuestionMark]], id = id}
		byID[id] = info
		if name then
			info.name = name
			byName[name] = info
		end
	end
	for _, id in ipairs(INTERRUPTS) do
		if byID[id] then byID[id].interrupt = true end
	end
	for id, list in pairs(RESETS) do
		local resets = {}
		for _, resetID in ipairs(list) do
			local name = byID[resetID] and byID[resetID].name
			if name then tinsert(resets, name) end
		end
		byID[id].resets = resets
	end
end

local cds = {} -- caster name -> spell name -> {icon, start, expires, interrupt}
local testNames = {} -- names shown on any plate, not only enemy ones
local shown = {} -- containers on screen

local function DB()
	return mod.db and mod.db.enemyCooldowns
end

local function IsActiveZone(db)
	local _, instanceType = IsInInstance()
	if instanceType == "arena" then
		return db.arena
	elseif instanceType == "pvp" then
		return db.battleground
	end
	return db.world
end

local function Record(caster, key, info, force)
	local now = GetTime()
	local list = cds[caster]
	if not list then
		list = {}
		cds[caster] = list
	end

	-- the cast and its aura come as two lines: the first one starts the cooldown
	local entry = list[key]
	if entry and not force and now - entry.start < 1 then return end

	if info.resets then
		for _, name in ipairs(info.resets) do
			list[name] = nil
		end
	end

	entry = entry or {}
	entry.key = tostring(key)
	entry.icon = info.icon
	entry.start = now
	entry.expires = now + info.cd
	entry.interrupt = info.interrupt
	list[key] = entry
end

local function FormatTime(left)
	if left >= 60 then
		return ceil(left / 60).."m", 0.7, 1, 0
	end
	left = ceil(left)
	if left > 10 then
		return left, 0.7, 1, 0
	elseif left > 3 then
		return left, 1, 0.7, 0
	end
	return left, 1, 0, 0
end

local function SetBorderColor(icon, r, g, b)
	icon.bordertop:SetTexture(r, g, b)
	icon.borderbottom:SetTexture(r, g, b)
	icon.borderleft:SetTexture(r, g, b)
	icon.borderright:SetTexture(r, g, b)
end

local function CreateIcon(container)
	local icon = CreateFrame("Frame", nil, container)
	mod:StyleFrame(icon, true)

	icon.texture = icon:CreateTexture(nil, "ARTWORK")
	icon.texture:SetAllPoints()
	icon.texture:SetTexCoord(unpack(E.TexCoords))

	icon.text = icon:CreateFontString(nil, "OVERLAY")
	icon.text:SetPoint("CENTER", 0, 0)

	icon.fontKey = nil
	return icon
end

local function ConstructContainer(frame)
	local container = CreateFrame("Frame", nil, frame)
	container:SetFrameLevel(frame:GetFrameLevel() + 5)
	container:SetWidth(1)
	container:SetHeight(1)
	container.icons = {}
	container:Hide()
	frame.EnemyCooldowns = container
	return container
end

local function HideContainer(container)
	if container and container:IsShown() then
		container:Hide()
	end
	shown[container] = nil
end

-- above the stack of auras (or the name) for "TOP", under the cast bar for "BOTTOM"
local function Anchor(frame, container, db)
	local anchor, point, relPoint, y
	if db.position == "BOTTOM" then
		local castbar = mod.db.units[frame.UnitType] and mod.db.units[frame.UnitType].castbar
		local castSpace = castbar and (castbar.offset + castbar.height + E.Border * 3 + mod.db.fontSize + 2) or 0
		anchor, point, relPoint = frame.HealthBar, "TOPLEFT", "BOTTOMLEFT"
		y = -(castSpace + db.yOffset)
	elseif frame.HealthBar:IsShown() then
		anchor = frame.TopLevelFrame or frame.HealthBar
		local offset = frame.TopOffset
		if not offset then
			local unitDB = mod.db.units[frame.UnitType]
			offset = (unitDB and unitDB.showName and select(2, frame.Name:GetFont()) + 5) or 0
		end
		point, relPoint, y = "BOTTOMLEFT", "TOPLEFT", offset + db.yOffset
	else
		anchor, point, relPoint, y = frame.Name, "BOTTOM", "TOP", db.yOffset
	end

	if container.anchor ~= anchor or container.anchorY ~= y or container.anchorX ~= db.xOffset or container.anchorPoint ~= point then
		container.anchor, container.anchorY, container.anchorX, container.anchorPoint = anchor, y, db.xOffset, point
		container:ClearAllPoints()
		container:SetPoint(point, anchor, relPoint, db.xOffset, y)
	end
	return point
end

local sorted = {}
-- ties go by name, so icons started together do not swap places between updates
local function SortNone(a, b)
	if a.start ~= b.start then return a.start < b.start end
	return a.key < b.key
end
local function SortAscending(a, b)
	if a.expires ~= b.expires then return a.expires < b.expires end
	return a.key < b.key
end
local function SortDescending(a, b)
	if a.expires ~= b.expires then return a.expires > b.expires end
	return a.key < b.key
end

local function UpdatePlate(frame, now)
	local db = DB()
	local container = frame.EnemyCooldowns
	local name = frame.UnitName
	local list = db and db.enable and name and cds[name]

	if list and not testNames[name] and frame.UnitType ~= "ENEMY_PLAYER" and frame.UnitType ~= "ENEMY_NPC" then
		list = nil
	end

	if not list or not next(list) then
		if container then HideContainer(container) end
		return
	end

	container = container or ConstructContainer(frame)

	wipe(sorted)
	for _, entry in pairs(list) do
		tinsert(sorted, entry)
	end
	local count = #sorted
	tsort(sorted, (db.sort == "ASCENDING" and SortAscending) or (db.sort == "DESCENDING" and SortDescending) or SortNone)

	local spacing = E.Border + E.Spacing * 3
	local width = frame.HealthBar:GetWidth()
	if not width or width <= 0 then width = 100 end
	local size = db.size
	if count * size + (count - 1) * spacing > width then
		size = (width - (count - 1) * spacing) / count
	end

	local point = Anchor(frame, container, db)
	container:SetWidth(width)
	container:SetHeight(size)

	local font = LSM:Fetch("font", mod.db.durationFont)
	local fontKey = font..db.fontSize..mod.db.durationFontOutline

	for i = 1, count do
		local entry = sorted[i]
		local icon = container.icons[i]
		if not icon then
			icon = CreateIcon(container)
			container.icons[i] = icon
		end

		if icon.fontKey ~= fontKey then
			icon.text:SetFont(font, db.fontSize, mod.db.durationFontOutline)
			icon.fontKey = fontKey
		end

		if icon.size ~= size or icon.index ~= i or icon.point ~= point then
			icon.size, icon.index, icon.point = size, i, point
			icon:SetWidth(size)
			icon:SetHeight(size)
			icon:ClearAllPoints()
			local iconPoint = (point == "TOPLEFT") and "TOPLEFT" or "BOTTOMLEFT"
			if point == "BOTTOM" then
				-- centred over the name when the health bar is hidden
				icon:SetPoint("BOTTOMLEFT", container, "BOTTOM", (i - 1) * (size + spacing) - (count * size + (count - 1) * spacing) / 2, 0)
				icon.index = nil -- the centre moves with the count
			elseif i == 1 then
				icon:SetPoint(iconPoint, container, iconPoint, 0, 0)
			else
				icon:SetPoint("LEFT", container.icons[i - 1], "RIGHT", spacing, 0)
			end
		end

		icon.texture:SetTexture(entry.icon)
		if entry.interrupt and db.interruptBorder then
			SetBorderColor(icon, 1, 0.35, 0)
		else
			SetBorderColor(icon, unpack(E.media.bordercolor))
		end

		local text, r, g, b = FormatTime(entry.expires - now)
		icon.text:SetText(text)
		icon.text:SetTextColor(r, g, b)
		icon:Show()
	end

	for i = count + 1, #container.icons do
		container.icons[i]:Hide()
	end

	container:Show()
	shown[container] = true
end

local function Purge(now)
	for caster, list in pairs(cds) do
		for key, entry in pairs(list) do
			if entry.expires <= now then
				list[key] = nil
			end
		end
		if not next(list) then
			cds[caster] = nil
			testNames[caster] = nil
		end
	end
end

local function UpdateAll()
	local now = GetTime()
	Purge(now)

	if not next(cds) then
		for container in pairs(shown) do
			HideContainer(container)
		end
		return
	end

	for frame in pairs(mod.VisiblePlates) do
		UpdatePlate(frame, now)
	end
end

-- options changed: lay every plate out again
function mod:UpdateEnemyCooldowns()
	for frame in pairs(self.CreatedPlates) do
		local container = frame.UnitFrame and frame.UnitFrame.EnemyCooldowns
		if container then
			container.anchor = nil
			for _, icon in ipairs(container.icons) do
				icon.size, icon.fontKey = nil, nil
			end
			HideContainer(container)
		end
	end
	UpdateAll()
end

-- test icons on every visible plate, like /icicletest
function mod:EnemyCooldownsTest()
	if not byName then BuildSpells() end
	for frame in pairs(self.VisiblePlates) do
		local name = frame.UnitName
		if name then
			testNames[name] = true
			for _, id in ipairs(TEST) do
				local info = byID[id]
				Record(name, info.name or id, info, true)
			end
		end
	end
	UpdateAll()
end

function mod:EnemyCooldownsReset()
	wipe(cds)
	wipe(testNames)
	UpdateAll()
end

-- a plate shown for a new unit must not keep the icons of the previous one
local OnShow = mod.OnShow
function mod.OnShow(self)
	OnShow(self)
	local frame = self.UnitFrame
	if frame.EnemyCooldowns then
		HideContainer(frame.EnemyCooldowns)
	end
	if next(cds) then
		UpdatePlate(frame, GetTime())
	end
end

local OnHide = mod.OnHide
function mod.OnHide(self)
	if self.UnitFrame.EnemyCooldowns then
		HideContainer(self.UnitFrame.EnemyCooldowns)
	end
	OnHide(self)
end

local function OnCombatLog(_, event, _, sourceName, sourceFlags, _, _, _, spellID, spellName)
	if event ~= "SPELL_CAST_SUCCESS" and event ~= "SPELL_AURA_APPLIED" and event ~= "SPELL_MISSED"
		and event ~= "SPELL_SUMMON" and event ~= "SPELL_INTERRUPT" then
		return
	end
	if not sourceName or not sourceFlags then return end
	if band(sourceFlags, REACTION_HOSTILE) == 0 or band(sourceFlags, CONTROL_PLAYER) == 0 then return end

	if not byName then BuildSpells() end
	local info = (spellName and byName[spellName]) or byID[spellID]
	if not info then return end

	local caster = strmatch(sourceName, "^([^%-]+)") or sourceName
	Record(caster, info.name or spellName or spellID, info)
	UpdateAll()
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(_, event, ...)
	local db = DB()
	if not db then return end -- the module is off or not ready yet

	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		if db.enable and IsActiveZone(db) then
			OnCombatLog(...)
		end
	else
		mod:EnemyCooldownsReset()
	end
end)

local elapsedTotal = 0
watcher:SetScript("OnUpdate", function(_, elapsed)
	elapsedTotal = elapsedTotal + elapsed
	if elapsedTotal < 0.1 then return end
	elapsedTotal = 0

	if next(cds) or next(shown) then
		UpdateAll()
	end
end)

SLASH_ELVUIENEMYCD1 = "/npcd"
SlashCmdList["ELVUIENEMYCD"] = function(msg)
	if not DB() then return end
	msg = msg and msg:lower() or ""
	if msg == "reset" then
		mod:EnemyCooldownsReset()
		E:Print("Enemy cooldowns: reset.")
	else
		mod:EnemyCooldownsTest()
		E:Print("Enemy cooldowns: test icons on every visible nameplate. /npcd reset clears them.")
	end
end
