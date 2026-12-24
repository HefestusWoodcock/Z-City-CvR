ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutSheet : DPropertySheet
---@field entries table
---@field order table
---@field labels table
local SHEET = { }
local Theme = LoadoutMenu.Theme

function SHEET:Init()
    self.entries = { }
    self.order = { }
    self.labels = { }

    self:SetFadeTime(0)
    self:SetPadding(0)
    
    hook.Add("LoadoutThemeChange", self, function() 
        self:InvalidateLayout(true) 
    end)
end

function SHEET:AddCategory(category, label, panel)
    local entry = self:AddSheet(label, panel)
    local tab = entry.Tab

    tab.category = category
    tab:SetText("")
    tab.ApplySchemeSettings = function() end
    tab.Paint = function(t, w, h) self:PaintTab(t, w, h) end

    self.entries[category] = entry
    self.order[#self.order + 1] = category
    self.labels[category] = label
    self:InvalidateLayout()
    return entry
end

function SHEET:SetActiveCategory(category)
    local entry = self.entries[category]
    if entry then self:SetActiveTab(entry.Tab) end
end

function SHEET:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)

    local tabH = select(2, Theme:Size("tab"))
    local gap = Theme:Space("sm")
    local n = #self.order
    if n == 0 then return end

    self.tabScroller:SetPos(0, 0)
    self.tabScroller:SetSize(w, tabH)

    local tabW = math.floor((w - gap * (n - 1)) / n)
    for _, id in ipairs(self.order) do
        local tab = self.entries[id].Tab
        tab:SetSize(tabW, tabH)
        tab.text = Theme:FitText(self.labels[id], "Body", tabW - Theme:Space("md") * 2)
    end
    self.tabScroller:SetOverlap(0)

    local active = self:GetActiveTab()
    local panel = active and active:GetPanel()
    if panel then
        local top = tabH + gap
        panel:SetPos(0, top)
        panel:SetSize(w, h - top)
    end
end

function SHEET:Paint(w, h)
    local tabH = select(2, Theme:Size("tab"))
    local sm = Theme:Space("sm")
    local top = tabH + sm
    Theme:DrawBox(w, h, "panel")
end

function SHEET:PaintTab(tab, w, h)
    local selected = self:GetActiveTab() == tab
    local hovered = tab:IsHovered()
    Theme:DrawButton(w, h, false, selected, hovered)

    local pad = Theme:Space("md")
    local color = Theme:ButtonTextColor(selected, false)
    Theme:DrawLabel(tab.text, "Body", pad, h / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function SHEET:OnActiveTabChanged(old, new)
    self:OnCategoryChanged(new and new.category)
end
function SHEET:OnCategoryChanged(id) end

vgui.Register("ZUI_LoadoutSheet", SHEET, "DPropertySheet")