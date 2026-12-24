ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutClassBox : DComboBox
---@field classId string
---@field subClass string
local CBOX = { }
local Theme = LoadoutMenu.Theme

function CBOX:Init() 
    self.classId = nil
    self.subClass = nil
    self.className = nil
    self.subClassName = nil

    self:SetText("")
    self:SetFont(Theme:Font("Body"))
    self:SetTextInset(Theme:Space("md"), 0)
    self:AddChoice("test")

    self:StyleDropButton()

    hook.Add("LoadoutThemeChange", self, function()
        self:StyleDropButton()
        self:InvalidateLayout(true) 
    end)
end

function CBOX:SetClass(classId, className)
    if classId == self.classId then return end

    self.classId = classId
    self.className = className
end

function CBOX:SetSubclass(subClass, subClassName)
    if subClass == self.subClass then return end

    self.subClass = subClass
    self.subClassName = subClassName
end

function CBOX:PopulateSubclasses(subClasses)
    self:Clear()

    for subClass, name in pairs(subClasses) do 
        self:AddChoice(name, subClass)
    end
end

function CBOX:OnSelect(_, value, data)
    local subClass = data

    self:SetText("")
    self.OnSubclassChange(subClass)
end

function CBOX.OnSubclassChange(subClass) end

function CBOX:PerformLayout(w, h)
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
---@param combo ZUI_LoadoutClassBox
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

function CBOX:StyleDropButton()
    local dropButton = self.DropButton
    self.arrow = nil
    dropButton.Paint = function(_, w, h)
        if not self.arrow then return end
        draw.NoTexture()
        surface.SetDrawColor(Theme:Color("textDim"))
        surface.DrawPoly(self.arrow)
    end
end

function CBOX:OpenMenu(opener)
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

function CBOX:Paint(w, h)
    local pad = Theme:Space("md")
    local selected = self:IsMenuOpen()
    local hovered = self:IsHovered()
    Theme:DrawButton(w, h, false, selected, hovered)

    local class = self.className or "Class not selected."
    local subClass = self.subClassName or nil
    local x = w * 0.5
    local y = subClass and pad or h * 0.5
    local color = Theme:ButtonTextColor(selected, false)
    Theme:DrawLabel(class, "Title", x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if subClass then 
        Theme:DrawLabel(subClass, "Body", x, h - y, "textDim", TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("ZUI_LoadoutClassBox", CBOX, "DComboBox")