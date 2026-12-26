setfenv(1, MRT243.env) local GlobalAddonName, ExRT = "MRT", MRT243.addon

local ELib,L = ExRT.lib,ExRT.L
local module = ExRT:New("VisNote",L.VisualNote)

local VMRT = nil

local wipe, pairs, type, max, min, unpack, abs, select, sqrt, tremove, string, floor, math, PI = wipe, pairs, type, max, min, unpack, abs, select, sqrt, tremove, string, floor, math, PI

local LibDeflate = LibStub:GetLibrary("LibDeflate")

module.db.await = {}

local DATA_VERSION = 2

function module.options:Load()
	self:CreateTilte()
	self.title:Point(2,5)

	local special_counter = 0
	local update_tmr = 0
	local isLiveSession = false
	local edited	-- something already sent was changed: a live session sends the whole note, not only the new
	self:SetScript("OnUpdate",function(self,elapsed)
		update_tmr = update_tmr + elapsed
		if update_tmr > 1 then
			update_tmr = 0
			if special_counter > 0 then
				-- still being pulled or typed: kept, but sent only when it is done
				if edited and isLiveSession and (IsMouseButtonDown("LeftButton") or module.options.selText:HasFocus()) then
					module.options:SaveData()
					return
				end
				special_counter = 0
				module.options:SaveData()
				if isLiveSession then
					module.options:GenerateString(not edited)
				end
				edited = nil
			end
		end
	end)

	local timers = {}

	local dots = {}
	local dot_size,half_dot_size_sq = 6,4
	local dots_pos_X,dots_pos_Y = {},{}
	local dots_SIZE,dots_COLOR,dots_GROUP = {},{},{}
	local dots_OBJ,dots_SYNC = {},{}

	local icons = {}
	local icon_pos_X,icon_pos_Y = {},{}
	local icon_SIZE,icon_TYPE,icon_GROUP = {},{},{}
	local icon_OBJ,icon_SYNC = {},{}

	local texts = {}
	local text_pos_X,text_pos_Y = {},{}
	local text_SIZE,text_DATA,text_GROUP,text_COLOR = {},{},{},{}
	local text_OBJ,text_SYNC = {},{}

	local objects = {}
	local object_pos_X,object_pos_Y = {},{}
	local object_SIZE,object_GROUP,object_COLOR,object_TYPE = {},{},{},{}
	local object_DATA1,object_DATA2,object_SYNC = {},{},{}

	local images = {}
	local image_pos_X,image_pos_Y = {},{}
	local image_pos_X2,image_pos_Y2 = {},{}
	local image_path,image_alpha = {},{}
	local image_GROUP = {}
	local image_OBJ,image_SYNC = {},{}

	local lines = {}

	local locked_img = {}

	local lockedGroups = {}

	local backgrounds = {}
	local curr_group = 0
	local curr_color = 4
	local curr_map = 1
	local curr_data = {}
	local curr_icon = 1
	local curr_text = ""
	local curr_imgpath = ExRT.isClassic and "interface/icons/ability_hunter_snipershot" or "interface/icons/achievement_boss_archaedas"
	local curr_object = 1
	local curr_trans = 100

	local tool_selected = 1

	module.db.opt_data = {
		dots = dots,
		dots_pos_X = dots_pos_X,
		dots_pos_Y = dots_pos_Y,
		dots_SIZE = dots_SIZE,
		dots_COLOR = dots_COLOR,
		dots_GROUP = dots_GROUP,
		dots_OBJ = dots_OBJ,
		dots_SYNC = dots_SYNC,

		icons = icons,
		icon_pos_X = icon_pos_X,
		icon_pos_Y = icon_pos_Y,
		icon_SIZE = icon_SIZE,
		icon_TYPE = icon_TYPE,
		icon_GROUP = icon_GROUP,
		icon_OBJ = icon_OBJ,
		icon_SYNC = icon_SYNC,

		texts = texts,
		text_pos_X = text_pos_X,
		text_pos_Y = text_pos_Y,
		text_SIZE = text_SIZE,
		text_DATA = text_DATA,
		text_COLOR = text_COLOR,
		text_GROUP = text_GROUP,
		text_OBJ = text_OBJ,
		text_SYNC = text_SYNC,

		objects = objects,
		object_pos_X = object_pos_X,
		object_pos_Y = object_pos_Y,
		object_SIZE = object_SIZE,
		object_GROUP = object_GROUP,
		object_COLOR = object_COLOR,
		object_TYPE = object_TYPE,
		object_DATA1 = object_DATA1,
		object_DATA2 = object_DATA2,
		object_SYNC = object_SYNC,

		lines = lines,

		images = images,
		image_pos_X = image_pos_X,
		image_pos_Y = image_pos_Y,
		image_pos_X2 = image_pos_X2,
		image_pos_Y2 = image_pos_Y2,
		image_path = image_path,
		image_alpha = image_alpha,
		image_GROUP = image_GROUP,
		image_OBJ = image_OBJ,
		image_SYNC = image_SYNC,

		locked_img = locked_img,

		backgrounds = backgrounds,
	}

	local colors = {
		{0,0,0},
		{127/255,127/255,127/255},
		{136/255,0/255,21/255},
		{237/255,28/255,36/255},
		{255/255,127/255,39/255},
		{255/255,242/255,0/255},
		{34/255,177/255,76/255},
		{0/255,162/255,232/255},
		{63/255,72/255,204/255},
		{163/255,73/255,164/255},

		{1,1,1},
		{195/255,195/255,195/255},
		{185/255,122/255,87/255},
		{255/255,174/255,201/255},
		{255/255,201/255,14/255},
		{239/255,228/255,176/255},
		{181/255,230/255,29/255},
		{153/255,217/255,234/255},
		{112/255,146/255,190/255},
		{200/255,191/255,231/255},

		{0.67,0.83,.45},
		{0,1,.59},
		{.53,.53,.93},
		{.64,.19,.79},
		{0.20,0.58,0.50},
	}

	local icons_list = {
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_2",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_3",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_4",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_5",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_6",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_7",
		"Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
		MRT243.MEDIA.."role_tank",
		MRT243.MEDIA.."role_healer",
		MRT243.MEDIA.."role_damager",
		UnitFactionGroup("player") == "Alliance" and "Interface\\PVPFrame\\PVP-Currency-Alliance" or "Interface\\PVPFrame\\PVP-Currency-Horde",
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0,0.25,0,0.25},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0,0.25,0.5,0.75},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0,0.25,0.25,0.5},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.49609375,0.7421875,0,0.25},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.49609375,0.7421875,0.25,0.5},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.25,0.5,0.5,0.75},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.25,0.49609375,0.25,0.5},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.25,0.49609375,0,0.25},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.7421875,0.98828125,0.25,0.5},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.5,0.73828125,0.5,0.75},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.7421875,0.98828125,0,0.25},
		{"Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES",0.7421875,0.98828125,0.5,0.75},
		"interface/icons/classicon_evoker",
	}
	if ExRT.isClassic then
		tremove(icons_list, #icons_list)
	end

	local IsDotIn
	local LockedImgHideAll

	function self:Clear()
		for d,_ in pairs(dots) do
			d:Hide()
		end
		wipe(dots_pos_X)
		wipe(dots_pos_Y)
		wipe(dots_SIZE)
		wipe(dots_COLOR)
		wipe(dots_GROUP)
		wipe(dots_OBJ)
		wipe(dots_SYNC)

		for d,_ in pairs(icons) do
			d:Hide()
		end
		wipe(icon_pos_X)
		wipe(icon_pos_Y)
		wipe(icon_SIZE)
		wipe(icon_TYPE)
		wipe(icon_GROUP)
		wipe(icon_OBJ)
		wipe(icon_SYNC)

		for d,_ in pairs(texts) do
			d:Hide()
		end
		wipe(text_pos_X)
		wipe(text_pos_Y)
		wipe(text_SIZE)
		wipe(text_DATA)
		wipe(text_COLOR)
		wipe(text_GROUP)
		wipe(text_OBJ)
		wipe(text_SYNC)

		for d,_ in pairs(objects) do
			d:Hide()
		end
		wipe(object_pos_X)
		wipe(object_pos_Y)
		wipe(object_SIZE)
		wipe(object_GROUP)
		wipe(object_COLOR)
		wipe(object_TYPE)
		wipe(object_DATA1)
		wipe(object_DATA2)
		wipe(object_SYNC)

		for d,_ in pairs(lines) do
			d:Hide()
		end

		wipe(image_pos_X)
		wipe(image_pos_Y)
		wipe(image_pos_X2)
		wipe(image_pos_Y2)
		wipe(image_path)
		wipe(image_alpha)
		wipe(image_GROUP)
		wipe(image_OBJ)
		wipe(image_SYNC)

		for d,_ in pairs(images) do
			d:Hide()
		end
	end


	self.main = ELib:ScrollFrame(self):Size(790,535):Point("TOP",0,-81):Height(535)
	self.main.C:SetWidth(790-2)
	self.main.C:EnableMouse(true)
	self.hint = ELib:Text(self.main.C,ExRT.locale == "ruRU" and "Как рисовать\n\n1. Выберите карту: кнопка «Выбрать карту» справа вверху.\n2. Выберите инструмент слева вверху: кисть, метка, текст, линия, круг, перемещение.\n3. Зажмите левую кнопку мыши и ведите по этому полю.\nТекст: щелкните по карте, напишите, Enter. Колесо над текстом - размер.\nИзменить готовое: инструмент перемещения, щелчок по объекту.\n\nПравая кнопка - удалить объект под курсором. Колесо - масштаб.\nУвеличенную карту двигайте зажатой правой кнопкой или колесом.\n«Отправить» показывает заметку рейду." or "How to draw\n\n1. Choose a map: the [Select Map] button at the top right.\n2. Choose a tool at the top left: brush, icon, text, line, circle, move.\n3. Hold the left mouse button and move over this field.\nText: click the map, type, Enter. The wheel over a text - its size.\nTo change what is drawn: the move tool, a click on the object.\n\nRight button - remove the object under the cursor. Wheel - scale.\nHold the right button or the wheel and pull to move the enlarged map.\n[Send] shows the note to the raid.",14):Size(700,300):Point("CENTER",self.main.C,"CENTER",0,0):Center():Middle():Color(.75,.75,.75)
	function self:UpdateHint()
		self.hint:SetShown((not curr_map or curr_map == 1) and #dots_pos_X == 0 and #icon_pos_X == 0 and #text_pos_X == 0 and #object_pos_X == 0 and #image_pos_X == 0)
	end
	self.main.ScrollBar:Hide()

	-----------------------
	--- Select tools ------
	-----------------------

	function self:SetTool(data)
		if tool_selected == 7 then	--Hard fix
			LockedImgHideAll()
		end

		tool_selected = data.tool
		curr_object = data.object

		self.curr_color_texture:SetShown((data.color or data.icon or data.imgpath) and true or false)
		if data.color then
			self.curr_color_texture:SetColorTexture(unpack(data.color))
			if data.colorMini then
				for i=1,#self.color_selector_mini do self.color_selector_mini[i]:Show() end
				for i=1,#self.color_selector do self.color_selector[i]:Hide() end
			else
				for i=1,#self.color_selector do self.color_selector[i]:Show() end
				for i=1,#self.color_selector_mini do self.color_selector_mini[i]:Hide() end
			end
		else
			for i=1,#self.color_selector do self.color_selector[i]:Hide() end
			for i=1,#self.color_selector_mini do self.color_selector_mini[i]:Hide() end
		end

		if tool_selected == 4 and (curr_object == 3 or curr_object == 5 or curr_object == 6) then
			for i=1,#self.line_selector do 
				ELib:Border(self.line_selector[i],2,.24,.25,.30,1)
				self.line_selector[i]:Show() 
			end
			ELib:Border(curr_object == 3 and self.line_selector[1] or curr_object == 5 and self.line_selector[2] or curr_object == 6 and self.line_selector[3],2,.24,.7,.30,1)	
		else
			for i=1,#self.line_selector do self.line_selector[i]:Hide() end
		end

		if data.icon then
			self.curr_color_texture:SetTexture(data.icon)
			for i=1,#self.icon_selector do self.icon_selector[i]:Show() end
		else
			for i=1,#self.icon_selector do self.icon_selector[i]:Hide() end
		end
		
		if data.size then
			self.size:Show()
			self.size:SetTo(data.size)
		else
			self.size:Hide()
		end

		if data.transparent then
			self.trans:Show()
			self.trans:SetTo(data.transparent)			
		else
			self.trans:Hide()
		end

		if data.imgpath then
			self.imgpath:Show()
			self.imgpath:SetText(curr_imgpath)
			self.imgpath:SetCursorPosition(1)
			self.curr_color_texture:SetTexture(curr_imgpath)
		else
			self.imgpath:Hide()
		end

		self.textAddData:SetShown(data.text)
		if self.SelectGroup then
			self:SelectGroup(nil)
		end
		if self.UpdateBossSelector then
			self:UpdateBossSelector()
		end

		for k,v in pairs(self) do
			if type(k)=='string' and k:find("^tool_select_") then
				ELib:Border(v,2,.24,.25,.30,1)
			end
		end
		ELib:Border(data.button,2,.24,.7,.30,1)		
	end

	self.tool_select_brush = ELib:Icon(self,"Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256",25,true):Point("TOPLEFT",10,-20):OnClick(function(self)
		module.options:SetTool{
			tool = 1,
			color = colors[curr_color],
			size = dot_size,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_brush,2,.24,.25,.30,1)
	self.tool_select_brush.texture:ClearAllPoints()
	self.tool_select_brush.texture:SetPoint("CENTER")
	self.tool_select_brush.texture:SetSize(8,8)

	self.tool_select_icons = ELib:Icon(self,"Interface\\TargetingFrame\\UI-RaidTargetingIcon_7",25,true):Point("LEFT",self.tool_select_brush,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 2,
			icon = icons_list[curr_icon],
			button = self,
		}
	end)
	ELib:Border(self.tool_select_icons,2,.24,.25,.30,1)
	self.tool_select_icons.texture:ClearAllPoints()
	self.tool_select_icons.texture:SetPoint("CENTER")
	self.tool_select_icons.texture:SetSize(20,20)

	self.tool_select_text = ELib:Icon(self,nil,25,true):Point("LEFT",self.tool_select_icons,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 3,
			color = colors[curr_color],
			text = true,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_text,2,.24,.25,.30,1)
	self.tool_select_text.texture:Hide()
	self.tool_select_text.text = self.tool_select_text:CreateFontString(nil,"ARTWORK","GameFontWhite")
	self.tool_select_text.text:SetFont(self.tool_select_text.text:GetFont(),10,"")
	self.tool_select_text.text:SetPoint("CENTER")
	self.tool_select_text.text:SetText("TEXT")


	self.tool_select_objects = ELib:Icon(self,"Interface\\TargetingFrame\\UI-RaidTargetingIcon_2",25,true):Point("LEFT",self.tool_select_text,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 4,
			object = 1,
			color = colors[curr_color],
			size = dot_size,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_objects,2,.24,.25,.30,1)
	self.tool_select_objects.texture:Hide()
	do
		local size = 8
		local circleLen = 2*PI*size
		local len = ceil(circleLen / (2 / 2))
		for i=0,len do
			local x = 0 + size * math.cos(2*PI/len*i)
			local y = 0 + size * math.sin(2*PI/len*i)

			local o = self.tool_select_objects:CreateTexture()
			o:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256")
			o:SetPoint("CENTER",self.tool_select_objects,"CENTER",x,-y)

			o:SetSize(2,2)
		end
	end


	self.tool_select_objects_fullcircle = ELib:Icon(self,"Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256",25,true):Point("TOPLEFT",self.tool_select_brush,"BOTTOMLEFT",0,-5):OnClick(function(self)
		module.options:SetTool{
			tool = 4,
			object = 2,
			color = colors[curr_color],
			transparent = curr_trans/2,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_objects_fullcircle,2,.24,.25,.30,1)
	self.tool_select_objects_fullcircle.texture:ClearAllPoints()
	self.tool_select_objects_fullcircle.texture:SetPoint("CENTER")
	self.tool_select_objects_fullcircle.texture:SetSize(20,20)
	self.tool_select_objects_fullcircle.texture:SetAlpha(.75)



	self.tool_select_objects_line = ELib:Icon(self,"Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256",25,true):Point("LEFT",self.tool_select_objects_fullcircle,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 4,
			object = 3,
			color = colors[curr_color],
			colorMini = true,
			size = dot_size,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_objects_line,2,.24,.25,.30,1)
	self.tool_select_objects_line.texture:Hide()
	do
		local l = self.tool_select_objects_line:CreateLine()
		
		l:SetStartPoint("CENTER",-8,-8)
		l:SetEndPoint("CENTER",8,8)

		l:SetColorTexture(1,1,1,1)
		l:SetThickness(2)
	end

	do
		self.line_selector = {}
		for i=1,3 do
			self.line_selector[i] = ELib:Icon(self,"Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256",30,true):Point("TOPLEFT",420 + 33 * (i-1),-35):OnClick(function(self)
				module.options:SetTool{
					tool = 4,
					object = (i == 1 and 3) or (i == 2 and 5) or (i == 3 and 6),
					color = colors[curr_color],
					colorMini = true,
					size = dot_size,
					button = self,
				}
			end)
			ELib:Border(self.line_selector[i],2,.24,.25,.30,1)
			self.line_selector[i].texture:Hide()
			do
				local l = self.line_selector[i]:CreateLine()
				
				l:SetStartPoint("CENTER",-8,-8)
				l:SetEndPoint("CENTER",8,8)
		
				l:SetColorTexture(1,1,1,1)
				l:SetThickness(2)

				if i == 3 then
					l:SetTexture("Interface/AddOns/"..MRT243.DIR.."/media/lineGapped","REPEAT")
					l:SetTexCoord(0,.15,0,1)
					l:SetThickness(4)
				elseif i == 2 then
					local lr = self.line_selector[i]:CreateLine()
					lr:SetStartPoint("CENTER",0,8)
					lr:SetEndPoint("CENTER",8,8)
			
					lr:SetColorTexture(1,1,1,1)
					lr:SetThickness(2)

					local ll = self.line_selector[i]:CreateLine()
					ll:SetStartPoint("CENTER",8,0)
					ll:SetEndPoint("CENTER",8,8)
			
					ll:SetColorTexture(1,1,1,1)
					ll:SetThickness(2)
				end
			end
		end
	end


	self.tool_select_objects_rectangle = ELib:Icon(self,nil,25,true):Point("LEFT",self.tool_select_objects_line,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 4,
			object = 4,
			color = colors[curr_color],
			transparent = curr_trans/2,
			button = self,
		}
	end):Icon(1,1,1,1)
	ELib:Border(self.tool_select_objects_rectangle,2,.24,.25,.30,1)
	self.tool_select_objects_rectangle.texture:ClearAllPoints()
	self.tool_select_objects_rectangle.texture:SetPoint("CENTER")
	self.tool_select_objects_rectangle.texture:SetSize(16,16)
	self.tool_select_objects_rectangle.texture:SetAlpha(.75)


	self.tool_select_move = ELib:Icon(self,"interface\\cursor\\ui-cursor-move",25,true):Point("LEFT",self.tool_select_objects_rectangle,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 5,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_move,2,.24,.25,.30,1)
	self.tool_select_move.texture:ClearAllPoints()
	self.tool_select_move.texture:SetPoint("CENTER")
	self.tool_select_move.texture:SetSize(18,18)
	self.tool_select_move.texture:SetAlpha(.75)


	self.tool_select_objects_image = ELib:Icon(self,curr_imgpath,25,true):Point("LEFT",self.tool_select_objects,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 6,
			imgpath = curr_imgpath,
			transparent = curr_trans/2,
			button = self,
		}
	end)
	ELib:Border(self.tool_select_objects_image,2,.24,.25,.30,1)
	self.tool_select_objects_image.texture:ClearAllPoints()
	self.tool_select_objects_image.texture:SetPoint("CENTER")
	self.tool_select_objects_image.texture:SetSize(20,20)
	self.tool_select_objects_image.texture:SetTexCoord(.1,.9,.1,.9)


	self.tool_select_objects_locker = ELib:Icon(self,"Interface\\AddOns\\"..MRT243.DIR.."\\media\\DiesalGUIcons16x256x128",25,true):Point("LEFT",self.tool_select_move,"RIGHT",5,0):OnClick(function(self)
		module.options:SetTool{
			tool = 7,
			button = self,
		}
	end):Tooltip("Left click on note - Lock/unlock objects for moving/removing\nRight click on note - select specific object from all objects under cursor")
	ELib:Border(self.tool_select_objects_locker,2,.24,.25,.30,1)
	self.tool_select_objects_locker.texture:ClearAllPoints()
	self.tool_select_objects_locker.texture:SetPoint("CENTER")
	self.tool_select_objects_locker.texture:SetSize(20,20)
	self.tool_select_objects_locker.texture:SetTexCoord(.625,.6875,.5,.625)



	local COLOR_SIZE = 45
	self.curr_color_texture = self:CreateTexture()
	self.curr_color_texture:SetPoint("TOPLEFT",275,-31)	-- the palette ends before the map choice at x 615
	self.curr_color_texture:SetSize(COLOR_SIZE,COLOR_SIZE)
	self.curr_color_texture:SetColorTexture(0,0,0)
	self.curr_color_texture._SetTexture = self.curr_color_texture.SetTexture
	function self.curr_color_texture:SetTexture(texture)
		if type(texture) == 'table' then
			self:SetTexCoord(select(2,unpack(texture)))
			self:_SetTexture(texture[1])
		else
			self:SetTexCoord(0,1,0,1)
			self:_SetTexture(texture)
		end
	end

	self.color_selector = {}
	for i=1,#colors do
		self.color_selector[i] = ELib:Icon(self,nil,floor(COLOR_SIZE / 2) - 2,true):Icon(unpack(colors[i])):OnClick(function()
			curr_color = i
			self.curr_color_texture:SetColorTexture(unpack(colors[i]))
		end)
		if i == 1 then
			self.color_selector[i]:NewPoint("TOPLEFT",self.curr_color_texture,"TOPRIGHT",1,0)
		elseif i == 11 then
			self.color_selector[i]:NewPoint("BOTTOMLEFT",self.curr_color_texture,"BOTTOMRIGHT",1,0)
		elseif i == 21 then
			self.color_selector[i]:NewPoint("LEFT",self.color_selector[10],"RIGHT",1,0)
		elseif i == 23 then
			self.color_selector[i]:NewPoint("LEFT",self.color_selector[20],"RIGHT",1,0)
		else
			self.color_selector[i]:NewPoint("LEFT",self.color_selector[i-1],"RIGHT",1,0)
		end
	end

	self.color_selector_mini = {}
	for i=1,#colors do
		local colorNum = i
		if i > 10 and i <= 12 then
			colorNum = i + 10
		elseif i > 12 and i <= 22 then
			colorNum = i - 2
		end

		self.color_selector_mini[i] = ELib:Icon(self,nil,floor((COLOR_SIZE - 3) / 4),true):Icon(unpack(colors[colorNum])):OnClick(function()
			curr_color = colorNum
			self.curr_color_texture:SetColorTexture(unpack(colors[colorNum]))
		end)
		if i == 1 then
			self.color_selector_mini[i]:NewPoint("TOPLEFT",self.curr_color_texture,"TOPRIGHT",1,-1)
		elseif (i - 1) % 6 == 0 then
			self.color_selector_mini[i]:NewPoint("TOP",self.color_selector_mini[i-6],"BOTTOM",0,-1)
		else
			self.color_selector_mini[i]:NewPoint("LEFT",self.color_selector_mini[i-1],"RIGHT",1,0)
		end
	end

	local ICONS_SIZE = 40
	self.icon_selector = {}
	for i=1,#icons_list do
		local t = icons_list[i]
		self.icon_selector[i] = ELib:Icon(self,type(t)=='table' and t[1] or t,floor(ICONS_SIZE / 2),true):OnClick(function()
			curr_icon = i
			self.curr_color_texture:SetTexture(icons_list[i])
		end)
		if type(t)=='table' then
			self.icon_selector[i].texture:SetTexCoord(select(2,unpack(t)))
		end
		if i == 1 then
			self.icon_selector[i]:NewPoint("TOPLEFT",self.curr_color_texture,"TOPRIGHT",1,0)
		elseif i == 13 then
			self.icon_selector[i]:NewPoint("BOTTOMLEFT",self.curr_color_texture,"BOTTOMRIGHT",1,0)
		else
			self.icon_selector[i]:NewPoint("LEFT",self.icon_selector[i-1],"RIGHT",1,0)
		end
	end

	self.size = ELib:Slider(self,L.VisualNoteSize):Size(100):Point("TOPLEFT",170,-50):Range(3,36):SetTo(8):OnChange(function(self,val)
		dot_size = floor(val+0.5)
		half_dot_size_sq = (dot_size / 3) ^ 2
		self.tooltipText = dot_size
		self:tooltipReload()
	end)

	self.trans = ELib:Slider(self,L.bossmodsalpha):Size(100):Point("TOPLEFT",170,-50):Range(1,50):SetTo(50):OnChange(function(self,val)
		curr_trans = floor(val+0.5) * 2
		self.tooltipText = curr_trans
		self:tooltipReload()
	end)
	self.trans.Low:SetText("0%")
	self.trans.High:SetText("100%")
	self.trans.Low.SetText = function() end
	self.trans.High.SetText = function() end

	self.textAddData = ELib:Edit(self):Size(90,20):Point("TOPLEFT",160,-50):TopText(L.VisualNoteTextToAdd):OnChange(function(self)
		curr_text = self:GetText()
	end)
	self.textAddData:SetMaxBytes(100)
	self.textAddData.Button = ELib:Templates_GUIcons(3,self.textAddData)
	self.textAddData.Button:SetPoint("LEFT",self.textAddData,"RIGHT",1,0)
	self.textAddData.Button:SetSize(20,20)
	ELib:Border(self.textAddData.Button,1,.24,.25,.30,1)

	local classToColor = {
		WARRIOR=13,
		PALADIN=14,
		HUNTER=21,
		ROGUE=6,
		PRIEST=11,
		DEATHKNIGHT=4,
		SHAMAN=9,
		MAGE=8,
		WARLOCK=23,
		MONK=22,
		DRUID=5,
		DEMONHUNTER=24,
		EVOKER=25,
	}

	local function TextAddData_SetValue(_,arg1,arg2)
		ELib:DropDownClose()
		self.textAddData:SetText(arg1)
		curr_color = arg2
		self.curr_color_texture:SetColorTexture(unpack(colors[arg2]))
	end

	self.textAddData.Button:SetScript("OnClick",function(self)
		self.List = {}

		for _, name, _, class in ExRT.F.IterateRoster do
			name = ExRT.F.delUnitNameServer(name)
			local colorTable = colors[ classToColor[class] ]
			self.List[#self.List + 1] = {
				text = name,
				colorCode = "|cff"..format("%02x%02x%02x",colorTable[1]*255,colorTable[2]*255,colorTable[3]*255),
				justifyH = "CENTER",
				arg1 = name,
				arg2 = classToColor[class],
				func = TextAddData_SetValue,
			}
		end

		ELib.ScrollDropDown.ClickButton(self)
	end)
	self.textAddData.Button.Width = 200
	self.textAddData.Button.Lines = 20
	self.textAddData.Button.isButton = true
	self.textAddData.Button.isModern = true

	self.imgpath = ELib:Edit(self):Size(250,20):Point("LEFT",self.curr_color_texture,"RIGHT",10,0):TopText("Image path:"):Text(curr_imgpath):OnChange(function(self)
		curr_imgpath = self:GetText():trim()
		curr_imgpath = tonumber(curr_imgpath) or curr_imgpath
		module.options.curr_color_texture:SetTexture(curr_imgpath)
	end)


	local isRU = ExRT.locale == "ruRU"
	for name,text in pairs({
		brush = isRU and "Кисть: рисовать от руки" or "Brush: draw by hand",
		icons = isRU and "Метки и значки" or "Marks and icons",
		text = isRU and "Текст: сначала впишите его в поле" or "Text: type it in the field first",
		objects = isRU and "Круг" or "Circle",
		objects_fullcircle = isRU and "Закрашенный круг" or "Filled circle",
		objects_line = isRU and "Линия: тянуть от начала до конца" or "Line: pull from its start to its end",
		objects_rectangle = isRU and "Прямоугольник" or "Rectangle",
		objects_image = isRU and "Картинка: портрет босса выбранной карты или путь к файлу" or "Image: the portrait of the boss of the chosen map, or the path of a file",
		move = isRU and "Перемещать нарисованное, а за пустое место - саму карту.\nЩелчок выделяет объект: размер, толщина, текст. Двойной щелчок по тексту - правка на месте" or "Move what is drawn, or the map itself by an empty place.\nA click selects an object: its size, thickness, text. A double click on a text edits it in place",
	}) do
		self["tool_select_"..name]:Tooltip(text)
	end

	self.tool_select_brush:Click()

	---------------------
	--- Background ------
	---------------------

	local function GetBackground()
		local dot
		for d,_ in pairs(backgrounds) do
			if not d:IsShown() then
				dot = d
				break
			end
		end
		if not dot then
			dot = self.main.C:CreateTexture(nil,"BACKGROUND")
			backgrounds[dot] = true
		end
		dot:Show()
		return dot
	end
	local function SetBackground(background,centerX,centerY,scale)
		for b,_ in pairs(backgrounds) do
			b:Hide()
		end
		if type(background) == 'string' then
			local b = GetBackground()
			b:SetSize(self.main:GetSize())
			b:SetTexture(background)
			b:SetPoint("TOPLEFT",0,0)
			return b
		elseif type(background) == 'table' and type(background[1]) == 'string' then
			-- halves side by side, or four quarters
			local cols = #background == 4 and 2 or #background
			local width,height = self.main:GetWidth()/cols,self.main:GetHeight()/(#background/cols)
			for i=1,#background do
				local b = GetBackground()
				b:ClearAllPoints()
				b:SetSize(width,height)
				b:SetTexture(background[i])
				b:SetPoint("TOPLEFT",width*((i-1)%cols),-height*floor((i-1)/cols))
			end
		elseif type(background) == 'table' then
			local b = GetBackground()
			b:SetSize(self.main:GetSize())
			b:SetColorTexture(unpack(background))
			b:SetPoint("TOPLEFT",0,0)
			return b
		elseif type(background) == 'number' then
			local layers = C_Map.GetMapArtLayers(background)
			if layers and layers[1] then
				local layerInfo = layers[1]

				local backData = C_Map.GetMapArtLayerTextures(background,1)

				local widthCount = ceil(layerInfo.layerWidth/layerInfo.tileWidth)
				local heightCount = ceil(layerInfo.layerHeight/layerInfo.tileHeight)

				scale = scale or 1

				local adjustX = self.main:GetWidth() / 2 - layerInfo.layerWidth * (centerX or 0.5) * scale
				local adjustY = self.main:GetHeight() / 2 - layerInfo.layerHeight * (centerY or 0.5) * scale

				for i=1,heightCount do
					for j=1,widthCount do
						local p = (i-1)*widthCount + j
						local t = GetBackground()

						t:SetSize(layerInfo.tileWidth*scale,layerInfo.tileHeight*scale)
						t:SetPoint("TOPLEFT",adjustX + layerInfo.tileWidth * (j-1) * scale,-(i-1)*layerInfo.tileHeight * scale-adjustY)

						t:SetTexture(backData[p])
					end
				end
			end
		end
	end
	self.SetBackground = SetBackground

	-- a map of a boss: his name on the ribbon, his portrait in the image tool
	local mapTitle = self.main.C:CreateFontString(nil,"BORDER")
	mapTitle:SetFont(ExRT.F.defFont,15,"")
	mapTitle:SetTextColor(.22,.13,.05)
	mapTitle:SetPoint("CENTER",self.main.C,"TOPLEFT",self.main:GetWidth()/2,-self.main:GetHeight()*61/1072)
	mapTitle:Hide()
	self.mapTitle = mapTitle
	local BOSS_PATH = "Interface\\AddOns\\"..MRT243.DIR.."\\media\\boss_"
	local mapBosses = {}	-- [id of the map] = { portrait, portrait }
	self.boss_selector = {}
	for i=1,2 do
		self.boss_selector[i] = ELib:Icon(self,nil,22,true):Point("LEFT",self.imgpath,"RIGHT",6+(i-1)*26,0):OnClick(function(button)
			self:SetBossImage(button.path)
		end)
		self.boss_selector[i]:Hide()
	end
	function self:SetBossImage(path)
		curr_imgpath = path
		self.tool_select_objects_image.texture:SetTexture(path)
		self.imgpath:SetText(path)
		self.imgpath:SetCursorPosition(1)
	end
	function self:UpdateBossSelector()
		local bosses = mapBosses[curr_map]
		for i=1,#self.boss_selector do
			local button = self.boss_selector[i]
			local show = tool_selected == 6 and bosses and #bosses > 1 and bosses[i]
			if show then
				button.path = BOSS_PATH..bosses[i]
				button.texture:SetTexture(button.path)
			end
			button:SetShown(show and true or false)
		end
	end
	function self:MapChosen(name)
		local bosses = mapBosses[curr_map]
		mapTitle:SetText(name)
		mapTitle:SetShown(bosses or curr_map >= 401 and curr_map <= 452)
		for size=15,8,-1 do		-- a long name has to fit the ribbon
			mapTitle:SetFont(ExRT.F.defFont,size,"")
			if mapTitle:GetStringWidth() <= 315 then
				break
			end
		end
		if bosses then
			self:SetBossImage(BOSS_PATH..bosses[1])
		end
		self:UpdateBossSelector()
	end

	self.SelectMapDropDown = ELib:DropDown(self,260,11):Size(67):Point("TOPLEFT",615,-55):SetText(L.VisualNoteSelectMap.."...")
	self.SelectMapDropDown.Lines = nil
	local function SelectMapDropDown_SetValue(_,arg1,arg2)
		ELib:DropDownClose()
		SetBackground(unpack(arg1))
		curr_map = arg2
		curr_data[2] = arg2
		VMRT.VisNote.lastMap = arg2 ~= 1 and arg2 or nil
		self:PinInstance(arg2)
		self:MapChosen(self:MapName(arg2))
		if mapBosses[arg2] then
			self.tool_select_objects_image:Click()
		end
	end
	self.SelectMapDropDown.Text:SetFont(self.SelectMapDropDown.Text:GetFont(),8,"")

	local function ZoneNameFromMap(mapID)
		return (C_Map.GetMapInfo(mapID or 0) or {}).name or ("Map ID "..mapID)
	end

	local maps = {
		--1-10
		{"None",{}},
		{L.S_ZoneT22Uldir..": "..L.bossName[2141],{1149,0.51,0.3,2}},	--MOTHER
		{L.S_ZoneT22Uldir..": "..L.bossName[2144],{1148,0.5,0.3,1.8}},	--Taloc
		{L.S_ZoneT22Uldir..": "..L.bossName[2136],{1151,0.47,0.5,1.6}},	--Zek'voz
		{L.S_ZoneT22Uldir..": "..L.bossName[2134],{1152,0.51,0.45,1.5}},	--Vectis
		{L.S_ZoneT22Uldir..": "..L.bossName[2128],{1153,0.53,0.5,1.5}},	--Fetid Devourer
		{L.S_ZoneT22Uldir..": "..L.bossName[2145],{1154,0.5,0.53,1.5}},	--Zul
		{L.S_ZoneT22Uldir..": "..L.bossName[2135],{1155,0.52,0.85,3}},	--Mythrax
		{L.S_ZoneT22Uldir..": "..L.bossName[2122],{1155,0.52,0.27,2.2}},	--G'huun
		{"white",{"Interface/Buttons/WHITE8X8"}},

		--11-20
		{L.S_ZoneT22Uldir..": "..L.bossName[2135].." [S]",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/Uldir7"}},
		{L.EJInstanceName[968],{934,0.54}},
		{L.EJInstanceName[1001],{936,nil,nil,0.9}},
		{L.EJInstanceName[1041],{1004,nil,nil,0.9}},
		{L.EJInstanceName[1012],{1010,nil,nil,0.9}},
		{L.EJInstanceName[1023],{1162,nil,nil,0.8}},
		{L.EJInstanceName[1022],{1041,nil,nil,0.9}},
		{L.EJInstanceName[1036],{1039,nil,nil,0.9}},
		{L.EJInstanceName[1030],{1038,nil,nil,0.8}},
		{L.S_ZoneT23Siege..": "..L.bossName[2265].." [H]",{1358,0.29,0.37,6}},	--Frida H

		--21-30
		{L.S_ZoneT23Siege..": "..L.bossName[2265].." [A]",{1352,0.49,0.70,6}},	--Frida A
		{L.S_ZoneT23Siege..": "..L.bossName[2263].." [H]",{1358,0.41,0.65,6}},	--Grong H
		{L.S_ZoneT23Siege..": "..L.bossName[2284].." [A]",{1352,0.49,0.52,6}},	--Grong A
		{L.S_ZoneT23Siege..": "..L.bossName[2266].." [H]",{1358,0.49,0.65,6}},	--Flamefist H
		{L.S_ZoneT23Siege..": "..L.bossName[2285].." [A]",{1352,0.49,0.33,6}},	--Flamefist A
		{L.S_ZoneT23Siege..": "..L.bossName[2271],{1353,0.42,0.67,1.5}},	--Treasure Guardian
		{L.S_ZoneT23Siege..": "..L.bossName[2268],{1354,0.475,0.67,2.5}},	--Loa Council
		{L.S_ZoneT23Siege..": "..L.bossName[2272],{1357,0.475,0.48,3}},		--King Rastakhan
		{L.S_ZoneT23Siege..": "..L.bossName[2276],{1352,0.49,0.32,6}},		--Mekkatorque
		{L.S_ZoneT23Siege..": "..L.bossName[2281],{1364,0.5,0.49}},		--Jaina

		--31-40
		{L.S_ZoneT23Storms..": "..L.bossName[2269],{1345,0.51,0.37,3}},		--Cabal
		{L.S_ZoneT23Storms..": "..L.bossName[2273],{1346,0.27,0.53,3}},		--Uunat

		{L.S_ZoneT24Eternal..": "..L.bossName[2298],{1512,0.49,0.48,3}},	--Abyssal Commander Sivara
		{L.S_ZoneT24Eternal..": "..L.bossName[2305],{1513,0.47,0.19,6}},	--Radiance of Azshara
		{L.S_ZoneT24Eternal..": "..L.bossName[2289],{1514,0.5,0.5,1}},		--Blackwater Behemoth
		{L.S_ZoneT24Eternal..": "..L.bossName[2304],{1513,0.47,0.69,6}},	--Lady Ashvane
		{L.S_ZoneT24Eternal..": "..L.bossName[2303],{1517,0.74,0.47,2.5}},	--Orgozoa
		{L.S_ZoneT24Eternal..": "..L.bossName[2311],{1518,0.34,0.48,1.5}},	--The Queen's Court
		{L.S_ZoneT24Eternal..": "..L.bossName[2293],{1519,0.17,0.48,4}},	--Za'qul
		{L.S_ZoneT24Eternal..": "..L.bossName[2299],{1520,0.47,0.53,1.1}},	--Queen Azshara

		--41-50
		{L.EJInstanceName[1178].." [1]",{1490,0.6,nil,0.3}},
		{L.EJInstanceName[1178].." [2]",{1491,nil,nil,0.9}},
		{L.EJInstanceName[1178].." [3]",{1494,nil,nil,0.9}},
		{L.EJInstanceName[1178].." [4]",{1497,nil,nil,0.9}},
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2329],{1581,0.51,0.83,5}},	--Wrathion
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2327],{1581,0.22,0.60,5}},	--Maut
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2334],{1581,0.78,0.60,4}},	--Prophet Skitra
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2328],{1592,0.48,0.47,2.3}},	--Dark Inquisitor Xanesh
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2336],{1593,0.39,0.55,1.7}},	--Vexiona
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2333],{1590,0.55,0.58,2.5}},	--The Hivemind

		--51-60
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2331],{1591,0.61,0.64,1.7}},	--Ra-den the Despoiled
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2335],{1594,0.52,0.73,3}},	--Shad'har the Insatiable
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2343],{1595,0.33,0.57,1.5}},	--Drest'agath
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2345],{1596,0.48,0.31,3}},	--Il'gynoth, Corruption Reborn
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2337],{1597,0.48,0.5,1.2}},	--Carapace of N'Zoth
		{L.S_ZoneT25Nyalotha..": "..L.bossName[2344],{1597,0.48,0.26,4}},	--N'Zoth the Corruptor
		{"Razorgore the Untamed",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_razorgore"}},
		{"Vaelastrasz the Corrupt",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_vaelastrasz"}},
		{"Broodlord Laylash",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_broodlord"}},
		{"Firemaw",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_firemaw"}},

		--61-70
		{"Ebonroc",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_ebonroc"}},
		{"Flamegor",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_flamegor"}},
		{"Chromaggus",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_chromaggus"}},
		{"Nefarian",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bwl_nefarian"}},
		{"Molten Core",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/mc"}},
		{"Zul'gurub",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/zg"}},
		{"Ruins of Ahn'Qiraj",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/aq20"}},
		{"Map",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/aq40"}},
		{"Entrance",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/aq40_entrance"}},
		{"C'Thun",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/aq40_cthun"}},

		--71-80
		{"Map",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/naxx"}},
		{"Arachnid Quarter",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/naxx_arachnid"}},
		{"Construct Quarter",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/naxx_construct"}},
		{"Militairy Quarter",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/naxx_militairy"}},
		{"Plague Quarter",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/naxx_plague"}},
		{"Sapphiron / Kel'thuzad",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/naxx_sapp_kel"}},
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2398],{1735,0.59,0.80,5}},	--Shriekwing
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2418],{1735,0.67,0.50,5}},	--Huntsman Altimor
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2402],{1746,0.53,0.53,1.5}},--Kael'thas
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2383],{1735,0.36,0.35,5}},	--Hungering Destroyer

		--81-90
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2399],{1735,0.59,0.80,5}},	--Sludgefist
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2405],{1745,0.65,0.24,5}},	--Broker Curator
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2406],{1744,0.44,0.44,3}},	--Lady Inerva Darkvein
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2412],{1750,0.56,0.54,2}},--The Council of Blood
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2417],{1747,0.29,0.51,3}},	--Stone Legion Generals
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2407].." 1",{1747,0.52,0.52,2.5}},	--Sire Denathrius
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2407].." 2",{1748,0.49,0.53,1}},	--Sire Denathrius
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2407].." 2",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria102"}},
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2407].." 1",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria101"}},
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2417],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria9"}},

		--91-100
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2412],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria8"}},
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2405],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria6"}},
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2402],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria7"}},
		{L.NoteColorBlack:lower(),{{0,0,0,1}}},
		{L.NoteColorGrey:lower(),{{.5,.5,.5,1}}},
		{L.NoteColorGreen:lower(),{{.5,1,.5,1}}},
		{L.NoteColorRed:lower(),{{1,.5,.5,1}}},
		{L.NoteColorBlue:lower(),{{.5,.5,1,1}}},
		{L.NoteColorYellow:lower(),{{1,1,.5,1}}},
		{L.S_ZoneT26CastleNathria..": "..L.bossName[2398].."/"..L.bossName[2399],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/nathria1"}},	--Shriekwing/Sludgefist

		--101-110
		{ZoneNameFromMap(1339),{1339,nil,nil,0.8}},	--Warsong Gulch
		{ZoneNameFromMap(1366),{1366,nil,nil,0.9}},	--Arathi Basin
		{ZoneNameFromMap(1537),{1537,nil,nil,0.9}},	--Alterac Valley
		{ZoneNameFromMap(397),{397,nil,nil,0.9}},	--Eye of the Storm
		{ZoneNameFromMap(169),{169,nil,nil,0.9}},	--Isle of Conquest
		{ZoneNameFromMap(275),{275,nil,nil,0.9}},	--The Battle for Gilneas
		{ZoneNameFromMap(1334),{1334,nil,nil,0.9}},	--Wintergrasp
		{ZoneNameFromMap(1478),{1478,nil,nil,0.9}},	--Ashran
		{ZoneNameFromMap(206),{206,nil,nil,0.9}},	--Twin Peaks
		{ZoneNameFromMap(423),{423,nil,nil,0.9}},	--Silvershard Mines

		--111-120
		{ZoneNameFromMap(417),{417,nil,nil,0.9}},	--Temple of Kotmogu
		{ZoneNameFromMap(907),{907,nil,nil,0.9}},	--Seething Shore
		{ZoneNameFromMap(1576),{1576,nil,nil,0.9}},	--Deepwind Gorge
		{L.S_ZoneT27SoD..": "..L.bossName[2435].." 1",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod10a"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2435].." 2",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod10b"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2435].." 3",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod10c"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2423],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod1"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2433],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod2"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2429],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod3"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2432],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod4"}},

		--121-130
		{L.S_ZoneT27SoD..": "..L.bossName[2434],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod5"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2430],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod6"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2436],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod7"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2422].." 1",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod9a"}},
		{L.S_ZoneT27SoD..": "..L.bossName[2422].." 2",{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sod9b"}},
		{"Black Temple 1",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt1"}},
		{"Black Temple 2",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt2"}},
		{"Black Temple 3",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt3"}},
		{"Black Temple 4",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt4"}},
		{"Black Temple 5",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt5"}},

		--131-140
		{"Black Temple 6",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt6"}},
		{"Black Temple 7",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt7"}},
		{"Black Temple 8",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/bt8"}},
		{"Gruul's Lair",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/gruul"}},
		{"Battle for Mount Hyjal",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/hyj"}},
		{"Magtheridon's Lair",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/mag"}},
		{"Serpentshrine Cavern",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/sc"}},
		{"Tempest Keep",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/tk"}},
		{"Sunwell Plateau 1",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/sw1"}},
		{"Sunwell Plateau 2",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/sw2"}},

		--141-150
		{L.S_ZoneT28SFO..": "..L.bossName[2512],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo1"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2542],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo2"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2553],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo3"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2540],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo4"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2544],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo5"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2539],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo6"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2529],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo7"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2546],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo8"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2543],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo9"}},
		{L.S_ZoneT28SFO..": "..L.bossName[2549],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo10"}},

		--151-160
		{L.S_ZoneT28SFO..": "..L.bossName[2537],{"Interface/AddOns/"..MRT243.DIR.."/mediamodern/sotfo11"}},
		{"Ulduar 1",{147,nil,nil,0.8}},
		{"Ulduar 2",{148,nil,nil,0.8}},
		{"Ulduar 3",{149,nil,nil,0.8}},
		{"Ulduar 4",{150,nil,nil,0.8}},
		{"Ulduar 5",{151,nil,nil,0.8}},
		{"Ulduar 6",{152,nil,nil,0.8}},
		{"Trial of the Crusader 1",{172,nil,nil,0.8}},
		{"Trial of the Crusader 2",{173,nil,nil,0.8}},
		{"Icecrown Citadel 1",{186,nil,nil,0.8}},

		--161-170
		{"Icecrown Citadel 2",{187,nil,nil,0.8}},
		{"Icecrown Citadel 3",{188,nil,nil,0.8}},
		{"Icecrown Citadel 4",{189,nil,nil,0.8}},
		{"Icecrown Citadel 5",{190,nil,nil,0.8}},
		{"Icecrown Citadel 6",{191,nil,nil,0.8}},
		{"Icecrown Citadel 7",{192,nil,nil,0.8}},
		{"Icecrown Citadel 8",{193,nil,nil,0.8}},
		{"The Ruby Sanctum",{200,nil,nil,0.8}},
		{"Onyxia's Lair",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/ony"}},
		{"The Eye of Eternity",{141,nil,nil,0.8}},

		--171-180
		{"The Obsidian Sanctum",{155,nil,nil,0.8}},
		{"Naxxramas 1",{166,nil,nil,0.8}},
		{"Naxxramas 2",{162,nil,nil,0.8}},
		{"Naxxramas 3",{163,nil,nil,0.8}},
		{"Naxxramas 4",{164,nil,nil,0.8}},
		{"Naxxramas 5",{165,nil,nil,0.8}},
		{"Naxxramas 6",{167,nil,nil,0.8}},
		{L.S_ZoneT29VotI..": "..L.bossName[2587],{2119,0.57,0.21,4}},
		{L.S_ZoneT29VotI..": "..L.bossName[2590],{2120,0.43,0.69,4}},
		{L.S_ZoneT29VotI..": "..L.bossName[2635],{2121,0.55,0.51,0.9}},

		--181-190
		{L.S_ZoneT29VotI..": "..L.bossName[2592],{2122,0.27,0.33,3}},
		{L.S_ZoneT29VotI..": "..L.bossName[2639],{2122,0.21,0.75,3}},
		{L.S_ZoneT29VotI..": "..L.bossName[2614],{2126,0.51,0.51,1.5}},
		{L.S_ZoneT29VotI..": "..L.bossName[2605],{2124,0.50,0.50,1.5}},
		{L.S_ZoneT29VotI..": "..L.bossName[2607],{2125,0.54,0.5,1}},
		{"Flame Leviathan",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld1"}},
		{"Razorscale",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld2"}},
		{"XT-002 Deconstructor",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld3"}},
		{"Assembly of Iron",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld4"}},
		{"Kologarn",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld5"}},

		--191-200
		{"Auriaya",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld6"}},
		{"Hodir",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld7"}},
		{"Thorim",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld8"}},
		{"Freya",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld9"}},
		{"Mimiron",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld10"}},
		{"General Vezax",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld11"}},
		{"Yogg-Saron",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld12"}},
		{"Yogg-Saron room 1",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld13"}},
		{"Yogg-Saron room 2",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld14"}},
		{"Yogg-Saron room 3",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/uld15"}},

		--201-210
		{L.S_ZoneT30..": "..L.bossName[2688],{2166,0.51,0.72,6}},
		{L.S_ZoneT30..": "..L.bossName[2687],{2167,0.49,0.62,3}},
		{L.S_ZoneT30..": "..L.bossName[2693],{2166,0.35,0.23,5}},
		{L.S_ZoneT30..": "..L.bossName[2682],{2168,0.42,0.34,2.5}},
		{L.S_ZoneT30..": "..L.bossName[2680],{2166,0.67,0.21,6}},
		{L.S_ZoneT30..": "..L.bossName[2689],{2166,0.51,0.23,6}},
		{L.S_ZoneT30..": "..L.bossName[2683],{2166,0.51,0.45,6}},
		{L.S_ZoneT30..": "..L.bossName[2684],{2169,0.51,0.28,2.5}},
		{L.S_ZoneT30..": "..L.bossName[2685],{2170,0.49,0.71,4}},
		{"Lord Marrowgar",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc1"}},

		--211-220
		{"Lady Deathwhisper",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc2"}},
		{"Gunship Battle",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc3"}},
		{"Deathbringer Saurfang",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc4"}},
		{"Festergut",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc5"}},
		{"Rotface",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc6"}},
		{"Professor Putricide",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc7"}},
		{"Blood Prince Council",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc8"}},
		{"Blood-Queen Lana'thel",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc9"}},
		{"Valithria Dreamwalker",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc10"}},
		{"Sindragosa",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc11"}},

		--221-230
		{"The Lich King",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc12"}},
		{"The Lich King [Frostmourne]",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc13"}},
		{"The Lich King",{"Interface/AddOns/"..MRT243.DIR.."/mediaclassic/icc14"}},
		{L.S_ZoneT31..": "..L.bossName[2820],{2232,0.51,0.32,2}},
		{L.S_ZoneT31..": "..L.bossName[2731],{2244,0.36,0.31,5}},
		{L.S_ZoneT31..": "..L.bossName[2737],{2244,0.55,0.58,5}},
		{L.S_ZoneT31..": "..L.bossName[2708],{2240,0.62,0.31,5}},
		{L.S_ZoneT31..": "..L.bossName[2728],{2240,0.43,0.61,5}},
		{L.S_ZoneT31..": "..L.bossName[2824],{2233,0.50,0.33,4.5}},
		{L.S_ZoneT31..": "..L.bossName[2786],{2237,0.49,0.52,1}},

		--231-240
		{L.S_ZoneT31..": "..L.bossName[2677],{2238,0.45,0.53,1}},
		{L.S_ZoneT11_ToB..": "..L.bossName[1030],{294,0.53,0.20,4.5}},
		{L.S_ZoneT11_ToB..": "..L.bossName[1032],{294,0.53,0.78,4}},
		{L.S_ZoneT11_ToB..": "..L.bossName[1028],{295,0.42,0.46,2.5}},
		{L.S_ZoneT11_ToB..": "..L.bossName[1029],{295,0.70,0.76,2.5}},
		{L.S_ZoneT11_ToB..": "..L.bossName[1082],{296,0.53,0.43,1.5}},
		{L.S_ZoneT11_BD..": "..L.bossName[1024],{285,0.27,0.57,5}},
		{L.S_ZoneT11_BD..": "..L.bossName[1027],{285,0.65,0.57,5}},
		{L.S_ZoneT11_BD..": "..L.bossName[1023],{286,0.24,0.70,5}},
		{L.S_ZoneT11_BD..": "..L.bossName[1022],{286,0.47,0.31,3.5}},

		--241-250
		{L.S_ZoneT11_BD..": "..L.bossName[1025],{286,0.70,0.70,5}},
		{L.S_ZoneT11_BD..": "..L.bossName[1026],{286,0.47,0.70,3.5}},
		{L.S_ZoneT11_TotFW..": "..L.bossName[1035],{328,0.47,0.50,1.3}},
		{L.S_ZoneT11_TotFW..": "..L.bossName[1034],{328,0.47,0.50,6}},
		{L.S_ZoneT11_BH,{282,nil,nil,0.9}},
		{L.S_ZoneT12..": "..L.bossName[1197],{367,0.20,0.33,3.5}},
		{L.S_ZoneT12..": "..L.bossName[1204],{367,0.65,0.75,5}},
		{L.S_ZoneT12..": "..L.bossName[1206],{367,0.62,0.44,4}},
		{L.S_ZoneT12..": "..L.bossName[1205],{367,0.48,0.52,1.5}},
		{L.S_ZoneT12..": "..L.bossName[1200],{367,0.49,0.35,4}},

		--251-260
		{L.S_ZoneT12..": "..L.bossName[1185],{369,0.51,0.78,4}},
		{L.S_ZoneT12..": "..L.bossName[1203],{369,0.50,0.19,5}},
		{L.S_ZoneT13..": "..L.bossName[1294],{410,0.51,0.53,0.9}},
		{L.S_ZoneT13..": "..L.bossName[1295],{411,0.47,0.50,0.9}},
		{L.S_ZoneT13..": "..L.bossName[1296],{412,0.52,0.52,0.9}},
		{L.S_ZoneT32..": "..L.bossName[2902],{2292,0.51,0.39,2}},
		{L.S_ZoneT32..": "..L.bossName[2917],{2291,0.45,0.69,2}},
		{L.S_ZoneT32..": "..L.bossName[2898],{2293,0.59,0.30,2}},
		{L.S_ZoneT32..": "..L.bossName[2918],{2292,0.38,0.60,2}},
		{L.S_ZoneT32..": "..L.bossName[2919],{2294,0.55,0.75,4}},

		--261-270
		{L.S_ZoneT32..": "..L.bossName[2920],{2294,0.25,0.47,4}},
		{L.S_ZoneT32..": "..L.bossName[2921],{2294,0.42,0.49,4}},
		{L.S_ZoneT32..": "..L.bossName[2922],{2295,0.48,0.54,2}},
		{L.S_ZoneT33..": "..L.bossName[3009],{2406,0.47,0.46,1.5}},
		{L.S_ZoneT33..": "..L.bossName[3010],{2406,0.50,0.18,1.5}},
		{L.S_ZoneT33..": "..L.bossName[3011],{2406,0.36,0.20,1.5}},
		{L.S_ZoneT33..": "..L.bossName[3012],{2406,0.56,0.79,1.5}},
		{L.S_ZoneT33..": "..L.bossName[3013],{2406,0.30,0.77,1.5}},
		{L.S_ZoneT33..": "..L.bossName[3014],{2408,0.48,0.48,2}},
		{L.S_ZoneT33..": "..L.bossName[3015],{2411,0.50,0.75,3}},

		--271-280
		{L.S_ZoneT33..": "..L.bossName[3016],{2409,0.52,0.77,3}},
		{L.EJInstanceName[317]..": "..L.bossName[1500],{473,0.20,0.51,2.5}},
		{L.EJInstanceName[317]..": "..L.bossName[1407],{473,0.68,0.82,2.5}},
		{L.EJInstanceName[330]..": "..L.bossName[1501],{475,0.30,0.74,2}},
		{L.EJInstanceName[320],{456}},
		{L.S_ZoneT34..": "..L.bossName[3129],{2460,0.765,0.266,2}},
		{L.S_ZoneT34..": "..L.bossName[3130],{2461,0.45,0.66,2}},
		{L.S_ZoneT34..": "..L.bossName[3131],{2462,0.63,0.65,5}},
		{L.S_ZoneT34..": "..L.bossName[3132],{2464,0.61,0.48,3}},
		{L.S_ZoneT34..": "..L.bossName[3133],{2465,0.53,0.37,4}},

		--281-290
		{L.S_ZoneT34..": "..L.bossName[3122],{2465,0.35,0.71,3}},
		{L.S_ZoneT34..": "..L.bossName[3134],{2466,0.49,0.55,5}},
		{L.S_ZoneT34..": "..L.bossName[3135],{2467,0.76,0.49,1.5}},
		{L.S_ZoneT34..": "..L.bossName[3135],{2468,0.43,0.53,1.5}},
		{L.S_ZoneT34..": "..L.bossName[3135],{2470,0.49,0.50,1.5}},
		{L.S_ZoneT34..": "..L.bossName[3135],{2471}},
		{L.EJInstanceName[362]..": "..L.bossName[1575],{509,0.27,0.78,4}},
		{L.EJInstanceName[362]..": "..L.bossName[1573],{511,0.49,0.41,1.5}},
		{L.EJInstanceName[362]..": "..L.bossName[1572],{512,0.71,0.33,4}},
		{L.EJInstanceName[362]..": "..L.bossName[1574],{512,0.57,0.78,4}},

		--291-300
		{L.EJInstanceName[362]..": "..L.bossName[1576],{512,0.42,0.58,4}},
		{L.EJInstanceName[362]..": "..L.bossName[1559],{513,0.25,0.60,2}},
		{L.EJInstanceName[362]..": "..L.bossName[1579],{514,0.50,0.51,2}},
		{L.EJInstanceName[362]..": "..L.bossName[1580],{515,0.52,0.68,2}},
		{L.S_ZoneT35A..": "..L.bossName[3181],{2530,0.45,0.53,1}},
		{L.S_ZoneT35D..": "..L.bossName[3306],{2532,0.51,0.44,1.3}},
		{L.S_ZoneT35KD..": "..L.bossName[3183],{2534,0.50,0.44,1.3}},
		{L.EJInstanceName[369]..": "..L.bossName[1602],{557,0.42,0.45,2}},
		{L.EJInstanceName[369]..": "..L.bossName[1604],{558,0.30,0.67,2}},
		{L.EJInstanceName[369]..": "..L.bossName[1606],{560,0.47,0.61,2}},

		--301-310
		{L.EJInstanceName[369]..": "..L.bossName[1603],{562,0.65,0.72,2.5}},
		{L.EJInstanceName[369]..": "..L.bossName[1594],{564,0.52,0.29,3}},
		{L.EJInstanceName[369]..": "..L.bossName[1599],{564,0.51,0.74,2}},
		{L.EJInstanceName[369]..": "..L.bossName[1601],{565,0.56,0.44,1.7}},
		{L.EJInstanceName[369]..": "..L.bossName[1593],{566,0.68,0.34,2}},
		{L.EJInstanceName[369]..": "..L.bossName[1623],{567,0.50,0.57,1.5}},
		{L.EJInstanceName[369]..": "..L.bossName[1623],{568,0.52,0.52,1}},
		{L.EJInstanceName[369]..": "..L.bossName[1623],{569,0.50,0.50,1}},
		{L.EJInstanceName[369]..": "..L.bossName[1623],{570,0.58,0.54,1.5}},
		{L.S_ZoneT35S..": "..L.bossName[3181],{2427,0.73,0.72,2}},

		--311-320
		{L.S_ZoneT36RG..": "..L.bossName[3379],{2632,0.51,0.54,2}},
		{L.S_ZoneT36VA..": "..L.bossName[3470],{2606,0.5,0.5,4}},
		{L.S_ZoneT36VA..": "..L.bossName[3421],{2607,0.5,0.58,2}},
		{L.S_ZoneT36VA..": "..L.bossName[3445],{2608,0.53,0.3,3}},
		{L.S_ZoneT36VA..": "..L.bossName[3455],{2608,0.43,0.70,2.5}},
		{L.S_ZoneT36VA..": "..L.bossName[3497],{2609,0.48,0.32,3}},
		{L.S_ZoneT36VA..": "..L.bossName[3420],{2609,0.55,0.72,3}},
		{L.S_ZoneT36VA..": "..L.bossName[3429],{2610,0.50,0.77,3}},
		{L.S_ZoneT36VA..": "..L.bossName[3492],{2610,0.50,0.26,3.5}},
	}

	-- the maps of the dungeons (tools/dungeons.py): four quarters, as the rooms of the bosses
	local RU = ExRT.locale == "ruRU"
	local function Dungeon(id,file,en,ru,kind)
		local path = "Interface\\AddOns\\"..MRT243.DIR.."\\mediaclassic\\"..(kind or "d_")..file
		maps[id] = {RU and ru or en,{{path.."1",path.."2",path.."3",path.."4"}}}
		if kind == "r_" then
			mapBosses[id] = file == "hyjal_a" and {"winterchill","anetheron"} or file == "hyjal_h" and {"kazrogal","azgalor"} or file == "brutallus" and {"brutallus","felmyst"} or {file}
		end
	end
	Dungeon(401,"kz1","1: Attumen - Moroes - Maiden - Opera","1: Аттумен - Мороуз - Дева - Опера")
	Dungeon(402,"kz2","2: Curator","2: Смотритель")
	Dungeon(403,"kz3","3: Aran - Netherspite - Chess - Prince - Nightbane","3: Аран - Гнев Пустоты - Шахматы - Принц - Ночная Погибель")
	Dungeon(404,"za","Zul'Aman","Зул'Аман")
	Dungeon(411,"ramp","Hellfire Ramparts","Бастионы Адского Пламени")
	Dungeon(412,"bf","The Blood Furnace","Кузня Крови")
	Dungeon(413,"sh","The Shattered Halls","Разрушенные залы")
	Dungeon(414,"sp","The Slave Pens","Узилище")
	Dungeon(415,"ub","The Underbog","Нижетопь")
	Dungeon(416,"sv","The Steamvault","Паровое подземелье")
	Dungeon(417,"mt","Mana-Tombs","Гробницы Маны")
	Dungeon(418,"ac","Auchenai Crypts","Аукенайские гробницы")
	Dungeon(419,"seth","Sethekk Halls","Сетеккские залы")
	Dungeon(420,"sl","Shadow Labyrinth","Темный лабиринт")
	Dungeon(421,"dur","Old Hillsbrad Foothills","Старые предгорья Хилсбрада")
	Dungeon(422,"bm","The Black Morass","Черные топи")
	Dungeon(423,"mech","The Mechanar","Механар")
	Dungeon(424,"bot","The Botanica","Ботаника")
	Dungeon(425,"arc","The Arcatraz","Аркатрац")
	Dungeon(426,"mgt","Magisters' Terrace","Терраса Магистров")
	Dungeon(431,"rfc","Ragefire Chasm","Огненная пропасть")
	Dungeon(432,"dm","The Deadmines","Мертвые копи")
	Dungeon(433,"wc","Wailing Caverns","Пещеры Стенаний")
	Dungeon(434,"sfk","Shadowfang Keep","Крепость Темного Клыка")
	Dungeon(435,"stock","The Stockade","Тюрьма")
	Dungeon(436,"bfd","Blackfathom Deeps","Непроглядная Пучина")
	Dungeon(437,"gnom","Gnomeregan","Гномреган")
	Dungeon(438,"rfk","Razorfen Kraul","Лабиринты Иглошкурых")
	Dungeon(439,"smg","Scarlet Monastery: Graveyard","Монастырь Алого ордена: кладбище")
	Dungeon(440,"sml","Scarlet Monastery: Library","Монастырь Алого ордена: библиотека")
	Dungeon(441,"sma","Scarlet Monastery: Armory","Монастырь Алого ордена: оружейная")
	Dungeon(442,"smc","Scarlet Monastery: Cathedral","Монастырь Алого ордена: собор")
	Dungeon(443,"rfd","Razorfen Downs","Курганы Иглошкурых")
	Dungeon(444,"ulda","Uldaman","Ульдаман")
	Dungeon(445,"zf","Zul'Farrak","Зул'Фаррак")
	Dungeon(446,"mara","Maraudon","Мародон")
	Dungeon(447,"st","Sunken Temple","Затонувший храм")
	Dungeon(448,"brd","Blackrock Depths","Глубины Черной горы")
	Dungeon(449,"brs","Blackrock Spire","Пик Черной горы")
	Dungeon(450,"dire","Dire Maul","Забытый Город")
	Dungeon(451,"scholo","Scholomance","Некроситет")
	Dungeon(452,"strat","Stratholme","Стратхольм")
	-- the rooms of the raid bosses (tools/rooms.py)
	Dungeon(501,"attumen","Attumen the Huntsman","Ловчий Аттумен","r_")
	Dungeon(502,"moroes","Moroes","Мороуз","r_")
	Dungeon(503,"maiden","Maiden of Virtue","Благочестивая дева","r_")
	Dungeon(504,"opera","Opera","Опера","r_")
	Dungeon(505,"curator","The Curator","Смотритель","r_")
	Dungeon(506,"illhoof","Terestian Illhoof","Терестиан Больное Копыто","r_")
	Dungeon(507,"aran","Shade of Aran","Тень Арана","r_")
	Dungeon(508,"netherspite","Netherspite","Гнев Пустоты","r_")
	Dungeon(509,"chess","Chess Event","Шахматы","r_")
	Dungeon(510,"prince","Prince Malchezaar","Принц Малчезар","r_")
	Dungeon(511,"nightbane","Nightbane","Ночная Погибель","r_")
	Dungeon(521,"maulgar","High King Maulgar","Король Молгар","r_")
	Dungeon(522,"gruul","Gruul the Dragonkiller","Груул Драконобой","r_")
	Dungeon(531,"magtheridon","Magtheridon","Магтеридон","r_")
	Dungeon(541,"hydross","Hydross the Unstable","Гидросс Нестабильный","r_")
	Dungeon(542,"lurker","The Lurker Below","Скрытень из глубин","r_")
	Dungeon(543,"leotheras","Leotheras the Blind","Леотерас Слепец","r_")
	Dungeon(544,"karathress","Fathom-Lord Karathress","Повелитель глубин Каратресс","r_")
	Dungeon(545,"morogrim","Morogrim Tidewalker","Морогрим Волноступ","r_")
	Dungeon(546,"vashj","Lady Vashj","Леди Вайш","r_")
	Dungeon(551,"alar","Al'ar","Ал'ар","r_")
	Dungeon(552,"reaver","Void Reaver","Страж Бездны","r_")
	Dungeon(553,"solarian","High Astromancer Solarian","Верховный звездочет Солариан","r_")
	Dungeon(554,"kael","Kael'thas Sunstrider","Кель'тас Солнечный Скиталец","r_")
	Dungeon(561,"hyjal_a","Alliance base: Winterchill - Anetheron","База Альянса: Лютый Хлад - Анетерон","r_")
	Dungeon(562,"hyjal_h","Horde base: Kaz'rogal - Azgalor","База Орды: Каз'рогал - Азгалор","r_")
	Dungeon(563,"archimonde","Archimonde","Архимонд","r_")
	Dungeon(571,"najentus","High Warlord Naj'entus","Верховный Полководец Надж'ентус","r_")
	Dungeon(572,"supremus","Supremus","Супремус","r_")
	Dungeon(573,"akama","Shade of Akama","Тень Акамы","r_")
	Dungeon(574,"teron","Teron Gorefiend","Терон Кровожад","r_")
	Dungeon(575,"bloodboil","Gurtogg Bloodboil","Гуртогг Кипящая Кровь","r_")
	Dungeon(576,"reliquary","Reliquary of Souls","Реликварий Потерянных","r_")
	Dungeon(577,"shahraz","Mother Shahraz","Матушка Шахраз","r_")
	Dungeon(578,"council","The Illidari Council","Совет Иллидари","r_")
	Dungeon(579,"illidan","Illidan Stormrage","Иллидан Ярость Бури","r_")
	Dungeon(581,"nalorakk","Nalorakk","Налоракк","r_")
	Dungeon(582,"akilzon","Akil'zon","Акил'зон","r_")
	Dungeon(583,"janalai","Jan'alai","Джан'алай","r_")
	Dungeon(584,"halazzi","Halazzi","Халаззи","r_")
	Dungeon(585,"malacrass","Hex Lord Malacrass","Повелитель проклятий Малакрасс","r_")
	Dungeon(586,"zuljin","Zul'jin","Зул'джин","r_")
	Dungeon(591,"kalecgos","Kalecgos","Калесгос","r_")
	Dungeon(592,"sathrovarr","Sathrovarr (demon realm)","Сатроварр (мир демонов)","r_")
	Dungeon(593,"brutallus","Brutallus - Felmyst","Бруталл - Пророк Скверны","r_")
	Dungeon(594,"twins","Eredar Twins","Эредарские близнецы","r_")
	Dungeon(595,"muru","M'uru","М'ууру","r_")
	Dungeon(596,"kiljaeden","Kil'jaeden","Кил'джеден","r_")
	Dungeon(601,"onyxia","Onyxia","Ониксия","r_")

	local mapsSorted = {
		1,
		{L.NoteColor,10,94,95,96,97,98,99},
		{L.S_ZoneT36VA.."/"..L.S_ZoneT36RG,311,312,313,314,315,316,317,318,319},
		{L.S_ZoneT35S,310},
		{L.S_ZoneT35KD.."/"..L.S_ZoneT35D.."/"..L.S_ZoneT35A,295,296,297},
		{L.S_ZoneT34,283,284,285,286,282,281,280,279,278,277,276},
		{L.S_ZoneT33,271,270,269,268,267,266,265,264},
		{L.S_ZoneT32,263,262,261,260,259,258,257,256},
		{L.S_ZoneT31,231,230,229,228,227,226,225,224},
		{L.S_ZoneT30,209,208,207,206,205,204,203,202,201},
		{L.S_ZoneT29VotI,185,184,183,182,181,180,179,178},
		{L.S_ZoneT28SFO,151,150,149,148,147,146,145,144,143,142,141},
		{L.S_ZoneT27SoD,114,115,116,124,125,123,122,121,120,119,118,117},
		{L.S_ZoneT26CastleNathria.." Ingame",100,93,91,92,90,89,88},
		{L.S_ZoneT26CastleNathria,77,78,79,80,81,82,83,84,85,86,87},
		{BATTLEFIELDS,101,102,103,104,105,106,107,108,109,110,111,112,113},
		{L.S_ZoneT25Nyalotha,45,46,47,48,49,50,51,52,53,54,55,56},
		{L.S_ZoneT24Eternal,40,39,38,37,36,35,34,33},
		{L.S_ZoneT23Storms,32,31},
		{L.S_ZoneT23Siege,30,29,28,27,26,25,24,23,22,21,20},
		{L.S_ZoneT22Uldir,9,8,11,7,6,5,4,2,3},
		{DUNGEONS..": "..EXPANSION_NAME7,41,42,43,44,12,13,14,15,16,17,18,19},
	}
	if ExRT.isClassic or ExRT.isFE then
		mapsSorted = {
			1,
			{L.NoteColor,10,94,95,96,97,98,99},
		}
		if ExRT.isMoP then
			ExRT.F.table_add(mapsSorted,{
				{L.EJInstanceName[369],306,309,308,307,305,304,303,302,301,300,299,298},
				{L.EJInstanceName[362],287,288,289,290,291,292,293,294},
				{(EXPANSION_NAME4 or "MoP").. " T14",272,273,274,275},
			})
		end
		if ExRT.isCata then
			ExRT.F.table_add(mapsSorted,{
				{L.S_ZoneT13,253,254,255},
				{L.S_ZoneT12,246,247,248,249,250,251,252},
				{L.S_ZoneT11_ToB,232,233,234,235,236},
				{L.S_ZoneT11_BD,237,238,239,240,241,242},
				{L.S_ZoneT11_TotFW,243,244},
				{L.S_ZoneT11_BH,245},
			})
		end
		if ExRT.isLK then
			ExRT.F.table_add(mapsSorted,{
				{"The Ruby Sanctum",168},
				{"Icecrown Citadel [rooms]",210,211,212,213,214,215,216,217,218,219,220,223,221,222},
				{"Icecrown Citadel",160,161,162,163,164,165,166,167},
				{"Onyxia's Lair",169},
				{"Trial of the Crusader",158,159},
				{"Ulduar [visual]",186,187,188,189,190,191,192,193,194,195,196,197,198,199,200},
				{"Ulduar",152,153,154,155,156,157},
				{"The Eye of Eternity",170},
				{"The Obsidian Sanctum",171},
				{"Naxxramas",172,173,174,175,176,177},
			})
		end
		if ExRT.isBC then
			ExRT.F.table_add(mapsSorted,{
				{RU and "Подземелья: Burning Crusade" or "Dungeons: Burning Crusade",411,412,413,414,415,416,417,418,419,420,421,422,423,424,425,426},
				{RU and "Подземелья: классика" or "Dungeons: Classic",431,432,433,434,435,436,437,438,439,440,441,442,443,444,445,446,447,448,449,450,451,452},
				{"Sunwell Plateau",139,140,591,592,593,594,595,596},
				{"Battle for Mount Hyjal",135,561,562,563},
				{"Black Temple",126,127,128,129,130,131,132,133,571,572,573,574,575,576,577,578,579},
				{"Tempest Keep",138,551,552,553,554},
				{"Serpentshrine Cavern",137,541,542,543,544,545,546},
				{"Gruul's Lair",134,521,522},
				{"Magtheridon's Lair",136,531},
				{"Zul'Aman",404,581,582,583,584,585,586},
				{"Karazhan",401,402,403,501,502,503,504,505,506,507,508,509,510,511},
			})
		end
		if ExRT.isBC then
			ExRT.F.table_add(mapsSorted,{{"Onyxia's Lair",601}})
		end
		ExRT.F.table_add(mapsSorted,{
			{"Blackwing Lair",57,58,59,60,61,62,63,64},
			{"Molten Core",65},
			{"Naxxramas"..(ExRT.isLK and " [classic]" or ""),71,72,73,74,75,76},
			{"Ruins of Ahn'Qiraj",67},
			{"Temple of Ahn'Qiraj",68,69,70},
			{"Zul'gurub",66},
		})
	end
	if RU then
		local NAMES = {
			["Onyxia's Lair"] = "Логово Ониксии", ["Sunwell Plateau"] = "Плато Солнечного Колодца", ["Battle for Mount Hyjal"] = "Битва за гору Хиджал", ["Black Temple"] = "Черный храм",
			["Tempest Keep"] = "Крепость Бурь", ["Serpentshrine Cavern"] = "Змеиное святилище", ["Gruul's Lair"] = "Логово Груула",
			["Magtheridon's Lair"] = "Логово Магтеридона", ["Zul'Aman"] = "Зул'Аман", ["Karazhan"] = "Каражан", ["Blackwing Lair"] = "Логово Крыла Тьмы",
			["Molten Core"] = "Огненные Недра", ["Naxxramas"] = "Наксрамас", ["Ruins of Ahn'Qiraj"] = "Руины Ан'Киража", ["Temple of Ahn'Qiraj"] = "Храм Ан'Киража",
			["Zul'gurub"] = "Зул'Гуруб", ["Razorgore the Untamed"] = "Бритвосмерт Неукротимый", ["Vaelastrasz the Corrupt"] = "Валестраз Порочный", ["Broodlord Laylash"] = "Предводитель драконов Разящий Бич",
			["Firemaw"] = "Огнечрев", ["Ebonroc"] = "Черноскал", ["Flamegor"] = "Пламегор", ["Chromaggus"] = "Хромаггус", ["Nefarian"] = "Нефариан", ["C'Thun"] = "К'Тун",
			["Map"] = "Карта", ["Entrance"] = "Вход", ["Arachnid Quarter"] = "Паучий квартал", ["Construct Quarter"] = "Квартал мерзости",
			["Militairy Quarter"] = "Военный квартал", ["Plague Quarter"] = "Чумной квартал", ["Sapphiron / Kel'thuzad"] = "Сапфирон / Кел'Тузад", ["None"] = "Без карты",
		}
		local function Name(text)
			local base,num = text:match("^(.-)( ?%d*)$")
			return NAMES[text] or NAMES[base] and NAMES[base]..num or text
		end
		for _,map in pairs(maps) do
			map[1] = Name(map[1])
		end
		for i=1,#mapsSorted do
			if type(mapsSorted[i]) == "table" then
				mapsSorted[i][1] = Name(mapsSorted[i][1])
			end
		end
	end
	for i=1,#mapsSorted do
		local p = mapsSorted[i]
		if type(p)=='table' then
			local subList = {}
			for j=2,#p do
				if type(p[j])=="string" then
					subList[#subList + 1] = {
						text = p[j],
						isTitle = true,
					}
				else
					local map = maps[ p[j] ]
					if map then
						subList[#subList + 1] = {
							text = maps[ p[j] ][1],
							func = SelectMapDropDown_SetValue,
							arg1 = maps[ p[j] ][2],
							arg2 = mapsSorted[i][j],
						}
					else
						print('error','map '..p[j]..' not found')
					end
				end
			end
			self.SelectMapDropDown.List[#self.SelectMapDropDown.List + 1] = {
				text = p[1],
				subMenu = subList,
			}
		else
			self.SelectMapDropDown.List[#self.SelectMapDropDown.List + 1] = {
				text = maps[p][1],
				func = SelectMapDropDown_SetValue,
				arg1 = maps[p][2],
				arg2 = mapsSorted[i],
			}
		end
	end
	-- the instance once chosen stays: the list holds its maps only, till the button next to it clears the choice
	local allMaps = self.SelectMapDropDown.List
	local function GroupOf(id)
		for i=1,#mapsSorted do
			local group = mapsSorted[i]
			if type(group) == "table" then
				for j=2,#group do
					if group[j] == id then
						return i,group
					end
				end
			end
		end
	end
	function self:PinInstance(id)
		local index,group = GroupOf(id)
		if group and id >= 11 and (id < 94 or id > 99) then
			VMRT.VisNote.instance = id
			local list = {}
			if id >= 411 and id <= 452 then		-- a dungeon has one map
				for _,line in ipairs(allMaps[index].subMenu) do
					if line.arg2 == id then
						list[1] = line
					end
				end
			else
				list[1] = {text = group[1],isTitle = true}
				for _,line in ipairs(allMaps[index].subMenu) do
					list[#list + 1] = line
				end
			end
			list[#list + 1] = {
				text = "|cffffd100"..(RU and "Выбрать другое подземелье" or "Choose another instance"),
				func = function()
					ELib:DropDownClose()
					self:PinInstance(0)
				end,
			}
			self.SelectMapDropDown.List = list
			self.SelectMapDropDown:SetText(id >= 411 and id <= 452 and maps[id][1] or group[1])
			self.clearInstance:Show()
		elseif id == 0 then
			VMRT.VisNote.instance = nil
			VMRT.VisNote.lastMap = nil
			self.SelectMapDropDown.List = allMaps
			self.SelectMapDropDown:SetText(L.VisualNoteSelectMap.."...")
			self.clearInstance:Hide()
		end
	end
	self.clearInstance = ELib:Button(self,"X"):Size(20,20):Point("LEFT",self.SelectMapDropDown,"RIGHT",3,0):Tooltip(RU and "Очистить выбор: показать все подземелья и рейды" or "Clear the choice: show all the instances"):OnClick(function()
		ELib:DropDownClose()
		self:PinInstance(0)
	end)
	self.clearInstance:Hide()
	if VMRT.VisNote.instance and maps[VMRT.VisNote.instance] then
		self:PinInstance(VMRT.VisNote.instance)
	end

	function self:MapName(id)
		return maps[id] and maps[id][1] or ""
	end
	function self:SetPredefinedMap(pos)
		if not maps[pos] then
			SetBackground(unpack(maps[1][2]))
			curr_map = 1
		else
			SetBackground(unpack(maps[pos][2]))
			curr_map = pos
		end
		self:MapChosen(self:MapName(curr_map))
	end
	-- the map by the place: the raid the player has entered is chosen, the boss in the target opens his room
	local RAID_MAP = {
		[532] = 401,[568] = 404,[565] = 521,[544] = 531,[548] = 541,[550] = 551,[534] = 561,[564] = 571,[580] = 591,[249] = 601,
		[409] = 65,[469] = 57,[531] = 68,[533] = 71,[309] = 66,[509] = 67,
		[543] = 411,[542] = 412,[540] = 413,[547] = 414,[546] = 415,[545] = 416,[557] = 417,[558] = 418,[556] = 419,[555] = 420,[560] = 421,[269] = 422,
		[554] = 423,[553] = 424,[552] = 425,[585] = 426,[389] = 431,[36] = 432,[43] = 433,[33] = 434,[34] = 435,[48] = 436,[90] = 437,[47] = 438,
		[189] = 442,[129] = 443,[70] = 444,[209] = 445,[349] = 446,[109] = 447,[230] = 448,[229] = 449,[429] = 450,[289] = 451,[329] = 452,
	}
	local FIGHT_MAP = {
		[652] = 501,[653] = 502,[654] = 503,[655] = 504,[656] = 505,[657] = 506,[658] = 507,[659] = 508,[660] = 509,[661] = 510,[662] = 511,
		[649] = 521,[650] = 522,[651] = 531,[623] = 541,[624] = 542,[625] = 543,[626] = 544,[627] = 545,[628] = 546,
		[730] = 551,[731] = 552,[732] = 553,[733] = 554,[618] = 561,[619] = 561,[620] = 562,[621] = 562,[622] = 563,
		[601] = 571,[602] = 572,[603] = 573,[604] = 574,[605] = 575,[606] = 576,[607] = 577,[608] = 578,[609] = 579,
		[779] = 581,[778] = 582,[780] = 583,[781] = 584,[782] = 585,[783] = 586,
		[724] = 591,[725] = 593,[726] = 593,[727] = 594,[728] = 595,[729] = 596,
	}
	local CREATURE_MAP = {
		[24892] = 592,[10184] = 601,[22856] = 576,[16816] = 509,[21684] = 509,[21752] = 509,
		[17521] = 504,[17533] = 504,[17534] = 504,[17535] = 504,[17543] = 504,[17546] = 504,[17547] = 504,[18168] = 504,
	}
	local function IsEmptyNote(data)
		return #data <= 2 and (data.name or "") == ""
	end
	local function OpenRoom(id)
		self:SaveData()
		local data = self:GetCurrentData()
		if data[2] == id then
			return
		elseif not IsEmptyNote(data) then
			-- what is drawn is left alone: the last note with this room, else an empty one
			local found,empty,foundTime
			for i=1,#VMRT.VisNote.data do
				local note = VMRT.VisNote.data[i]
				local sync = VMRT.VisNote.sync_data[ note[1] or "" ]
				if note[2] == id and not IsEmptyNote(note) and (not found or (sync and sync.time or 0) >= foundTime) then
					found,foundTime = note,sync and sync.time or 0
				elseif IsEmptyNote(note) then
					empty = note
				end
			end
			if not found then
				found = empty
				if not found then
					found = self:CreateNew()
					VMRT.VisNote.data[#VMRT.VisNote.data + 1] = found
				end
				found[2] = id
			end
			self:LoadData(found)
		else
			data[2] = id
			self:SetPredefinedMap(id)
		end
		VMRT.VisNote.lastMap = id
		self:PinInstance(id)
	end
	local function SameGroup(id,id2)
		local index = GroupOf(id)
		return id == id2 or index and index == GroupOf(id2 or 0) and not (id >= 411 and id <= 452)
	end
	function self:MapByPlace()
		local _,_,_,_,raid = MRT243.Where()
		local place = RAID_MAP[raid]
		if module.db.place ~= raid then
			module.db.place,module.db.placeBoss = raid,nil
			if place and not SameGroup(place,VMRT.VisNote.instance) then		-- once for an entrance: the choice by hand is stronger
				self:PinInstance(place)
				VMRT.VisNote.lastMap = place
				self:SaveData()
				local data = self:GetCurrentData()
				if IsEmptyNote(data) then
					data[2] = place
					self:SetPredefinedMap(place)
				end
			end
		end
		local entry = place and MRT243.EntryOf(UnitGUID("target"))
		local room = entry and (CREATURE_MAP[entry] or FIGHT_MAP[ MRT243.fightOf[entry] or 0 ])
		if room and room ~= module.db.placeBoss then
			module.db.placeBoss = room
			OpenRoom(room)
		end
	end
	self.placeWatch = CreateFrame("Frame",nil,self)
	self.placeWatch:SetScript("OnEvent",function()
		if self:IsVisible() and not isLiveSession then
			self:MapByPlace()
		end
	end)
	self.placeWatch:RegisterEvent("PLAYER_TARGET_CHANGED")

	-- the ready layouts (Layouts.lua) of the chosen instance first, then all the others
	local function AddLayout(_,layout)
		ELib.ScrollDropDown.Close()
		self:SaveData()
		local new = self:CreateNew()
		new[2] = layout.map
		for i=1,#layout.data do
			new[i+2] = layout.data[i]
		end
		new.name = self:LayoutName(layout)
		while #new.name > 50 do		-- by whole letters
			new.name = new.name:gsub("[%z\1-\127\194-\244][\128-\191]*$","")
		end
		VMRT.VisNote.data[#VMRT.VisNote.data + 1] = new
		self:LoadData(new)
		VMRT.VisNote.lastMap = layout.map
		self:PinInstance(layout.map)
	end
	function self:LayoutName(layout)
		local name = self:MapName(layout.map)
		if layout.name == "" then
			return name
		elseif layout.map == 561 or layout.map == 562 or layout.map == 593 then		-- two bosses in one room
			return layout.name
		end
		return name..": "..layout.name
	end
	function self:LayoutList()
		local groups,order = {},{}
		for _,layout in ipairs(MRT243.Layouts) do
			local index,group = GroupOf(layout.map)
			if not groups[index] then
				groups[index] = {{text = group[1],isTitle = true}}
				order[#order + 1] = index
			end
			groups[index][#groups[index] + 1] = {text = self:LayoutName(layout),arg1 = layout,func = AddLayout}
		end
		local first = GroupOf(VMRT.VisNote.instance or 0)
		local list = {}
		if groups[first or 0] then
			ExRT.F.table_add(list,groups[first])
		end
		for _,index in ipairs(order) do
			if index ~= first then
				ExRT.F.table_add(list,groups[index])
			end
		end
		return list
	end

	function self:SetDebugMap(...)
		SetBackground(...)
	end


	---------------------
	--- DOTS (BRUSH) ----
	---------------------

	local function GetDot()
		local dot
		for d,_ in pairs(dots) do
			if not d:IsShown() then
				dot = d
				break
			end
		end
		if not dot then
			dot = self.main.C:CreateTexture(nil,"ARTWORK",nil,2)
			dot:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256")
			dots[dot] = true
		end
		dot:Show()
		return dot
	end

	local ignoreLimitations
	local function AddDot(x,y)
		x = floor(x + 0.5)
		y = floor(y + 0.5)
		if x > self.main:GetWidth() or y > self.main:GetHeight() then
			return
		end
		if not ignoreLimitations then
			for i=1,#dots_pos_X do
				local x2,y2 = dots_pos_X[i],dots_pos_Y[i]

				local dX = (x - x2)
				local dY = (y - y2)
				if dots_COLOR[i] == curr_color and (dX * dX + dY * dY) <= half_dot_size_sq then
					return
				end
			end
		end

		local d = GetDot()
		d:SetSize(dot_size,dot_size)
		d:SetPoint("CENTER",self.main.C,"TOPLEFT", x, -y)
		d:SetAlpha(1)
		d:SetVertexColor(unpack(colors[curr_color]))
		local p = #dots_pos_X+1
		dots_pos_X[p] = x
		dots_pos_Y[p] = y
		dots_SIZE[p] = dot_size
		dots_COLOR[p] = curr_color
		dots_GROUP[p] = curr_group
		dots_OBJ[p] = d
		if ignoreLimitations then
			dots_SYNC[p] = true
		else
			special_counter = special_counter + 1
		end
	end

	function self:AddDot(x,y,color,size)
		local a,b = dot_size,curr_color
		dot_size = size
		curr_color = color
		ignoreLimitations = true
		AddDot(x,y)
		dot_size = a
		curr_color = b
		ignoreLimitations = nil
	end
	function self:NextGroup()
		curr_group = curr_group + 1
	end

	local function ProcessDot(fromX,fromY,toX,toY,stackFix)
		if stackFix > 300 then
			return
		end
		local dX = (fromX - toX)
		local dY = (fromY - toY)
		local dist = sqrt(dX * dX + dY * dY)

		local k = 2 / max(1,dist)
		local x = fromX + (toX - fromX) * k
		local y = fromY + (toY - fromY) * k

		if (fromX == toX and fromY == toY) or (dX == 0 and dY == 0) then
			AddDot(toX,toY)
			return
		elseif (fromX < toX and x > toX) or (fromX > toX and x < toX) then
			AddDot(toX,toY)
			return
		else
			AddDot(x,y)
			ProcessDot(x,y,toX,toY,stackFix+1)
			return
		end
	end


	---------------------
	------- LINE --------
	---------------------

	local function GetLine()
		local line
		for l,_ in pairs(lines) do
			if not l:IsShown() then
				line = l
				break
			end
		end
		if not line then
			line = self.main.C:CreateLine(nil,"ARTWORK",nil,2)
			line:SetTexture("interface/buttons/white8x8")
			lines[line] = true
		end
		line:Show()
		return line
	end


	---------------------
	---- LOCKED IMG -----
	---------------------

	local function LockedImgSetState(self,state)
		if state then
			self:SetTexCoord(.625,.6875,.5,.625)
			self:SetVertexColor(1,.5,.5,1)
		else
			self:SetTexCoord(.6875,.75,.5,.625)
			self:SetVertexColor(.5,1,.5,1)
		end
	end

	local function SetLockedImg(obj,group,isHide)
		local img
		for l,_ in pairs(locked_img) do
			if l.g == group then
				img = l
				break
			end
		end
		if isHide then
			if img then
				img:Hide()
				img.g = nil
			end
			return
		end
		if not img then
			for l,_ in pairs(locked_img) do
				if not l:IsShown() then
					img = l
					break
				end
			end
		end
		if not img then
			img = self.main.C:CreateTexture(nil,"ARTWORK",nil,7)
			img:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\DiesalGUIcons16x256x128")
			img.SetState = LockedImgSetState
			locked_img[img] = true
		end
		img:ClearAllPoints()
		img:SetPoint("CENTER",obj,0,0)
		img:SetSize(30,30)
		img.o = obj
		img.g = group
		img:SetState(lockedGroups[group])
		img:Show()
		return img
	end
	local function UpdateLockedImg(group)
		for l,_ in pairs(locked_img) do
			if l.g == group then
				l:SetState(lockedGroups[group])
			end
		end
	end
	function LockedImgHideAll()
		for l,_ in pairs(locked_img) do
			if l:IsShown() then
				l:Hide()
			end
			l.g = nil
		end
	end

	---------------------
	--- ICONS -----------
	---------------------

	local function GetIcon()
		local icon
		for i,_ in pairs(icons) do
			if not i:IsShown() then
				icon = i
				break
			end
		end
		if not icon then
			icon = self.main.C:CreateTexture(nil,"ARTWORK",nil,-1)
			icons[icon] = true
		end
		local t = icons_list[curr_icon]
		if type(t) == 'table' then
			icon:SetTexCoord(select(2,unpack(t)))
			icon:SetTexture(t[1])
		else
			icon:SetTexCoord(0,1,0,1)
			icon:SetTexture(t)
		end
		icon:SetAlpha(1)
		icon:Show()
		return icon
	end

	local function ProcessIcon(fromX,fromY,toX,toY)
		local I = nil
		local p = nil
		for i=#icon_pos_X,1,-1 do
			if icon_GROUP[i] == curr_group then
				I = icon_OBJ[i]
				p = i
				break
			elseif icon_GROUP[i] < curr_group then
				break
			end
		end

		if not I then
			I = GetIcon()
		end
		I:SetPoint("CENTER",self.main.C,"TOPLEFT",fromX,-fromY)
		local size = max(max(6,toX - fromX),max(6,toY - fromY)) * 2
		I:SetSize(size,size)

		if not p then
			p = #icon_pos_X+1
		end
		icon_pos_X[p] = fromX
		icon_pos_Y[p] = fromY
		icon_SIZE[p] = size
		icon_OBJ[p] = I
		icon_TYPE[p] = curr_icon
		icon_GROUP[p] = curr_group
	end

	function self:AddIcon(x,y,type,size)
		local a = curr_icon
		curr_icon = type

		if icons_list[curr_icon] then
			local I = GetIcon()
			I:SetPoint("CENTER",self.main.C,"TOPLEFT",x,-y)
			I:SetSize(size,size)

			local p = #icon_pos_X+1

			icon_pos_X[p] = x
			icon_pos_Y[p] = y
			icon_SIZE[p] = size
			icon_OBJ[p] = I
			icon_TYPE[p] = curr_icon
			icon_SYNC[p] = true
			icon_GROUP[p] = curr_group
		end

		curr_icon = a
	end

	---------------------
	--- TEXT ------------
	---------------------

	local function GetText()
		local text
		for t,_ in pairs(texts) do
			if not t:IsShown() then
				text = t
				break
			end
		end
		if not text then
			text = self.main.C:CreateFontString(nil,"ARTWORK","GameFontNormal",4)
			text:SetFont(text:GetFont(),12,"OUTLINE")
			texts[text] = true
		end
		text:SetTextColor(unpack(colors[curr_color]))
		text:SetAlpha(1)
		text:SetText(curr_text)
		text:Show()
		return text
	end

	local function ProcessText(fromX,fromY,toX,toY)
		local T = nil
		local p = nil
		for i=#text_pos_X,1,-1 do
			if text_GROUP[i] == curr_group then
				T = text_OBJ[i]
				p = i
				break
			elseif text_GROUP[i] < curr_group then
				break
			end
		end

		if not T then
			T = GetText()
		end
		T:SetPoint("CENTER",self.main.C,"TOPLEFT",fromX,-fromY)
		local size = max(10,toX - fromX)
		T:SetFont(T:GetFont(),size,"OUTLINE")

		if not p then
			p = #text_pos_X+1
		end
		text_pos_X[p] = fromX
		text_pos_Y[p] = fromY
		text_SIZE[p] = size
		text_OBJ[p] = T
		text_DATA[p] = curr_text
		text_COLOR[p] = curr_color
		text_GROUP[p] = curr_group
	end

	function self:AddText(x,y,text,color,size)
		local a,b = curr_text,curr_color
		curr_text = text
		curr_color = color

		local T = GetText()
		T:SetPoint("CENTER",self.main.C,"TOPLEFT",x,-y)
		T:SetFont(T:GetFont(),size,"OUTLINE")

		local p = #text_pos_X+1

		text_pos_X[p] = x
		text_pos_Y[p] = y
		text_SIZE[p] = size
		text_OBJ[p] = T
		text_DATA[p] = curr_text
		text_COLOR[p] = curr_color
		text_SYNC[p] = true
		text_GROUP[p] = curr_group

		curr_text = a
		curr_color = b
	end

	---------------------
	--- OBJECTS ---------
	---------------------

	local function GetDotObj()
		local dot
		for d,_ in pairs(objects) do
			if not d:IsShown() then
				dot = d
				break
			end
		end
		if not dot then
			dot = self.main.C:CreateTexture(nil,"ARTWORK",nil,1)
			dot:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256")
			dot.isC = true
			objects[dot] = true
		end
		if not dot.isC then
			dot:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\circle256")
			dot.isC = true
		end
		dot:SetPoint("CENTER",self.main.C,"TOPLEFT",-1000,1000)
		dot:Show()
		return dot
	end

	local function ProcessObject(fromX,fromY,toX,toY)
		for o,_ in pairs(objects) do
			if o.g == curr_group then
				o:Hide()
				o.g = nil	-- a hidden one left with the group would be moved instead of the shown
			end
		end
		for l,_ in pairs(lines) do
			if l.g == curr_group then
				l:Hide()
				l.g = nil
			end
		end
		local size
		if curr_object == 1 then
			size = min(max(10,toX - fromX),max(10,toY - fromY)) * 2
			local circleLen = 2*PI*size
			local len = ceil(circleLen / (dot_size / 2))
			for i=0,len-1 do
				local x = fromX + size * math.cos(2*PI/len*i)
				local y = fromY + size * math.sin(2*PI/len*i)

				local o = GetDotObj()
				o:SetPoint("CENTER",self.main.C,"TOPLEFT",x,-y)
				o.g = curr_group
				o.t = nil

				o:SetSize(dot_size,dot_size)
				o:SetAlpha(1)
				o:SetVertexColor(unpack(colors[curr_color]))
			end
		elseif curr_object == 2 then
			size = min(max(10,toX - fromX),max(10,toY - fromY)) * 2

			local o = GetDotObj()
			o:SetPoint("CENTER",self.main.C,"TOPLEFT",fromX,-fromY)
			o.g = curr_group
			o.t = curr_trans / 100

			o:SetSize(size,size)
			o:SetVertexColor(unpack(colors[curr_color]))
			o:SetAlpha(curr_trans / 100)
		elseif curr_object == 3 or curr_object == 5 or curr_object == 6 then
			fromX,fromY = max(0,min(800,fromX)), max(0,min(550,fromY))
			toX,toY = max(0,min(800,toX)), max(0,min(550,toY))

			size = dot_size

			local l = GetLine()

			l:SetStartPoint("TOPLEFT",self.main.C,fromX,-fromY)
			l:SetEndPoint("TOPLEFT",self.main.C,toX,-toY)

			l.g = curr_group
			l.t = nil

			l:SetThickness(size)
			l:SetAlpha(1)

			if curr_object == 3 or curr_object == 5 then
				l:SetColorTexture(unpack(colors[curr_color]))
				l:SetVertexColor(1,1,1,1)

				if curr_object == 5 then
					local ll,lr = GetLine(), GetLine()
					
					ll:SetColorTexture(unpack(colors[curr_color]))
					ll:SetVertexColor(1,1,1,1)
					lr:SetColorTexture(unpack(colors[curr_color]))
					lr:SetVertexColor(1,1,1,1)
					
					ll.g = curr_group
					lr.g = curr_group
					
					ll:SetThickness(size)
					ll:SetAlpha(1)
					lr:SetThickness(size)
					lr:SetAlpha(1)
					
					ll:SetEndPoint("TOPLEFT",self.main.C,toX,-toY)
					lr:SetEndPoint("TOPLEFT",self.main.C,toX,-toY)

					local angle = 20 * (PI/180)
					local rotatedX = math.cos(angle) * (fromX - toX) * 0.2 - math.sin(angle) * (fromY - toY) * 0.2 + toX
					local rotatedY = math.sin(angle) * (fromX - toX) * 0.2 + math.cos(angle) * (fromY - toY) * 0.2 + toY

					ll:SetStartPoint("TOPLEFT",self.main.C,rotatedX,-rotatedY)

					local angle = -20 * (PI/180)
					local rotatedX = math.cos(angle) * (fromX - toX) * 0.2 - math.sin(angle) * (fromY - toY) * 0.2 + toX
					local rotatedY = math.sin(angle) * (fromX - toX) * 0.2 + math.cos(angle) * (fromY - toY) * 0.2 + toY

					lr:SetStartPoint("TOPLEFT",self.main.C,rotatedX,-rotatedY)
				end
			elseif curr_object == 6 then
				--l:SetHorizTile(true)
				l:SetTexture("Interface/AddOns/"..MRT243.DIR.."/media/lineGapped","REPEAT")
				l:SetVertexColor(unpack(colors[curr_color]))

				local dX = (fromX - toX)
				local dY = (fromY - toY)
				local dist = sqrt(dX * dX + dY * dY)

				local c = dist / 1024 * 4

				l:SetTexCoord(0,c,0,1)
			end
		elseif curr_object == 4 then
			size = curr_trans

			local o = GetDotObj()
			o:SetTexture()
			o:SetColorTexture(unpack(colors[curr_color]))
			o.isC = nil

			local width,height = max(5,toX-fromX),max(5,toY-fromY)
			if IsShiftKeyDown() then
				width = max(width,height)
				height = width
			end
			toX = fromX + width
			toY = fromY + height

			o:SetPoint("CENTER",self.main.C,"TOPLEFT",fromX+width/2,-fromY-height/2)
			o.g = curr_group
			o.t = curr_trans / 100

			o:SetSize(width,height)
			o:SetAlpha(curr_trans / 100)
		end

		local p
		for i=#object_pos_X,1,-1 do
			if object_GROUP[i] == curr_group then
				p = i
				break
			elseif object_GROUP[i] < curr_group then
				break
			end
		end
		if not p then
			p = #object_pos_X+1
		end
		object_pos_X[p] = fromX
		object_pos_Y[p] = fromY
		object_SIZE[p] = size
		object_TYPE[p] = curr_object
		object_GROUP[p] = curr_group
		object_COLOR[p] = curr_color
		if curr_object == 1 then
			object_DATA1[p] = dot_size
			object_DATA2[p] = 0
		elseif curr_object == 2 then
			object_DATA1[p] = curr_trans
			object_DATA2[p] = 0
		elseif curr_object == 3 or curr_object == 5 or curr_object == 6 then
			object_DATA1[p] = toX
			object_DATA2[p] = toY
		elseif curr_object == 4 then
			object_DATA1[p] = toX
			object_DATA2[p] = toY
		end

		return p
	end

	function self:AddObject(x,y,type,size,color,data1,data2)
		local a,b,c,d = curr_object,dot_size,curr_color,curr_trans
		curr_object = type
		dot_size = type == 1 and data1 or size
		curr_color = color
		curr_trans = type == 4 and size or data1

		local p 
		if type == 3 or type == 5 or type == 6 then
			p = ProcessObject(x,y,data1,data2)
		elseif type == 4 then
			p = ProcessObject(x,y,data1,data2)
		else
			p = ProcessObject(x,y,x+size/2,y+size/2)
		end
		object_SYNC[p] = true

		curr_object = a
		dot_size = b
		curr_color = c
		curr_trans = d
	end

	-- an object drawn again by its data, at other points if they are given
	local function RedrawObject(i,x,y,x2,y2)
		local a,b,c,d,e = curr_object,dot_size,curr_color,curr_trans,curr_group
		local t,size,data1 = object_TYPE[i],object_SIZE[i],object_DATA1[i]
		x,y = x or object_pos_X[i],y or object_pos_Y[i]
		curr_object,curr_color,curr_group = t,object_COLOR[i],object_GROUP[i]
		dot_size = t == 1 and data1 or size
		curr_trans = t == 4 and size or data1
		if t == 1 or t == 2 then
			x2,y2 = x+size/2,y+size/2
		else
			x2,y2 = x2 or data1,y2 or object_DATA2[i]
		end
		ProcessObject(x,y,x2,y2)
		curr_object,dot_size,curr_color,curr_trans,curr_group = a,b,c,d,e
	end

	---------------------
	------ IMAGES -------
	---------------------

	local function GetImage()
		local image
		for i,_ in pairs(images) do
			if not i:IsShown() then
				image = i
				break
			end
		end
		if not image then
			image = self.main.C:CreateTexture(nil,"ARTWORK",nil,-2)
			images[image] = true
		end
		image:SetAlpha(curr_trans / 100)
		image:SetTexture(curr_imgpath)
		image:Show()
		return image
	end

	local function ProcessImage(fromX,fromY,toX,toY)
		local I = nil
		local p = nil
		for i=#image_pos_X,1,-1 do
			if image_GROUP[i] == curr_group then
				I = image_OBJ[i]
				p = i
				break
			elseif image_GROUP[i] < curr_group then
				break
			end
		end

		if not I then
			I = GetImage()
		end

		-- a portrait of a boss: a click puts it there, a pull gives it another size; it stays round
		local isBoss = type(curr_imgpath) == "string" and curr_imgpath:find("\\media\\boss_")
		if isBoss and abs(toX - fromX) < 12 and abs(toY - fromY) < 12 then
			fromX,fromY,toX,toY = fromX-24,fromY-24,fromX+24,fromY+24
		end
		local revHor,revVer
		local width = max(2,abs(toX - fromX))
		local height = max(2,abs(toY - fromY))
		if toX < fromX then
			revHor = true
		end
		if toY < fromY then
			revVer = true
		end
		if abs(fromX - toX) < 2 then
			toX = fromX + (revHor and -2 or 2)
		end
		if abs(fromY - toY) < 2 then
			toY = fromY + (revVer and -2 or 2)
		end
		if isBoss then
			width = max(width,height)
			height = width
			toX = fromX + (revHor and -1 or 1)*width
			toY = fromY + (revVer and -1 or 1)*height
		elseif IsShiftKeyDown() then
			if width == height then
				--nothing
			elseif width < height then
				toY = fromY + (revVer and -1 or 1)*abs(toX - fromX)
				height = max(2,abs(fromY - toY))
			else
				toX = fromX + (revHor and -1 or 1)*abs(toY - fromY)
				width = max(2,abs(toX - fromX))
			end
		end

		local layer = -2
		local sq = abs(toX - fromX)*abs(fromY - toY)
		if sq > 350000 then
			layer = -6
		elseif sq > 100000 then
			layer = -5
		elseif sq > 50000 then
			layer = -4
		elseif sq > 20000 then
			layer = -3
		end

		I:SetPoint("TOPLEFT",self.main.C,"TOPLEFT",revHor and toX or fromX,-(revVer and toY or fromY))
		I:SetSize(width,height)
		I:SetTexCoord(revHor and 1 or 0,revHor and 0 or 1,revVer and 1 or 0,revVer and 0 or 1)
		I:SetDrawLayer("ARTWORK",layer)
		I.t = curr_trans / 100

		if not p then
			p = #image_pos_X+1
		end
		image_pos_X[p] = fromX
		image_pos_Y[p] = fromY
		image_pos_X2[p] = toX
		image_pos_Y2[p] = toY
		image_path[p] = curr_imgpath
		image_alpha[p] = curr_trans
		image_OBJ[p] = I
		image_GROUP[p] = curr_group
	end

	function self:AddImage(x,y,x2,y2,path,alpha)
		local a,b = curr_imgpath,curr_trans
		curr_imgpath = path
		curr_trans = alpha

		local I = GetImage()

		local revHor,revVer
		local width = max(2,x2 - x)
		local height = max(2,y2 - y)
		if x2 < x then
			revHor = true
			width = max(2,x - x2)
		end
		if y2 < y then
			revVer = true
			height = max(2,y - y2)
		end
		if abs(x - x2) < 2 then
			x2 = x + (revHor and -2 or 2)
		end
		if abs(y - y2) < 2 then
			y2 = y + (revVer and -2 or 2)
		end

		local layer = -2
		local sq = abs(x - x2)*abs(y - y2)
		if sq > 350000 then
			layer = -6
		elseif sq > 100000 then
			layer = -5
		elseif sq > 50000 then
			layer = -4
		elseif sq > 20000 then
			layer = -3
		end

		I:SetPoint("TOPLEFT",self.main.C,"TOPLEFT",revHor and x2 or x,-(revVer and y2 or y))
		I:SetSize(width,height)
		I:SetTexCoord(revHor and 1 or 0,revHor and 0 or 1,revVer and 1 or 0,revVer and 0 or 1)
		I:SetDrawLayer("ARTWORK",layer)
		I.t = curr_trans / 100

		local p = #image_pos_X+1

		image_pos_X[p] = x
		image_pos_Y[p] = y
		image_pos_X2[p] = x2
		image_pos_Y2[p] = y2
		image_path[p] = curr_imgpath
		image_alpha[p] = curr_trans
		image_OBJ[p] = I
		image_GROUP[p] = curr_group

		curr_imgpath = a
		curr_trans = b
	end

	---------------------
	------ MOVE ---------
	---------------------

	local movePrevX,movePrevY
	local moveObjects = {}
	local function ProcessMove(fromX,fromY,toX,toY)
		if movePrevX ~= fromX or movePrevY ~= fromY then
			wipe(moveObjects)
			movePrevX = fromX
			movePrevY = fromY

			for i=1,#dots_pos_X do
				local x2,y2 = dots_pos_X[i],dots_pos_Y[i]

				local dX = (fromX - x2)
				local dY = (fromY - y2)
				if sqrt(dX * dX + dY * dY) <= (dots_SIZE[i]/2) and not moveObjects[ dots_GROUP[i] ] then
					moveObjects[ dots_GROUP[i] ] = {
						type = 1,
					}
					local all_obj = moveObjects[ dots_GROUP[i] ]
					for j=1,#dots_pos_X do
						if dots_GROUP[i] == dots_GROUP[j] then
							all_obj[#all_obj+1] = {
								obj = dots_OBJ[j],
								index = j,
								x_table = dots_pos_X,
								y_table = dots_pos_Y,
								x = dots_pos_X[j],
								y = dots_pos_Y[j],
							}
						end
					end
				end
			end
			for i=1,#icon_pos_X do
				local x2,y2 = icon_pos_X[i],icon_pos_Y[i]

				local dX = (fromX - x2)
				local dY = (fromY - y2)
				if sqrt(dX * dX + dY * dY) <= (icon_SIZE[i]/2) then
					moveObjects[ icon_GROUP[i] ] = {
						type = 2,
						index = i,
						x_table = icon_pos_X,
						y_table = icon_pos_Y,
						obj = icon_OBJ[i],
						x = x2,
						y = y2,
					}
				end
			end
			for i=1,#text_pos_X do
				local obj = text_OBJ[i]
				if obj:IsMouseOver() then
					moveObjects[ text_GROUP[i] ] = {
						type = 3,
						index = i,
						x_table = text_pos_X,
						y_table = text_pos_Y,
						obj = text_OBJ[i],
						x = text_pos_X[i],
						y = text_pos_Y[i],
					}
				end
			end
			for i=1,#object_pos_X do
				local x2,y2 = object_pos_X[i],object_pos_Y[i]

				if object_TYPE[i] == 1 then
					local dX = (fromX - x2)
					local dY = (fromY - y2)
					local d = sqrt(dX * dX + dY * dY)
					if d <= (object_SIZE[i] + object_DATA1[i] / 2) and d >= (object_SIZE[i] - object_DATA1[i] / 2) then
						moveObjects[ object_GROUP[i] ] = {
							type = 4,
							index = i,
							x_table = object_pos_X,
							y_table = object_pos_Y,
							x = object_pos_X[i],
							y = object_pos_Y[i],
						}
						local all_obj = moveObjects[ object_GROUP[i] ]
						for d,_ in pairs(objects) do
							if d.g == object_GROUP[i] then
								all_obj[#all_obj+1] = {
									obj = d,
									x = select(4,d:GetPoint()),
									y = -select(5,d:GetPoint()),
								}
							end
						end
					end
				elseif object_TYPE[i] == 2 then
					local dX = (fromX - x2)
					local dY = (fromY - y2)
					if sqrt(dX * dX + dY * dY) <= (object_SIZE[i] / 2) then
						moveObjects[ object_GROUP[i] ] = {
							type = 5,
							index = i,
							x_table = object_pos_X,
							y_table = object_pos_Y,
							x = object_pos_X[i],
							y = object_pos_Y[i],
						}
						for o,_ in pairs(objects) do
							if o.g == object_GROUP[i] then
								moveObjects[ object_GROUP[i] ].obj = o
								break
							end
						end
					end
				elseif object_TYPE[i] == 3 or object_TYPE[i] == 5 or object_TYPE[i] == 6 then
					if IsDotIn(fromX,fromY,x2,object_DATA1[i],object_DATA1[i],x2,y2-object_SIZE[i],object_DATA2[i]-object_SIZE[i],object_DATA2[i]+object_SIZE[i],y2+object_SIZE[i]) or
					IsDotIn(fromX,fromY,x2-object_SIZE[i],x2+object_SIZE[i],object_DATA1[i]+object_SIZE[i],object_DATA1[i]-object_SIZE[i],y2,y2,object_DATA2[i],object_DATA2[i]) then
						moveObjects[ object_GROUP[i] ] = {
							type = 6,
							index = i,
							x_table = object_pos_X,
							y_table = object_pos_Y,
							x = object_pos_X[i],
							y = object_pos_Y[i],
							x2_table = object_DATA1,
							y2_table = object_DATA2,
							x2 = object_DATA1[i],
							y2 = object_DATA2[i],
						}
						local all_obj = moveObjects[ object_GROUP[i] ]
						for d,_ in pairs(lines) do
							if d.g == object_GROUP[i] then
								all_obj[#all_obj+1] = {
									obj = d,
								}
							end
						end
					end
				elseif object_TYPE[i] == 4 then
					if fromX >= x2 and fromX <= object_DATA1[i] and fromY >= y2 and fromY <= object_DATA2[i] then
						moveObjects[ object_GROUP[i] ] = {
							type = 7,
							index = i,
							x_table = object_pos_X,
							y_table = object_pos_Y,
							x = object_pos_X[i],
							y = object_pos_Y[i],
							x2_table = object_DATA1,
							y2_table = object_DATA2,
							x2 = object_DATA1[i],
							y2 = object_DATA2[i],
						}
						for o,_ in pairs(objects) do
							if o.g == object_GROUP[i] then
								moveObjects[ object_GROUP[i] ].obj = o
								break
							end
						end
					end
				end
			end
			for i=1,#image_pos_X do
				local xg1,yg1 = image_pos_X, image_pos_Y
				local xg2,yg2 = image_pos_X2, image_pos_Y2

				local x2,y2 = image_pos_X[i],image_pos_Y[i]
				local x3,y3 = image_pos_X2[i],image_pos_Y2[i]
	
				if x3 < x2 then 
					x2,x3 = x3,x2 
					xg1,xg2 = xg2,xg1
				end
				if y3 < y2 then 
					y2,y3 = y3,y2 
					yg1,yg2 = yg2,yg1
				end
	
				if fromX >= x2 and fromX <= x3 and fromY >= y2 and fromY <= y3 then
					moveObjects[ image_GROUP[i] ] = {
						type = 8,
						index = i,
						x_table1 = xg1,
						y_table1 = yg1,
						x_table2 = xg2,
						y_table2 = yg2,
						obj = image_OBJ[i],
						x1 = x2,
						y1 = y2,
						x2 = x3,
						y2 = y3,
					}
				end
			end
		end

		local diffX,diffY = toX - fromX, toY - fromY
		for group,data in pairs(moveObjects) do
			if lockedGroups[group] then
				--do nothing
			elseif data.type == 1 then
				local a_data = data
				for i=1,#a_data do
					local data = a_data[i]
					data.x_table[ data.index ] = max(0,min(800,data.x + diffX))
					data.y_table[ data.index ] = max(0,min(550,data.y + diffY))
					data.obj:SetPoint("CENTER",self.main.C,"TOPLEFT",data.x_table[ data.index ],-data.y_table[ data.index ])
				end
			elseif data.type == 2 or data.type == 3 or data.type == 5 then
				data.x_table[ data.index ] = max(0,min(800,data.x + diffX))
				data.y_table[ data.index ] = max(0,min(550,data.y + diffY))
				data.obj:SetPoint("CENTER",self.main.C,"TOPLEFT",data.x_table[ data.index ],-data.y_table[ data.index ])
			elseif data.type == 4 then
				data.x_table[ data.index ] = max(0,min(800,data.x + diffX))
				data.y_table[ data.index ] = max(0,min(550,data.y + diffY))

				local a_data = data
				for i=1,#a_data do
					local data = a_data[i]
					data.obj:SetPoint("CENTER",self.main.C,"TOPLEFT",data.x + diffX,-(data.y + diffY))
				end
			elseif data.type == 6 then
				local x1,y1 = max(0,min(800,data.x + diffX)), max(0,min(550,data.y + diffY))
				local x2,y2 = max(0,min(800,data.x2 + diffX)), max(0,min(550,data.y2 + diffY))

				data.x_table[ data.index ] = x1
				data.y_table[ data.index ] = y1
				data.x2_table[ data.index ] = x2
				data.y2_table[ data.index ] = y2

				local a_data = data
				if object_TYPE[ data.index ] == 5 then	-- an arrow: its head has lines of its own
					RedrawObject(data.index)
					a_data = {}
				end
				for i=1,#a_data do
					local obj_data = a_data[i]
					obj_data.obj:SetStartPoint("TOPLEFT",self.main.C,x1,-y1)
					obj_data.obj:SetEndPoint("TOPLEFT",self.main.C,x2,-y2)
				end
			elseif data.type == 7 then
				data.x_table[ data.index ] = max(0,min(800,data.x + diffX))
				data.y_table[ data.index ] = max(0,min(550,data.y + diffY))
				data.x2_table[ data.index ] = max(0,min(800,data.x2 + diffX))
				data.y2_table[ data.index ] = max(0,min(550,data.y2 + diffY))

				local width,height = max(5,data.x2_table[ data.index ]-data.x_table[ data.index ]),max(5,data.y2_table[ data.index ]-data.y_table[ data.index ])
				data.obj:SetPoint("CENTER",self.main.C,"TOPLEFT",data.x_table[ data.index ]+width/2,-data.y_table[ data.index ]-height/2)
				data.obj:SetSize(width,height)
			elseif data.type == 8 then
				data.x_table1[ data.index ] = data.x1 + diffX
				data.y_table1[ data.index ] = data.y1 + diffY
				data.x_table2[ data.index ] = data.x2 + diffX
				data.y_table2[ data.index ] = data.y2 + diffY

				local width,height = max(2,data.x_table2[ data.index ]-data.x_table1[ data.index ]),max(2,data.y_table2[ data.index ]-data.y_table1[ data.index ])
				data.obj:SetPoint("TOPLEFT",self.main.C,"TOPLEFT",data.x_table1[ data.index ],-data.y_table1[ data.index ])
				data.obj:SetSize(width,height)
			end
		end
	end

	---------------------------------
	--- OnUpdate, OnClick funcs -----
	---------------------------------

	local CheckAlpha

	local prevX,prevY
	local function DotsUpdate(self,elapsed)
		if not IsMouseButtonDown("LeftButton") then
			self:SetScript("OnUpdate",CheckAlpha)
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)
		ProcessDot(prevX or x,prevY or y,x,y,1)
		prevX,prevY = x,y
	end

	local function IconsUpdate(self,elapsed)
		if not IsMouseButtonDown("LeftButton") then
			self:SetScript("OnUpdate",CheckAlpha)
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)
		if not prevX then
			prevX,prevY = x,y
		end
		ProcessIcon(prevX,prevY,x,y)
	end

	local function TextsUpdate(self,elapsed)
		if not IsMouseButtonDown("LeftButton") then
			self:SetScript("OnUpdate",CheckAlpha)
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)
		if not prevX then
			prevX,prevY = x,y
		end
		ProcessText(prevX,prevY,x,y)
	end

	local function ObjectsUpdate(self,elapsed)
		if not IsMouseButtonDown("LeftButton") then
			self:SetScript("OnUpdate",CheckAlpha)
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)
		if not prevX then
			prevX,prevY = x,y
		end
		ProcessObject(prevX,prevY,x,y)
	end

	local function MoveUpdate(self,elapsed)
		if not IsMouseButtonDown("LeftButton") then
			self:SetScript("OnUpdate",CheckAlpha)
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)
		if not prevX then
			prevX,prevY = x,y
		end
		ProcessMove(prevX,prevY,x,y)
	end

	local function ImageUpdate(self,elapsed)
		if not IsMouseButtonDown("LeftButton") then
			self:SetScript("OnUpdate",CheckAlpha)
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)
		if not prevX then
			prevX,prevY = x,y
		end
		ProcessImage(prevX,prevY,x,y)
	end

	local groups_alpha_now,groups_alpha_pending = {},{}

	function IsDotIn(pX,pY,point1x,point2x,point3x,point4x,point1y,point2y,point3y,point4y)
		local D1 = (pX - point1x) * (point2y - point1y) - (pY - point1y) * (point2x - point1x)	--1,2
		local D2 = (pX - point2x) * (point3y - point2y) - (pY - point2y) * (point3x - point2x)	--2,3
		local D3 = (pX - point3x) * (point4y - point3y) - (pY - point3y) * (point4x - point3x)	--3,4
		local D4 = (pX - point4x) * (point1y - point4y) - (pY - point4y) * (point1x - point4x)	--4,1

		return (D1 < 0 and D2 < 0 and D3 < 0 and D4 < 0) or (D1 > 0 and D2 > 0 and D3 > 0 and D4 > 0)
	end

	local groupsUnderCursor = {}
	local function UpdateGroupsUnderCursor(x,y)
		for k,v in pairs(groupsUnderCursor) do
			groupsUnderCursor[k] = nil
		end

		for i=1,#dots_pos_X do
			local x2,y2 = dots_pos_X[i],dots_pos_Y[i]

			local dX = (x - x2)
			local dY = (y - y2)
			if sqrt(dX * dX + dY * dY) <= (dots_SIZE[i]/2) then
				groupsUnderCursor[ dots_GROUP[i] ] = true
			end
		end
		for i=1,#icon_pos_X do
			local x2,y2 = icon_pos_X[i],icon_pos_Y[i]

			local dX = (x - x2)
			local dY = (y - y2)
			if sqrt(dX * dX + dY * dY) <= (icon_SIZE[i]/2) then
				groupsUnderCursor[ icon_GROUP[i] ] = true
			end
		end
		for i=1,#text_pos_X do
			local obj = text_OBJ[i]
			if obj:IsMouseOver() then
				groupsUnderCursor[ text_GROUP[i] ] = true
			end
		end
		for i=1,#object_pos_X do
			local x2,y2 = object_pos_X[i],object_pos_Y[i]

			if object_TYPE[i] == 1 then
				local dX = (x - x2)
				local dY = (y - y2)
				local d = sqrt(dX * dX + dY * dY)
				if d <= (object_SIZE[i] + object_DATA1[i] / 2) and d >= (object_SIZE[i] - object_DATA1[i] / 2) then
					groupsUnderCursor[ object_GROUP[i] ] = true
				end
			elseif object_TYPE[i] == 2 then
				local dX = (x - x2)
				local dY = (y - y2)
				if sqrt(dX * dX + dY * dY) <= (object_SIZE[i] / 2) then
					groupsUnderCursor[ object_GROUP[i] ] = true
				end
			elseif object_TYPE[i] == 3 or object_TYPE[i] == 5 or object_TYPE[i] == 6 then
				if IsDotIn(x,y,x2,object_DATA1[i],object_DATA1[i],x2,y2-object_SIZE[i],object_DATA2[i]-object_SIZE[i],object_DATA2[i]+object_SIZE[i],y2+object_SIZE[i]) then
					groupsUnderCursor[ object_GROUP[i] ] = true
				elseif IsDotIn(x,y,x2-object_SIZE[i],x2+object_SIZE[i],object_DATA1[i]+object_SIZE[i],object_DATA1[i]-object_SIZE[i],y2,y2,object_DATA2[i],object_DATA2[i]) then
					groupsUnderCursor[ object_GROUP[i] ] = true
				end
			elseif object_TYPE[i] == 4 then
				if x >= x2 and x <= object_DATA1[i] and y >= y2 and y <= object_DATA2[i] then
					groupsUnderCursor[ object_GROUP[i] ] = true
				end
			end
		end
		for i=1,#image_pos_X do
			local x2,y2 = image_pos_X[i],image_pos_Y[i]
			local x3,y3 = image_pos_X2[i],image_pos_Y2[i]

			if x3 < x2 then x2,x3 = x3,x2 end
			if y3 < y2 then y2,y3 = y3,y2 end

			if x >= x2 and x <= x3 and y >= y2 and y <= y3 then
				groupsUnderCursor[ image_GROUP[i] ] = true
			end
		end
	end

	local alphaTabPos = nil
	local alphaTabNow = nil
	function CheckAlpha(self,elapsed)
		module.options:UpdateHint()
		local x,y = ExRT.F.GetCursorPos(self)
		UpdateGroupsUnderCursor(x,y)
		if (alphaTabNow and not groupsUnderCursor[alphaTabNow]) or tool_selected ~= 7 then
			alphaTabNow = nil
			alphaTabPos = nil
		end
		if not alphaTabNow then
			for k,v in pairs(groupsUnderCursor) do
				if tool_selected == 7 or not lockedGroups[k] then
					groups_alpha_pending[ k ] = true
				end
			end
		else
			groups_alpha_pending[ alphaTabNow ] = true
		end

		for g,_ in pairs(groups_alpha_pending) do
			if not groups_alpha_now[g] then
				groups_alpha_now[g] = true
				for i=1,#dots_pos_X do
					if dots_GROUP[i] == g then
						dots_OBJ[i]:SetAlpha(.5)

						if tool_selected == 7 then
							SetLockedImg(dots_OBJ[i],g)
						end
					end
				end
				for i=1,#icon_pos_X do
					if icon_GROUP[i] == g then
						icon_OBJ[i]:SetAlpha(.5)

						if tool_selected == 7 then
							SetLockedImg(icon_OBJ[i],g)
						end
					end
				end
				for i=1,#text_pos_X do
					if text_GROUP[i] == g then
						text_OBJ[i]:SetAlpha(.5)

						if tool_selected == 7 then
							SetLockedImg(text_OBJ[i],g)
						end
					end
				end
				for o,_ in pairs(objects) do
					if o.g == g then
						if o.t then
							o:SetAlpha(o.t >= .5 and o.t / 2 or o.t + .5)
						else
							o:SetAlpha(.5)
						end

						if tool_selected == 7 then
							SetLockedImg(o,g)
						end
					end
				end
				for l,_ in pairs(lines) do
					if l.g == g then
						l:SetAlpha(.5)

						if tool_selected == 7 then
							SetLockedImg(l,g)
						end
					end
				end
				for i=1,#image_pos_X do
					if image_GROUP[i] == g then
						image_OBJ[i]:SetAlpha(image_OBJ[i].t >= .5 and image_OBJ[i].t / 2 or image_OBJ[i].t + .5)

						if tool_selected == 7 then
							SetLockedImg(image_OBJ[i],g)
						end
					end
				end
			end
		end
		for g,_ in pairs(groups_alpha_now) do
			if not groups_alpha_pending[g] then
				groups_alpha_now[g] = nil
				for i=1,#dots_pos_X do
					if dots_GROUP[i] == g then
						dots_OBJ[i]:SetAlpha(1)

						if tool_selected == 7 then
							SetLockedImg(dots_OBJ[i],g,true)
						end
					end
				end
				for i=1,#icon_pos_X do
					if icon_GROUP[i] == g then
						icon_OBJ[i]:SetAlpha(1)

						if tool_selected == 7 then
							SetLockedImg(icon_OBJ[i],g,true)
						end
					end
				end
				for i=1,#text_pos_X do
					if text_GROUP[i] == g then
						text_OBJ[i]:SetAlpha(1)

						if tool_selected == 7 then
							SetLockedImg(text_OBJ[i],g,true)
						end
					end
				end
				for o,_ in pairs(objects) do
					if o.g == g then
						o:SetAlpha(o.t or 1)

						if tool_selected == 7 then
							SetLockedImg(o,g,true)
						end
					end
				end
				for l,_ in pairs(lines) do
					if l.g == g then
						l:SetAlpha(1)

						if tool_selected == 7 then
							SetLockedImg(l,g,true)
						end
					end
				end
				for i=1,#image_pos_X do
					if image_GROUP[i] == g then
						image_OBJ[i]:SetAlpha(image_OBJ[i].t)

						if tool_selected == 7 then
							SetLockedImg(image_OBJ[i],g,true)
						end
					end
				end
			end
		end
		for g,_ in pairs(groups_alpha_pending) do
			groups_alpha_pending[g] = nil
		end
	end

	local function CheckAlphaTab(self)
		local list = {}
		for k,v in pairs(groupsUnderCursor) do
			list[#list+1] = {tostring(k),k}
		end
		sort(list,function(a,b)return a[1]<b[1] end)
		alphaTabPos = (alphaTabPos or 0) + 1
		if alphaTabPos > #list then
			alphaTabPos = nil
		end
		if alphaTabPos and #list > 1 then
			alphaTabNow = list[alphaTabPos][2]
		else
			alphaTabNow = nil
		end
	end

	local function ClearSomething(self)
		local x,y = ExRT.F.GetCursorPos(self)
		UpdateGroupsUnderCursor(x,y)

		local groups_to_remove = {}
		local isSomethingRemoved = false
		for k,v in pairs(groupsUnderCursor) do
			if not lockedGroups[k] then
				groups_to_remove[ k ] = true
				isSomethingRemoved = true
			end
		end

		for i=#dots_pos_X,1,-1 do
			if groups_to_remove[ dots_GROUP[i] ] then
				dots_OBJ[i]:Hide()
				tremove(dots_pos_X,i)
				tremove(dots_pos_Y,i)
				tremove(dots_SIZE,i)
				tremove(dots_COLOR,i)
				tremove(dots_GROUP,i)
				tremove(dots_OBJ,i)
				tremove(dots_SYNC,i)
			end
		end
		for i=#icon_pos_X,1,-1 do
			if groups_to_remove[ icon_GROUP[i] ] then
				icon_OBJ[i]:Hide()
				tremove(icon_pos_X,i)
				tremove(icon_pos_Y,i)
				tremove(icon_SIZE,i)
				tremove(icon_GROUP,i)
				tremove(icon_OBJ,i)
				tremove(icon_TYPE,i)
				tremove(icon_SYNC,i)
			end
		end
		for i=#text_pos_X,1,-1 do
			if groups_to_remove[ text_GROUP[i] ] then
				text_OBJ[i]:Hide()
				tremove(text_pos_X,i)
				tremove(text_pos_Y,i)
				tremove(text_SIZE,i)
				tremove(text_GROUP,i)
				tremove(text_OBJ,i)
				tremove(text_DATA,i)
				tremove(text_COLOR,i)
				tremove(text_SYNC,i)
			end
		end
		for i=#object_pos_X,1,-1 do
			if groups_to_remove[ object_GROUP[i] ] then
				for o,_ in pairs(objects) do
					if o.g == object_GROUP[i] then
						o:Hide()
					end
				end
				for l,_ in pairs(lines) do
					if l.g == object_GROUP[i] then
						l:Hide()
					end
				end
				tremove(object_pos_X,i)
				tremove(object_pos_Y,i)
				tremove(object_SIZE,i)
				tremove(object_GROUP,i)
				tremove(object_COLOR,i)
				tremove(object_TYPE,i)
				tremove(object_DATA1,i)
				tremove(object_DATA2,i)
				tremove(object_SYNC,i)
			end
		end
		for i=#image_pos_X,1,-1 do
			if groups_to_remove[ image_GROUP[i] ] then
				image_OBJ[i]:Hide()
				tremove(image_pos_X,i)
				tremove(image_pos_Y,i)
				tremove(image_pos_X2,i)
				tremove(image_pos_Y2,i)
				tremove(image_OBJ,i)
				tremove(image_GROUP,i)
				tremove(image_path,i)
				tremove(image_alpha,i)
				tremove(image_SYNC,i)
			end
		end

		if isSomethingRemoved and isLiveSession then
			module.options:GenerateString()
		elseif isSomethingRemoved then
			module.options:SaveData()
		end
	end

	local function LockUnlockSomething(self)
		local x,y = ExRT.F.GetCursorPos(self)
		UpdateGroupsUnderCursor(x,y)

		if alphaTabNow then
			lockedGroups[alphaTabNow] = not lockedGroups[alphaTabNow]
			UpdateLockedImg(alphaTabNow)
		else
			for k,v in pairs(groupsUnderCursor) do
				lockedGroups[k] = not lockedGroups[k]
				UpdateLockedImg(k)
			end
		end
	end


	-- the enlarged map is moved by the right or the middle button, by the left one where the move tool finds nothing.
	-- The right button let go at the same place removes what is under it, as before
	local function SetMapScroll(h,v)
		local main = module.options.main
		local scale = main.C:GetScale()
		main:SetHorizontalScroll(max(0,min(h,main:GetWidth() - main:GetWidth() / scale)))
		main:SetVerticalScroll(max(0,min(v,main:GetHeight() - main:GetHeight() / scale)))
	end
	local panButton,panX,panY,panH,panV,panMoved
	local function PanUpdate(self)
		local x,y = GetCursorPosition()
		if not panMoved and abs(x - panX) + abs(y - panY) > 5 then
			panMoved = true
		end
		if panMoved then
			local scale = self:GetEffectiveScale()
			SetMapScroll(panH - (x - panX) / scale,panV + (y - panY) / scale)
		end
		if not IsMouseButtonDown(panButton) then
			local button = panButton
			panButton = nil
			self:SetScript("OnUpdate",not self.popup and CheckAlpha or nil)
			if button == "RightButton" and not panMoved and not self.popup then
				if tool_selected == 7 then
					CheckAlphaTab(self)
				else
					ClearSomething(self)
				end
			end
		end
	end
	local function PanStart(self,button)
		panButton,panMoved = button,nil
		panX,panY = GetCursorPosition()
		panH,panV = module.options.main:GetHorizontalScroll(),module.options.main:GetVerticalScroll()
		self:SetScript("OnUpdate",PanUpdate)
	end
	local function IsEmptyUnderCursor(self)
		UpdateGroupsUnderCursor(ExRT.F.GetCursorPos(self))
		for k in pairs(groupsUnderCursor) do
			if not lockedGroups[k] then
				return false
			end
		end
		return true
	end

	-------------------------------------------
	--- SELECTION (the move tool): text, size -
	-------------------------------------------
	-- A click of the move tool selects what is under the cursor: a frame with a handle that is pulled to resize,
	-- the size slider and, for a text, its field above the map. What is selected is kept by its group: indexes move
	-- when something is removed. The frame leaves by itself when the group is gone (removed, another note loaded)
	local MapPointClicked,MapPointReleased,EditTextAt,ResizeSelected,SetTextByGroup,TextUnderCursor
	do
		local isRU = ExRT.locale == "ruRU"
		local selected		-- the group
		local base,baseK	-- what was selected before the wheel or the handle, and how many times larger it is now
		local drag,filling
		local lastClick,lastGroup,nextGroup = 0
		local ORDER = {
			{"T",text_GROUP},{"O",object_GROUP},{"D",dots_GROUP},{"I",icon_GROUP},{"G",image_GROUP},
		}
		local function round(n) return floor(n + 0.5) end
		local function clamp(n,a,b) return max(a,min(b,n)) end
		local function MarkEdited()
			edited = true
			special_counter = special_counter + 1
		end

		local function Find(group)
			if not group then return end
			for _,t in ipairs(ORDER) do
				for i=#t[2],1,-1 do
					if t[2][i] == group then
						return t[1],i
					end
				end
			end
		end
		local function IsLine(i)
			local t = object_TYPE[i]
			return t == 3 or t == 5 or t == 6
		end

		local function Bounds(kind,i)
			if kind == "T" then
				local w,h = text_OBJ[i]:GetStringWidth() / 2 + 3,text_SIZE[i] / 2 + 3
				return text_pos_X[i]-w,text_pos_Y[i]-h,text_pos_X[i]+w,text_pos_Y[i]+h
			elseif kind == "I" then
				local r = icon_SIZE[i] / 2
				return icon_pos_X[i]-r,icon_pos_Y[i]-r,icon_pos_X[i]+r,icon_pos_Y[i]+r
			elseif kind == "G" then
				return min(image_pos_X[i],image_pos_X2[i]),min(image_pos_Y[i],image_pos_Y2[i]),max(image_pos_X[i],image_pos_X2[i]),max(image_pos_Y[i],image_pos_Y2[i])
			elseif kind == "D" then
				local x1,y1,x2,y2
				for j=1,#dots_pos_X do
					if dots_GROUP[j] == dots_GROUP[i] then
						local x,y,r = dots_pos_X[j],dots_pos_Y[j],dots_SIZE[j] / 2
						x1,y1 = min(x1 or x-r,x-r),min(y1 or y-r,y-r)
						x2,y2 = max(x2 or x+r,x+r),max(y2 or y+r,y+r)
					end
				end
				return x1,y1,x2,y2
			end
			local x,y = object_pos_X[i],object_pos_Y[i]
			if object_TYPE[i] == 1 or object_TYPE[i] == 2 then
				local r = object_TYPE[i] == 1 and object_SIZE[i] + object_DATA1[i] / 2 or object_SIZE[i] / 2
				return x-r,y-r,x+r,y+r
			end
			local x2,y2 = object_DATA1[i],object_DATA2[i]
			local r = IsLine(i) and object_SIZE[i] / 2 or 0
			return min(x,x2)-r,min(y,y2)-r,max(x,x2)+r,max(y,y2)+r
		end

		local function RedrawImage(i,x1,y1,x2,y2)
			local a,b,c = curr_group,curr_imgpath,curr_trans
			curr_group,curr_imgpath,curr_trans = image_GROUP[i],image_path[i],image_alpha[i]
			ProcessImage(round(x1),round(y1),round(x2),round(y2))
			curr_group,curr_imgpath,curr_trans = a,b,c
		end
		-- the corner at the right bottom goes to x,y; a mirrored image stays mirrored
		local function SetCorner(kind,i,b,x,y)
			x,y = clamp(x,b.x1+10,800),clamp(y,b.y1+10,550)
			if kind == "O" then
				RedrawObject(i,b.x1,b.y1,round(x),round(y))
				return
			end
			if IsShiftKeyDown() or type(image_path[i]) == "string" and image_path[i]:find("\\media\\boss_") then
				local s = max(x-b.x1,y-b.y1)
				x,y = b.x1+s,b.y1+s
			end
			RedrawImage(i,b.revX and x or b.x1,b.revY and y or b.y1,b.revX and b.x1 or x,b.revY and b.y1 or y)
		end

		local function Snapshot(kind,i)
			local b = {}
			b.x1,b.y1,b.x2,b.y2 = Bounds(kind,i)
			b.cx,b.cy = (b.x1 + b.x2) / 2,(b.y1 + b.y2) / 2
			if kind == "T" then
				b.size = text_SIZE[i]
			elseif kind == "I" then
				b.size = icon_SIZE[i]
			elseif kind == "O" then
				b.size = object_SIZE[i]
			elseif kind == "G" then
				b.revX,b.revY = image_pos_X2[i] < image_pos_X[i],image_pos_Y2[i] < image_pos_Y[i]
			elseif kind == "D" then
				b.size = dots_SIZE[i]
				for j=1,#dots_pos_X do
					if dots_GROUP[j] == dots_GROUP[i] then
						b[#b+1] = {j,dots_pos_X[j],dots_pos_Y[j]}
					end
				end
			end
			return b
		end

		local function SetSize(kind,i,size)
			if kind == "T" then
				size = clamp(round(size),8,64)
				text_SIZE[i] = size
				text_OBJ[i]:SetFont(text_OBJ[i]:GetFont(),size,"OUTLINE")
			elseif kind == "I" then
				size = clamp(round(size),12,400)
				icon_SIZE[i] = size
				icon_OBJ[i]:SetSize(size,size)
			elseif kind == "D" then
				size = clamp(round(size),3,36)
				for j=1,#dots_pos_X do
					if dots_GROUP[j] == dots_GROUP[i] then
						dots_SIZE[j] = size
						dots_OBJ[j]:SetSize(size,size)
					end
				end
			elseif kind == "O" then
				if IsLine(i) then
					object_SIZE[i] = clamp(round(size),3,36)
				else
					object_SIZE[i] = clamp(round(size),20,object_TYPE[i] == 1 and 300 or 600)
				end
				RedrawObject(i)
			end
		end

		-- k times the size it had in the snapshot, about its centre; returns the k that was possible
		local function Scale(kind,i,b,k)
			if kind == "G" or kind == "O" and object_TYPE[i] == 4 then
				local w,h = b.x2 - b.x1,b.y2 - b.y1
				k = clamp(k,min(1,10 / max(1,min(w,h))),max(1,800 / max(w,h)))
				w,h = w * k / 2,h * k / 2
				local x1,y1,x2,y2 = b.cx-w,b.cy-h,b.cx+w,b.cy+h
				if kind == "O" then
					RedrawObject(i,round(max(0,x1)),round(max(0,y1)),round(min(800,x2)),round(min(550,y2)))
				else
					RedrawImage(i,b.revX and x2 or x1,b.revY and y2 or y1,b.revX and x1 or x2,b.revY and y1 or y2)
				end
				return k
			elseif kind == "D" then
				-- a point beyond the map would be lost when the note is loaded
				local W,H = self.main:GetWidth(),self.main:GetHeight()
				local kMax = 36 / b.size
				for j=1,#b do
					local dx,dy = b[j][2] - b.cx,b[j][3] - b.cy
					if dx ~= 0 then kMax = min(kMax,(dx < 0 and b.cx or W - b.cx) / abs(dx)) end
					if dy ~= 0 then kMax = min(kMax,(dy < 0 and b.cy or H - b.cy) / abs(dy)) end
				end
				k = clamp(k,min(1,3 / b.size),max(1,kMax))
				for j=1,#b do
					local n = b[j][1]
					dots_pos_X[n] = round(b.cx + (b[j][2] - b.cx) * k)
					dots_pos_Y[n] = round(b.cy + (b[j][3] - b.cy) * k)
					dots_OBJ[n]:SetPoint("CENTER",self.main.C,"TOPLEFT",dots_pos_X[n],-dots_pos_Y[n])
				end
				SetSize(kind,i,b.size * k)
				return k
			end
			local a,z = 8,64
			if kind == "I" then
				a,z = 12,400
			elseif kind == "O" then
				a,z = IsLine(i) and 3 or 20,IsLine(i) and 36 or object_TYPE[i] == 1 and 300 or 600
			end
			k = clamp(k,min(1,a / b.size),max(1,z / b.size))
			SetSize(kind,i,b.size * k)
			return k
		end

		-- above the map: a hint, or the text and the size of what is selected
		local tip = ELib:Text(self,isRU and "Щелкните по объекту, чтобы выделить его: потом меняйте размер за желтый угол или колесом, а текст - в поле, которое появится здесь. Еще щелчок по тому же месту - объект под ним." or "Click an object to select it: then pull its yellow corner or turn the wheel for the size, and edit a text in the field that appears here. One more click at the same place takes the object below.",11):Size(420,48):Point("TOPLEFT",170,-30):Left():Middle():Color(.75,.75,.75)
		local slider = ELib:Slider(self,L.VisualNoteSize):Size(100):Point("TOPLEFT",170,-50):Range(8,64)
		local field = ELib:Edit(self):Size(290,20):Point("TOPLEFT",300,-50):TopText(isRU and "Текст" or "Text")
		field:SetMaxBytes(100)
		slider:Hide()
		field:Hide()
		self.selTip,self.selSize,self.selText = tip,slider,field

		-- the slider: the size of a text, an icon or a filled circle, the thickness of what is drawn by a line
		local function SliderValue(kind,i)
			if kind == "T" then
				return text_SIZE[i],8,64
			elseif kind == "I" then
				return icon_SIZE[i],12,400
			elseif kind == "D" then
				return dots_SIZE[i],3,36,true
			elseif kind == "O" and object_TYPE[i] == 1 then
				return object_DATA1[i],3,36,true
			elseif kind == "O" and object_TYPE[i] == 2 then
				return object_SIZE[i],20,600
			elseif kind == "O" and IsLine(i) then
				return object_SIZE[i],3,36,true
			end
		end
		local function UpdateSlider(kind,i)
			local value,a,z,isThickness = SliderValue(kind,i)
			slider:SetShown(value and true or false)
			if value then
				filling = true		-- a new range or value calls OnValueChanged
				slider.text:SetText(isThickness and (isRU and "Толщина" or "Thickness") or L.VisualNoteSize)
				slider:Range(a,z)
				slider:SetTo(round(value))
				filling = nil
			end
		end
		slider:OnChange(function(slider,val)
			if filling then return end
			local kind,i = Find(selected)
			if not kind then return end
			val = round(val)
			slider.tooltipText = val
			slider:tooltipReload()
			if val == round(SliderValue(kind,i) or val) then return end
			if kind == "O" and object_TYPE[i] == 1 then
				object_DATA1[i] = val
				RedrawObject(i)
			else
				SetSize(kind,i,val)
			end
			base = nil
			MarkEdited()
		end)

		function SetTextByGroup(group,text)
			local kind,i = Find(group)
			if kind ~= "T" or text == "" or text == text_DATA[i] then return end
			text_DATA[i] = text
			text_OBJ[i]:SetText(text)
			base = nil
			MarkEdited()
		end
		field:OnChange(function(field)
			if field:HasFocus() then	-- typed, not set by the selection
				SetTextByGroup(selected,field:GetText())
			end
		end)
		field:SetScript("OnEnterPressed",function(field) field:ClearFocus() end)
		field:OnFocus(nil,function(field)
			local kind,i = Find(selected)
			if kind == "T" then		-- an emptied field leaves the last text
				field:SetText(text_DATA[i])
			end
		end)

		-- the frame around the selected
		local box = CreateFrame("Frame",nil,self.main.C)
		box:SetFrameLevel(self.main.C:GetFrameLevel() + 5)
		box:Hide()
		ELib:Border(box,1,1,.82,0,1)
		self.selBox = box

		local function Select(group)
			field:ClearFocus()
			local kind,i = Find(group)
			selected = kind and group or nil
			base,drag = nil
			box:SetShown(selected and true or false)
			tip:SetShown(tool_selected == 5 and not selected)
			field:SetShown(kind == "T")
			if kind == "T" then
				field:SetText(text_DATA[i])
				field:SetCursorPosition(0)
			end
			if kind then
				UpdateSlider(kind,i)
				box:Place(kind,i)
			else
				slider:Hide()
			end
		end
		self.SelectGroup = function(_,group) Select(group) end

		local function Handle(point)
			local h = CreateFrame("Button",nil,box)
			h:SetFrameLevel(box:GetFrameLevel() + 5)
			h:EnableMouse(true)
			h.back = h:CreateTexture(nil,"BACKGROUND")
			h.back:SetAllPoints()
			h.back:SetColorTexture(0,0,0,1)
			h.color = h:CreateTexture(nil,"ARTWORK")
			h.color:SetPoint("TOPLEFT",1,-1)
			h.color:SetPoint("BOTTOMRIGHT",-1,1)
			h.color:SetColorTexture(1,.82,0,1)
			h:SetScript("OnMouseDown",function(_,button)
				local kind,i = Find(selected)
				if button ~= "LeftButton" or not kind then return end
				local x,y = ExRT.F.GetCursorPos(self.main.C)
				base,baseK = Snapshot(kind,i),1
				drag = {point = point,x = x,y = y}
			end)
			return h
		end
		local hEnd,hStart = Handle("end"),Handle("start")
		self.selHandle,self.selHandleStart = hEnd,hStart

		function box:Place(kind,i)
			local C = self:GetParent()
			local x1,y1,x2,y2 = Bounds(kind,i)
			self:ClearAllPoints()
			self:SetPoint("TOPLEFT",C,"TOPLEFT",x1,-y1)
			self:SetWidth(max(1,x2-x1))
			self:SetHeight(max(1,y2-y1))
			local size = 12 / C:GetScale()		-- the same on the screen at any scale of the map
			local isLine = kind == "O" and IsLine(i)
			if isLine then
				x1,y1,x2,y2 = object_pos_X[i],object_pos_Y[i],object_DATA1[i],object_DATA2[i]
				hStart:ClearAllPoints()
				hStart:SetPoint("CENTER",C,"TOPLEFT",x1,-y1)
				hStart:SetSize(size,size)
			end
			hStart:SetShown(isLine and true or false)
			hEnd:ClearAllPoints()
			hEnd:SetPoint("CENTER",C,"TOPLEFT",x2,-y2)
			hEnd:SetSize(size,size)
		end

		local function DragTo(kind,i,x,y)
			if kind == "O" and IsLine(i) then
				x,y = round(clamp(x,0,800)),round(clamp(y,0,550))
				if drag.point == "start" then
					RedrawObject(i,x,y,object_DATA1[i],object_DATA2[i])
				else
					RedrawObject(i,object_pos_X[i],object_pos_Y[i],x,y)
				end
			elseif kind == "G" or kind == "O" and object_TYPE[i] == 4 then
				SetCorner(kind,i,base,base.x2 + x - drag.x,base.y2 + y - drag.y)
			else
				local dx,dy = drag.x - base.cx,drag.y - base.cy
				local from = max(4,sqrt(dx * dx + dy * dy))
				dx,dy = max(0,x - base.cx),max(0,y - base.cy)
				Scale(kind,i,base,sqrt(dx * dx + dy * dy) / from)
			end
		end
		box:SetScript("OnUpdate",function(box)
			local kind,i = Find(selected)
			if not kind or tool_selected ~= 5 or self.main.C.popup then
				Select(nil)
				return
			end
			if drag then
				local x,y = ExRT.F.GetCursorPos(self.main.C)
				if x ~= drag.lastX or y ~= drag.lastY then
					if drag.lastX or x ~= drag.x or y ~= drag.y then
						DragTo(kind,i,x,y)
						UpdateSlider(kind,i)
						MarkEdited()
					end
					drag.lastX,drag.lastY = x,y
				end
				if not IsMouseButtonDown("LeftButton") then
					base,drag = nil
				end
			end
			box:Place(kind,i)
		end)

		-- the wheel over the selected
		function ResizeSelected(delta)
			local kind,i = Find(selected)
			if not kind or tool_selected ~= 5 then return end
			local x,y = ExRT.F.GetCursorPos(self.main.C)
			local x1,y1,x2,y2 = Bounds(kind,i)
			if x < x1-3 or x > x2+3 or y < y1-3 or y > y2+3 then return end
			if not base then
				base,baseK = Snapshot(kind,i),1
			end
			baseK = Scale(kind,i,base,baseK * 1.1 ^ delta)
			UpdateSlider(kind,i)
			box:Place(kind,i)
			MarkEdited()
			return true
		end

		-- what is under the cursor, the upper first; the newer is above among the same kind
		local function GroupsAt(frame)
			UpdateGroupsUnderCursor(ExRT.F.GetCursorPos(frame))
			local list,was = {},{}
			for _,t in ipairs(ORDER) do
				for i=#t[2],1,-1 do
					local g = t[2][i]
					if groupsUnderCursor[g] and not lockedGroups[g] and not was[g] then
						was[g] = true
						list[#list+1] = g
					end
				end
			end
			return list
		end
		function TextUnderCursor(frame)
			for _,g in ipairs(GroupsAt(frame)) do
				if Find(g) == "T" then return g end
			end
		end
		-- the move tool pressed: true if it was the second click on a text, that one is typed in place
		function MapPointClicked(frame)
			local list = GroupsAt(frame)
			local now = GetTime()
			local isSecond = now - lastClick < 0.35
			lastClick = now
			nextGroup = nil
			base = nil
			if isSecond and lastGroup and groupsUnderCursor[lastGroup] and Find(lastGroup) == "T" then
				lastClick = 0
				Select(lastGroup)
				EditTextAt(frame,lastGroup)
				return true
			end
			local found
			for n,g in ipairs(list) do
				if g == selected then
					found = true
					nextGroup = #list > 1 and list[n % #list + 1] or nil
				end
			end
			if not found then
				Select(list[1])
			end
			lastGroup = selected
		end
		-- let go at the same place: the next object below
		function MapPointReleased(isMoved)
			if nextGroup and not isMoved then
				Select(nextGroup)
			end
			nextGroup = nil
		end
		function EditTextAt(frame,group)
			local kind,i = Find(group)
			if kind ~= "T" then return end
			self:EditTextInput(frame,group,text_pos_X[i] - text_OBJ[i]:GetStringWidth() / 2 - 5,text_pos_Y[i],text_DATA[i])
		end
	end

	-- the text tool with an empty "Text to add" field: the text is typed right where the map was clicked,
	-- Enter puts it there, Escape drops it
	local textSize = 14	-- of a text typed on the map; the wheel over a text sets it
	local textInput = ELib:Edit(self.main.C):Size(160,20)
	textInput:SetMaxBytes(100)
	textInput:Hide()
	textInput:SetScript("OnEnterPressed",function(edit)
		local text = edit:GetText()
		local group = edit.group
		edit:Hide()
		if text == "" then return end
		if group then	-- a text that is already on the map
			SetTextByGroup(group,text)
			if tool_selected == 5 then
				module.options:SelectGroup(group)
			end
			return
		end
		local keep = curr_text
		curr_text = text
		module.options:NextGroup()
		ProcessText(edit.x,edit.y,edit.x + textSize,edit.y)
		curr_text = keep
		special_counter = special_counter + 1	-- saved (and sent in a live session) by the frame's timer
	end)
	textInput:SetScript("OnEscapePressed",function(edit) edit:Hide() end)
	textInput:SetScript("OnEditFocusLost",function(edit) edit:Hide() end)
	local function TextInputAt(frame,group,x,y,text)
		if not group then
			x,y = ExRT.F.GetCursorPos(frame)
		end
		textInput.group = group
		textInput.x,textInput.y = x,y
		textInput:ClearAllPoints()
		textInput:SetPoint("LEFT",frame,"TOPLEFT",x,-y)
		textInput:SetFrameLevel(frame:GetFrameLevel() + 20)
		textInput:SetText(text or "")
		textInput:Show()
		textInput:SetFocus()
	end
	function self:EditTextInput(...)
		TextInputAt(...)
	end

	self.main.C:SetScript("OnMouseDown",function(self,button)
		if self.popup then
			PanStart(self,button)
			return
		end
		prevX,prevY = nil
		movePrevX,movePrevY = nil	-- what was found by the last pull may have another size now
		module.options.hint:Hide()
		if button == "LeftButton" then
			module.options:NextGroup()
			if tool_selected == 1 then
				self:SetScript("OnUpdate",DotsUpdate)
			elseif tool_selected == 2 then
				self:SetScript("OnUpdate",IconsUpdate)
			elseif tool_selected == 3 then
				if curr_text == "" then
					local group = TextUnderCursor(self)
					if group then
						EditTextAt(self,group)
					else
						TextInputAt(self)
					end
					return
				end
				self:SetScript("OnUpdate",TextsUpdate)
			elseif tool_selected == 4 then
				self:SetScript("OnUpdate",ObjectsUpdate)
			elseif tool_selected == 5 then
				if IsEmptyUnderCursor(self) then
					module.options:SelectGroup(nil)
					PanStart(self,button)
				elseif not MapPointClicked(self) then
					prevX,prevY = ExRT.F.GetCursorPos(self)
					self:SetScript("OnUpdate",MoveUpdate)
				end
			elseif tool_selected == 6 then
				if curr_imgpath == "" then return end
				self:SetScript("OnUpdate",ImageUpdate)
			elseif tool_selected == 7 then
				LockUnlockSomething(self)
			end
		elseif button == "RightButton" or button == "MiddleButton" then
			PanStart(self,button)
		end
	end)
	self.main.C:SetScript("OnMouseUp",function(self,button)
		if self.popup or button == panButton then return end
		local isMoved = true
		if tool_selected == 5 and button == "LeftButton" then
			local x,y = ExRT.F.GetCursorPos(self)
			isMoved = prevX and (x ~= prevX or y ~= prevY)
			MapPointReleased(isMoved)
		end
		if tool_selected ~= 1 and button == "LeftButton" and isMoved then
			special_counter = special_counter + 1
		end
		if tool_selected == 5 and button == "LeftButton" and isMoved then
			if isLiveSession then
				module.options:GenerateString()
			else
				module.options:SaveData()
			end
		end
		if not panButton then		-- that one ends by itself
			self:SetScript("OnUpdate",CheckAlpha)
		end
	end)
	self.main.C:SetScript("OnUpdate",CheckAlpha)

	-- the text tool: the wheel over a text makes it smaller or larger, elsewhere it scales the map
	local function ResizeTextUnderCursor(delta)
		local x,y = ExRT.F.GetCursorPos(self.main.C)
		for i=#text_pos_X,1,-1 do
			local T = text_OBJ[i]
			if T:IsShown() and abs(x - text_pos_X[i]) <= T:GetStringWidth() / 2 + 3 and abs(y - text_pos_Y[i]) <= text_SIZE[i] / 2 + 3 then
				local size = min(64,max(8,text_SIZE[i] + delta * 2))
				text_SIZE[i] = size
				T:SetFont(T:GetFont(),size,"OUTLINE")
				textSize = size
				edited = true
				special_counter = special_counter + 1
				return true
			end
		end
	end

	self.main:SetScript("OnMouseWheel",function(self,delta)
		if tool_selected == 3 and not self.C.popup and ResizeTextUnderCursor(delta) then
			return
		end
		if not self.C.popup and ResizeSelected(delta) then
			return
		end
		local x,y = ExRT.F.GetCursorPos(self)

		local oldScale = self.C:GetScale()
		local newScale = oldScale + delta * 0.25
		if newScale < 1 then
			newScale = 1
		elseif newScale > 7 then
			newScale = 7
		end
		self.C:SetScale( newScale )

		self.scrollH = self:GetWidth() - self:GetWidth() / newScale
		self.scrollV = self:GetHeight() - self:GetHeight() / newScale

		local scrollNowH = self:GetHorizontalScroll()
		local scrollNowV = self:GetVerticalScroll()

		scrollNowH = scrollNowH + x / oldScale - x / newScale
		scrollNowV = scrollNowV + y / oldScale - y / newScale

		if scrollNowH > self.scrollH then scrollNowH = self.scrollH end
		if scrollNowH < 0 then scrollNowH = 0 end
		if scrollNowV > self.scrollV then scrollNowV = self.scrollV end
		if scrollNowV < 0 then scrollNowV = 0 end

		self:SetHorizontalScroll(scrollNowH)
		self:SetVerticalScroll(scrollNowV)
	end)
	function self.main:ResetScale()
		self.C:SetScale(1)
		self:SetHorizontalScroll(0)
		self:SetVerticalScroll(0)
	end

	----------------------------
	--- Sync & data funcs ------
	----------------------------

	local function ConvertMapIDToString(n)
		local res={} 
		repeat 
			table.insert(res,1,n%253) 
			n=floor(n/253) 
		until n==0 
		for i=2,#res do 
			res[i]=res[i]+1 
		end 

		local r = ""
		for i=1,#res do 
			r = r .. string.char(res[i])
		end
		return r
	end

	function self:GenerateString(live)
		self:SaveData()

		-- the raid would drop the note anyway: say why instead of sending it
		if not module:MayDraw() then
			local now = GetTime()
			if not self.noRightAt or now - self.noRightAt > 10 then
				self.noRightAt = now
				print("|cffff8000Moonwell Raid Tools:|r "..(ExRT.locale == "ruRU" and "рисовать для рейда могут лидер, помощники и те, кому лидер дал право (кнопка «Кто рисует»). Заметка не отправлена." or "only the raid leader, the assistants and the players the leader allowed (the Drawers button) can draw for the raid. The note was not sent."))
			end
			return
		end

		local uid = curr_data[1]
		if uid then
			VMRT.VisNote.sync_data[uid] = VMRT.VisNote.sync_data[uid] or {}
			local syncData = VMRT.VisNote.sync_data[uid]
			syncData.sender = ExRT.SDB.charKey
			syncData.time = time()

			module.options.lastUpdate:SetText( L.NoteLastUpdate..": "..syncData.sender.." ("..date("%H:%M:%S %d.%m.%Y",syncData.time)..")" )
		end

		--[[
		Header:
		byte254 - info header
		byte1 - 1st info header
		byte: data version
		byte: length of note uid
		note uid
		byte: length of note name
		note name (max 50 bytes)

		byte254 - info header
		byte2 - 2st info header
		byte: map number
		]]

		local str = live and "" or (string.char(254)..string.char(1)..string.char(DATA_VERSION)..string.char(#curr_data[1])..curr_data[1]..string.char(#(curr_data.name or "")+1)..(curr_data.name or "")..string.char(254)..string.char(2)..ConvertMapIDToString(curr_map))
		local prevGroup,prevX,prevY,prevDiffX,prevDiffY

		local function UpdateHeader(i)
			local p1 = dots_COLOR[i] * 1000 + dots_pos_X[i]
			local p2 = dots_SIZE[i] * 1000 + dots_pos_Y[i]
			str = str .. string.char(255) .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

			prevX = dots_pos_X[i]
			prevY = dots_pos_Y[i]
			prevGroup = dots_GROUP[i]
			prevDiffX,prevDiffY = nil	  
		end

		for i=1,#dots_pos_X do
			if not live or not dots_SYNC[i] then
				if dots_GROUP[i] ~= prevGroup then
					UpdateHeader(i)
				end
				local diffX = dots_pos_X[i] - prevX
				local diffY = dots_pos_Y[i] - prevY
				if abs(diffX) >= 50 or abs(diffY) >= 50 then
					UpdateHeader(i)
					diffX = dots_pos_X[i] - prevX
					diffY = dots_pos_Y[i] - prevY
				end
				if prevDiffX == diffX and prevDiffY == diffY then
					str = str ..string.char(254)
				else
					local p = ((diffX < 0 and 50 or 0) + diffX * (diffX < 0 and -1 or 1)) * 100 + (diffY < 0 and 50 or 0) + diffY * (diffY < 0 and -1 or 1)
					str = str ..string.char(floor(p / 250) + 1) .. string.char(p % 250 + 1)
				end
				prevX = dots_pos_X[i]
				prevY = dots_pos_Y[i]
				prevDiffX,prevDiffY = diffX,diffY

				dots_SYNC[i] = true
			end
		end


		for i=1,#icon_pos_X do
			if not live or not icon_SYNC[i] then
				str = str .. string.char(255) .. string.char(251) .. string.char(1)

				local p1 = icon_TYPE[i] * 1000 + icon_pos_X[i]
				local p2 = icon_pos_Y[i]

				str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

				local p3 = icon_SIZE[i]
				str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1)

				icon_SYNC[i] = true
			end
		end

		for i=1,#text_pos_X do
			if not live or not text_SYNC[i] then
				local text_len = #text_DATA[i]
				str = str .. string.char(255) .. string.char(251) .. string.char(2)

				local p1 = text_COLOR[i] * 1000 + text_pos_X[i]
				local p2 = text_pos_Y[i]

				str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

				local p3 = text_SIZE[i]
				str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1)

				str = str .. string.char(text_len + 1) .. text_DATA[i]

				text_SYNC[i] = true
			end
		end

		for i=1,#object_pos_X do
			if not live or not object_SYNC[i] then
				if object_TYPE[i] == 1 then
					str = str .. string.char(255) .. string.char(251) .. string.char(3)

					local p1 = object_COLOR[i] * 1000 + object_pos_X[i]
					local p2 = object_DATA1[i] * 1000 + object_pos_Y[i]

					str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

					local p3 = object_SIZE[i]
					str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1)
				elseif object_TYPE[i] == 2 then
					str = str .. string.char(255) .. string.char(251) .. string.char(4)

					local p1 = object_COLOR[i] * 1000 + object_pos_X[i]
					local p2 = floor(object_DATA1[i] / 2 + 0.5) * 1000 + object_pos_Y[i]

					str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

					local p3 = object_SIZE[i]
					str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1)
				elseif object_TYPE[i] == 3 or object_TYPE[i] == 5 or object_TYPE[i] == 6 then
					str = str .. string.char(255) .. string.char(251) .. string.char((object_TYPE[i] == 3 and 5) or (object_TYPE[i] == 5 and 7) or (object_TYPE[i] == 6 and 8))

					local p1 = object_COLOR[i] * 1000 + object_pos_X[i]
					local p2 = object_SIZE[i] * 1000 + object_pos_Y[i]

					str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

					local p3 = object_DATA1[i]
					local p4 = object_DATA2[i]
					str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1) .. string.char(floor(p4 / 250) + 1) .. string.char(p4 % 250 + 1)
				elseif object_TYPE[i] == 4 then
					str = str .. string.char(255) .. string.char(251) .. string.char(6)

					local p1 = object_COLOR[i] * 1000 + object_pos_X[i]
					local p2 = floor(object_SIZE[i] / 2 + 0.5) * 1000 + object_pos_Y[i]

					str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

					local p3 = object_DATA1[i]
					local p4 = object_DATA2[i]
					str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1) .. string.char(floor(p4 / 250) + 1) .. string.char(p4 % 250 + 1)
				end

				object_SYNC[i] = true
			end
		end

		for i=1,#image_pos_X do
			if not live or not image_SYNC[i] then
				str = str .. string.char(255) .. string.char(251) .. string.char(9)

				local p1 = (image_pos_X[i] < 0 and 20000 or 0) + abs(image_pos_X[i])
				local p2 = (image_pos_Y[i] < 0 and 20000 or 0) + abs(image_pos_Y[i])

				str = str .. string.char(floor(p1 / 250) + 1) .. string.char(p1 % 250 + 1) .. string.char(floor(p2 / 250) + 1) .. string.char(p2 % 250 + 1)

				local p3 = (image_pos_X2[i] < 0 and 20000 or 0) + abs(image_pos_X2[i])
				local p4 = (image_pos_Y2[i] < 0 and 20000 or 0) + abs(image_pos_Y2[i])

				str = str .. string.char(floor(p3 / 250) + 1) .. string.char(p3 % 250 + 1) .. string.char(floor(p4 / 250) + 1) .. string.char(p4 % 250 + 1)

				local p5 = image_alpha[i]

				str = str .. string.char(floor(p5 / 250) + 1) .. string.char(p5 % 250 + 1)

				local map = {}
				local path = tostring(image_path[i]):sub(1,10000)
				for j=1,#path do
					local b = path:sub(j,j):byte()
					if b > 250 then
						map[#map+1] = j
						path = path:sub(1,j-1)..string.char(b - 250)..path:sub(j+1)
					end
				end

				local str_len = #path
				str = str .. string.char(floor(str_len / 250) + 1) .. string.char(str_len % 250 + 1) .. path
				
				local map_len = #map				
				str = str .. string.char(floor(map_len / 250) + 1) .. string.char(map_len % 250 + 1)

				for j=1,map_len do
					str = str .. string.char(floor(map[j] / 250) + 1) .. string.char(map[j] % 250 + 1)
				end				

				image_SYNC[i] = true
			end
		end

		if #str == 0 then
			return
		end

		local compressed = LibDeflate:CompressDeflate(str,{level = 9})
		local encoded = LibDeflate:EncodeForPrint(compressed)

		encoded = encoded .. "##F##"

		local parts = ceil(#encoded / 230)

		--Hard to get to disconnect limit
		for i=1,parts do
			local msg = encoded:sub( (i-1)*230+1 , i*230 )
			ExRT.F.SendExMsg("VN",msg)
		end
	end
	function self:SaveData()
		local data = curr_data
		data[2] = curr_map
		local str = ""

		for i=3,#data do
			data[i] = nil
		end

		local prevGroup,prevX,prevY

		local function UpdateHeader(i)
			if str ~= "" then
				data[#data+1] = str
			end
			data[#data + 1] = "D"
			data[#data + 1] = dots_pos_X[i]
			data[#data + 1] = dots_pos_Y[i]
			data[#data + 1] = dots_COLOR[i]
			data[#data + 1] = dots_SIZE[i]

			str = ""

			prevX = dots_pos_X[i]
			prevY = dots_pos_Y[i]
			prevGroup = dots_GROUP[i]
		end
		for i=1,#dots_pos_X do
			if dots_GROUP[i] ~= prevGroup then
				UpdateHeader(i)
			end
			local diffX = dots_pos_X[i] - prevX
			local diffY = dots_pos_Y[i] - prevY

			str = str .. diffX .. ","
			str = str .. diffY .. "," 

			prevX = dots_pos_X[i]
			prevY = dots_pos_Y[i]
		end
		if str ~= "" then
			data[#data+1] = str
		end

		for i=1,#icon_pos_X do
			data[#data + 1] = "I"
			data[#data + 1] = icon_pos_X[i]
			data[#data + 1] = icon_pos_Y[i]
			data[#data + 1] = icon_TYPE[i]
			data[#data + 1] = icon_SIZE[i]
		end
		for i=1,#text_pos_X do
			data[#data + 1] = "T"
			data[#data + 1] = text_pos_X[i]
			data[#data + 1] = text_pos_Y[i]
			data[#data + 1] = text_COLOR[i]
			data[#data + 1] = text_SIZE[i]
			data[#data + 1] = text_DATA[i]
		end
		for i=1,#object_pos_X do
			data[#data + 1] = "O"
			data[#data + 1] = object_pos_X[i]
			data[#data + 1] = object_pos_Y[i]
			data[#data + 1] = object_COLOR[i]
			data[#data + 1] = object_SIZE[i]
			data[#data + 1] = object_DATA1[i]
			data[#data + 1] = object_DATA2[i]
			data[#data + 1] = object_TYPE[i]
		end
		for i=1,#image_pos_X do
			data[#data + 1] = "G"
			data[#data + 1] = image_pos_X[i]
			data[#data + 1] = image_pos_Y[i]
			data[#data + 1] = image_pos_X2[i]
			data[#data + 1] = image_pos_Y2[i]
			data[#data + 1] = image_alpha[i]
			data[#data + 1] = image_path[i]
		end

		return data
	end
	function self:LoadData(data)
		module.options:Clear()
		module.options:SetPredefinedMap(data[2])
		curr_data = data

		local pos = 3
		local color,size
		local X,Y
		while data[pos] do
			if data[pos] == "D" then
				module.options:NextGroup()
				color,size = data[pos+3],data[pos+4]
				X,Y = data[pos+1],data[pos+2]
				local str_data = data[pos+5]

				while str_data ~= "" do
					local x,y,p2 = strsplit(",",str_data,3)
					str_data = p2
					x = tonumber(x)
					y = tonumber(y)

					module.options:AddDot(X+x,Y+y,color,size)

					X = X+x
					Y = Y+y
				end

				pos = pos + 6
			elseif data[pos] == "I" then
				module.options:NextGroup()
				color,size = data[pos+3],data[pos+4]
				X,Y = data[pos+1],data[pos+2]

				module.options:AddIcon(X,Y,color,size)

				pos = pos + 5
			elseif data[pos] == "T" then
				module.options:NextGroup()
				color,size = data[pos+3],data[pos+4]
				X,Y = data[pos+1],data[pos+2]
				local str_data = data[pos+5]

				module.options:AddText(X,Y,str_data,color,size)

				pos = pos + 6
			elseif data[pos] == "O" then
				module.options:NextGroup()
				color,size = data[pos+3],data[pos+4]
				X,Y = data[pos+1],data[pos+2]
				local data1,data2,type = data[pos+5],data[pos+6],data[pos+7]

				module.options:AddObject(X,Y,type,size,color,data1,data2)

				pos = pos + 8
			elseif data[pos] == "G" then
				module.options:NextGroup()
				local x,y = data[pos+1],data[pos+2]
				local x2,y2 = data[pos+3],data[pos+4]
				local alpha,path = data[pos+5],data[pos+6]

				module.options:AddImage(x,y,x2,y2,path,alpha)

				pos = pos + 7
			else
				pos = pos + 1
			end
		end

		module.options.NoteName:SetText(data.name or "")
		local syncData = VMRT.VisNote.sync_data[data[1] or ""]
		if syncData then
			module.options.lastUpdate:SetText( L.NoteLastUpdate..": "..syncData.sender.." ("..date("%H:%M:%S %d.%m.%Y",syncData.time)..")" )
		else
			module.options.lastUpdate:SetText("")
		end

		module.options.chkStopUpdate:SetChecked(data.disableUpdate) 
	end
	function self:CreateNew()
		local new = {}
		local _,serverID,playerUID = strsplit("-",UnitGUID'player')
		local t = time()
		local uid = serverID..playerUID..t
		local foundUID = false
		while true do
			foundUID = false
			for i=1,#VMRT.VisNote.data do
				if VMRT.VisNote.data[i][1] == uid then
					foundUID = true
					break
				end
			end
			if foundUID then
				t = t - 1
				uid = serverID..playerUID..t
			else
				break
			end
		end
		new[1] = uid
		return new
	end
	function self:LoadNewest()
		local newest,nT = nil
		for uid,data in pairs(VMRT.VisNote.sync_data) do
			if not newest or nT < data.time then
				newest = uid
				nT = data.time
			end
		end
		local toLoad = nil
		if newest then
			for i=1,#VMRT.VisNote.data do
				if VMRT.VisNote.data[i][1] == newest then
					toLoad = VMRT.VisNote.data[i]
					break
				end
			end
		end
		if not toLoad then
			if #VMRT.VisNote.data > 0 then
				toLoad = VMRT.VisNote.data[#VMRT.VisNote.data]
			else
				VMRT.VisNote.data[1] = self:CreateNew()
				toLoad = VMRT.VisNote.data[1]
			end
		end
		self:LoadData(toLoad)
	end
	function self:GetCurrentData()
		return curr_data
	end

	self.clearAll = ELib:Button(self,L.messagebutclear):Size(90,20):Point("TOPLEFT",615,-30):OnClick(function(self)
		module.options:Clear()
		module.options:SaveData()
	end)

	self.sendButton = ELib:Button(self,L.messagebutsend):Size(90,20):Point("TOPLEFT",710,-30):OnClick(function(self)
		module.options:GenerateString()
	end)

	self.liveButton = ELib:Button(self,L.VisualNoteLiveSession):Size(90,20):Point("TOPLEFT",710,-55):OnClick(function(self)
		if not isLiveSession then
			module.options:GenerateString()
			self.Texture:SetGradient("VERTICAL",CreateColor(0.05,0.26,0.09,1), CreateColor(0.20,0.41,0.25,1))
		else
			self.Texture:SetGradient("VERTICAL",CreateColor(0.05,0.06,0.09,1), CreateColor(0.20,0.21,0.25,1))
		end
		isLiveSession = not isLiveSession
	end)

	self.SelectNote = ELib:DropDown(self,205,10):Size(135):Point("TOPLEFT",195,-5):SetText(L.VisualNoteSelectNote.."...")
	local function SelectNote_SetValue(_,arg)
		ELib:DropDownClose()
		module.options:LoadData(arg)
	end
	function self.SelectNote:PreUpdate()
		self.List = {
			{
				colorCode = "|cff00ff00",
				text = L.ProfilesNew,
				justifyH = "CENTER",
				func = function ()
					ELib.ScrollDropDown.Close()
					local new = module.options:CreateNew()
					new[2] = VMRT.VisNote.lastMap or new[2]	-- a new note begins with the same map
					VMRT.VisNote.data[#VMRT.VisNote.data + 1] = new
					module.options:LoadData(new)
				end,
			},
			{
				colorCode = "|cffffd100",
				text = RU and "Готовые раскладки" or "Ready layouts",
				justifyH = "CENTER",
				subMenu = module.options:LayoutList(),
			},
		}
		for i=#VMRT.VisNote.data,1,-1 do
			local noteName = VMRT.VisNote.data[i].name
			if not noteName or #noteName == 0 then
				noteName = L.messageTab1.." "..i
			end
			self.List[#self.List + 1] = {
				text = noteName,
				justifyH = "CENTER",
				arg1 = VMRT.VisNote.data[i],
				func = SelectNote_SetValue,
			}
		end
	end

	self.NoteName = ELib:Edit(self):Size(200,20):Point(410,-5):LeftText(LFG_LIST_TITLE..":"):OnChange(function(self,isUser)
		if not isUser then return end
		curr_data.name = self:GetText()
	end)
	self.NoteName:SetMaxBytes(50)

	self.removeButton = ELib:Button(self,L.cd2RemoveButton):Size(90,20):Point("TOPLEFT",615,-5):OnClick(function(self)
		StaticPopupDialogs["EXRT_VISNOTE_REMOVE"] = {
			text = L.cd2RemoveButton,
			button1 = L.YesText,
			button2 = L.NoText,
			OnAccept = function()
				for i=#VMRT.VisNote.data,1,-1 do
					if VMRT.VisNote.data[i] == curr_data then
						tremove(VMRT.VisNote.data,i)
					end
				end
				if #VMRT.VisNote.data == 0 then
					local new = module.options:CreateNew()
					VMRT.VisNote.data[#VMRT.VisNote.data + 1] = new
				end
				module.options:LoadData(VMRT.VisNote.data[#VMRT.VisNote.data])
			end,
			timeout = 0,
			whileDead = true,
			hideOnEscape = true,
			preferredIndex = 3,
		}
		StaticPopup_Show("EXRT_VISNOTE_REMOVE")
	end)

	self.lastUpdate = ELib:Text(self,"",8):Point("BOTTOMLEFT",self,"BOTTOMLEFT",5,2):Color()

	-- who may draw: the leader ticks players, everybody else sees the list
	local RUd = ExRT.locale == "ruRU"
	self.Drawers = ELib:DropDown(self,220,15):Size(150):Point("BOTTOMLEFT",self,"BOTTOMLEFT",360,0):SetText(RUd and "Кто рисует" or "Drawers")
	self.Drawers:SetScale(.8)
	local function Drawers_Click(_,name)
		module:SetDrawer(name, not (VMRT.VisNote.Drawers and VMRT.VisNote.Drawers[name]))
		ELib:DropDownClose()
	end
	local function Drawers_Check(row,checked)
		local data = row:GetParent().List[row.id]
		if data and data.arg1 then
			module:SetDrawer(data.arg1, checked)
		end
	end
	function self.Drawers:PreUpdate()
		self.List = {}
		if not module:InRaid() then
			self.List[1] = {text = RUd and "Вне рейда рисовать может любой в группе" or "Outside a raid anyone in the party can draw", isTitle = true}
			return
		end
		local leader = module:IsLeader()
		self.List[1] = {text = leader and (RUd and "Отметьте, кому можно рисовать" or "Tick the players who may draw") or (RUd and "Права выдаёт лидер рейда" or "The raid leader gives the right"), isTitle = true}
		local staff, members = {}, {}
		for i = 1, GetNumRaidMembers() do
			local name, rank = GetRaidRosterInfo(i)
			if name then
				if (rank or 0) > 0 then staff[#staff + 1] = name else members[#members + 1] = name end
			end
		end
		table.sort(staff)
		table.sort(members)
		for _, name in ipairs(staff) do
			self.List[#self.List + 1] = {text = "|cffffd100"..name.."|r", checkable = true, checkState = true, arg1 = name,
				func = function() end, checkFunc = function(row) row.checkButton:SetChecked(true) end}
		end
		for _, name in ipairs(members) do
			local allowed = module.db.drawers[name] and true or false
			if leader then
				self.List[#self.List + 1] = {text = name, checkable = true, checkState = allowed, arg1 = name, func = Drawers_Click, checkFunc = Drawers_Check}
			elseif allowed then
				self.List[#self.List + 1] = {text = name, checkable = true, checkState = true, arg1 = name,
					func = function() end, checkFunc = function(row) row.checkButton:SetChecked(true) end}
			end
		end
	end

	self.chkHidePopup = ELib:Check(self,L.VisualNoteDisablePopup,VMRT.VisNote.DisablePopup):Point("BOTTOMRIGHT",self,"BOTTOMRIGHT",-10,5):Scale(.8):Size(10,10):Left():OnClick(function(self) 
		if self:GetChecked() then
			VMRT.VisNote.DisablePopup = true
		else
			VMRT.VisNote.DisablePopup = nil
		end
	end) 

	self.chkStopUpdate = ELib:Check(self,L.VisualNoteDisableUpdateShort):Tooltip(L.VisualNoteDisableUpdate):Point("BOTTOMRIGHT",self,"BOTTOMRIGHT",-240,5):Scale(.8):Size(10,10):Left():OnClick(function(self) 
		curr_data.disableUpdate = self:GetChecked()
	end) 

	self.copyButton = ELib:Button(self,L.BossmodsKormrokCopy):Size(90,20):Point("TOPLEFT",710,-5):OnClick(function()
		self:SaveData()
		local new = self:CreateNew()
		for i=2,#curr_data do
			new[i] = curr_data[i]
		end
		new.name = (curr_data.name or "").." *"
		VMRT.VisNote.data[#VMRT.VisNote.data + 1] = new
		self:LoadData(new)
	end)

	local SCALE = 1 / 4

	local frame = ELib:Popup(L.message):Size(790*SCALE+6,535*SCALE+15+3):Point("LEFT",UIParent,"LEFT",100,0)
	module.frame = frame
	frame:Hide()
	frame.scaleGrip:Hide()		-- this window has its own resize button
	frame.defWidth = 790*SCALE+6
	frame.defHeight = 535*SCALE+15+3

	frame.Close:SetScript("OnClick",function (self)
		module.db.PopupIsOn = false
		self:GetParent():Hide()
	end)

	frame:SetResizable(true)
	frame.buttonResize = CreateFrame("Frame",nil,frame)
	frame.buttonResize:SetSize(15,15)
	frame.buttonResize:SetPoint("BOTTOMRIGHT", 0, 0)
	frame.buttonResize:SetFrameStrata("TOOLTIP")
	frame.buttonResize.back = frame.buttonResize:CreateTexture(nil, "BACKGROUND")
	frame.buttonResize.back:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\Resize")
	frame.buttonResize.back:SetAllPoints()
	frame.buttonResize.back:SetAlpha(.7)
	frame.buttonResize:SetScript("OnMouseDown", function(self)
		frame.Prop = frame:GetWidth() / frame:GetHeight()
		frame:StartSizing()
	end)
	frame.buttonResize:SetScript("OnMouseUp", function(self)
		frame:StopMovingOrSizing()
	end)
	frame:SetScript("OnSizeChanged", function (self, width, height)
		if self.lock or not self.Prop then 
			return 
		end
		if width/height >= self.Prop then
			width = height * self.Prop
			self.lock = true
			self:SetWidth(width)
			self.lock = false
		else
			height = width / self.Prop
			self.lock = true
			self:SetHeight(height)
			self.lock = false
		end
		local rate = width / frame.defWidth
		VMRT.VisNote.PopupSizeRate = rate
		VMRT.VisNote.PopupWidth = width
		VMRT.VisNote.PopupHeight = height
		module.options.main:SetScale(SCALE * rate)
	end)
	frame:SetScript("OnDragStart", function(self)
		if self:IsMovable() then
			self:StartMoving()
		end
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		VMRT.VisNote.PopupLeft = self:GetLeft()
		VMRT.VisNote.PopupTop = self:GetTop()
	end)


	function module.ShowPopup()
		frame:Show()
		if VMRT.VisNote.PopupWidth and VMRT.VisNote.PopupHeight then
			frame:SetSize(VMRT.VisNote.PopupWidth, VMRT.VisNote.PopupHeight)
		end
		self.main:SetScale(SCALE*(VMRT.VisNote.PopupSizeRate or 1))
		self.main:SetParent(frame)
		self.main:ClearAllPoints()
		self.main:SetPoint("CENTER",0,-9)
		self.main.C.popup = true

		self.main.C:SetScript("OnUpdate",nil)

		if VMRT.VisNote.PopupLeft and VMRT.VisNote.PopupTop then 
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",VMRT.VisNote.PopupLeft,VMRT.VisNote.PopupTop)
		end

		self.showPopup:Hide()
	end

	self.showPopup = ELib:Button(self,""):Size(20,20):Point("TOPLEFT",self.main,0,0):Tooltip(L.VisualNotePopupButTooltip.."\n"..L.VisualNotePopupButTooltip2):OnClick(function()
		if IsShiftKeyDown() then
			VMRT.VisNote.PopupWidth = nil
			VMRT.VisNote.PopupHeight = nil
			VMRT.VisNote.PopupSizeRate = nil
			VMRT.VisNote.PopupLeft = nil
			VMRT.VisNote.PopupTop = nil
			frame:Size(790*SCALE+6,535*SCALE+15+3):NewPoint("LEFT",UIParent,"LEFT",100,0)
		end
		module.db.PopupIsOn = true
		module:ShowPopup()

		ExRT.Options.Frame:Hide()
	end)
	self.showPopup:SetFrameStrata("DIALOG")

	self.showPopup.texture = self.showPopup:CreateTexture(nil,"ARTWORK")
	self.showPopup.texture:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\DiesalGUIcons16x256x128")
	self.showPopup.texture:SetTexCoord(0.4375,0.5,0.5,0.625)
	self.showPopup.texture:SetPoint("CENTER")
	self.showPopup.texture:SetSize(18,18)

	self.isWide = 810
	function self:OnShow()
		if self.main.C.popup then
			self.main:SetScale(1)
			self.main:SetParent(self)
			self.main:ClearAllPoints()
			self.main:SetPoint("TOP",0,-81)

			self.main.C.popup = nil

			self.main.C:SetScript("OnUpdate",CheckAlpha)

			self.showPopup:Show()

			frame:Hide()

			self.main:ResetScale()
		end

		self:LoadNewest()	  
		if not isLiveSession then
			self:MapByPlace()
		end
	end
	self:SetScript("OnHide",function()
		if module.db.PopupIsOn then
			module:ShowPopup()
		end
	end)
end

function module.main:ADDON_LOADED()
	VMRT = _G.VMRT
	VMRT.VisNote = VMRT.VisNote or {}
	VMRT.VisNote.data = VMRT.VisNote.data or {}
	VMRT.VisNote.sync_data = VMRT.VisNote.sync_data or {}
	VMRT.VisNote.Drawers = VMRT.VisNote.Drawers or {}

	module:RegisterAddonMessage()
	module:RegisterEvents('GROUP_ROSTER_UPDATE')
end

function module:UnpackString(str,sender)
	if str:sub(1,1):byte() == 254 then
		local c = str:sub(2,2):byte()
		if c == 1 then
			c = str:sub(3,3):byte()
			if c ~= DATA_VERSION then
				module.db.await = nil
				return
			end
			module.db.await = {}
			c = str:sub(4,4):byte()
			module.db.await[1] = str:sub(5,5+c-1)
			str = str:sub(5+c)

			c = str:sub(1,1):byte()
			module.db.await.name = str:sub(2,2+c-2)
			str = str:sub(2+c-1)

			local found = nil
			for i=1,#VMRT.VisNote.data do
				if VMRT.VisNote.data[i][1] == module.db.await[1] then
					if VMRT.VisNote.data[i].disableUpdate then
						module.db.await = nil
						return
					end
					VMRT.VisNote.data[i] = module.db.await
					found = true
					break
				end
			end
			if not found then
				VMRT.VisNote.data[#VMRT.VisNote.data + 1] = module.db.await
			end
			module.popup:Popup(sender)
			local uid = module.db.await[1]
			if uid then
				VMRT.VisNote.sync_data[uid] = VMRT.VisNote.sync_data[uid] or {}
				VMRT.VisNote.sync_data[uid].sender = sender
				VMRT.VisNote.sync_data[uid].time = time()
			end
		end
	end
	if str:sub(1,1):byte() == 254 then
		local c = str:sub(2,2):byte()
		if c == 2 then
			if not module.db.await then
				return
			end
			local mapIDstr = str:match("^..([^"..string.char(254)..string.char(255).."]+)")
			c = 0
			for i=1,#mapIDstr do
				c = c * 253 + mapIDstr:sub(i,i):byte() + (i > 1 and -1 or 0)
				--function Convert(n)local res={} repeat table.insert(res,1,n%253) n=floor(n/253) until n==0 for i=2,#res do res[i]=res[i]+1 end return unpack(res) end
			end
			module.db.await[2] = c
			str = str:sub(2+#mapIDstr+1)
		end
	end
	if not module.db.await then
		return
	end
	local data = {strsplit(string.char(255),str)}
	for i=1,#data do
		local len = #data[i]
		if len > 0 and data[i]:sub(1,1):byte() <= 250 then
			local p1 = (data[i]:sub(1,1):byte() - 1) * 250 + (data[i]:sub(2,2):byte() - 1)
			local p2 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)

			local x,y = p1 % 1000,p2 % 1000
			local color,size = floor(p1 / 1000),floor(p2 / 1000)

			module.db.await[#module.db.await + 1] = "D"
			module.db.await[#module.db.await + 1] = x
			module.db.await[#module.db.await + 1] = y
			module.db.await[#module.db.await + 1] = color
			module.db.await[#module.db.await + 1] = size

			local pos = 5
			local prevDiffX,prevDiffY
			local astr = ""
			while true do
				local c = data[i]:sub(pos,pos)
				if c == "" then
					break
				end
				local X,Y
				if c:byte()==254 then
					X,Y = prevDiffX,prevDiffY
					pos = pos + 1
				else
					local p = (data[i]:sub(pos,pos):byte() - 1) * 250 + (data[i]:sub(pos+1,pos+1):byte() - 1)
					X,Y = floor(p / 100),p % 100
					if X > 50 then
						X = -(X - 50)
					end
					if Y > 50 then
						Y = -(Y - 50)
					end
					pos = pos + 2
				end
				prevDiffX,prevDiffY = X,Y

				astr = astr .. X .. "," .. Y ..","

				x = X+x
				y = Y+y
			end

			module.db.await[#module.db.await + 1] = astr
		elseif len > 0 and data[i]:sub(1,1):byte() == 251 then
			local c = data[i]:sub(2,2):byte()
			if c == 1 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)

				local x,y = p1 % 1000,p2 % 1000
				local icon_type,size = floor(p1 / 1000),p3

				module.db.await[#module.db.await + 1] = "I"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = icon_type
				module.db.await[#module.db.await + 1] = size
			elseif c == 2 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)
				local p4 = (data[i]:sub(9,9):byte() - 1)

				local x,y = p1 % 1000,p2 % 1000
				local color,size = floor(p1 / 1000),p3

				module.db.await[#module.db.await + 1] = "T"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = color
				module.db.await[#module.db.await + 1] = size
				module.db.await[#module.db.await + 1] = data[i]:sub(10,10+p4-1)
			elseif c == 3 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)

				local x,y = p1 % 1000,p2 % 1000
				local color,think = floor(p1 / 1000),floor(p2 / 1000)
				local size = p3

				module.db.await[#module.db.await + 1] = "O"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = color
				module.db.await[#module.db.await + 1] = size
				module.db.await[#module.db.await + 1] = think
				module.db.await[#module.db.await + 1] = 0
				module.db.await[#module.db.await + 1] = 1
			elseif c == 4 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)

				local x,y = p1 % 1000,p2 % 1000
				local color,think = floor(p1 / 1000),floor(p2 / 1000)
				local size = p3

				module.db.await[#module.db.await + 1] = "O"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = color
				module.db.await[#module.db.await + 1] = size
				module.db.await[#module.db.await + 1] = think * 2
				module.db.await[#module.db.await + 1] = 0
				module.db.await[#module.db.await + 1] = 2
			elseif c == 5 or c == 7 or c == 8 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)
				local p4 = (data[i]:sub(9,9):byte() - 1) * 250 + (data[i]:sub(10,10):byte() - 1)

				local x,y = p1 % 1000,p2 % 1000
				local color,size = floor(p1 / 1000),floor(p2 / 1000)

				module.db.await[#module.db.await + 1] = "O"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = color
				module.db.await[#module.db.await + 1] = size
				module.db.await[#module.db.await + 1] = p3
				module.db.await[#module.db.await + 1] = p4
				module.db.await[#module.db.await + 1] = (c == 5 and 3) or (c == 7 and 5) or (c == 8 and 6) or 3
			elseif c == 6 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)
				local p4 = (data[i]:sub(9,9):byte() - 1) * 250 + (data[i]:sub(10,10):byte() - 1)

				local x,y = p1 % 1000,p2 % 1000
				local color,size = floor(p1 / 1000),floor(p2 / 1000)

				module.db.await[#module.db.await + 1] = "O"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = color
				module.db.await[#module.db.await + 1] = size * 2
				module.db.await[#module.db.await + 1] = p3
				module.db.await[#module.db.await + 1] = p4
				module.db.await[#module.db.await + 1] = 4
			elseif c == 9 then
				local p1 = (data[i]:sub(3,3):byte() - 1) * 250 + (data[i]:sub(4,4):byte() - 1)
				local p2 = (data[i]:sub(5,5):byte() - 1) * 250 + (data[i]:sub(6,6):byte() - 1)
				local p3 = (data[i]:sub(7,7):byte() - 1) * 250 + (data[i]:sub(8,8):byte() - 1)
				local p4 = (data[i]:sub(9,9):byte() - 1) * 250 + (data[i]:sub(10,10):byte() - 1)
				local p5 = (data[i]:sub(11,11):byte() - 1) * 250 + (data[i]:sub(12,12):byte() - 1)

				local x,y = p1 > 20000 and -(p1-20000) or p1,p2 > 20000 and -(p2-20000) or p2
				local x2,y2 = p3 > 20000 and -(p3-20000) or p3,p4 > 20000 and -(p4-20000) or p4
				local alpha = p5

				local str_len = (data[i]:sub(13,13):byte() - 1) * 250 + (data[i]:sub(14,14):byte() - 1)

				local path = data[i]:sub(15,14+str_len)

				local map_len = (data[i]:sub(15+str_len,15+str_len):byte() - 1) * 250 + (data[i]:sub(16+str_len,16+str_len):byte() - 1)
				for j=1,map_len do
					local pos = (data[i]:sub(16+str_len+j*2-1,16+str_len+j*2-1):byte() - 1) * 250 + (data[i]:sub(16+str_len+j*2,16+str_len+j*2):byte() - 1)

					path = path:sub(1,pos-1)..string.char(path:sub(pos,pos):byte() + 250)..path:sub(pos+1)
				end

				path = tonumber(path) or path

				module.db.await[#module.db.await + 1] = "G"
				module.db.await[#module.db.await + 1] = x
				module.db.await[#module.db.await + 1] = y
				module.db.await[#module.db.await + 1] = x2
				module.db.await[#module.db.await + 1] = y2
				module.db.await[#module.db.await + 1] = alpha
				module.db.await[#module.db.await + 1] = path
			end
		end
	end

	if module.options.LoadData then
		module.options:LoadData(module.db.await)
	end
end

-- Who may draw for the raid --------------------------------------------------
-- The raid leader and the assistants always may. The leader can also let chosen
-- players draw: the list is kept in the leader's settings (VMRT.VisNote.Drawers)
-- and sent to the raid as "VNP" (flag "0" starts a new list, "1" continues it).
-- Everybody else keeps the list they were sent (module.db.drawers) and takes it
-- only from the leader. "VNR" asks the leader to send it again (login, /reload).
-- Outside a raid (a party) anyone may draw, as before.
module.db.drawers = {}

local function VN_ShortName(name)
	return name and ExRT.F.delUnitNameServer(name) or name
end

-- rank in the raid by name: 2 leader, 1 assistant, 0 member, nil not in the raid
function module:RaidRank(name)
	name = VN_ShortName(name)
	for i = 1, (GetNumRaidMembers and GetNumRaidMembers() or 0) do
		local rname, rank = GetRaidRosterInfo(i)
		if rname and VN_ShortName(rname) == name then
			return rank or 0
		end
	end
end

function module:InRaid()
	return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0
end

function module:IsLeader(name)
	return module:RaidRank(name or ExRT.SDB.charName) == 2
end

function module:MayDraw(name)
	if not module:InRaid() then
		return true
	end
	name = VN_ShortName(name or ExRT.SDB.charName)
	local rank = module:RaidRank(name)
	if rank and rank > 0 then
		return true
	end
	return rank == 0 and module.db.drawers[name] and true or false
end

-- leader only: send the list to the raid
function module:SendDrawers()
	if not module:IsLeader() or not VMRT then
		return
	end
	local saved = VMRT.VisNote.Drawers or {}
	wipe(module.db.drawers)
	local flag, line = "0", ""
	for name in pairs(saved) do
		if module:RaidRank(name) == 0 then
			module.db.drawers[name] = true
			if #line + #name + 1 > 200 then
				ExRT.F.SendExMsg("VNP", flag .. "\t" .. line)
				flag, line = "1", ""
			end
			line = line .. (line ~= "" and "," or "") .. name
		end
	end
	ExRT.F.SendExMsg("VNP", flag .. "\t" .. line)
end

-- leader only: give or take the right, then tell the raid
function module:SetDrawer(name, allowed)
	if not module:IsLeader() or not VMRT then
		return
	end
	VMRT.VisNote.Drawers = VMRT.VisNote.Drawers or {}
	VMRT.VisNote.Drawers[VN_ShortName(name)] = allowed and true or nil
	module:SendDrawers()
end

do
	local sendAt, askedLeader
	local function Later()
		sendAt = nil
		module:SendDrawers()
	end
	-- a roster change: the leader sends the list again (a new member has none),
	-- the others drop a list that came from another leader and ask for the new one
	function module.main:GROUP_ROSTER_UPDATE()
		if not module:InRaid() then
			wipe(module.db.drawers)
			askedLeader = nil
			return
		end
		if module:IsLeader() then
			askedLeader = nil
			if not sendAt then
				sendAt = true
				ExRT.F.ScheduleTimer(Later, 3)
			end
			return
		end
		local leader
		for i = 1, GetNumRaidMembers() do
			local rname, rank = GetRaidRosterInfo(i)
			if rank == 2 then leader = rname break end
		end
		if leader and leader ~= askedLeader then
			askedLeader = leader
			wipe(module.db.drawers)
			ExRT.F.SendExMsg("VNR", "")
		end
	end
	function module:AnswerDrawersRequest()
		if module:IsLeader() and not sendAt then
			sendAt = true
			ExRT.F.ScheduleTimer(Later, 2)
		end
	end
end

module.db.syncStr = {}
function module:addonMessage(sender, prefix, ...)
	if prefix == "VNP" then
		if sender == ExRT.SDB.charKey or sender == ExRT.SDB.charName or not module:IsLeader(sender) then
			return
		end
		local flag, names = ...
		if flag == "0" then
			wipe(module.db.drawers)
		end
		for name in (names or ""):gmatch("[^,]+") do
			module.db.drawers[name] = true
		end
		return
	elseif prefix == "VNR" then
		module:AnswerDrawersRequest()
		return
	end
	if prefix == "VN" then
		local _, zoneType, difficulty, _, maxPlayers, _, _, mapID = GetInstanceInfo()
		if difficulty == 7 or difficulty == 17 then
			return
		end
		if not module:MayDraw(sender)
			or sender == ExRT.SDB.charKey 
			or sender == ExRT.SDB.charName 
		then
			return
		end
		local str = table.concat({...}, "\t")
		module.db.syncStr[sender] = module.db.syncStr[sender] or ""
		module.db.syncStr[sender] = module.db.syncStr[sender] .. str
		if module.db.syncStr[sender]:find("##F##$") then
			local str = module.db.syncStr[sender]:sub(1,-6)
			module.db.syncStr[sender] = nil

			-- 2.4.3: the addon channel is a chat line and does not carry raw bytes,
			-- so the note travels in the printable encoding (EncodeForPrint).
			-- A note that still arrives broken (an older build) is dropped quietly.
			local decoded = LibDeflate:DecodeForPrint(str)
			local decompressed = decoded and LibDeflate:DecompressDeflate(decoded)
			if not decompressed then
				return
			end

			module:UnpackString(decompressed,sender)
		end
	end
end

do
	local frame = CreateFrame("Frame",nil,UIParent,BackdropTemplateMixin and "BackdropTemplate")
	module.popup = frame

	frame:Hide()
	frame:SetBackdrop({bgFile="Interface\\Addons\\"..MRT243.DIR.."\\media\\White"})
	frame:SetBackdropColor(0.05,0.05,0.07,0.98)
	frame:SetSize(250,65)
	frame:SetPoint("RIGHT",UIParent,"CENTER",-200,0)
	frame:SetFrameStrata("DIALOG")
	frame:SetClampedToScreen(true)

	frame.border = ExRT.lib:Shadow(frame,20)

	frame.label = frame:CreateFontString(nil,"OVERLAY","GameFontWhiteSmall")
	frame.label:SetFont(frame.label:GetFont(),10,"")
	frame.label:SetPoint("TOP",0,-4)
	frame.label:SetTextColor(1,1,1,1)
	frame.label:SetText("Moonwell Raid Tools: "..L.VisualNote)

	frame.player = frame:CreateFontString(nil,"OVERLAY","GameFontWhiteSmall")
	frame.player:SetFont(frame.player:GetFont(),10,"")
	frame.player:SetPoint("TOP",0,-16)
	frame.player:SetTextColor(1,1,1,1)
	frame.player:SetText("MyName-MyRealm")

	frame.b1 = ELib:Button(frame,L.minimapmenuclose):Point("BOTTOMLEFT",5,5):Size(100,20):OnClick(function() frame:Hide() end)
	frame.b3 = ELib:Button(frame,L.VisualNoteOpen):Point("BOTTOMRIGHT",-5,5):Size(100,20):OnClick(function() 
		frame:Hide() 
		ExRT.Options:Open(module.options) 
		if module.options.LoadData and module.db.await then
			module.options:LoadData(module.db.await) 
		end
	end)

	frame.b1.icon = frame.b1:CreateTexture(nil,"ARTWORK")
	frame.b1.icon:SetPoint("RIGHT",frame.b1:GetTextObj(),"LEFT")
	frame.b1.icon:SetSize(18,18)
	frame.b1.icon:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\DiesalGUIcons16x256x128")
	frame.b1.icon:SetTexCoord(0.125+(0.1875 - 0.125)*6,0.1875+(0.1875 - 0.125)*6,0.5,0.625)
	frame.b1.icon:SetVertexColor(1,0,0,1)

	frame.b3.icon = frame.b3:CreateTexture(nil,"ARTWORK")
	frame.b3.icon:SetPoint("RIGHT",frame.b3:GetTextObj(),"LEFT")
	frame.b3.icon:SetSize(18,18)
	frame.b3.icon:SetTexture("Interface\\AddOns\\"..MRT243.DIR.."\\media\\DiesalGUIcons16x256x128")
	frame.b3.icon:SetTexCoord(0.125+(0.1875 - 0.125)*7,0.1875+(0.1875 - 0.125)*7,0.5,0.625)
	frame.b3.icon:SetVertexColor(0,1,0,1)

	function frame:Popup(player)
		if module.options.main and module.options.main.C:IsVisible() then
			return
		end
		if VMRT and VMRT.VisNote and VMRT.VisNote.DisablePopup then
			return
		end
		frame.player:SetText(player.." "..(ExRT.locale == "ruRU" and "рисует заметку" or "is drawing a note"))
		frame:Show()
	end

end