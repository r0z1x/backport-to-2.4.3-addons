-- The widgets of the 2.4.3 layer: every object MRT creates keeps the methods of the client, and the missing or
-- changed ones lie over them. Lines and animation groups do not exist on 2.4.3 and are made here.

local G = _G
local E = MRT243.env
local MEDIA, fileOf, atlasOf, fixText = MRT243.MEDIA, MRT243.FileOf, MRT243.AtlasOf, MRT243.FixText

local type, pairs, select, unpack, tonumber, tostring, setmetatable, getmetatable = type, pairs, select, unpack, tonumber, tostring, setmetatable, getmetatable
local floor, max, min, sqrt, cos, sin, rad = math.floor, math.max, math.min, math.sqrt, math.cos, math.sin, math.rad
local strfind, strmatch, gsub, format = string.find, string.match, string.gsub, string.format

local function noop() end

local wrap, CreateAnimationGroup, CreateLine

-- [method] = function(orig, methods) return the method to lay over end; orig is nil when the client has none
local ALL, TEXTURE, STRING, FRAME, BUTTON, EDIT, SLIDER, COOLDOWN, TIP = {}, {}, {}, {}, {}, {}, {}, {}, {}

local function add(kind, name, func)
	kind[name] = function() return func end
end
local function addNoop(kind, ...)
	for i = 1, select("#", ...) do
		kind[select(i, ...)] = function(orig) return orig or noop end
	end
end

--------------------------------------------------------------------------------
-- All
--------------------------------------------------------------------------------
add(ALL, "SetSize", function(self, w, h)
	self:SetWidth(w or 0)
	self:SetHeight(h or w or 0)
end)
add(ALL, "GetSize", function(self)
	return self:GetWidth(), self:GetHeight()
end)
add(ALL, "SetShown", function(self, shown)
	if shown then self:Show() else self:Hide() end
end)
ALL.SetPoint = function(orig)
	return function(self, point, a, b, c, d)
		if type(a) == "number" then
			return orig(self, point, self:GetParent(), point, a, b or 0)
		elseif type(b) == "number" then
			return orig(self, point, a, point, b, c or 0)
		elseif b == nil and c == nil then
			if a == nil then
				return orig(self, point)
			end
			return orig(self, point, a)
		end
		return orig(self, point, a, b or point, c or 0, d or 0)
	end
end
add(ALL, "AdjustPointsOffset", function(self, x, y)
	for i = 1, self:GetNumPoints() do
		local p, rel, rp, px, py = self:GetPoint(i)
		self:SetPoint(p, rel, rp, px + x, py + y)
	end
end)
local function scaleOf(self)
	return (self.GetEffectiveScale and self or self:GetParent()):GetEffectiveScale()
end
add(ALL, "IsMouseOver", function(self, top, bottom, left, right)
	local l, r, t, b = self:GetLeft(), self:GetRight(), self:GetTop(), self:GetBottom()
	if not l or not t or not r or not b or not self:IsVisible() then
		return false
	end
	local x, y = GetCursorPosition()
	local s = scaleOf(self)
	x, y = x / s, y / s
	return x >= l + (left or 0) and x <= r + (right or 0) and y <= t + (top or 0) and y >= b + (bottom or 0)
end)
add(ALL, "GetScaledRect", function(self)
	local s = scaleOf(self)
	return (self:GetLeft() or 0) * s, (self:GetBottom() or 0) * s, self:GetWidth() * s, self:GetHeight() * s
end)
add(ALL, "IsForbidden", function() return false end)
add(ALL, "IsAnchoringSecret", function() return false end)
add(ALL, "CreateAnimationGroup", function(self)
	return CreateAnimationGroup(self)
end)
ALL.SetAlpha = function(orig)
	return function(self, alpha) return orig(self, max(0, min(1, alpha or 1))) end
end
ALL.IsShown = function(orig)
	return function(self) return orig(self) and true or false end
end
ALL.IsVisible = function(orig)
	return function(self) return orig(self) and true or false end
end
ALL.GetParent = function(orig)
	return function(self)
		local parent = orig(self)
		if parent == G.UIParent then
			return E.UIParent
		end
		return parent
	end
end
addNoop(ALL, "SetSnapToPixelGrid", "SetTexelSnappingBias", "SetIgnoreParentScale", "SetIgnoreParentAlpha", "SetPropagateMouseClicks", "SetPropagateMouseMotion")

--------------------------------------------------------------------------------
-- Textures
--------------------------------------------------------------------------------
TEXTURE.SetColorTexture = function(_, methods)
	return function(self, r, g, b, a)
		return methods.SetTexture(self, r or 0, g or 0, b or 0, a or 1)
	end
end
TEXTURE.SetTexture = function(orig)
	return function(self, tex, g, b, a)
		if type(tex) == "number" and type(g) == "number" and type(b) == "number" then
			return orig(self, tex, g, b, a or 1)
		elseif tex == nil or tex == "" then
			return orig(self, nil)
		end
		return orig(self, fileOf(tex))
	end
end
TEXTURE.SetAtlas = function(_, methods)
	return function(self, name)
		local tex = atlasOf(name)
		self.mrtAtlas = name
		if not tex then
			return methods.SetTexture(self, nil)
		end
		methods.SetTexture(self, unpack(tex))
		if type(tex[1]) == "string" then
			self:SetTexCoord(0, 1, 0, 1)
		end
	end
end
add(TEXTURE, "GetAtlas", function(self) return self.mrtAtlas end)
TEXTURE.SetGradient = function(orig, methods)
	return function(self, orientation, c1, c2, ...)
		if type(c1) == "table" then
			return methods.SetGradientAlpha(self, orientation, c1.r, c1.g, c1.b, c1.a or 1, c2.r, c2.g, c2.b, c2.a or 1)
		end
		return orig(self, orientation, c1, c2, ...)
	end
end
add(TEXTURE, "SetDesaturation", function(self, value)
	self:SetDesaturated(value and value > 0)
end)
add(TEXTURE, "SetRotation", function(self, angle)
	local c, s = cos(angle or 0), sin(angle or 0)
	local function at(x, y)
		return 0.5 + x * c - y * s, 0.5 + x * s + y * c
	end
	local ulx, uly = at(-0.5, -0.5)
	local llx, lly = at(-0.5, 0.5)
	local urx, ury = at(0.5, -0.5)
	local lrx, lry = at(0.5, 0.5)
	self:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end)
add(TEXTURE, "GetNumMaskTextures", function() return 0 end)
addNoop(TEXTURE, "SetMask", "AddMaskTexture", "RemoveMaskTexture", "GetMaskTexture", "SetHorizTile", "SetVertTile")

--------------------------------------------------------------------------------
-- Font strings
--------------------------------------------------------------------------------
local function fontObject(font)
	if type(font) == "string" then
		return G[font] or G.GameFontNormal
	end
	return font
end
local function makeSetFont(orig)
	return function(self, file, size, flags)
		if type(size) ~= "number" or size <= 0 then
			size = 12
		end
		if not file or not orig(self, MRT243.MovedPath(file), size, flags or "") then
			orig(self, "Fonts\\FRIZQT__.TTF", size, flags or "")
		end
		return 1
	end
end
local function makeSetFontObject(orig)
	return function(self, font) return orig(self, fontObject(font)) end
end
STRING.SetFont = function(orig)
	local set = makeSetFont(orig)
	return function(self, file, size, flags)
		self.mrtFontSize = size
		return set(self, file, type(size) == "number" and size * (self.mrtFontScale or 1) or size, flags)
	end
end
-- a string has no scale of its own: its letters are made bigger
add(STRING, "SetScale", function(self, scale)
	local file, size, flags = self:GetFont()
	if not file or not scale or scale <= 0 then
		return
	end
	self.mrtFontSize = self.mrtFontSize or size
	self.mrtFontScale = scale
	self:SetFont(file, self.mrtFontSize, flags)
end)
add(STRING, "GetScale", function(self) return self.mrtFontScale or 1 end)
STRING.SetFontObject = makeSetFontObject
STRING.SetText = function(orig)
	return function(self, text)
		if not self:GetFont() then
			self:SetFontObject(G.GameFontNormal)
		end
		if text == nil then
			text = ""
		end
		return orig(self, fixText(tostring(text)))
	end
end
add(STRING, "SetFormattedText", function(self, ...)
	return self:SetText(format(...))
end)
add(STRING, "GetUnboundedStringWidth", function(self) return self:GetStringWidth() end)
add(STRING, "GetWrappedWidth", function(self) return min(self:GetStringWidth(), self:GetWidth()) end)
add(STRING, "IsTruncated", function(self)
	local w = self:GetWidth()
	if not w or w <= 0 or self:GetStringWidth() <= w + 0.5 then
		return false
	end
	local _, size = self:GetFont()
	local lines = max(1, floor((self:GetHeight() or 0) / (size or 12)))
	return self:GetStringWidth() > w * lines
end)
add(STRING, "GetNumLines", function(self)
	local _, size = self:GetFont()
	return max(1, floor(self:GetStringHeight() / (size or 12) + 0.5))
end)
add(STRING, "GetLineHeight", function(self)
	local _, size = self:GetFont()
	return size or 12
end)
STRING.SetHeight = function(orig)
	return function(self, h)
		self.mrtHeight = h and h > 0
		return orig(self, h or 0)
	end
end
-- there is no switch for the wrap: a string that must stay on one line is made one line high
STRING.SetWordWrap = function(_, methods)
	return function(self, wrapped)
		if self.mrtHeight then
			return
		end
		if wrapped then
			methods.SetHeight(self, 0)
		else
			local _, size = self:GetFont()
			methods.SetHeight(self, (size or 12) + 2)
		end
	end
end
addNoop(STRING, "SetMaxLines", "SetTextScale", "SetFixedColor")

--------------------------------------------------------------------------------
-- Frames
--------------------------------------------------------------------------------
local function eventHandler(user)
	return function(self, event, unit, ...)
		local units = self.mrtUnits and self.mrtUnits[event]
		if units and unit ~= units[1] and unit ~= units[2] then
			return
		end
		return user(self, event, unit, ...)
	end
end
local function textHandler(user)
	return function(self)
		-- 2.4.3 does not tell whether the player typed the text
		local isUser = self:GetText() ~= self.mrtText
		if isUser then
			self.mrtText = false
		end
		return user(self, isUser)
	end
end
-- a modern frame listens to the mouse as soon as it has a handler for it, here it has to be told
local MOUSE = { OnMouseDown = true, OnMouseUp = true, OnEnter = true, OnLeave = true, OnClick = true, OnDragStart = true, OnReceiveDrag = true }
FRAME.SetScript = function(orig, methods)
	return function(self, name, func)
		local scripts = self.mrtScripts
		if not scripts then
			scripts = {}
			self.mrtScripts = scripts
		end
		scripts[name] = func or nil
		if name == "OnLoad" or not methods.HasScript(self, name) then
			return
		end
		if func and MOUSE[name] then
			self:EnableMouse(true)
		elseif func and name == "OnMouseWheel" then
			self:EnableMouseWheel(true)
		end
		if func and name == "OnEvent" then
			func = eventHandler(func)
			self.mrtOnEvent = func
		elseif name == "OnEvent" then
			self.mrtOnEvent = nil
		elseif func and name == "OnTextChanged" then
			func = textHandler(func)
		end
		return orig(self, name, func)
	end
end
FRAME.GetScript = function(orig, methods)
	return function(self, name)
		local scripts = self.mrtScripts
		if scripts and scripts[name] then
			return scripts[name]
		elseif methods.HasScript(self, name) then
			return orig(self, name)
		end
	end
end
add(FRAME, "HookScript", function(self, name, func)
	local old = self:GetScript(name)
	if not old then
		return self:SetScript(name, func)
	end
	return self:SetScript(name, function(...)
		old(...)
		func(...)
	end)
end)
FRAME.CreateTexture = function(orig)
	return function(self, name, layer, template)
		if template and G[template] then
			return wrap(orig(self, name, layer or "ARTWORK", template))
		end
		return wrap(orig(self, name, layer or "ARTWORK"))
	end
end
add(FRAME, "CreateMaskTexture", function(self)
	local tex = self:CreateTexture(nil, "BACKGROUND")
	tex:Hide()
	tex.Show = noop
	return tex
end)
FRAME.CreateFontString = function(orig)
	return function(self, name, layer, font)
		if type(font) == "string" and not G[font] then
			font = strfind(font, "Highlight") and "GameFontHighlight" or strfind(font, "Small") and "GameFontNormalSmall" or "GameFontNormal"
		end
		if font then
			return wrap(orig(self, name, layer or "ARTWORK", font))
		end
		return wrap(orig(self, name, layer or "ARTWORK"))
	end
end
add(FRAME, "CreateLine", function(self, _, layer) return CreateLine(self, layer) end)
FRAME.RegisterEvent = function(orig)
	return function(self, event) return MRT243.RegisterEvent(self, event, orig) end
end
add(FRAME, "RegisterUnitEvent", function(self, event, unit1, unit2)
	self.mrtUnits = self.mrtUnits or {}
	self.mrtUnits[event] = { unit1, unit2 }
	self:RegisterEvent(event)
end)
FRAME.UnregisterEvent = function(orig)
	return function(self, event)
		if self.mrtUnits then
			self.mrtUnits[event] = nil
		end
		return MRT243.UnregisterEvent(self, event, orig)
	end
end
FRAME.UnregisterAllEvents = function(orig)
	return function(self)
		self.mrtUnits = nil
		MRT243.UnregisterAllEvents(self)
		return orig(self)
	end
end
FRAME.IsEventRegistered = function(orig)
	return function(self, event) return MRT243.IsEventRegistered(self, event) or orig(self, event) and true or false end
end
add(FRAME, "SetResizeBounds", function(self, minW, minH, maxW, maxH)
	self:SetMinResize(minW or 0, minH or 0)
	if maxW then
		self:SetMaxResize(maxW, maxH or maxW)
	end
end)
add(FRAME, "SetMouseClickEnabled", function(self, on) self:EnableMouse(on and true or false) end)
add(FRAME, "SetMouseMotionEnabled", function(self, on)
	if on then
		self:EnableMouse(true)
	end
end)
FRAME.SetFrameLevel = function(orig)
	return function(self, level) return orig(self, max(0, min(level or 0, 125))) end
end
FRAME.SetBackdrop = function(orig)
	return function(self, backdrop)
		if backdrop then
			local fixed = {}
			for k, v in pairs(backdrop) do
				fixed[k] = v
			end
			fixed.bgFile, fixed.edgeFile = fileOf(fixed.bgFile), fileOf(fixed.edgeFile)
			fixed.edgeSize = fixed.edgeSize or (fixed.edgeFile and 16) or nil
			fixed.insets = fixed.insets or { left = 0, right = 0, top = 0, bottom = 0 }
			backdrop = fixed
		end
		return orig(self, backdrop)
	end
end
addNoop(FRAME, "SetHyperlinksEnabled", "SetDontSavePosition", "SetFlattensRenderLayers", "SetClipsChildren", "SetPassThroughButtons",
	"SetPropagateKeyboardInput", "SetFixedFrameStrata", "SetFixedFrameLevel", "SetMotionScriptsWhileDisabled", "SetObeyStepOnDrag", "SetReverseFill",
	"SetRotatesTexture", "SetCountInvisibleLetters")

for _, name in pairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture", "GetCheckedTexture",
	"GetDisabledCheckedTexture", "GetThumbTexture", "GetStatusBarTexture", "GetFontString" }) do
	FRAME[name] = function(orig)
		return orig and function(self)
			return wrap(orig(self))
		end
	end
end
for _, name in pairs({ "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture", "SetDisabledTexture", "SetCheckedTexture",
	"SetDisabledCheckedTexture", "SetThumbTexture", "SetStatusBarTexture" }) do
	FRAME[name] = function(orig)
		return orig and function(self, tex, mode)
			tex = fileOf(tex == nil and "" or tex)
			if name == "SetHighlightTexture" and mode then
				return orig(self, tex, mode)
			end
			return orig(self, tex)
		end
	end
end

--------------------------------------------------------------------------------
-- Buttons, edit boxes, sliders, cooldowns
--------------------------------------------------------------------------------
-- 0 of the client is true in Lua
for _, name in pairs({ "IsEnabled", "GetChecked" }) do
	BUTTON[name] = function(orig)
		return orig and function(self)
			local v = orig(self)
			return v and v ~= 0 or false
		end
	end
end
add(BUTTON, "SetEnabled", function(self, on)
	if on then self:Enable() else self:Disable() end
end)
BUTTON.SetText = function(orig)
	return function(self, text) return orig(self, text ~= nil and fixText(tostring(text)) or "") end
end
BUTTON.SetNormalFontObject = function(_, methods)
	return function(self, font) return methods.SetTextFontObject(self, fontObject(font)) end
end
BUTTON.GetNormalFontObject = function(_, methods)
	return methods.GetTextFontObject
end
BUTTON.SetHighlightFontObject = makeSetFontObject
BUTTON.SetDisabledFontObject = makeSetFontObject
add(BUTTON, "SetHighlightLocked", function(self, on)
	if on then self:LockHighlight() else self:UnlockHighlight() end
end)

EDIT.SetText = function(orig)
	return function(self, text)
		text = text == nil and "" or tostring(text)
		self.mrtText = text		-- the event may come from inside the call
		orig(self, text)
		self.mrtText = self:GetText()
	end
end
EDIT.SetFont = makeSetFont
EDIT.SetFontObject = makeSetFontObject
add(EDIT, "GetDisplayText", function(self) return self:GetText() end)

-- only a button has Enable on 2.4.3
for _, kind in pairs({ EDIT, SLIDER }) do
	add(kind, "Enable", function(self)
		self.mrtOff = nil
		self:EnableMouse(true)
	end)
	add(kind, "Disable", function(self)
		self.mrtOff = true
		if self.ClearFocus then
			self:ClearFocus()
		end
		self:EnableMouse(false)
	end)
	add(kind, "SetEnabled", function(self, on)
		if on then self:Enable() else self:Disable() end
	end)
	add(kind, "IsEnabled", function(self) return not self.mrtOff end)
end

COOLDOWN.SetCooldown = function(orig)
	return function(self, start, duration)
		self.mrtCooldown = { start or 0, duration or 0 }
		if not start or not duration or start <= 0 or duration <= 0 then
			self:Hide()
		else
			self:Show()
			orig(self, start, duration)
		end
	end
end
add(COOLDOWN, "Clear", function(self) self:SetCooldown(0, 0) end)
add(COOLDOWN, "GetCooldownTimes", function(self)
	local c = self.mrtCooldown
	return c and c[1] * 1000 or 0, c and c[2] * 1000 or 0
end)
add(COOLDOWN, "GetCooldownDuration", function(self) return self.mrtCooldown and self.mrtCooldown[2] * 1000 or 0 end)
addNoop(COOLDOWN, "SetDrawEdge", "SetDrawSwipe", "SetDrawBling", "SetSwipeColor", "SetSwipeTexture", "SetEdgeTexture", "SetHideCountdownNumbers", "Pause", "Resume")

--------------------------------------------------------------------------------
-- Tooltips
--------------------------------------------------------------------------------
local LINKS = { spell = true, item = true, enchant = true, quest = true, talent = true }
TIP.SetHyperlink = function(orig)
	return function(self, link)
		link = tostring(link)
		link = strmatch(link, "|H(.-)|h") or link
		local spell = strmatch(link, "^spell:(%d+)")
		if spell then
			link = "spell:" .. spell
		end
		if LINKS[strmatch(link, "^(%a+):%-?%d") or ""] then
			return orig(self, link)
		end
	end
end
add(TIP, "SetSpellByID", function(self, id) return self:SetHyperlink("spell:" .. (id or 0)) end)
add(TIP, "SetItemByID", function(self, id) return self:SetHyperlink("item:" .. (id or 0)) end)
add(TIP, "AddSpellByID", function(self, id) self:AddLine(G.GetSpellInfo(id) or "spell:" .. tostring(id)) end)
add(TIP, "SetUnitAura", function(self, unit, index, filter)
	if filter and strfind(filter, "HARMFUL") then
		return self:SetUnitDebuff(unit, index)
	end
	return self:SetUnitBuff(unit, index)
end)
TIP.AddLine = function(orig)
	return function(self, text, r, g, b, wrapped)
		return orig(self, fixText(tostring(text or "")), r or 1, g or 0.82, b or 0, wrapped and 1 or nil)
	end
end
TIP.AddDoubleLine = function(orig)
	return function(self, left, right, ...) return orig(self, fixText(tostring(left or "")), fixText(tostring(right or "")), ...) end
end
TIP.SetText = function(orig)
	return function(self, text, r, g, b, a, wrapped)
		return orig(self, fixText(tostring(text or "")), r or 1, g or 0.82, b or 0, a or 1, wrapped and 1 or nil)
	end
end
TIP.SetOwner = function(orig)
	return function(self, owner, anchor, x, y) return orig(self, owner, anchor or "ANCHOR_LEFT", x or 0, y or 0) end
end

-- the old client moves the content to the right for a positive horizontal scroll, the modern one to the left
local SCROLL = {}
SCROLL.SetHorizontalScroll = function(orig)
	return function(self, offset) return orig(self, 0 - offset) end
end
SCROLL.GetHorizontalScroll = function(orig)
	return function(self) return 0 - orig(self) end
end

--------------------------------------------------------------------------------
-- The wrapping
--------------------------------------------------------------------------------
local KIND = {
	Texture = { ALL, TEXTURE },
	FontString = { ALL, STRING },
	Button = { ALL, FRAME, BUTTON },
	CheckButton = { ALL, FRAME, BUTTON },
	EditBox = { ALL, FRAME, EDIT },
	Cooldown = { ALL, FRAME, COOLDOWN },
	GameTooltip = { ALL, FRAME, TIP },
	Slider = { ALL, FRAME, SLIDER },
	ScrollFrame = { ALL, FRAME, SCROLL },
}
local FRAME_KIND = { ALL, FRAME }

local metas = {}
local function metaOf(object)
	local objectType = object:GetObjectType()
	local meta = metas[objectType]
	if meta then
		return meta
	end
	-- the client may keep its methods in a table or behind a function
	local base = getmetatable(object).__index
	local methods = base
	if type(base) == "function" then
		methods = setmetatable({}, { __index = function(_, k) return base(object, k) end })
	end
	local over = setmetatable({}, { __index = base })
	for _, kind in pairs(KIND[objectType] or FRAME_KIND) do
		for name, make in pairs(kind) do
			over[name] = make(methods[name], methods) or nil
		end
	end
	meta = { __index = over }
	metas[objectType] = meta
	return meta
end

function wrap(object)
	if not object or object.mrtWrapped then
		return object
	end
	object.mrtWrapped = true
	return setmetatable(object, metaOf(object))
end

-- The code of a secure button must not read anything of ours: such a frame keeps the metatable of the client, and the
-- methods the secure code has no use for are put on the frame itself.
local SECURE_KEEP = { GetParent = true, GetAttribute = true, SetAttribute = true, IsEnabled = true, IsVisible = true, IsShown = true }
local function wrapSecure(object)
	for name, func in pairs(metaOf(object).__index) do
		if not SECURE_KEEP[name] then
			object[name] = func
		end
	end
	object.mrtWrapped = true
	return object
end

-- a second hand on a frame of the client ([0] is the frame for the client): the frame itself stays as it is
local function handle(frame)
	return frame and setmetatable({ [0] = frame[0], mrtWrapped = true }, metaOf(frame))
end

function E.CreateFrame(frameType, name, parent, template, id)
	if type(template) == "string" then
		template = gsub(template, "%s*,?%s*BackdropTemplate%s*", "")
		if template == "" then
			template = nil
		elseif template == "UIPanelScrollUPButtonTemplate" then
			template = "UIPanelScrollUpButtonTemplate"
		end
	end
	local help = template == "MainHelpPlateButton"
	if help then
		template = nil
	end
	if frameType == "FRAME" then
		frameType = "Frame"
	end
	local frame
	if template then
		frame = G.CreateFrame(frameType, name, parent, template)
	else
		frame = G.CreateFrame(frameType, name, parent)
	end
	if id then
		frame:SetID(id)
	end
	if template and strfind(template, "Secure") then
		return wrapSecure(frame)
	end
	frame = wrap(frame)
	if frameType == "EditBox" then
		frame.mrtText = ""
	elseif help then
		-- the round help button of the modern client
		frame:SetSize(40, 40)
		frame:SetNormalTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		frame:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	end
	return frame
end

E.UIParent = handle(UIParent)
E.WorldFrame = handle(WorldFrame)
E.GameTooltip = handle(GameTooltip)
E.ItemRefTooltip = handle(ItemRefTooltip)
E.Minimap = handle(Minimap)

--------------------------------------------------------------------------------
-- Lines
--------------------------------------------------------------------------------
local AX = { TOPLEFT = -0.5, LEFT = -0.5, BOTTOMLEFT = -0.5, TOPRIGHT = 0.5, RIGHT = 0.5, BOTTOMRIGHT = 0.5 }
local AY = { TOPLEFT = 0.5, TOP = 0.5, TOPRIGHT = 0.5, BOTTOMLEFT = -0.5, BOTTOM = -0.5, BOTTOMRIGHT = -0.5 }

-- the point, from the bottom left corner of the frame the line lies on
local function linePoint(line, p)
	local parent, rel = line.mrtParent, p[2]
	local ax, ay = AX[p[1]] or 0, AY[p[1]] or 0
	if rel == parent then
		return (parent:GetWidth() or 0) * (0.5 + ax) + p[3], (parent:GetHeight() or 0) * (0.5 + ay) + p[4]
	end
	local rx, ry = rel:GetCenter()
	local px, py = parent:GetLeft(), parent:GetBottom()
	if not rx or not px then
		return
	end
	local k = scaleOf(rel) / scaleOf(parent)
	return (rx + (rel:GetWidth() or 0) * ax) * k - px + p[3], (ry + (rel:GetHeight() or 0) * ay) * k - py + p[4]
end

-- The way FrameXML draws the taxi routes: the texture is turned by its corners inside the box of the line. The line
-- lies in the texture with an empty border of one pixel, which the corners outside the texture repeat.
local function drawLine(line)
	local p1, p2 = line.mrtStart, line.mrtEnd
	local sx, sy = linePoint(line, p1)
	local ex, ey = linePoint(line, p2)
	if not sx or not ex then
		return
	end
	local parent = line.mrtParent
	local dx, dy = ex - sx, ey - sy
	local cx, cy = (sx + ex) / 2, (sy + ey) / 2
	if dx < 0 then
		dx, dy = -dx, -dy
	end
	local l = sqrt(dx * dx + dy * dy)
	line:ClearAllPoints()
	if l < 0.01 then
		line:SetWidth(0.01)
		line:SetHeight(0.01)
		line:SetPoint("CENTER", parent, "BOTTOMLEFT", cx, cy)
		return true
	end
	local w = line.mrtThickness
	local n = w > 8 and 32 or 8
	if line.mrtSize ~= n then
		line.mrtSize = n
		line.mrtSetTexture(line, MEDIA .. "line" .. n)
	end
	local f = n / (n - 2) / 2
	local s, c = -dy / l, dx / l
	local sc = s * c
	local bw, bh, blx, bly, tlx, tly, trx, try, brx, bry
	if dy >= 0 then
		bw, bh = (l * c - w * s) * f, (w * c - l * s) * f
		blx, bly, bry = w / l * sc, s * s, l / w * sc
		brx, tlx, tly, trx = 1 - bly, bly, 1 - bry, 1 - blx
		try = brx
	else
		bw, bh = (l * c + w * s) * f, (w * c + l * s) * f
		blx, bly, brx = s * s, -(l / w) * sc, 1 + w / l * sc
		bry, tlx, tly, try = blx, 1 - brx, 1 - blx, 1 - bly
		trx = tly
	end
	line:SetTexCoord(tlx, tly, blx, bly, trx, try, brx, bry)
	line:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", cx - bw, cy - bh)
	line:SetPoint("TOPRIGHT", parent, "BOTTOMLEFT", cx + bw, cy + bh)
	return true
end

-- the frames may have no places yet when the points are given: every line is drawn once more on the next screen
local pending = {}
local lineDriver = G.CreateFrame("Frame")
lineDriver:Hide()
lineDriver:SetScript("OnUpdate", function(self)
	for line, tries in pairs(pending) do
		if line.mrtParent:IsVisible() then
			if drawLine(line) or tries > 50 then
				pending[line] = nil
			else
				pending[line] = tries + 1
			end
		end
	end
	if not next(pending) then
		self:Hide()
	end
end)
local function touchLine(line)
	if line.mrtStart and line.mrtEnd then
		drawLine(line)
		pending[line] = 0
		lineDriver:Show()
	end
end

local Line = {}
local function anchor(self, point, rel, x, y)
	if type(rel) == "number" or rel == nil then
		rel, x, y = self.mrtParent, rel, x
	elseif type(rel) == "string" then
		rel = G[rel]
	end
	return { point, rel, x or 0, y or 0 }
end
function Line:SetStartPoint(...) self.mrtStart = anchor(self, ...) touchLine(self) end
function Line:SetEndPoint(...) self.mrtEnd = anchor(self, ...) touchLine(self) end
function Line:GetStartPoint() if self.mrtStart then return unpack(self.mrtStart) end end
function Line:GetEndPoint() if self.mrtEnd then return unpack(self.mrtEnd) end end
function Line:SetThickness(w) self.mrtThickness = max(w or 1, 0.1) touchLine(self) end
function Line:GetThickness() return self.mrtThickness end
function Line:SetColorTexture(r, g, b, a) self:SetVertexColor(r or 1, g or 1, b or 1, a or 1) end
function Line:SetTexture(tex, g, b, a)
	if type(tex) == "number" and g then
		self:SetVertexColor(tex, g, b, a or 1)
	end
end
function CreateLine(frame, layer)
	local line = frame:CreateTexture(nil, layer)
	line.mrtSetTexture = line.SetTexture
	line.mrtParent = frame
	line.mrtThickness = 1
	for name, func in pairs(Line) do
		line[name] = func
	end
	return line
end

--------------------------------------------------------------------------------
-- Animation groups
--------------------------------------------------------------------------------
local playing = {}
local animDriver = G.CreateFrame("Frame")
animDriver:Hide()

local function call(object, name, ...)
	local func = object.scripts[name]
	if func then
		func(object, ...)
	end
end
local ScriptObject = {}
function ScriptObject:SetScript(name, func) self.scripts[name] = func end
function ScriptObject:GetScript(name) return self.scripts[name] end
function ScriptObject:HasScript() return true end
function ScriptObject:HookScript(name, func)
	local old = self.scripts[name]
	self.scripts[name] = old and function(...) old(...) func(...) end or func
end

local Anim = setmetatable({}, { __index = ScriptObject })
local animMeta = { __index = Anim }
for name, field in pairs({ Duration = "duration", StartDelay = "startDelay", EndDelay = "endDelay", Order = "order", Smoothing = "smoothing",
	FromAlpha = "fromAlpha", ToAlpha = "toAlpha", Degrees = "degrees", Target = "target", ChildKey = "childKey" }) do
	Anim["Set" .. name] = function(self, v) self[field] = v end
	Anim["Get" .. name] = function(self) return self[field] end
end
for _, name in pairs({ "SetOrigin", "SetOffset", "SetScale", "SetScaleFrom", "SetScaleTo", "SetFlipBookRows", "SetFlipBookColumns", "SetFlipBookFrames",
	"SetFlipBookFrameWidth", "SetFlipBookFrameHeight" }) do
	Anim[name] = noop
end
function Anim:GetProgress() return self.progress or 0 end
function Anim:GetSmoothProgress()
	local p = self.progress or 0
	if self.smoothing == "IN" then
		return p * p
	elseif self.smoothing == "OUT" then
		return 1 - (1 - p) * (1 - p)
	elseif self.smoothing == "IN_OUT" then
		return p < 0.5 and 2 * p * p or 1 - 2 * (1 - p) * (1 - p)
	end
	return p
end
function Anim:GetElapsed() return (self.progress or 0) * self.duration end
function Anim:GetRegionParent() return self.group.parent end
function Anim:GetParent() return self.group end
for _, name in pairs({ "IsPlaying", "IsPaused", "Play", "Stop", "Pause" }) do
	Anim[name] = function(self) return self.group[name](self.group) end
end

local function applyAnim(anim)
	local target = anim.target or anim.childKey and anim.group.parent[anim.childKey] or anim.group.parent
	if not target then
		return
	end
	local p = anim:GetSmoothProgress()
	if anim.animType == "Alpha" and anim.toAlpha then
		local from = anim.fromAlpha or 0
		target:SetAlpha(max(0, min(1, from + (anim.toAlpha - from) * p)))
	elseif anim.animType == "Rotation" and anim.degrees and target.SetRotation and target.SetTexCoord then
		target:SetRotation(rad(anim.degrees * p))
	end
end

local Group = setmetatable({}, { __index = ScriptObject })
local groupMeta = { __index = Group }
function Group:CreateAnimation(animType)
	local anim = setmetatable({ group = self, animType = animType or "Animation", duration = 0, startDelay = 0, endDelay = 0, order = 1, scripts = {} }, animMeta)
	self.anims[#self.anims + 1] = anim
	return anim
end
function Group:GetAnimations() return unpack(self.anims) end
function Group:GetParent() return self.parent end
function Group:SetLooping(loop) self.loop = loop end
function Group:GetLooping() return self.loop end
Group.SetToFinalAlpha = noop

-- the orders play one after another: the start of each of them and the length of all
local function timeline(group)
	local len, last = {}, 0
	for _, anim in pairs(group.anims) do
		len[anim.order] = max(len[anim.order] or 0, anim.startDelay + anim.duration + anim.endDelay)
		last = max(last, anim.order)
	end
	local starts, total = {}, 0
	for order = 0, last do
		starts[order] = total
		total = total + (len[order] or 0)
	end
	return starts, total
end
function Group:GetDuration()
	local _, total = timeline(self)
	return total
end
function Group:GetProgress() return self.progress or 0 end
function Group:IsPlaying() return self.state == "play" end
function Group:IsPaused() return self.state == "pause" end
function Group:IsDone() return self.state == nil end
function Group:Play(reverse)
	if self.state == "play" then
		return
	end
	if self.state ~= "pause" then
		self.time, self.progress = 0, 0
		self.back = reverse and true or nil
		for _, anim in pairs(self.anims) do
			anim.progress, anim.done = 0, nil
		end
	end
	self.state = "play"
	playing[self] = true
	animDriver:Show()
	call(self, "OnPlay")
	for _, anim in pairs(self.anims) do
		call(anim, "OnPlay")
	end
end
function Group:Restart() self:Stop() self:Play() end
function Group:Pause()
	if self.state == "play" then
		self.state = "pause"
		playing[self] = nil
		call(self, "OnPause")
	end
end
function Group:Stop()
	if self.state then
		self.state = nil
		playing[self] = nil
		call(self, "OnStop")
	end
end
function Group:Finish() self.finishing = true end

local function stepGroup(group, elapsed)
	local starts, total = timeline(group)
	local time = min(group.time + elapsed, total)
	group.time = time
	group.progress = total > 0 and time / total or 1
	local at = group.back and total - time or time
	for _, anim in pairs(group.anims) do
		local t = at - starts[anim.order] - anim.startDelay
		if t >= 0 then
			anim.progress = anim.duration > 0 and min(1, t / anim.duration) or 1
			applyAnim(anim)
			call(anim, "OnUpdate", elapsed)
			if group.state ~= "play" then
				return
			end
			if anim.progress >= 1 and not anim.done then
				anim.done = true
				call(anim, "OnFinished")
			end
		end
	end
	call(group, "OnUpdate", elapsed)
	if time < total or group.state ~= "play" then
		return
	end
	if (group.loop == "REPEAT" or group.loop == "BOUNCE") and not group.finishing then
		if group.loop == "BOUNCE" then
			group.back = not group.back
		end
		group.time = 0
		for _, anim in pairs(group.anims) do
			anim.done = nil
		end
		call(group, "OnLoop", group.back and "REVERSE" or "FORWARD")
	else
		group.state, group.finishing = nil, nil
		playing[group] = nil
		call(group, "OnFinished")
	end
end

local stepNow = {}
animDriver:SetScript("OnUpdate", function(self, elapsed)
	local n = 0
	for group in pairs(playing) do
		n = n + 1
		stepNow[n] = group
	end
	if n == 0 then
		self:Hide()
		return
	end
	for i = 1, n do
		local group = stepNow[i]
		stepNow[i] = nil
		-- as in the modern client, a group on a hidden frame stands still
		if group.state == "play" and group.parent:IsVisible() then
			local ok, err = pcall(stepGroup, group, elapsed)
			if not ok then
				playing[group] = nil
				group.state = nil
				geterrorhandler()(err)
			end
		end
	end
end)

function CreateAnimationGroup(parent)
	return setmetatable({ parent = parent, anims = {}, scripts = {}, loop = "NONE", time = 0 }, groupMeta)
end
