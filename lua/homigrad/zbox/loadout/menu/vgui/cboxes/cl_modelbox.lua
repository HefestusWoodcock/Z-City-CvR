ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutModelBox : DComboBox
local MBOX = { }
local Theme = LoadoutMenu.Theme

function MBOX:Init() 
    self.name = nil
    self:StyleDropButton()

    hook.Add("LoadoutThemeChange", self, function()
        self:StyleDropButton()
        self:InvalidateLayout(true) 
    end)
end

function MBOX:ClearName()
    self.name = nil
end

function MBOX:SetName(name) 
    self.name = name
end

function MBOX:OnSelect(_, value, data)
    self.name = value
    self:SetText("")
end

function MBOX:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)

    local md = Theme:Space("md")
    local size = Theme.Scale(10)
    self.DropButton:SetSize(size, size)
    self.DropButton:SetPos(w - size - md, (h - size) / 2)

    self.arrow = {
        { x = 0,        y = size * 0.25 },
        { x = size,     y = size * 0.25 },
        { x = size / 2, y = size * 0.75 },
    }
end

---@param option DButton
---@param combo ZUI_LoadoutModelBox
local function StyleOption(option, combo)
    local comboRowH = Theme.Scale(32)
    local md = Theme:Space("md")

    option:SetFont(Theme:Font("Body"))
    option:SetTall(Theme:Size(32))
    option:SetTextInset(md, 0)

    option.UpdateColours = function(self)
        self:SetTextStyleColor(Theme:Color("text"))
    end
    option:UpdateColours()

    option.Paint = function(self, w, h)
        local hovered = self:IsHovered()
        local selected = self:GetText() == combo.subClassName
        Theme:DrawButton(w, h, false, selected, hovered)
    end
end

function MBOX:StyleDropButton()
    local dropButton = self.DropButton
    self.arrow = nil
    dropButton.Paint = function(_, w, h)
        if not self.arrow then return end
        draw.NoTexture()
        surface.SetDrawColor(Theme:Color("textDim"))
        surface.DrawPoly(self.arrow)
    end
end

function MBOX:OpenMenu(opener)
    self.BaseClass.OpenMenu(self, opener)

    local menu = self.Menu
    if not IsValid(menu) then return end

    local t = Theme:Stroke("border")
    menu.Paint = function(self, w, h)
        Theme:DrawBorder(w, h, t, "border", "panel")
    end

    for _, option in ipairs(menu:GetCanvas():GetChildren()) do
        StyleOption(option, self)
    end

    menu:InvalidateLayout(true)
end

function MBOX:Paint(w, h)
    local pad = Theme:Space("md")
    local selected = self:IsMenuOpen()
    local hovered = self:IsHovered()
    Theme:DrawButton(w, h, false, selected, hovered)

    local text = self.name or "Model not selected."
    local x = w * 0.5
    local y = subClass and pad or h * 0.5
    local color = Theme:ButtonTextColor(selected, false)
    Theme:DrawLabel(text, "Body", x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("ZUI_LoadoutModelBox", MBOX, "DComboBox")