ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutAppearanceList : DScrollPanel
---@field models ModelTable
---@field modelNames table<ModelPath, string>
---@field combo ZUI_LoadoutModelBox
---@field entity Entity
local LIST = { }
local Theme = LoadoutMenu.Theme

local COMBO_CLASS = "ZUI_LoadoutModelBox"
local TOGGLES = {
    { key = "head", label = "Render Helmet" },
    { key = "body",  label = "Render Armor" },
}

local BaseClassItemList = baseclass.Get("ZUI_LoadoutItemList")

local function StyleCheck(box)
    box.Paint = function(self, w, h)
        local enabled = self:IsEnabled()
        Theme:DrawBox(w, h, enabled and (self:IsHovered() and "panelActive" or "panelHover") or "panelDisabled")

        if self:GetChecked() then
            local inset = Theme:Space("xs")
            surface.SetDrawColor(Theme:Color(enabled and "accent" or "accentDim"))
            surface.DrawRect(inset, inset, w - inset * 2, h - inset * 2)
        end
    end
end

local function StyleWang(wang)
    wang:SetFont(Theme:Font("Body"))
    wang.Paint = function(self, w, h)
        Theme:DrawBox(w, h, self:IsEditing() and "panelActive" or "panelHover")
        self:DrawTextEntryText(Theme:Color("text"), Theme:Color("accent"), Theme:Color("text"))
    end

    -- the stock up/down buttons: flatten them (arrow glyphs once you know which child is which)
    for _, child in ipairs(wang:GetChildren()) do
        child.Paint = function(self, w, h)
            Theme:DrawBox(w, h, self:IsHovered() and "accentDim" or "panel")
        end
    end
end

function LIST:Init()
    self.path = nil
    self.models, self.modelNames = { }, { }
    self.toggles = { }
    self.groups = { }
    self.entity = nil

    self:BuildModelRow()
    self:BuildToggleRows()

    self.heading = self:Add("DPanel")
    self.heading:SetVisible(false)
    self.heading.Paint = function(_, w, h)
        Theme:DrawLabel("Body Groups", "Body", Theme:Space("sm"), h * 0.5,
            "text", TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    BaseClassItemList.StyleScrollBar(self) ---@diagnostic disable-line

    hook.Add("LoadoutThemeChange", self, function() 
        self:InvalidateLayout(true) 
    end)
end

function LIST:SetEntity(ent) self.entity = ent end

function LIST:BuildModelRow()
    local row = self:Add("ZUI_LoadoutSettingRow")
    row:SetLabel("Model")

    local combo = vgui.Create(COMBO_CLASS, row)
    combo.OnSelect = function(combo, _, name, path)
        combo.name = name
        combo:SetText("")
        self.OnModelChosen(path)

        self.modelPath = path
        self:PopulateSkin(path)
        self:PopulateGroups(path)
    end

    row:SetControl(combo, "combo")
    self.modelRow, self.combo = row, combo
end

function LIST:BuildToggleRows()
    for _, def in ipairs(TOGGLES) do
        local row = self:Add("ZUI_LoadoutSettingRow")
        row:SetLabel(def.label)

        local box = vgui.Create("DCheckBox", row)
        StyleCheck(box)
        box.OnChange = function(_, checked)
            self.OnRenderChanged(def.key, checked)
        end

        row:SetControl(box, "check")
        self.toggles[#self.toggles + 1] = { key = def.key, row = row, box = box }
    end
end

---@param model ZUI.LoadoutMenu.Model
function LIST:SetAppearances(model)
    local appearances = model:GetAppearances()
    if not appearances then return end

    self.models, self.modelNames = appearances, { }
    self.combo:Clear()
    for path, config in pairs(appearances) do
        local name = config.name
        self.modelNames[path] = name
        self.combo:AddChoice(name, path)
    end
    self.combo:ClearName()

    self:ClearSkin()
    self:ClearGroups()

    self.OnModelChosen()
end

function LIST:ClearSkin()
    local skin = self.skin
    if skin and skin.row then skin.row:Remove() end
    self.skin = nil
end

function LIST:PopulateSkin(path)
    if path == self.path then return end

    self:ClearSkin()

    local config = self.models[path]
    local skin = config.skin
    if skin then return end

    local row = self:Add("ZUI_LoadoutSettingRow")
    row:SetLabel("Skin")

    local wang = vgui.Create("DNumberWang", row)
    StyleWang(wang)
    wang:SetDecimals(0)
    local max = self.entity:SkinCount()
    wang:SetMinMax(0, max)
    wang.OnValueChanged = function(_, value) 
        self.OnSkinChanged(value)
    end
    
    row:SetControl(wang, "wang")
    self.skin = { row = row, wang = wang }

    self:InvalidateLayout(true)
end

function LIST:ClearGroups() 
    local groups = self.groups
    for _, group in ipairs(groups) do 
        if group.row then group.row:Remove() end
    end
    self.groups = { }
end

function LIST:PopulateGroups(path)
    if path == self.path then return end

    self:ClearGroups()

    local config = self.models[path]
    local bodyGroups = config.bodygroups or { }
    for id, val in ipairs(bodyGroups) do 
        if val then continue end

        local row = self:Add("ZUI_LoadoutSettingRow")
        local name = string.NiceName(self.entity:GetBodygroupName(id))
        row:SetLabel(name)

        local wang = vgui.Create("DNumberWang", row)
        StyleWang(wang)
        wang:SetDecimals(0)
        local max = self.entity:GetBodygroupCount(id) - 1
        wang:SetMinMax(0, max)
        wang.OnValueChanged = function(_, value)
            self.OnBodygroupChanged(id, value)
        end

        row:SetControl(wang, "wang")
        self.groups[#self.groups + 1] = { id = id, row = row, wang = wang }
    end

    self:InvalidateLayout(true)
end

---@param model ZUI.LoadoutMenu.Model
function LIST:Refresh(model)
    local appearance = model:GetAppearance()
    if not appearance or table.IsEmpty(appearance) then return end

    local path = appearance.model
    local name = self.modelNames[path]
    if name and self.combo:GetText() ~= name then 
        self.combo:SetValue(name) 
        self.combo:SetText("")
    end

    for _, t in ipairs(self.toggles) do 
        local placement = t.key
        local render = model:GetRender(placement)
        if t.box:GetChecked() ~= render then t.box:SetChecked(render) end
        t.row:SetLocked(not model.canSelectRender)
    end

    if self.skin then 
        local skin = appearance.skin
        if self.skin.wang:GetValue() ~= skin then self.skin.wang:SetValue(skin) end
    end

    local bodyGroups = appearance.bodygroups
    for _, g in ipairs(self.groups) do 
        local value = bodyGroups[g.id] or 0
        if not g.wang:IsEditing() and g.wang:GetValue() ~= value then
            g.wang:SetValue(value)
        end
    end
end

function LIST.OnModelChosen(path) end
function LIST.OnSkinChanged(value) end
function LIST.OnBodygroupChanged(id, value) end
function LIST.OnRenderChanged(key, enabled) end

function LIST:PerformLayout()
    local w = self:GetWide()
    local gap = Theme:Space("sm")
    local rowW = w - Theme:SizeWidth("scrollbar") - gap
    local rowH = Theme:SizeHeight("settingRow")
    local headH = Theme:SizeHeight("settingHeading")

    local y = 0
    local function Place(panel, h)
        panel:SetPos(0, y)
        panel:SetSize(rowW, h)
        y = y + h + gap
    end

    Place(self.modelRow, rowH)
    for _, t in ipairs(self.toggles) do Place(t.row, rowH) end


    local hasOptions = IsValid(self.skin) or #self.groups > 0

    self.heading:SetVisible(hasOptions)
    Place(self.heading, headH)

    if self.skin then Place(self.skin.row, rowH) end

    local hasGroups = #self.groups > 0
    if hasGroups then 
        for _, g in ipairs(self.groups) do Place(g.row, rowH) end
    end

    self.BaseClass.PerformLayout(self, w, self:GetTall())
end

vgui.Register("ZUI_LoadoutAppearanceList", LIST, "DScrollPanel")