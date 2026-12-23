ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutItemCard : DButton
---@field itemId string
---@field itemData { name: string, cost: number, max: number? }
---@field nameText string
---@field costText string
---@field addText string = "Left-Click to Add"
---@field removeText string = "Right-Click to Remove"
---@field disabled boolean = false
---@field selected boolean = false
---@field reason? string
local CARD = { }
local Theme = LoadoutMenu.Theme

function CARD:Init()
    self.itemId = nil
    self.itemData = nil

    self.nameText = ""
    self.costText = ""
    self.addText = "Left-Click to Add"
    self.removeText = "Right-Click to Remove"

    self.disabled = false
    self.selected = false
    self.reason = nil

    self.count = 0
    self.max = 0

    -- self.hoverFrac = 0
    self:SetText("")
    self:SetCursor("hand")
end

function CARD:SetItem(id, itemData)
    if id == self.itemId then return end

    self.itemId = id
    self.itemData = itemData
    self.nameText = itemData.name
    self.costText = tostring(itemData.cost)

    self.max = itemData.max or 1

    self:InvalidateLayout()
end

function CARD:SetSelected(selected)
    if selected == self.selected then return end

    self.selected = selected
end

function CARD:SetUnavailable(bool, reason)
    if bool == self.disabled and reason == self.reason then return end

    self.disabled = bool
    self.reason = reason
end

function CARD:PerformLayout(w, h)
    if not self.itemId then return end
    
    local itemData = self.itemData
    local pad = Theme:Space("sm")
    self.costText = "Points: " .. self.itemData.cost
    local costW = Theme:TextSize(self.costText, "Small")
    self.nameText = Theme:FitText(self.nameText, "Body", w - pad * 3 - costW, true)
end

function CARD:DoClick()
    if not self.itemId then return end

    local atMax = self.count >= self.max
    if atMax then return end

    self.count = self.count + 1
    self:OnItemSelected(self.itemData)
end

function CARD:DoRightClick()
    if not self.itemId then return end

    local atMin = self.count <= 0
    if atMin then return end

    self.count = self.count - 1
    self:OnItemSelected(self.itemData)
end

function CARD:OnCursorEntered()
    if self.itemId then 
        self:OnItemHovered(self.item)
    end
end

function CARD:OnCursorExited()
    self:OnItemHovered(nil)
end

function CARD:OnItemSelected(itemData) 
    if self.count > 0 then 
        self:SetSelected(true)
        self:SetUnavailable(false)
    else 
        self:SetSelected(false)
        self:SetUnavailable(true, "test")
    end
end
function CARD:OnItemHovered(itemData) end

function CARD:Paint(w, h)
    local disabled = self.disabled
    local selected = self.selected
    local hovered = self:IsHovered()
    -- local target = (hovered and self.unavailable) and 1 or 0
    -- self.hoverFrac = Lerp(FrameTime() * 12, self.hoverFrac, target)

    Theme:DrawButton(w, h, disabled, selected, hovered)

    local textColor = Theme:ButtonTextColor(selected, disabled)
    local pad = Theme:Space("sm")
    Theme:DrawLabel(
        self.nameText, 
        "Body", 
        pad, pad, 
        textColor)
    Theme:DrawLabel(
        self.costText, 
        "Body", 
        w - pad, pad, 
        textColor, 
        TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

    local text = self.count > 1 and "Count: " .. self.count or ""
    local centerDiff = Theme:TextSize(text, "Small") / 2
    Theme:DrawLabel(
        text, 
        "Small", 
        w * 0.5 - centerDiff, h - pad, 
        textColor,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

    local size = Theme:TextSize(self.removeText, "Small") * 2
    if w - pad < size then return end

    Theme:DrawLabel(
        self.addText, 
        "Small", 
        pad, h - pad, 
        "textDim",
        TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    Theme:DrawLabel(
        self.removeText, 
        "Small", 
        w - pad, h - pad, 
        "textDim",
        TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

vgui.Register("ZUI_LoadoutItemCard", CARD, "DButton")