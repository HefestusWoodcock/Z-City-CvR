ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutFrame : DFrame
---@field model ZUI.LoadoutMenu.Model
local FRAME = { }
local Theme = LoadoutMenu.Theme

function FRAME:Init()
    self.model = nil

    self:SetTitle("")
    self:ShowCloseButton(false)
    self:SetDraggable(false)

    --[[
    self.header = self:BuildHeader()

    self.viewer, self.grid = self:BuildBody()

    self.footer = self:BuildFooter()
    ]]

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

function FRAME:UpdateSize()
    local width = math.min(Theme.Scale(1100), ScrW() * 0.9)
    local height = math.min(Theme.Scale(700), ScrH() * 0.9)
    self:SetSize(width, height)
    self:Center()
end

function FRAME:Paint(w, h)
    local fCol = Color(50, 50, 50, 255)
    local bCol = Color(255, 0, 0, 255)

    Theme:DrawBox(w, h, fCol)
    Theme:DrawBorder(w, h, 1, bCol)
end

function FRAME:OnRemove()
    if self.model then 
        self.model.OnChanged = nil
    end

    Theme:ResetActivePalette()
end

vgui.Register("ZUI_LoadoutFrame", FRAME, "DFrame")