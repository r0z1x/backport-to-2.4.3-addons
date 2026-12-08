-- SpecRegistry: persistent per-character (GUID) spec/role memory.
-- Confidence ordering guarantees a weaker source never overwrites a stronger one.

local ADDON_NAME, NS = ...
-- 2.4.3: the per-file addon private table (2nd vararg) doesn't exist on 8606; share one global.
NS = NS or PallyPowerSmartNS or {}
PallyPowerSmartNS = NS

local Registry = {}
NS.Registry = Registry

local CONF = NS.CONFIDENCE

function Registry:Get(guid)
	return guid and NS.db.specs[guid] or nil
end

-- src is one of NS.CONFIDENCE keys
function Registry:SetSpec(guid, name, class, spec, src)
	if not guid or not class then return false end
	-- guardrail: never store a spec that isn't valid for the class (a bad
	-- broadcast or wire glitch would otherwise stick forever — e.g. a hunter
	-- labeled PROT is never corrected, since hunters are never re-detected)
	if spec and NS.Rules and not NS.Rules:IsSpecValid(class, spec) then
		return false, false
	end
	local entry = NS.db.specs[guid]
	local newConf = CONF[src] or 0
	if entry then
		local oldConf = CONF[entry.src] or 0
		if newConf < oldConf then return false, false end
		-- same-or-higher confidence refreshes the entry
		entry.name, entry.class = name or entry.name, class
		local changed = spec ~= entry.spec
		if changed then entry.spec = spec end
		entry.src, entry.when = src, time()
		return true, changed
	end
	NS.db.specs[guid] = {name = name, class = class, spec = spec, src = src, when = time()}
	return true, true
end

-- role override: "TANK", "DPS" (force not-tank), or nil (auto from raid flags)
function Registry:SetRoleOverride(guid, name, class, role)
	if not guid then return end
	local entry = NS.db.specs[guid]
	if not entry then
		entry = {name = name, class = class, src = "default", when = time()}
		NS.db.specs[guid] = entry
	end
	entry.role = role
end

function Registry:ClearSpec(guid)
	local entry = NS.db.specs[guid]
	if entry then
		entry.spec, entry.src = nil, "default"
	end
end

-- resolved view used by the assigner and the menus
-- returns spec (or nil), srcKey, roleOverride
function Registry:Resolve(guid)
	local entry = guid and NS.db.specs[guid]
	if not entry then return nil, "default", nil end
	return entry.spec, entry.src or "default", entry.role
end

-- inspect data older than this is considered stale and worth re-checking
local INSPECT_TTL = 30 * 60

function Registry:NeedsInspect(guid)
	local entry = NS.db.specs[guid]
	if not entry then return true end
	if entry.src == "manual" then return false end
	if entry.src == "inspect" and entry.when and (time() - entry.when) < INSPECT_TTL then
		return false
	end
	return true
end
