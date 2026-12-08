--[[-----------------------------------------------------------------------------
LootFrameFavourites.lua

Highlights items in the in-game loot window (the corpse loot popup) that are
marked as AtlasLoot favourites, so a wanted drop stands out the instant a boss
dies. Purely a client-side visual bridge -- it reads the Favourites addon's
active list and glows matching loot slots; it never changes loot itself.

Works with BOTH loot windows:
  * the default Blizzard LootFrame (buttons LootButton1..LOOTFRAME_NUMBUTTONS), and
  * ElvUI's replacement ElvLootFrame (ElvUI does LootFrame:UnregisterAllEvents()
    and drives its own ElvLootFrame.slots[]).
Rather than hooking either frame's internal update (fragile across the two), we
register our own loot events and refresh ONE FRAME LATER (next OnUpdate), so the
active loot frame -- whichever it is -- has already been populated for the slot.

A loot slot's index is its frame ID (button:GetID()); GetLootSlotLink(slot)
returns the item link (nil for coin / empty slots). Debug: /lootfav.
-------------------------------------------------------------------------------]]

local _G = getfenv(0)
local tonumber = tonumber

local DEBUG = false
local function dprint(...)
	if not DEBUG then return end
	local msg = "|cff66ccffLootFav:|r"
	for i = 1, select("#", ...) do msg = msg .. " " .. tostring(select(i, ...)) end
	DEFAULT_CHAT_FRAME:AddMessage(msg)
end

-- Resolve the Favourites addon lazily (it may init after this file loads).
local function GetFavourites()
	local AL = _G.AtlasLoot
	if not (AL and AL.Addons and AL.Addons.GetAddon) then return nil end
	return AL.Addons:GetAddon("Favourites")
end

local function FavouritesEnabled(fav)
	return fav and fav.IsFavouriteItemID and (not fav.db or fav.db.enabled ~= false)
end

-- itemID of a loot slot, or nil for money / empty / unreadable slots.
local function LootSlotItemID(slot)
	if not slot or slot < 1 then return nil end
	local link = GetLootSlotLink(slot)
	if not link then return nil end
	return tonumber(string.match(link, "item:(%d+)"))
end

local function IsFavourite(fav, itemID)
	local ok, res = pcall(fav.IsFavouriteItemID, fav, itemID)
	return ok and res and true or false
end

-- Pulsing glow config.
local GLOW_R, GLOW_G, GLOW_B = 1.0, 0.82, 0.0   -- gold
local PULSE_PERIOD = 2.0    -- seconds for a full dim -> bright -> dim cycle (~1s each way)
local PULSE_MIN = 0.22      -- holder alpha at the dim end
local PULSE_MAX = 1.0       -- holder alpha at the bright end
local TWO_PI = math.pi * 2

-- Per-frame: breathe the whole glow's alpha between dim and bright on a smooth
-- cosine so the row shimmers (dim -> 2s -> bright -> 2s -> dim). Runs only while
-- the row is shown (hidden frames don't tick). Alpha is on the holder frame, so it
-- fades the glow only -- the item's icon/name (children of the row) are untouched.
local function PulseOnUpdate(self, elapsed)
	self.t = (self.t or 0) + elapsed
	local frac = 0.5 - 0.5 * math.cos(self.t * TWO_PI / PULSE_PERIOD)   -- 0..1..0
	self:SetAlpha(PULSE_MIN + (PULSE_MAX - PULSE_MIN) * frac)
end

-- Create (once) the glow for a loot row: a soft gold fill + border spanning the
-- WHOLE row, whose brightness pulses. `rightRegion` (optional) extends the glow to
-- that region's right edge -- needed for the default Blizzard frame where the
-- clickable button is only the icon and the name sits on a separate NameFrame to
-- the right; for ElvUI the row button already spans everything so it is omitted.
-- Lives on its own holder frame raised above the icon child frame so nothing covers it.
local function EnsureGlow(row, rightRegion)
	if row.mwFavGlow then return row.mwFavGlow end
	local holder = CreateFrame("Frame", nil, row)
	if rightRegion then
		-- Default frame: the row's height and left come from the icon button, but the
		-- name is on a separate frame to the right. Lock top/bottom/left to the button
		-- and stretch the WIDTH to that frame's right edge. The width is (re)computed
		-- from live geometry each time the glow is shown (the plate width varies with
		-- the longest item name), so we only store the refs here.
		holder:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
		holder:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
		holder.leftRef = row
		holder.rightRef = rightRegion
	else
		-- ElvUI: the row button already spans the whole row.
		holder:SetAllPoints(row)
	end
	holder:SetFrameLevel((row:GetFrameLevel() or 0) + 10)

	-- Soft gold fill over the whole row (additive, so it lights the row up).
	local fill = holder:CreateTexture(nil, "ARTWORK")
	fill:SetAllPoints(holder)
	fill:SetTexture(GLOW_R, GLOW_G, GLOW_B, 0.18)
	fill:SetBlendMode("ADD")

	-- Gold border so the whole row is clearly outlined.
	local function edge()
		local t = holder:CreateTexture(nil, "OVERLAY")
		t:SetTexture(GLOW_R, GLOW_G, GLOW_B, 0.9)
		t:SetBlendMode("ADD")
		return t
	end
	local top, bot, left, right = edge(), edge(), edge(), edge()
	top:SetPoint("TOPLEFT", 0, 0);    top:SetPoint("TOPRIGHT", 0, 0);       top:SetHeight(1)
	bot:SetPoint("BOTTOMLEFT", 0, 0); bot:SetPoint("BOTTOMRIGHT", 0, 0);    bot:SetHeight(1)
	left:SetPoint("TOPLEFT", 0, 0);   left:SetPoint("BOTTOMLEFT", 0, 0);    left:SetWidth(1)
	right:SetPoint("TOPRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT", 0, 0);  right:SetWidth(1)

	holder.t = 0
	holder:SetScript("OnUpdate", PulseOnUpdate)

	holder:Hide()
	row.mwFavGlow = holder
	return holder
end

local function ApplyGlow(row, rightRegion, slotID, fav, enabled)
	local glow = EnsureGlow(row, rightRegion)
	if enabled and row:IsShown() then
		local itemID = LootSlotItemID(slotID)
		if itemID then
			local isFav = IsFavourite(fav, itemID)
			dprint("slot", slotID, "item", itemID, isFav and "FAV" or "-")
			if isFav then
				-- Stretch the default-frame glow across the current row width.
				if glow.rightRef then
					local l, r = glow.leftRef:GetLeft(), glow.rightRef:GetRight()
					if l and r and r > l then glow:SetWidth(r - l) end
				end
				glow:Show()
				return
			end
		end
	end
	glow:Hide()
end

local function UpdateAll()
	local fav = GetFavourites()
	local enabled = FavouritesEnabled(fav)
	dprint("update; fav addon:", fav and "yes" or "no", "enabled:", enabled and "yes" or "no")

	-- ElvUI loot frame (if in use).
	local elv = _G.ElvLootFrame
	if elv and elv.slots and elv:IsShown() then
		dprint("ElvLootFrame slots:", #elv.slots)
		for i = 1, #elv.slots do
			local slot = elv.slots[i]
			if slot then
				-- ElvUI row button already spans the whole row (icon + name).
				ApplyGlow(slot, nil, slot:GetID(), fav, enabled)
			end
		end
	end

	-- Default Blizzard loot frame (if in use). The loot slot for a button is NOT
	-- its frame ID -- it is computed from the page and, when there are more items
	-- than buttons, one button becomes the pager (numLootToShow shrinks by 1). This
	-- mirrors Blizzard's / ElvUI's own LootFrame_Update slot math.
	local dlf = _G.LootFrame
	if dlf and dlf:IsShown() then
		local numButtons = _G.LOOTFRAME_NUMBUTTONS or 4
		local numLootItems = dlf.numLootItems or (GetNumLootItems and GetNumLootItems()) or 0
		local numLootToShow = numButtons
		if numLootItems > numButtons then numLootToShow = numLootToShow - 1 end
		local page = dlf.page or 1
		dprint("default LootFrame; items:", numLootItems, "page:", page)
		for index = 1, numButtons do
			local button = _G["LootButton" .. index]
			if button then
				local slot = (numLootToShow * (page - 1)) + index
				if slot > numLootItems then slot = nil end
				-- The default button is only the icon; the name sits on a separate
				-- NameFrame to the right -- span the glow across both.
				local nameFrame = _G["LootButton" .. index .. "NameFrame"]
				ApplyGlow(button, nameFrame, slot, fav, enabled)
			end
		end
	end
end

-- Event plumbing: mark dirty on any loot change, then refresh on the NEXT frame so
-- whichever loot frame is active has already laid out its slots for this slot set.
local driver = CreateFrame("Frame")
driver.dirty = false
driver:RegisterEvent("LOOT_OPENED")
driver:RegisterEvent("LOOT_SLOT_CHANGED")
driver:RegisterEvent("LOOT_SLOT_CLEARED")
driver:SetScript("OnEvent", function()
	driver.dirty = true
end)
driver:SetScript("OnUpdate", function()
	if driver.dirty then
		driver.dirty = false
		UpdateAll()
	end
end)

-- Extra reliable trigger for the DEFAULT Blizzard loot frame: it re-lays its
-- buttons in LootFrame_Update (on open AND on paging), so refresh right after.
-- Harmless when ElvUI's frame is the one in use (that branch just no-ops).
if type(_G.hooksecurefunc) == "function" and type(_G.LootFrame_Update) == "function" then
	_G.hooksecurefunc("LootFrame_Update", UpdateAll)
end

SLASH_LOOTFAV1 = "/lootfav"
SlashCmdList["LOOTFAV"] = function()
	DEBUG = not DEBUG
	DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffLootFav debug:|r " .. (DEBUG and "ON" or "OFF"))
	local fav = GetFavourites()
	DEFAULT_CHAT_FRAME:AddMessage("  Favourites addon: " .. (fav and "found" or "NOT found"))
	DEFAULT_CHAT_FRAME:AddMessage("  ElvLootFrame: " .. (_G.ElvLootFrame and "present" or "absent")
		.. "  |  default LootFrame shown: " .. (_G.LootFrame and _G.LootFrame:IsShown() and "yes" or "no"))
	UpdateAll()
end
