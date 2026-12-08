-- ============================================================
-- BisTooltipNG — Config.lua
-- ============================================================
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

local defaults = {
    global = { minimap = { hide=false }, language="auto" },
    char = {
        bislist_class=nil, bislist_spec=nil, bislist_phase="T4",
        tooltip_phase="T4",
        phase_highlight="T5",
        phase_highlight_enabled=true,
        tooltip_specs=false,
        show_enchant=true, show_gems=true, show_source=true,
        auto_highlight=true, highlight_class=nil, highlight_spec=nil,
        filter_specs={},
    }
}

-- Phases dans l'ordre correct via sorting explicite
local phaseVals = {PR="PR",T4="T4",T5="T5",T6="T6",ZA="ZA",SWP="SWP"}
local phaseOrder = {PR=1,T4=2,T5=3,T6=4,ZA=5,SWP=6}

local function specOptions()
    local opts = {}
    if not BisTooltipData then return opts end
    for cn, specs in pairs(BisTooltipData) do
        local cc = BisTooltipNG.CLASS_COLORS[cn] or {r=1,g=1,b=1}
        local hex = string.format("|cff%02x%02x%02x",cc.r*255,cc.g*255,cc.b*255)
        for sn in pairs(specs) do
            opts[cn..":"..sn]=hex..BisTooltipNG:ClassName(cn).."|r — "..BisTooltipNG:SpecName(sn)
        end
    end
    return opts
end

local configTable = {
    type="group", name="TBC Best In Slot Tooltip",
    args={
        language={
            type="select",name=function() return BisTooltipNG:L("o_language") end,order=0,
            values=function() return {auto=BisTooltipNG:L("o_lang_auto"),enUS="English",ruRU="Русский"} end,
            get=function() return BisTooltipNG.db.global.language or "auto" end,
            set=function(_,v) BisTooltipNG:SetLanguage(v) end,
        },
        h1={type="header",name=function() return BisTooltipNG:L("o_tooltip") end,order=1},
        tooltip_specs={
            type="toggle",name=function() return BisTooltipNG:L("o_tooltip_specs") end,order=2,width="full",
            get=function() return BisTooltipNG.db.char.tooltip_specs end,
            set=function(_,v) BisTooltipNG.db.char.tooltip_specs=v end,
        },

        phase_highlight_enabled={
            type="toggle",name=function() return BisTooltipNG:L("o_hl_phase") end,order=3,
            get=function() return BisTooltipNG.db.char.phase_highlight_enabled end,
            set=function(_,v) BisTooltipNG.db.char.phase_highlight_enabled=v end,
        },
        phase_highlight={
            type="select",name=function() return BisTooltipNG:L("o_phase") end,order=4,values=phaseVals,
            sorting={"PR","T4","T5","T6","ZA","SWP"},
            get=function() return BisTooltipNG.db.char.phase_highlight end,
            set=function(_,v) BisTooltipNG.db.char.phase_highlight=v end,
        },

        h2={type="header",name=function() return BisTooltipNG:L("o_highlight") end,order=10},
        auto_highlight={
            type="toggle",name=function() return BisTooltipNG:L("o_auto") end,order=11,
            get=function() return BisTooltipNG.db.char.auto_highlight end,
            set=function(_,v)
                BisTooltipNG.db.char.auto_highlight=v
                if v then BisTooltipNG:AutoDetectHighlight() end
            end,
        },
        highlight_spec={
            type="select",name=function() return BisTooltipNG:L("o_manual") end,order=12,values=specOptions,
            get=function()
                local c,s=BisTooltipNG.db.char.highlight_class,BisTooltipNG.db.char.highlight_spec
                if c and s then return c..":"..s end
            end,
            set=function(_,v)
                if v then
                    local c,s=strsplit(":",v)
                    BisTooltipNG.db.char.highlight_class=c
                    BisTooltipNG.db.char.highlight_spec=s
                    BisTooltipNG.db.char.auto_highlight=false
                end
            end,
        },
        h3={type="header",name=function() return BisTooltipNG:L("o_filters") end,order=20},
        filter_specs={
            type="multiselect",name=function() return BisTooltipNG:L("o_visible") end,order=21,values=specOptions,
            get=function(_,k)
                local c,s=strsplit(":",k)
                local fs=BisTooltipNG.db.char.filter_specs[c]
                if fs and fs[s]==false then return false end
                return true
            end,
            set=function(_,k,v)
                local c,s=strsplit(":",k)
                if not BisTooltipNG.db.char.filter_specs[c] then
                    BisTooltipNG.db.char.filter_specs[c]={}
                end
                BisTooltipNG.db.char.filter_specs[c][s]=v
            end,
        },
    }
}

function BisTooltipNG:AutoDetectHighlight()
    local _,classEn=UnitClass("player")
    if not classEn then return end
    local cn=classEn:sub(1,1):upper()..classEn:sub(2):lower()
    if BisTooltipData and BisTooltipData[cn] then
        self.db.char.highlight_class=cn
        if not self.db.char.highlight_spec then
            for sn in pairs(BisTooltipData[cn]) do
                self.db.char.highlight_spec=sn; break
            end
        end
    end
end

function BisTooltipNG:IsHighlighted(cn,sn)
    return self.db.char.highlight_class==cn and self.db.char.highlight_spec==sn
end

function BisTooltipNG:IsFiltered(cn,sn)
    if self:IsHighlighted(cn,sn) then return false end
    if IsAltKeyDown() then return false end
    local fs=self.db.char.filter_specs[cn]
    if fs and fs[sn]==false then return true end
    return false
end

function BisTooltipNG:initConfig()
    self.AceConfigName="BiS-Tooltip-NG"
    self.db=LibStub("AceDB-3.0"):New("BisTooltipNGDB",defaults,true)
    if self.db.char.auto_highlight then self:AutoDetectHighlight() end
    LibStub("AceConfig-3.0"):RegisterOptionsTable(self.AceConfigName,configTable)
    AceConfigDialog:AddToBlizOptions(self.AceConfigName,"TBC Best In Slot Tooltip")
end
