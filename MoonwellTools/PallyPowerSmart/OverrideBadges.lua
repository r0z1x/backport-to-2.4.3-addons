local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

-- OverrideBadges: draws each paladin's own 10-min *normal* blessing overrides
-- inside their row of PallyPower's assignment grid (PallyPowerBlessingsFrame),
-- one small icon+name badge per override, in the target's class-column cell.
--
-- PallyPower's built-in indicator (the little blessing icon next to a member's
-- name in the ClassGroup header) only shows the LOCAL player's overrides, keyed
-- by recipient. This shows EVERY paladin's overrides, keyed by the casting
-- paladin -- so scanning one paladin's row reveals all of their 10-min targets.
--
-- The grid cell is a fixed 84x100 button (BuffGridButtonTemplate); its greater
-- blessing icon bottoms out ~64px down, leaving ~36px of slack (room for ~2
-- badges). When a paladin has more overrides than fit, we grow that whole row
-- via SetHeight -- rows chain TOPLEFT->prev BOTTOMLEFT, so every row below
-- cascades down automatically -- and add the surplus to the frame height (which
-- PallyPower otherwise resets to a 100px-per-row baseline every frame).

local OverrideBadges = {}
NS.OverrideBadges = OverrideBadges

local BASE = "PallyPowerBlessingsFramePlayer"

local ROW_H      = 100   -- UserTemplate / cell height
local BADGE_TOP  = 66    -- first badge Y below the greater icon (icon bottoms ~64)
local BADGE_LINE = 14    -- vertical stride per badge
local BADGE_ICON = 12    -- badge icon size
local BADGE_X    = 6     -- badge left inset within the cell
local BOTTOM_PAD = 6     -- padding below the last badge before the next row
local REFRESH    = 0.2   -- recompute throttle (seconds)

local hooked = false
local dirty = true       -- force a recompute on the first visible tick
local accum = 0
local totalExtra = 0     -- surplus height (px) summed over all shown rows

-- Lazily create/reuse the i-th badge (icon texture + name label) on a cell.
-- Both are plain regions (never EnableMouse) so clicks/wheel pass through to
-- the cell button underneath and PallyPower's assign-by-click still works.
local function getBadge(cell, i)
	cell.ppsBadges = cell.ppsBadges or {}
	local b = cell.ppsBadges[i]
	if not b then
		local icon = cell:CreateTexture(nil, "OVERLAY")
		icon:SetSize(BADGE_ICON, BADGE_ICON)
		icon:SetPoint("TOPLEFT", cell, "TOPLEFT", BADGE_X, -(BADGE_TOP + (i - 1) * BADGE_LINE))
		local label = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("LEFT", icon, "RIGHT", 2, 0)
		label:SetJustifyH("LEFT")
		b = {icon = icon, label = label}
		cell.ppsBadges[i] = b
	end
	return b
end

-- Show `list` ({target, bid} sorted) in the cell; hide any leftover badges.
local function renderCell(cell, list)
	if not cell then return end
	local icons = PallyPower and PallyPower.NormalBlessingIcons
	local n = list and #list or 0
	for i = 1, n do
		local b = getBadge(cell, i)
		b.icon:SetTexture(icons and icons[list[i].bid] or nil)
		b.icon:Show()
		b.label:SetText(Ambiguate(list[i].target, "short"))
		b.label:Show()
	end
	if cell.ppsBadges then
		for i = n + 1, #cell.ppsBadges do
			cell.ppsBadges[i].icon:Hide()
			cell.ppsBadges[i].label:Hide()
		end
	end
end

-- Feature toggle (NS.db.showGridOverrides); absent/nil means on, so existing
-- users keep the badges without a migration. Set via the Blessings-tab checkbox.
local function enabled()
	return not (NS.db and NS.db.showGridOverrides == false)
end

-- Rebuild badges + row heights for every row, and recompute totalExtra. When the
-- feature is off we still walk the rows so any previously-drawn badges are cleared
-- and grown rows are reset to 100px (via the nil `list` -> renderCell path).
local function recompute()
	local on = enabled()
	local maxClasses = PALLYPOWER_MAXCLASSES or 9
	local total = 0
	for pnum = 1, 40 do
		local row = _G[BASE .. pnum]
		if not row then break end
		local nameFS = _G[BASE .. pnum .. "Name"]
		local name = nameFS and nameFS:GetText()
		local shown = row:IsShown() and name and name ~= ""
		local rowMax = 0
		if shown then
			local greaters = on and PallyPower_Assignments and PallyPower_Assignments[name]
			local normals = on and PallyPower_NormalAssignments and PallyPower_NormalAssignments[name]
			for cid = 1, maxClasses do
				local cell = _G[BASE .. pnum .. "Class" .. cid]
				local list
				local nt = normals and normals[cid]
				if nt then
					local g = greaters and greaters[cid]
					for target, bid in pairs(nt) do
						-- an override only counts if it differs from the column
						-- greater (mirrors PallyPower's own header indicator)
						if bid and bid > 0 and bid ~= g then
							list = list or {}
							list[#list + 1] = {target = target, bid = bid}
						end
					end
					if list then
						table.sort(list, function(a, b) return a.target < b.target end)
						if #list > rowMax then rowMax = #list end
					end
				end
				renderCell(cell, list)
			end
		end
		-- Always assert the row height (reset to 100 when it has no/few badges),
		-- since PallyPower never touches row heights once we've grown them.
		local rowHeight = ROW_H
		if rowMax > 0 then
			rowHeight = math.max(ROW_H, BADGE_TOP + rowMax * BADGE_LINE + BOTTOM_PAD)
		end
		row:SetHeight(rowHeight)
		if shown then total = total + (rowHeight - ROW_H) end
	end
	totalExtra = total
end

-- Post-hook of PallyPower's per-frame grid populate. `self` here is the Title
-- button (the OnUpdate owner), NOT the frame -- reference globals explicitly.
local function onGridUpdate(_, elapsed)
	local f = PallyPowerBlessingsFrame
	if not f or not f:IsVisible() then return end
	-- Only proceed once PallyPower has fully populated the grid this session: if
	-- its update early-returned (not yet initialized) it did NOT reset the base
	-- height, and adding our surplus would then accumulate every tick. A named
	-- first row is the proxy that the full populate ran (and reset the base).
	local p1 = _G[BASE .. "1Name"]
	if not p1 or (p1:GetText() or "") == "" then return end
	accum = accum + (elapsed or 0)
	if dirty or accum >= REFRESH then
		dirty = false
		accum = 0
		recompute()
	end
	-- PallyPower resets the frame height to its 100px-per-row baseline every
	-- tick, so re-add our surplus every tick (idempotent within this call).
	if totalExtra > 0 then
		f:SetHeight(f:GetHeight() + totalExtra)
	end
end

-- Force a recompute on the next tick (used when the toggle flips so the grid
-- clears/redraws immediately instead of waiting out the throttle window).
function OverrideBadges:Refresh()
	dirty = true
end

function OverrideBadges:Init()
	if hooked then return end
	if type(_G.PallyPowerBlessingsGrid_Update) ~= "function" then return end
	hooksecurefunc("PallyPowerBlessingsGrid_Update", onGridUpdate)
	-- Recompute promptly on (re)open so a change made while the window was
	-- closed doesn't flash a stale row height for up to REFRESH seconds.
	if PallyPowerBlessingsFrame then
		PallyPowerBlessingsFrame:HookScript("OnShow", function() dirty = true end)
	end
	hooked = true
end
