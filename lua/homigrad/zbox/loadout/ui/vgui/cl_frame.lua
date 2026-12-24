ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutFrame : DFrame
---@field model ZUI.LoadoutMenu.Model
local FRAME = { }
local Theme = LoadoutMenu.Theme

local DENY_TEXT = {
    points = "You have exceed your point limit.",
    no_weapon = "Now weapon is selected.",
    max = "Maximum amount has been reached.",
    min = "Minimum amount has been reached.",
    unknown = "An error has occurred."
}

function FRAME:Init()
    self.model = nil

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

    return sidebar
end

function FRAME:BuildBody()
    local body = vgui.Create("DPanel", self)
    body:Dock(FILL)
    body.Paint = function() end

    self.list = vgui.Create("ZUI_LoadoutItemList", body)
    self.list:Dock(FILL)
    self.list:SetCategory("primary")

    return body
end

function FRAME:BuildHeader()
    local sidebar = self.sidebar
    local body = self.body

    sidebar.header = vgui.Create("DPanel", sidebar)
    sidebar.header:Dock(TOP)
    sidebar.header.Paint = function() end

    body.header = vgui.Create("ZUI_LoadoutPoints", body)
    self.points = body.header
    body.header:Dock(TOP)
end

function FRAME:BuildFooter()
    local sidebar = self.sidebar
    local body = self.body

    sidebar.footer = vgui.Create("DButton", sidebar)
    self.confirm = sidebar.footer
    sidebar.footer:Dock(BOTTOM)
end


function FRAME:UpdateSize()
    local w, h = Theme:Size("frame")
    local width = math.min(w, ScrW() * 0.9)
    local height = math.min(h, ScrH() * 0.9)
    
    self:SetSize(width, height)
    self:Center()
end

function FRAME:PerformLayout(width, height)
    self.BaseClass.PerformLayout(self, width, height)

    local headerH = select(2, Theme:Size("header"))
    local sidebarW = Theme:Size("sidebar")
    local footerH = select(2, Theme:Size("footer"))
    local sm, md = Theme:Space("sm"), Theme:Space("md")
    self:DockPadding(md, md, md, md)

    local sidebar = self.sidebar
    sidebar:SetWide(sidebarW)
    local body = self.body

    sidebar.header:SetTall(headerH)
    body.header:SetTall(headerH)

    sidebar.footer:SetTall(footerH)
    --body.footer:SetTall(footerH)

    sidebar.header:DockMargin(0, 0, 0, sm)
    body.header:DockMargin(0, 0, 0, sm)

    sidebar.footer:DockMargin(0, sm, 0, 0)
    --body.footer:DockMargin(0, sm, 0, 0)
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