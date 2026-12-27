local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Assigner = {}
NS.Assigner = Assigner

local tinsert, tsort = table.insert, table.sort

local lastSummary = nil
function Assigner:LastSummary() return lastSummary end

local debugMode = false
function Assigner:SetDebug(on) debugMode = on end
function Assigner:IsDebug() return debugMode end

-- Captured trace of the most recent debug-enabled run, surfaced selectable /
-- copyable in the InfoPanel "Debug" tab. Only accumulates while debugMode is on
-- (cleared at the start of each debug run). Colour/texture escapes are stripped
-- so the copied text is clean plain-text.
local debugLog = {}
local DEBUG_MAX = 2000
local function stripEsc(s)
	s = s:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", "")
	s = s:gsub("|[tT].-|[tT]", "")
	return s
end
function Assigner:DebugText() return table.concat(debugLog, "\n") end
function Assigner:ClearDebug() wipe(debugLog) end

local function D(msg)
	if debugMode then
		-- capture-only: the trace goes to the InfoPanel Debug tab, not chat
		debugLog[#debugLog + 1] = stripEsc(tostring(msg))
		if #debugLog > DEBUG_MAX then table.remove(debugLog, 1) end
	end
end

local BShort
local function bstr(id)
	if not BShort then BShort = NS.Rules and NS.Rules.BlessingShort or {} end
	return BShort[id] or tostring(id)
end

local function listStr(list)
	local parts = {}
	for i, b in ipairs(list) do parts[i] = bstr(b) end
	return table.concat(parts, ">")
end

local function shortName(full)
	if not full then return "?" end
	return full:match("^([^%-]+)") or full
end

local function className(classID)
	local cls = PallyPower.ClassID[classID]
	return cls or ("c" .. tostring(classID))
end

-- spec -> "signature" blessing that this spec should preferentially cast
local SPEC_PREF = {
	RET  = 2, -- Might
	HOLY = 1, -- Wisdom
	PROT = 3, -- Kings
}

local LIGHT = 5 -- Blessing of Light; only worthwhile from a Holy paladin

-------------------------------------------------------------------------------
-- roster snapshot
-------------------------------------------------------------------------------

local function unitIsTank(unit, raidIndex)
	local guid = UnitGUID(unit)
	local role = nil
	if raidIndex then
		role = select(10, GetRaidRosterInfo(raidIndex))
	end
	local spec, src, roleOverride = NS.Registry:Resolve(guid)
	if roleOverride == "TANK" then return true end
	if roleOverride == "DPS" then return false end
	if role == "MAINTANK" then return true end
	if role == "MAINASSIST" and NS.opts.mainAssistIsTank then return true end
	return NS.Rules:SpecCountsAsTank(select(2, UnitClass(unit)), spec, src)
end

function Assigner:BuildRoster()
	local members, ctx = {}, {holyPaladins = 0, total = 0, known = 0, unknownNames = {}}
	for i = 1, PALLYPOWER_MAXCLASSES do
		members[i] = {}
	end

	local units = {}
	if IsInRaid() then
		for i = 1, 40 do
			tinsert(units, {unit = "raid" .. i, raidIndex = i})
			tinsert(units, {unit = "raidpet" .. i})
		end
	else
		tinsert(units, {unit = "player"})
		tinsert(units, {unit = "pet"})
		for i = 1, 4 do
			tinsert(units, {unit = "party" .. i})
			tinsert(units, {unit = "partypet" .. i})
		end
	end

	for _, u in ipairs(units) do
		local unit = u.unit
		if UnitExists(unit) then
			local isPet = unit:find("pet") and true or false
			local class = select(2, UnitClass(unit))
			if isPet and not PallyPower.petsShareBaseClass then
				class = "PET"
			end
			local classID = class and PallyPower.ClassToID[class] or nil
			if classID and classID > 0 then
				local guid = UnitGUID(unit)
				local name = GetUnitName(unit, true)
				local member = {
					name = name, guid = guid, class = class, classID = classID,
					isPet = isPet, unit = unit,
				}
				if not isPet then
					local spec, src = NS.Registry:Resolve(guid)
					member.spec, member.src = spec, src
					member.isTank = unitIsTank(unit, u.raidIndex)
					ctx.total = ctx.total + 1
					if spec then
						ctx.known = ctx.known + 1
					elseif NS.Rules.SpecGroups[class] and #NS.Rules.SpecGroups[class] > 1 then
						tinsert(ctx.unknownNames, name)
					else
						ctx.known = ctx.known + 1
					end
					if class == "PALADIN" and spec == "HOLY" then
						ctx.holyPaladins = ctx.holyPaladins + 1
					end
					D(("  roster: %s class=%s spec=%s src=%s tank=%s"):format(
						shortName(name), class, tostring(spec), tostring(src),
						tostring(member.isTank)))
				end
				tinsert(members[classID], member)
			end
		end
	end
	return members, ctx
end

-------------------------------------------------------------------------------
-- infer paladin specs from PallyPower's talent broadcast data
-- PP's SELF messages carry per-blessing talent points (Imp Wisdom, Imp Might)
-- that arrive at any range, before inspect is possible.
-------------------------------------------------------------------------------

local function inferPaladinSpecs()
	local CONF = NS.CONFIDENCE
	for name in pairs(AllPallys) do
		local unit = PallyPower:GetUnitIdByName(name)
		if unit then
			local guid = UnitGUID(unit)
			if guid then
				local _, src = NS.Registry:Resolve(guid)
				if (CONF[src] or 0) < CONF["heuristic"] then
					local info = AllPallys[name]
					local impWis = info[1] and NS.Rules:Talent(name, 1) or 0
					local impMgt = info[2] and NS.Rules:Talent(name, 2) or 0
					local hasSanc = info[6] and info[6].rank and info[6].rank > 0
					local spec
					if hasSanc then
						spec = "PROT"
					elseif impWis > 0 and impMgt == 0 then
						spec = "HOLY"
					elseif impMgt > 0 and impWis == 0 then
						spec = "RET"
					end
					if spec then
						NS.Registry:SetSpec(guid, name, "PALADIN", spec, "heuristic")
						D(("  PP-talent: %s -> %s (impWis=%d, impMgt=%d, sanc=%s)"):format(
							shortName(name), spec, impWis, impMgt, tostring(hasSanc)))
					else
						D(("  PP-talent: %s ambiguous (impWis=%d, impMgt=%d, sanc=%s)"):format(
							shortName(name), impWis, impMgt, tostring(hasSanc)))
					end
				end
			end
		end
	end
end

-------------------------------------------------------------------------------
-- paladin ratings (CalcSkillRanks from PallyPower, talents included)
-------------------------------------------------------------------------------

local function buildPaladins()
	local pallys, locked, ratings, stale = {}, {}, {}, {}
	for name in pairs(AllPallys) do
		local unit = PallyPower:GetUnitIdByName(name)
		if unit then
			local ok, wis, might, kings, salv, light, sanc = pcall(PallyPower.CalcSkillRanks, PallyPower, name)
			if not ok then
				D(("  paladin %s: CalcSkillRanks failed, removing stale entry"):format(shortName(name)))
				stale[#stale + 1] = name
			else
				local r = {
					[1] = wis or 0, [2] = might or 0, [3] = kings or 0,
					[4] = salv or 0, [5] = light or 0, [6] = sanc or 0,
				}
				-- raw = the rank as the target receives it (talents included), kept
				-- unpenalized for Pass 2's min-max rule; r gets the scarcity penalty
				-- below and drives Pass-1 column routing only
				local raw = { r[1], r[2], r[3], r[4], r[5], r[6] }
				local castable = {}
				for b = 1, 6 do
					castable[b] = r[b] > 0
				end
				local scarce = ((r[3] > 0) and 3 or 0) + ((r[6] > 0) and 3 or 0)
				local penalty = math.max(0, r[1] - 1) + math.max(0, r[2] - 1) + scarce
				D(("  paladin %s: raw=[%d,%d,%d,%d,%d,%d] scarce=%d penalty=%d"):format(
					shortName(name), wis or 0, might or 0, kings or 0, salv or 0, light or 0, sanc or 0,
					scarce, penalty))
				r[4], r[5] = r[4] - penalty, r[5] - penalty
				local castParts = {}
				for b = 1, 6 do
					if castable[b] then castParts[#castParts+1] = bstr(b) end
				end

				local guid = UnitGUID(unit)
				local spec = guid and select(1, NS.Registry:Resolve(guid)) or nil
				local pref = spec and SPEC_PREF[spec]
				local canControl = PallyPower:CanControl(name)

				D(("    adjusted=[%d,%d,%d,%d,%d,%d] castable={%s} spec=%s pref=%s%s"):format(
					r[1], r[2], r[3], r[4], r[5], r[6],
					table.concat(castParts, ","),
					tostring(spec), pref and bstr(pref) or "none",
					canControl and "" or " LOCKED"))
				ratings[name] = {r = r, raw = raw, castable = castable, spec = spec}
				if canControl then
					tinsert(pallys, name)
				else
					tinsert(locked, name)
				end
			end
		end
	end
	for _, name in ipairs(stale) do AllPallys[name] = nil end
	tsort(pallys)
	tsort(locked)
	return pallys, ratings, locked
end

-------------------------------------------------------------------------------
-- pass 1: greater blessings per class column
-------------------------------------------------------------------------------

function Assigner:BuildColumnList(classID, classMembers)
	local lists = {}
	for _, m in ipairs(classMembers) do
		if not m.isPet then
			local wl = NS.Rules:WishlistForMember(m)
			if debugMode then
				D(("  col %s: member %s (%s/%s, tank=%s) wish=[%s]"):format(
					className(classID), shortName(m.name),
					tostring(m.class), tostring(m.spec), tostring(m.isTank),
					listStr(wl)))
			end
			tinsert(lists, wl)
		end
	end
	if #lists == 0 then
		local class = PallyPower.ClassID[classID] or "PET"
		local groups = NS.Rules.SpecGroups[class]
		if groups then
			for _, g in ipairs(groups) do
				if g.isDefault then
					local defList = NS.Rules:WishlistForGroup(class, g.key, false)
					D(("  col %s: no voters, default(%s)=[%s]"):format(
						className(classID), g.key, listStr(defList)))
					return defList
				end
			end
		end
		D(("  col %s: no voters, hard default=[Kng>Mgt>Wis]"):format(className(classID)))
		return {3, 2, 1}
	end

	local score, present = {}, {}
	for _, list in ipairs(lists) do
		local n = #list
		for pos, b in ipairs(list) do
			score[b] = (score[b] or 0) + (n - pos + 1)
			present[b] = true
		end
	end
	local order = {}
	for b in pairs(present) do
		tinsert(order, b)
	end
	tsort(order, function(a, b)
		if score[a] == score[b] then return a < b end
		return score[a] > score[b]
	end)
	if debugMode then
		local parts = {}
		for _, b in ipairs(order) do
			parts[#parts+1] = ("%s(%d)"):format(bstr(b), score[b])
		end
		D(("  col %s: borda=[%s]"):format(className(classID), table.concat(parts, ">")))
	end
	return order
end

local function pickPaladin(pool, ratings, blessing)
	local best, bestScore = nil, nil
	for _, name in ipairs(pool) do
		local rt = ratings[name]
		if rt.castable[blessing] then
			local s = rt.r[blessing]
			if not bestScore or s > bestScore then
				best, bestScore = name, s
			end
		end
	end
	return best, bestScore
end

local function removeFrom(pool, name)
	for i, n in ipairs(pool) do
		if n == name then
			table.remove(pool, i)
			return
		end
	end
end

local function write(pally, classID, blessing)
	if not PallyPower_Assignments[pally] then
		PallyPower_Assignments[pally] = {}
	end
	PallyPower_Assignments[pally][classID] = blessing
end

local function assignColumns(columnLists, pallys, ratings, members, locked)
	for classID = 1, PALLYPOWER_MAXCLASSES do
		local cls = className(classID)
		local colPool = {}
		for _, p in ipairs(pallys) do tinsert(colPool, p) end
		local used = {}

		-- blessings already cast by non-controllable paladins are covered
		for _, lp in ipairs(locked) do
			local lb = PallyPower_Assignments[lp] and PallyPower_Assignments[lp][classID]
			if lb and lb > 0 then
				used[lb] = true
				D(("  locked: %s already casts %s"):format(shortName(lp), bstr(lb)))
			end
		end

		local pList = columnLists[classID]
		D(("--- col %s: priority=[%s], pallys=%d, locked=%d"):format(
			cls, listStr(pList), #colPool, #locked))

		-- pass 1: find exclusive blessings on the ORIGINAL pool (before removals)
		local exclusiveFor = {}
		for _, blessing in ipairs(pList) do
			local sole, count = nil, 0
			for _, name in ipairs(colPool) do
				if ratings[name].castable[blessing] then
					sole = name
					count = count + 1
				end
			end
			if count == 1 then
				exclusiveFor[blessing] = sole
				D(("  exclusive: %s -> %s (only caster)"):format(bstr(blessing), shortName(sole)))
			end
		end

		-- reserve one exclusive blessing per paladin (highest priority first)
		-- only within the top N positions (N = paladin count)
		local reserved = {}
		local exLimit = #colPool
		for pos, blessing in ipairs(pList) do
			if pos > exLimit then break end
			local sole = exclusiveFor[blessing]
			if sole and not reserved[sole] and not used[blessing] then
				write(sole, classID, blessing)
				removeFrom(colPool, sole)
				used[blessing] = true
				reserved[sole] = true
				D(("  RESERVE pos=%d: %s=%s (exclusive)"):format(pos, shortName(sole), bstr(blessing)))
			elseif sole and not reserved[sole] and used[blessing] then
				D(("  exclusive: %s -> %s skipped (locked paladin covers it)"):format(bstr(blessing), shortName(sole)))
			end
		end
		if not next(reserved) then
			D("  no exclusives reserved within top " .. exLimit)
		end

		-- pass 1.5: spec-preferred assignment — match paladins to their
		-- spec's signature blessing before the greedy fill
		local prefSnapshot = {}
		for _, name in ipairs(colPool) do prefSnapshot[#prefSnapshot+1] = name end
		for _, name in ipairs(prefSnapshot) do
			local spec = ratings[name].spec
			local pref = spec and SPEC_PREF[spec]
			if pref and not used[pref] and ratings[name].castable[pref] then
				local inTopN = false
				for pos, b in ipairs(pList) do
					if pos > exLimit then break end
					if b == pref then inTopN = true; break end
				end
				if not inTopN then
					D(("  spec-pref: %s (%s) wants %s but not in top %d"):format(
						shortName(name), tostring(spec), bstr(pref), exLimit))
				else
					-- Don't consume this paladin if it would leave a higher-priority
					-- blessing with no castable paladin in the remaining pool
					local wouldBlock = false
					for pos, b in ipairs(pList) do
						if pos > exLimit then break end
						if b == pref then break end
						if not used[b] then
							local castableCount = 0
							for _, other in ipairs(colPool) do
								if other ~= name and ratings[other].castable[b] then
									castableCount = castableCount + 1
								end
							end
							if castableCount == 0 then
								wouldBlock = true
								D(("  spec-pref: %s (%s) skipped %s (would block %s)"):format(
									shortName(name), tostring(spec), bstr(pref), bstr(b)))
								break
							end
						end
					end
					if wouldBlock then
						-- leave this paladin in the pool for the greedy fill
					else
						-- Don't claim the signature blessing if this paladin is the SOLE
						-- best caster for a HIGHER-priority blessing in this column (e.g.
						-- the only paladin with Improved Might in a column where Might
						-- outranks Wisdom). The signature then goes to a weaker caster and
						-- the greedy fill seats this paladin on the higher-priority blessing,
						-- so its improved rating isn't wasted. Only blessings ranked above
						-- pref, within top-N, still unclaimed, and with a genuinely positive
						-- rating count: Salv/Light are scarcity-penalized to negative, so
						-- "least-bad at Salv" is an artifact, not a real advantage to chase.
						local betterAt = nil
						for pos, b in ipairs(pList) do
							if pos > exLimit then break end
							if b == pref then break end -- only blessings ranked above pref
							if not used[b] and ratings[name].castable[b] and ratings[name].r[b] > 0 then
								local sole = true
								for _, other in ipairs(colPool) do
									if other ~= name and ratings[other].castable[b]
										and ratings[other].r[b] >= ratings[name].r[b] then
										sole = false
										break
									end
								end
								if sole then betterAt = b; break end
							end
						end
						if betterAt then
							D(("  spec-pref: %s (%s) yields %s to take higher-priority %s (sole best caster)"):format(
								shortName(name), tostring(spec), bstr(pref), bstr(betterAt)))
						else
							-- Don't let a paladin claim its signature blessing if another
							-- paladin still in the pool casts it better — the rating already
							-- encodes who's specced for it (e.g. a Holy pal with Improved Might
							-- out-buffs a Ret). Yield to the greedy fill so the strongest caster
							-- gets it; ties go to the spec-pref paladin (the thematic tiebreak).
							local _, bestScore = pickPaladin(colPool, ratings, pref)
							if bestScore and ratings[name].r[pref] >= bestScore then
								write(name, classID, pref)
								removeFrom(colPool, name)
								used[pref] = true
								D(("  SPEC-PREF: %s (%s) -> %s"):format(shortName(name), tostring(spec), bstr(pref)))
							else
								D(("  spec-pref: %s (%s) yields %s to a higher-rated caster (best=%s > own=%s)"):format(
									shortName(name), tostring(spec), bstr(pref),
									tostring(bestScore), tostring(ratings[name].r[pref])))
							end
						end
					end
				end
			end
		end

		-- pass 2: fill remaining slots by priority order
		-- tiebreaker: when two paladins rate equally for a blessing, prefer the one
		-- whose best rating for the remaining unassigned blessings is LOWER — that
		-- paladin is less valuable later, so use them here and preserve the specialist
		for _, blessing in ipairs(pList) do
			if #colPool == 0 then break end
			if not used[blessing] then
				local best, bestScore, bestAlt = nil, nil, nil
				for _, name in ipairs(colPool) do
					local rt = ratings[name]
					if rt.castable[blessing] then
						local s = rt.r[blessing]
						if not bestScore or s > bestScore then
							local alt = -1e9
							for _, b2 in ipairs(pList) do
								if not used[b2] and b2 ~= blessing and rt.castable[b2] and rt.r[b2] > alt then
									alt = rt.r[b2]
								end
							end
							best, bestScore, bestAlt = name, s, alt
						elseif s == bestScore then
							local alt = -1e9
							for _, b2 in ipairs(pList) do
								if not used[b2] and b2 ~= blessing and rt.castable[b2] and rt.r[b2] > alt then
									alt = rt.r[b2]
								end
							end
							if alt < bestAlt then
								best, bestScore, bestAlt = name, s, alt
							end
						end
					end
				end
				if best then
					write(best, classID, blessing)
					removeFrom(colPool, best)
					used[blessing] = true
					D(("  FILL: %s=%s (rating=%s)"):format(shortName(best), bstr(blessing), tostring(bestScore)))
				else
					D(("  skip %s: no castable paladin in pool"):format(bstr(blessing)))
				end
			end
		end

		if debugMode then
			local result = {}
			for _, p in ipairs(pallys) do
				local b = PallyPower_Assignments[p] and PallyPower_Assignments[p][classID]
				result[#result+1] = shortName(p) .. "=" .. (b and bstr(b) or "none")
			end
			D(("  result: %s"):format(table.concat(result, ", ")))
		end
	end
end

-------------------------------------------------------------------------------
-- pass 2: per-member optimal coverage (the matcher)
--
-- For each member, hand each of the N paladins at most one DISTINCT blessing
-- from the member's top-N wishes; any paladin whose greater differs from the
-- blessing they're matched to casts a 10-min normal instead.
--
-- The instance is tiny (wishes and paladins both <= pool size), so the matcher
-- does an exact exhaustive search. Objective, in strict order:
--   1. coverage, lexicographic by wish priority — a higher-priority wish is
--      never dropped to seat a lower one (the strict top-N rule); a wish is
--      only skipped when no unused caster remains for it
--   2. maximum total buff rank (RAW ranks: talents included, the Salv/Light
--      scarcity penalty excluded — that penalty is a Pass-1 routing artifact,
--      not a statement of buff strength). This is the user-mandated MIN-MAX
--      rule: the strongest caster of each wanted blessing supplies it, even
--      when that costs extra 10-min overrides — an Improved Might/Wisdom
--      paladin serves everyone who wants that blessing, and the displaced
--      greaters cascade onto the other paladins (3-way rotations are expected)
--   3. fewest overrides — among equal-rank solutions leave greaters untouched
--   4. stable name order (determinism)
-------------------------------------------------------------------------------

local function setNormal(pally, classID, targetName, blessing)
	if not PallyPower_NormalAssignments[pally] then
		PallyPower_NormalAssignments[pally] = {}
	end
	if not PallyPower_NormalAssignments[pally][classID] then
		PallyPower_NormalAssignments[pally][classID] = {}
	end
	PallyPower_NormalAssignments[pally][classID][targetName] = blessing
	PallyPower:SendNormalBlessings(pally, classID, targetName)
end

-- blessings somebody can supply to this class: whatever a controllable paladin
-- casts, plus the greaters the locked paladins already hold
local function availableBlessings(classID, pallys, ratings, locked)
	local available = {}
	for _, p in ipairs(pallys) do
		for b = 1, 6 do
			if ratings[p].castable[b] then available[b] = true end
		end
	end
	for _, lp in ipairs(locked) do
		local g = PallyPower_Assignments[lp] and PallyPower_Assignments[lp][classID]
		if g and g > 0 then available[g] = true end
	end
	return available
end

-- a member's wishlist without the blessings nobody can supply (the top-N cutoff
-- would spend a slot on them, e.g. Sanctuary with no Protection paladin around),
-- and with Light stripped if there's no Holy paladin to cast it well
local function filteredWishlist(m, hasHolyPaladin, available)
	local out = {}
	for _, b in ipairs(NS.Rules:WishlistForMember(m)) do
		if available[b] and (hasHolyPaladin or b ~= LIGHT) then out[#out + 1] = b end
	end
	return out
end

-- Given a member's wishlist and the paladins' current greaters, decide which
-- blessing each paladin should cast for this member. Returns paladin -> blessing.
local function matchMember(wish, pallys, ratings, greaterOf)
	local N = #pallys
	local W = math.min(N, #wish)
	local assign = {}
	if W == 0 then return assign end

	-- rank of the blessing as the target receives it; falls back to the adjusted
	-- table for callers that don't provide raw (offline harness)
	local function rawOf(p, b)
		local rt = ratings[p]
		return ((rt.raw or rt.r)[b]) or 0
	end

	-- candidate casters per wish slot (order only steers the search; the
	-- comparator below decides the winner)
	local cand = {}
	for i = 1, W do
		local b, list = wish[i], {}
		for _, p in ipairs(pallys) do
			if ratings[p].castable[b] then list[#list + 1] = p end
		end
		tsort(list, function(x, y)
			local rx, ry = rawOf(x, b), rawOf(y, b)
			if rx ~= ry then return rx > ry end
			return x < y
		end)
		cand[i] = list
	end

	-- exhaustive search over every way to seat the top-W wishes (see the
	-- objective in the header comment above)
	local best, bestSum, bestOv, bestCover
	local used, cover, pick = {}, {}, {}
	for i = 1, W do cover[i] = false end

	local function beatsBest(sum, ov)
		if not best then return true end
		for i = 1, W do
			if cover[i] ~= bestCover[i] then return cover[i] end
		end
		if sum ~= bestSum then return sum > bestSum end
		if ov ~= bestOv then return ov < bestOv end
		for i = 1, W do
			local a, b = pick[i] or "", best[i] or ""
			if a ~= b then return a < b end
		end
		return false
	end

	local function dfs(i, sum, ov)
		if i > W then
			if beatsBest(sum, ov) then
				best, bestSum, bestOv, bestCover = {}, sum, ov, {}
				for k = 1, W do best[k], bestCover[k] = pick[k], cover[k] end
			end
			return
		end
		local b = wish[i]
		local seated = false
		for _, p in ipairs(cand[i]) do
			if not used[p] then
				seated = true
				used[p], cover[i], pick[i] = true, true, p
				dfs(i + 1, sum + rawOf(p, b), ov + (greaterOf[p] == b and 0 or 1))
				used[p], cover[i], pick[i] = nil, false, nil
			end
		end
		-- skipping a seatable wish always loses the lexicographic coverage
		-- comparison, so the skip branch only exists when nobody can seat it
		if not seated then
			dfs(i + 1, sum, ov)
		end
	end
	dfs(1, 0, 0)

	for i = 1, W do
		if best and best[i] then assign[best[i]] = wish[i] end
	end
	return assign
end

-- test seam: lets the offline harness exercise the matcher directly with a
-- hand-built scenario (no in-game effect).
Assigner._matchMember = matchMember

-------------------------------------------------------------------------------
-- pass 2 dry run: compute per-member overrides without applying them
-------------------------------------------------------------------------------

local function computeOverrides(members, pallys, ratings, selfOnly, hasHolyPaladin, locked)
	local player = PallyPower.player
	local overrides = {}
	local stats = {overrides = 0, kept = 0}

	D("=== matcher pass (compute) ===")
	for classID = 1, PALLYPOWER_MAXCLASSES do
		local cls = className(classID)

		-- all paladins (controllable + locked) for coverage calculation
		local allPallys = {}
		local greaterOf = {}
		-- members with identical filtered wishlists get identical matches within a
		-- column (greaters are fixed here), so compute each unique wishlist once
		local matchMemo = {}
		for _, p in ipairs(pallys) do
			allPallys[#allPallys + 1] = p
			greaterOf[p] = (PallyPower_Assignments[p] and PallyPower_Assignments[p][classID]) or 0
		end
		for _, p in ipairs(locked) do
			allPallys[#allPallys + 1] = p
			greaterOf[p] = (PallyPower_Assignments[p] and PallyPower_Assignments[p][classID]) or 0
		end

		local available = availableBlessings(classID, pallys, ratings, locked)
		local tanks, others = {}, {}
		for _, m in ipairs(members[classID]) do
			if not m.isPet then
				if m.isTank then tanks[#tanks + 1] = m else others[#others + 1] = m end
			end
		end
		local seq = {}
		for _, m in ipairs(tanks) do seq[#seq + 1] = m end
		for _, m in ipairs(others) do seq[#seq + 1] = m end

		if #seq > 0 and debugMode then
			local parts = {}
			for _, p in ipairs(allPallys) do
				parts[#parts + 1] = shortName(p) .. "=" .. bstr(greaterOf[p])
			end
			D(("  col %s greaters: %s"):format(cls, table.concat(parts, ", ")))
		end

		for _, m in ipairs(seq) do
			local wish = filteredWishlist(m, hasHolyPaladin, available)
			D(("  member %s (%s/%s, tank=%s) wish=[%s]"):format(
				shortName(m.name), m.class, tostring(m.spec), tostring(m.isTank), listStr(wish)))

			if selfOnly then
				local provided = {}
				for _, p in ipairs(allPallys) do
					if p ~= player then
						local g = greaterOf[p]
						if g and g > 0 then provided[g] = true end
					end
				end
				local rt = ratings[player]
				if rt then
					local myGreater = greaterOf[player]
					local N = #allPallys
					local target
					for i = 1, math.min(N, #wish) do
						local b = wish[i]
						if not provided[b] and rt.castable[b] then target = b; break end
					end
					if target and target ~= myGreater then
						overrides[#overrides + 1] = {
							pally = player, classID = classID,
							member = m.name, blessing = target,
							isTank = m.isTank,
						}
						stats.overrides = stats.overrides + 1
						D(("    SELF: %s -> 10min %s on %s"):format(
							shortName(player), bstr(target), shortName(m.name)))
					end
				end
			else
				-- locked paladins can only provide their existing greaters;
				-- they can't cast overrides, so pre-claim their greaters
				-- and match controllable paladins on remaining wishes
				local totalN = #allPallys
				local topNWish = {}
				for i = 1, math.min(totalN, #wish) do topNWish[i] = wish[i] end

				local lockedProvides = {}
				for _, lp in ipairs(locked) do
					local lg = greaterOf[lp]
					if lg and lg > 0 then
						for _, b in ipairs(topNWish) do
							if b == lg and not lockedProvides[lg] then
								lockedProvides[lg] = lp
								break
							end
						end
					end
				end

				local ctrlWish = {}
				for _, b in ipairs(topNWish) do
					if not lockedProvides[b] then
						ctrlWish[#ctrlWish + 1] = b
					end
				end

				if debugMode then
					for b, lp in pairs(lockedProvides) do
						D(("      %s=%s (locked greater)"):format(shortName(lp), bstr(b)))
					end
				end

				local memoKey = table.concat(ctrlWish, ".")
				local assign = matchMemo[memoKey]
				if not assign then
					assign = matchMember(ctrlWish, pallys, ratings, greaterOf)
					matchMemo[memoKey] = assign
				end
				if debugMode then
					for _, p in ipairs(pallys) do
						local b = assign[p]
						if b then
							D(("      %s=%s%s"):format(shortName(p), bstr(b),
								greaterOf[p] == b and " (greater)" or " (override)"))
						end
					end
				end
				for _, p in ipairs(pallys) do
					local want = assign[p]
					local has = greaterOf[p]
					if want and want ~= has then
						overrides[#overrides + 1] = {
							pally = p, classID = classID,
							member = m.name, blessing = want,
							isTank = m.isTank,
						}
						stats.overrides = stats.overrides + 1
						D(("    OVERRIDE: %s -> 10min %s on %s (greater was %s)"):format(
							shortName(p), bstr(want), shortName(m.name), bstr(has)))
					elseif want and want == has then
						stats.kept = stats.kept + 1
					end
				end
			end
		end
	end
	return overrides, stats
end

-------------------------------------------------------------------------------
-- greater promotion: if a paladin overrides >50% of a class to the same
-- blessing, that blessing should be the greater instead
-------------------------------------------------------------------------------

local function promoteGreaters(overrides, pallys, members)
	local count = 0

	D("--- promotion check ---")
	for classID = 1, PALLYPOWER_MAXCLASSES do
		local memberCount = 0
		for _, m in ipairs(members[classID]) do
			if not m.isPet then memberCount = memberCount + 1 end
		end
		if memberCount > 0 then
			for _, pally in ipairs(pallys) do
				local counts = {}
				for _, ov in ipairs(overrides) do
					if ov.pally == pally and ov.classID == classID then
						counts[ov.blessing] = (counts[ov.blessing] or 0) + 1
					end
				end

				local bestBlessing, bestCount = nil, 0
				for b, c in pairs(counts) do
					if c > bestCount then bestBlessing, bestCount = b, c end
				end

				if bestBlessing and bestCount > memberCount / 2 then
					local current = PallyPower_Assignments[pally]
						and PallyPower_Assignments[pally][classID] or 0
					if bestBlessing ~= current then
						local conflict = nil
						for _, p in ipairs(pallys) do
							if p ~= pally then
								local g = PallyPower_Assignments[p]
									and PallyPower_Assignments[p][classID] or 0
								if g == bestBlessing then conflict = p; break end
							end
						end

						if conflict then
							write(pally, classID, bestBlessing)
							write(conflict, classID, current)
							D(("  PROMOTE-SWAP col %s: %s %s->%s, %s %s->%s (%d/%d)"):format(
								className(classID),
								shortName(pally), bstr(current), bstr(bestBlessing),
								shortName(conflict), bstr(bestBlessing), bstr(current),
								bestCount, memberCount))
						else
							write(pally, classID, bestBlessing)
							D(("  PROMOTE col %s: %s %s->%s (%d/%d)"):format(
								className(classID), shortName(pally),
								bstr(current), bstr(bestBlessing),
								bestCount, memberCount))
						end
						count = count + 1
					end
				end
			end
		end
	end
	if count == 0 then D("  no promotions needed") end
	return count
end

-------------------------------------------------------------------------------
-- greater reseat: within each class column, permute WHO holds WHICH of the
-- already-chosen greater blessings when that reduces 10-min overrides.
--
-- Safe by construction: the matcher's coverage and rank objectives never read
-- the greaters (greaterOf only feeds the fewest-overrides tiebreak), so a
-- reseat can never change which blessings a member receives or at what rank —
-- it only converts forced 10-min casts back into free greaters. Pass 1 places
-- blessings by column-level ratings and is blind to Pass-2 demand; promotion
-- only repairs >50% majorities. This catches minority-demand columns, e.g.
-- 2 enh shamans out of 5 needing Might from the Improved-Might paladin: his
-- greater must then be Wisdom (freeing Kings/Salv for the others), not Kings.
-------------------------------------------------------------------------------

local function reseatGreaters(members, pallys, ratings, hasHolyPaladin, locked)
	local totalMoves = 0

	D("--- reseat check ---")
	if #pallys < 2 then
		D("  skipped: fewer than 2 controllable paladins")
		return 0
	end

	for classID = 1, PALLYPOWER_MAXCLASSES do
		-- current greaters; locked paladins shape the wishlists but never move
		local greaterOf = {}
		for _, p in ipairs(pallys) do
			greaterOf[p] = (PallyPower_Assignments[p] and PallyPower_Assignments[p][classID]) or 0
		end
		local lockedGreater = {}
		for _, lp in ipairs(locked) do
			lockedGreater[lp] = (PallyPower_Assignments[lp] and PallyPower_Assignments[lp][classID]) or 0
		end

		-- unique controllable wishlists with multiplicity (same derivation as
		-- computeOverrides; locked contributions are constant under a reseat)
		local totalN = #pallys + #locked
		local available = availableBlessings(classID, pallys, ratings, locked)
		local wishlists, seen = {}, {}
		for _, m in ipairs(members[classID]) do
			if not m.isPet then
				local wish = filteredWishlist(m, hasHolyPaladin, available)
				local topNWish = {}
				for i = 1, math.min(totalN, #wish) do topNWish[i] = wish[i] end
				local lockedProvides = {}
				for _, lp in ipairs(locked) do
					local lg = lockedGreater[lp]
					if lg and lg > 0 then
						for _, b in ipairs(topNWish) do
							if b == lg then lockedProvides[lg] = true; break end
						end
					end
				end
				local ctrlWish = {}
				for _, b in ipairs(topNWish) do
					if not lockedProvides[b] then ctrlWish[#ctrlWish + 1] = b end
				end
				local key = table.concat(ctrlWish, ".")
				local wl = seen[key]
				if not wl then
					wl = {wish = ctrlWish, n = 0}
					seen[key] = wl
					wishlists[#wishlists + 1] = wl
				end
				wl.n = wl.n + 1
			end
		end

		if #wishlists > 0 then
			local function evalOverrides(g)
				local total = 0
				for _, wl in ipairs(wishlists) do
					local assign = matchMember(wl.wish, pallys, ratings, g)
					local ov = 0
					for _, p in ipairs(pallys) do
						local want = assign[p]
						if want and want ~= g[p] then ov = ov + 1 end
					end
					total = total + ov * wl.n
				end
				return total
			end

			local cur = evalOverrides(greaterOf)
			if cur > 0 then
				local best, bestG = cur, nil

				if #pallys <= 5 then
					-- exact: every castability-respecting permutation of the
					-- column's current greater multiset over the pool
					local vals, taken, cand = {}, {}, {}
					for i, p in ipairs(pallys) do vals[i] = greaterOf[p] end
					local function permute(i)
						if i > #pallys then
							local c = evalOverrides(cand)
							if c < best then
								best = c
								bestG = {}
								for _, p in ipairs(pallys) do bestG[p] = cand[p] end
							end
							return
						end
						local p = pallys[i]
						for k, v in ipairs(vals) do
							if not taken[k] and (v == 0 or ratings[p].castable[v]) then
								taken[k], cand[p] = true, v
								permute(i + 1)
								taken[k], cand[p] = nil, nil
							end
						end
					end
					permute(1)
				else
					-- large pools: pairwise-swap hill climb (each accepted swap
					-- strictly lowers the column's override count, so it terminates)
					local g = {}
					for _, p in ipairs(pallys) do g[p] = greaterOf[p] end
					local improved = true
					while improved do
						improved = false
						for i = 1, #pallys - 1 do
							for j = i + 1, #pallys do
								local a, b = pallys[i], pallys[j]
								local ga, gb = g[a], g[b]
								if ga ~= gb
									and (gb == 0 or ratings[a].castable[gb])
									and (ga == 0 or ratings[b].castable[ga]) then
									g[a], g[b] = gb, ga
									local c = evalOverrides(g)
									if c < best then
										best = c
										improved = true
									else
										g[a], g[b] = ga, gb
									end
								end
							end
						end
					end
					if best < cur then bestG = g end
				end

				if bestG then
					local parts = {}
					for _, p in ipairs(pallys) do
						if bestG[p] ~= greaterOf[p] then
							parts[#parts + 1] = ("%s %s->%s"):format(
								shortName(p), bstr(greaterOf[p]), bstr(bestG[p]))
							write(p, classID, bestG[p])
							totalMoves = totalMoves + 1
						end
					end
					D(("  RESEAT col %s: %s (%d -> %d overrides)"):format(
						className(classID), table.concat(parts, ", "), cur, best))
				end
			end
		end
	end

	if totalMoves == 0 then D("  no reseats needed") end
	return totalMoves
end

-------------------------------------------------------------------------------
-- wasted greater: when a paladin gives every member of a class a 10-min
-- blessing, his 30-min greater of that class reaches nobody (two paladins of
-- different specs is the usual case: one each is no >50% majority, so the
-- promotion leaves it). One of those blessings becomes the greater - the
-- tank's first, else the most common - and its 10-min casts are dropped.
-------------------------------------------------------------------------------
local TIE_ORDER = {[6] = 1, [3] = 2, [2] = 3, [1] = 4, [5] = 5, [4] = 6}
local function fixWastedGreaters(overrides, pallys, members, locked)
	local fixed = 0
	for classID = 1, PALLYPOWER_MAXCLASSES do
		local total, hasPet, hasTank = 0, false, false
		for _, m in ipairs(members[classID]) do
			if m.isPet then hasPet = true else total = total + 1 end
			if m.isTank then hasTank = true end
		end
		if total > 0 and not hasPet then
			for _, pally in ipairs(pallys) do
				local covered, counts, tankWants, n = {}, {}, nil, 0
				for _, ov in ipairs(overrides) do
					if ov.pally == pally and ov.classID == classID and not covered[ov.member] then
						covered[ov.member] = true
						n = n + 1
						counts[ov.blessing] = (counts[ov.blessing] or 0) + 1
						if ov.isTank and not tankWants then tankWants = ov.blessing end
					end
				end
				local current = PallyPower_Assignments[pally] and PallyPower_Assignments[pally][classID] or 0
				-- Salvation as the 30-min blessing while some members get a 10-min one from
				-- the same paladin: turn it round when that costs no extra cast - the other
				-- blessing for 30 minutes, Salvation for 10 on those who had it.
				if current == 4 and n > 0 and n < total then
					local taken = {}
					for _, p in ipairs(pallys) do
						if p ~= pally then
							taken[PallyPower_Assignments[p] and PallyPower_Assignments[p][classID] or 0] = true
						end
					end
					local best, bestCount = nil, 0
					for b, c in pairs(counts) do
						if not taken[b] and (c > bestCount or (c == bestCount and best and TIE_ORDER[b] < TIE_ORDER[best])) then
							best, bestCount = b, c
						end
					end
					if best and (total - n) <= bestCount then
						write(pally, classID, best)
						for i = #overrides, 1, -1 do
							local ov = overrides[i]
							if ov.pally == pally and ov.classID == classID and ov.blessing == best then
								table.remove(overrides, i)
							end
						end
						for _, m in ipairs(members[classID]) do
							if not m.isPet and not covered[m.name] then
								overrides[#overrides + 1] = {
									pally = pally, classID = classID,
									member = m.name, blessing = 4,
									isTank = m.isTank,
								}
							end
						end
						fixed = fixed + 1
						D(("  SALV-SWAP col %s: %s greater Salv->%s"):format(
							className(classID), shortName(pally), bstr(best)))
					end
				elseif n == total and current ~= 0 and not (locked and locked[pally]) then
					local taken = {}
					for _, p in ipairs(pallys) do
						if p ~= pally then
							taken[PallyPower_Assignments[p] and PallyPower_Assignments[p][classID] or 0] = true
						end
					end
					local best, bestCount = nil, 0
					if tankWants and not taken[tankWants] then
						best = tankWants
					else
						for b, c in pairs(counts) do
							-- a class with a tank never gets Salvation as its 30-min blessing:
							-- it stays a 10-min cast on those who want it
							-- on equal counts the 30-min slot goes by TIE_ORDER: Sanctuary first,
							-- Salvation last (a protection paladin without the main tank mark is
							-- no "tank" here, and he must not get Salvation for 30 minutes)
							if not taken[b] and not (hasTank and b == 4) and (c > bestCount or (c == bestCount and best and TIE_ORDER[b] < TIE_ORDER[best])) then
								best, bestCount = b, c
							end
						end
					end
					if best and best ~= current then
						write(pally, classID, best)
						for i = #overrides, 1, -1 do
							local ov = overrides[i]
							if ov.pally == pally and ov.classID == classID and ov.blessing == best then
								table.remove(overrides, i)
							end
						end
						fixed = fixed + 1
						D(("  WASTED col %s: %s greater %s->%s"):format(
							className(classID), shortName(pally), bstr(current), bstr(best)))
					end
				end
			end
		end
	end
	return fixed
end

-------------------------------------------------------------------------------
-- apply overrides (tanks first)
-------------------------------------------------------------------------------

local function applyOverrides(overrides)
	tsort(overrides, function(a, b)
		if a.isTank and not b.isTank then return true end
		if b.isTank and not a.isTank then return false end
		return false
	end)

	for _, ov in ipairs(overrides) do
		setNormal(ov.pally, ov.classID, ov.member, ov.blessing)
	end
	return #overrides, 0
end

-- Wipe existing 10-min (normal) overrides for the paladins this run manages so a
-- Smart-Assign rebuilds from a clean slate instead of layering on top of stale
-- manual overrides. `managed` = just the local player in self-only mode, else the
-- whole controllable pool. Each removed entry is nil'd locally and re-broadcast as
-- a clear: SendNormalBlessings sends `NASSIGN <pally> <class> <target> 0` for a nil
-- value, which receivers map back to "no override" (SetNormalBlessings maps 0->nil).
-- Keys are collected before mutating so we don't delete-while-iterating.
local function clearManagedNormals(pallys, selfOnly)
	if not PallyPower_NormalAssignments then return 0 end
	local managed = selfOnly and { PallyPower.player } or pallys
	local cleared = 0
	for _, pally in ipairs(managed) do
		local classes = PallyPower_NormalAssignments[pally]
		if classes then
			local removals = {}
			for classID, targets in pairs(classes) do
				for target in pairs(targets) do
					removals[#removals + 1] = { classID, target }
				end
			end
			for _, rm in ipairs(removals) do
				classes[rm[1]][rm[2]] = nil
				PallyPower:SendNormalBlessings(pally, rm[1], rm[2])
				cleared = cleared + 1
			end
		end
	end
	return cleared
end

-------------------------------------------------------------------------------
-- entry point
-------------------------------------------------------------------------------

function Assigner:CanAssignRaid()
	if PallyPower:CheckLeader(PallyPower.player) then return true end
	if NS.GetPPLeader() == false then return true end
	if PallyPower.opt and PallyPower.opt.freeassign then return true end
	return false
end

-- Warn when a paladin who is the strictly-best caster of an Improved blessing (Might/Wisdom
-- are the only rating-boosting talents) is LOCKED out of the controllable pool — SmartAssign
-- can only assign controllable paladins, so a weaker caster ends up supplying that buff. This
-- surfaces the otherwise-silent "Free Assignment off" failure (see CLAUDE.md diagnostic).
local IMPROVED_BLESSINGS = { {2, "Might"}, {1, "Wisdom"} }
local function warnLockedImproved(pallys, ratings, locked)
	if #locked == 0 then return end
	local bestCtrl = {}
	for _, ib in ipairs(IMPROVED_BLESSINGS) do
		local slot = ib[1]
		bestCtrl[slot] = -math.huge
		for _, p in ipairs(pallys) do
			if ratings[p].castable[slot] and ratings[p].r[slot] > bestCtrl[slot] then
				bestCtrl[slot] = ratings[p].r[slot]
			end
		end
	end
	for _, lp in ipairs(locked) do
		local info = AllPallys[lp]
		local blessings = {}
		for _, ib in ipairs(IMPROVED_BLESSINGS) do
			local slot, label = ib[1], ib[2]
			local talent = info and info[slot] and NS.Rules:Talent(lp, slot) or 0
			if talent > 0 and ratings[lp].castable[slot] and ratings[lp].r[slot] > bestCtrl[slot] then
				blessings[#blessings + 1] = label
			end
		end
		if #blessings > 0 then
			NS.Print(("%s has Improved %s but isn't controllable — its stronger buff won't be used. Ask them to enable Free Assignment."):format(
				shortName(lp), table.concat(blessings, "/")))
			D(("  warn: locked %s better at %s than controllable pool"):format(
				shortName(lp), table.concat(blessings, "/")))
		end
	end
end

function Assigner:Run(pvp, noSalvHeals, hunterSalv, meleeKings)
	if InCombatLockdown() then return end
	pvp = pvp and true or false
	-- the saved switches of the three buttons (UI:ToggleMode) apply to every run
	local sw = NS.opts or {}
	noSalvHeals = (noSalvHeals or sw.noSalvHeals) and true or false
	hunterSalv = (hunterSalv or sw.hunterSalv) and true or false
	meleeKings = (meleeKings or sw.meleeKings) and true or false

	if debugMode then wipe(debugLog) end

	-- Auto-refresh the info flyout ~1s after a Smart-Assign so its active tab
	-- (Blessings report / Debug trace) reflects the new assignments without a
	-- manual Refresh. Assignments finish applying by ~0.5s, so 1s is settled.
	C_Timer.After(1, function()
		if NS.InfoPanel and NS.InfoPanel.RefreshActive then NS.InfoPanel:RefreshActive() end
	end)

	local selfOnly = not self:CanAssignRaid()

	D("========== SmartAssign starting ==========")
	D("selfOnly=" .. tostring(selfOnly) .. " pvp=" .. tostring(pvp))

	if NS.opts.useHeuristics then
		NS.Heuristics:RebuildGroupIndex()
		NS.Heuristics:SweepGroup()
	end
	NS.Broadcast:RequestAll()

	-- the local player's own talents are always readable — register own spec
	-- synchronously so "self unknown" can never skew a run (the login path only
	-- registers on talent events; see Core.RegisterSelfSpec)
	if NS.Addon and NS.Addon.RegisterSelfSpec then NS.Addon:RegisterSelfSpec() end

	D("--- inferring paladin specs from PP talent data ---")
	inferPaladinSpecs()

	D("--- building paladins ---")
	local pallys, ratings, locked = buildPaladins()
	if #pallys == 0 then
		NS.Print("No controllable paladins found.")
		return
	end
	D("paladins: " .. table.concat(pallys, ", ") .. " (count=" .. #pallys .. ")")
	if #locked > 0 then
		D("locked: " .. table.concat(locked, ", ") .. " (count=" .. #locked .. ")")
	end

	-- check all paladins (controllable + locked) for Holy spec
	local hasHolyPaladin = false
	for _, p in ipairs(pallys) do
		if ratings[p].spec == "HOLY" then hasHolyPaladin = true; break end
	end
	if not hasHolyPaladin then
		for _, p in ipairs(locked) do
			if ratings[p].spec == "HOLY" then hasHolyPaladin = true; break end
		end
	end
	D("hasHolyPaladin=" .. tostring(hasHolyPaladin))

	-- pre-assign warning: a strictly-better Improved-blessing caster locked out of the pool
	if not selfOnly then warnLockedImproved(pallys, ratings, locked) end

	D("--- building roster ---")
	local members, ctx = self:BuildRoster()

	if #ctx.unknownNames > 0 then
		local shown = {}
		for i = 1, math.min(5, #ctx.unknownNames) do shown[i] = ctx.unknownNames[i] end
		if #ctx.unknownNames > 5 then shown[#shown + 1] = "+" .. (#ctx.unknownNames - 5) .. " more" end
		NS.Print(("%d spec(s) uncertain (%s) — /ppsmart specs to review"):format(
			#ctx.unknownNames, table.concat(shown, ", ")))
	end

	-- PvP: demote Salvation to the bottom of every wishlist for the duration of
	-- this pass (column voting + the per-member matcher both read WishlistForGroup).
	-- Cleared right after the synchronous computation below; the deferred broadcast
	-- and applyOverrides reuse already-computed results, so they don't need it.
	NS.Rules.pvpMode = pvp
	if pvp then D("PvP mode: Salvation demoted to bottom priority") end
	-- sticky until the next run (the blessing report reads the same wishlists)
	NS.Rules.noSalvHealsMode = noSalvHeals
	NS.Rules.hunterSalvMode = hunterSalv
	-- "Melee: Kings" button: only with one or two paladins, and a Kings caster
	do
		local total, kings = #pallys + #locked, false
		for _, list in ipairs({pallys, locked}) do
			for _, p in ipairs(list) do
				if ratings[p].castable[3] then kings = true end
			end
		end
		NS.Rules.meleeKingsMode = (meleeKings and total <= 2 and kings) and true or false
		if NS.Rules.meleeKingsMode then
			D(("Melee Kings mode: %d paladin(s) -> melee get Kings in place of Might"):format(total))
		elseif meleeKings then
			D(("Melee Kings asked but not applied: %d paladin(s), Kings caster=%s"):format(total, tostring(kings)))
		end
	end
	if hunterSalv then D("Hunter Salvation mode: hunters want Salvation > Kings > Might") end
	if noSalvHeals then D("No Salvation Heals mode: Salvation removed from healer wishlists") end

	D("--- building column priority lists ---")
	local columnLists = {}
	for classID = 1, PALLYPOWER_MAXCLASSES do
		columnLists[classID] = self:BuildColumnList(classID, members[classID])
	end

	if not hasHolyPaladin then
		for classID = 1, PALLYPOWER_MAXCLASSES do
			local out = {}
			for _, b in ipairs(columnLists[classID]) do
				if b ~= LIGHT then out[#out + 1] = b end
			end
			columnLists[classID] = out
		end
		D("no Holy paladin -> Light removed from all column priority lists")
	end

	if not selfOnly then
		PallyPower:ClearAssignments(PallyPower.player)
		PallyPower:SendMessage("CLEAR")
	end

	-- Clean slate for 10-min overrides on the paladins we manage. ClearAssignments
	-- above only wipes normals for self (or everyone when we're the leader), so this
	-- fills the gaps: self-only mode, and the rest of the controllable pool for a
	-- non-leader assigner. Pass 2 then re-adds only the overrides it computes.
	local clearedNormals = clearManagedNormals(pallys, selfOnly)
	D(("--- cleared %d stale 10-min override(s) (selfOnly=%s) ---")
		:format(clearedNormals, tostring(selfOnly)))

	D("--- assigning greaters (pass 1) ---")
	assignColumns(columnLists, pallys, ratings, members, locked)

	-- promotion loop: compute per-member overrides, then check if any paladin
	-- is overriding >50% of a class to the same blessing — if so, promote that
	-- blessing to the greater and recompute
	D("--- computing per-member coverage ---")
	local overrides, stats
	local totalPromotions = 0
	if not selfOnly then
		local promoted
		local round = 0
		repeat
			round = round + 1
			overrides, stats = computeOverrides(members, pallys, ratings, false, hasHolyPaladin, locked)
			promoted = promoteGreaters(overrides, pallys, members)
			totalPromotions = totalPromotions + promoted
			if promoted > 0 then
				D(("  promotion round %d (%d swaps), recomputing"):format(round, promoted))
			end
		until promoted == 0 or round >= 3
		if promoted > 0 then
			overrides, stats = computeOverrides(members, pallys, ratings, false, hasHolyPaladin, locked)
		end

		-- reseat: Pass 1 seats blessings by column ratings, blind to Pass-2
		-- demand, and promotion only repairs >50% majorities. Re-permuting who
		-- holds which greater can only trade 10-min casts for free greaters
		-- (the matcher's coverage/rank objectives never read the greaters), so
		-- any override-reducing permutation is a strict win.
		local reseated = reseatGreaters(members, pallys, ratings, hasHolyPaladin, locked)
		if reseated > 0 then
			D(("  reseat moved %d greater(s), recomputing"):format(reseated))
			overrides, stats = computeOverrides(members, pallys, ratings, false, hasHolyPaladin, locked)
		end
	else
		overrides, stats = computeOverrides(members, pallys, ratings, true, hasHolyPaladin, locked)
	end

	if not selfOnly then
		fixWastedGreaters(overrides, pallys, members, locked)
	end

	NS.Rules.pvpMode = false  -- all wishlist consumers done; restore normal order

	PallyPower:UpdateRoster()

	C_Timer.After(0.25, function()
		if not selfOnly then
			for name in pairs(AllPallys) do
				local s = ""
				local info = PallyPower_Assignments[name]
				for i = 1, PALLYPOWER_MAXCLASSES do
					if not info or not info[i] or info[i] == 0 then
						s = s .. "n"
					else
						s = s .. info[i]
					end
				end
				PallyPower:SendMessage("PASSIGN " .. name .. "@" .. s)
			end
		else
			local info = PallyPower_Assignments[PallyPower.player]
			if info then
				local s = ""
				for i = 1, PALLYPOWER_MAXCLASSES do
					if not info[i] or info[i] == 0 then
						s = s .. "n"
					else
						s = s .. info[i]
					end
				end
				PallyPower:SendMessage("PASSIGN " .. PallyPower.player .. "@" .. s)
			end
		end

		C_Timer.After(0.25, function()
			local applied = applyOverrides(overrides)

			PallyPower:UpdateLayout()
			PallyPower:UpdateRoster()

			local modeLabel = selfOnly and " |cffff9900(self only)|r" or ""
			local pvpLabel = pvp and " |cff33ccff(PvP: Salv last)|r" or ""
			if noSalvHeals then pvpLabel = pvpLabel .. " |cff33ccff(heals: no Salv)|r" end
			if hunterSalv then pvpLabel = pvpLabel .. " |cff33ccff(hunters: Salv)|r" end
			if NS.Rules.meleeKingsMode then pvpLabel = pvpLabel .. " |cff33ccff(melee: Kings)|r" end
			local lightLabel = (not hasHolyPaladin) and " |cffff9900(no Holy: Light off)|r" or ""
			local promoLabel = totalPromotions > 0
				and (" |cff44dd44(%d promoted)|r"):format(totalPromotions) or ""
			lastSummary = ("%d paladin(s), %d member(s).%s%s Overrides: %d%s%s. Specs: %d/%d.")
				:format(#pallys, ctx.total, modeLabel, pvpLabel, applied,
					promoLabel, lightLabel,
					ctx.known, ctx.total)
			NS.Print(lastSummary)

			D("========== SmartAssign done ==========")

			NS.History:Log("|cff44dd44SmartAssign|r: " .. lastSummary)
			if NS.PriorityPanel:IsShown() then
				NS.PriorityPanel:RefreshCounts()
			end
		end)
	end)
end
