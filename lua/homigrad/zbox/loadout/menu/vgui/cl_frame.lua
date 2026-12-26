ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutFrame : DFrame
---@field model ZUI.LoadoutMenu.Model
---@field sheet ZUI_LoadoutSheet
---@field lists table<string, ZUI_LoadoutItemList>
---@field classbox ZUI_LoadoutClassBox
---@field points ZUI_LoadoutPoints
---@field confirm DButton
local FRAME = { }
local Theme = LoadoutMenu.Theme

local CATEGORIES = { 
    { id = "primary", label = "Primary" },
    { id = "secondary", label = "Secondary" },
    { id = "utility", label = "Utility" },
    { id = "items", label = "Items" }
}
local DENY_TEXT = {
    points = "You have exceed your point limit.",
    no_weapon = "No weapon is selected.",
    ammo = "No ammo is selected.",
    same = "Item is already selected.",
    no_model = "No model is selected",
    force_skin = "Cannot modify skin",
    skin = "Skin is out of range.",
    force_bodygroup = "Cannot modify bodygroup.",
    render = "Cannot set rendering of armor.",
    locked = "Cannot change armor.",
    max = "Maximum amount has been reached.",
    min = "Minimum amount has been reached.",
    unknown = "An error has occurred."
}

function FRAME:Init()
    self.model = nil
    self.lists = { }

    self:SetTitle("")
    self:ShowCloseButton(false)
    self:SetDraggable(false)

    self.sidebar = self:BuildSidebar()
    self.body = self:BuildBody()
    self:BuildHeader()
    self:BuildFooter()

    hook.Add("LoadoutThemeChange", self, function()
        self:InvalidateLayout(true)
    end)
    hook.Add("OnScreenSizeChanged", self, function()
        self:UpdateSize()
    end)
    hook.Add("OnShowZCityPause", self, function() 
        self:Remove()
        return false
    end)

    self:UpdateSize()
end

function FRAME:BuildSidebar()
    local sidebar = vgui.Create("DPanel", self)
    sidebar:Dock(LEFT)
    sidebar.Paint = function() end

    self.viewer = vgui.Create("ZUI_LoadoutViewer", sidebar)
    self.viewer:Dock(FILL)

    return sidebar
end

function FRAME:BuildBody()
    local body = vgui.Create("DPanel", self)
    body:Dock(FILL)
    body.Paint = function() end

    self.sheet = vgui.Create("ZUI_LoadoutSheet", body)
    self.sheet:Dock(FILL)

    local mList = vgui.Create("ZUI_LoadoutAppearanceList")
    self.lists["appearance"] = mList
    self.sheet:AddCategory("appearance", "Appearance", mList)

    local aList = vgui.Create("ZUI_LoadoutArmorList")
    aList:SetCategory("armor")
    self.lists["armor"] = aList
    self.sheet:AddCategory("armor", "Armor", aList)

    for _, cat in ipairs(CATEGORIES) do 
        local list = vgui.Create("ZUI_LoadoutItemList")
        list:SetCategory(cat.id)
        self.lists[cat.id] = list
        self.sheet:AddCategory(cat.id, cat.label, list)
    end

    return body
end

function FRAME:BuildHeader()
    local sidebar = self.sidebar
    local body = self.body

    sidebar.header = vgui.Create("ZUI_LoadoutClassBox", sidebar)
    sidebar.header:Dock(TOP)
    self.classbox = sidebar.header

    body.header = vgui.Create("ZUI_LoadoutPoints", body)
    body.header:Dock(TOP)
    self.points = body.header
end

function FRAME:BuildFooter()
    local sidebar = self.sidebar
    local body = self.body

    sidebar.footer = vgui.Create("DButton", sidebar)
    sidebar.footer:Dock(BOTTOM)
    self.confirm = sidebar.footer
    self.confirm:SetText("")
    self.confirm.Paint = function(self, w, h)
        local hovered = self:IsHovered()
        local selected = self:IsDown()
        Theme:DrawButton(w, h, false, selected, hovered)

        local x, y = w * 0.5, h * 0.5
        local color = Theme:ButtonTextColor(selected, false)
        Theme:DrawLabel("Confirm Loadout", "Title", x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    body.footer = vgui.Create("DPanel", body)
    body.footer:Dock(BOTTOM)
    body.footer.Paint = function() end
end

---@param model ZUI.LoadoutMenu.Model
function FRAME:SetModel(model)
    self.model = model

    local classId, className = model:GetClass()
    self.classbox:SetClass(classId, className)
    local subClasses = model:GetSubClasses()
    self.classbox:PopulateSubclasses(subClasses)

    self.classbox.OnSubclassChange = function(subClass)
        model:SetSubClass(subClass)
    end

    ---@type ZUI_LoadoutAppearanceList
    local mList = self.lists["appearance"]
    mList:SetAppearances(model)
    mList.OnModelChosen = function(path)
        model:SetAppearanceModel(path)
        local ent = self.viewer:GetEntity()
        mList:SetEntity(ent)
    end
    mList.OnRenderChanged = function(key, enabled) model:SetRender(key, enabled) end
    mList.OnSkinChanged = function(value) model:SetSkin(value) end
    mList.OnBodygroupChanged = function(id, value) model:SetBodyGroup(id, value) end

    local items = model:GetItems()
    for category, list in pairs(self.lists) do 
        if category == "appearance" then continue end
        local items = items[category] or { }
        list:SetItems(items)
        list.OnAdjust = function(target, delta) self:HandleItem(target, delta) end
    end

    model.OnSubClassChanged = function(model) 
        if IsValid(self) then self:Repopulate(model) end
    end
    model.OnChanged = function()
        if IsValid(self) then self:Refresh() end
    end

    self.confirm.DoClick = function() self:Confirm() end

    self:Refresh()
end

---@param model ZUI.LoadoutMenu.Model
function FRAME:Repopulate(model)
    ---@type ZUI_LoadoutAppearanceList
    local mList = self.lists["appearance"]
    mList:SetAppearances(model)

    local items = model:GetItems()
    for category, list in pairs(self.lists) do 
        if category == "appearance" then continue end
        local items = items[category]
        list:SetItems(items)
    end

    self:Refresh()
end

function FRAME:Refresh()
    local model = self.model
    if not model then return end

    Theme:SetPaletteForClass(model.selectedClass)
    self.classbox:SetSubclass(model:GetSubClass())
    self.viewer:Refresh(model)
    for _, list in pairs(self.lists) do 
        list:Refresh(model)
    end
    self.points:SetPoints(model:GetTotal(), model:GetLimit())
    self.confirm:SetEnabled(true)
end

function FRAME:ShowDenied(reason)
    local text = DENY_TEXT[reason]
    if text then 
        self.points:Flash(text)
    end
end

function FRAME:HandleItem(target, delta)
    local model = self.model

    local changed, reason = model:Adjust(target, delta)
    if not changed then 
        self:ShowDenied(reason)
    end
end


function FRAME:Confirm()
    local output, reason = self.model:GetOutput()
    if not output then 
        self:ShowDenied(reason)
        return
    end

    self:OnConfirm(output)
    self:Remove()
end

function FRAME:OnConfirm(output) end

function FRAME:UpdateSize()
    local w, h = Theme:Size("frame")
    local width = math.min(w, ScrW() * 0.9)
    local height = math.min(h, ScrH() * 0.9)
    
    self:SetSize(width, height)
    self:Center()
end

function FRAME:PerformLayout(width, height)
    self.BaseClass.PerformLayout(self, width, height)

    local headerH = Theme:SizeHeight("header")
    local sidebarW = Theme:Size("sidebar")
    local footerH = Theme:SizeHeight("footer")
    local sm, md = Theme:Space("xs"), Theme:Space("md")
    self:DockPadding(md, md, md, md)

    local sidebar = self.sidebar
    sidebar:SetWide(sidebarW)
    sidebar:DockMargin(0, 0, sm, 0)
    local body = self.body
    body:DockMargin(sm, 0, 0, 0)

    sidebar.header:SetTall(headerH)
    body.header:SetTall(headerH)

    sidebar.footer:SetTall(footerH)
    body.footer:SetTall(footerH)

    sidebar.header:DockMargin(0, 0, 0, sm)
    body.header:DockMargin(0, 0, 0, sm)

    sidebar.footer:DockMargin(0, md, 0, 0)
    body.footer:DockMargin(0, md, 0, 0)
end

function FRAME:Paint(w, h)
    Theme:DrawBox(w, h, "bgFrame")
    Theme:DrawBorder(w, h, 1, "border")
end

function FRAME:OnRemove()
    if self.model then 
        self.model.OnChanged = nil
    end

    Theme:ResetActivePalette()
end

vgui.Register("ZUI_LoadoutFrame", FRAME, "DFrame")