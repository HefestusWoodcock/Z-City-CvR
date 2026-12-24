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
    local w, h = Theme:Size("frame")
    local width = math.min(w, ScrW() * 0.9)
    local height = math.min(h, ScrH() * 0.9)
    
    self:SetSize(width, height)
    self:Center()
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