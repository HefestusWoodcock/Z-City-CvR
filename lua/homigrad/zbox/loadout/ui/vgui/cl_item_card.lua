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

local ADD = "Left-Click to Add"
local REMOVE = "Right-Click to Remove"

function CARD:Init()
    self.itemId = nil
    self.itemData = nil

    self.cost = 0
    self.count = 0
    self.max = 0

    self.nameText = ""
    self.fitW = nil
    self.costText = ""
    self.fitCost = nil

    self.disabled = false
    self.selected = false
    self.reason = nil

    -- self.hoverFrac = 0
    self:SetText("")
    self:SetCursor("hand")
end

function CARD:SetItem(id, data)
    if id == self.itemId then return end

    self.cost = data.cost
    self.count = 0
    self.max = data.max or 1

    self.itemId = id
    self.itemData = data
    self.nameText = data.name
    self.fitW = nil
    self.costText = tostring(data.cost)
    self.fitCost = nil

    self:InvalidateLayout()
end

function CARD:SetSelected(selected)
    if selected == self.selected then return end

    self.selected = selected
end

function CARD:SetCount(count, max)
    if count == self.count then return end

    self.count = count or 0
    self.max = max or 1
end

function CARD:SetUnavailable(bool, reason)
    if bool == self.disabled and reason == self.reason then return end

    self.disabled = bool
    self.reason = reason
end

function CARD:GetTarget()
    local target = { id = self.itemId, kind = "item" }

    return target
end

---@param model ZUI.LoadoutMenu.Model
---@param target ResolveTarget
function CARD:Refresh(model, target)
    local target = table.Merge(target, self:GetTarget())

    local count, max = model:GetCount(target)
    if count and count > 0 then
        self:SetSelected(true)
    else 
        self:SetSelected(false)
    end
    self:SetCount(count, max)
end

function CARD:PerformLayout(w, h)
    if w == self.fitW and self.costText == self.fitCost then return end
    
    local pad = Theme:Space("sm")
    local costText = "Points: " .. self.cost or 0
    local costW = Theme:TextSize(costText, "Small")
    self.costText = costText
    self.nameText = Theme:FitText(self.nameText, "Body", w - pad * 3 - costW, true)

    self.fitW, self.fitCost = w, self.costText
end

function CARD:DoClick()
    if not self.itemId then return end

    local target = self:GetTarget()
    self.OnAdjust(target, 1)
end

function CARD:DoRightClick()
    if not self.itemId then return end

    local target = self:GetTarget()
    self.OnAdjust(target, -1)
end

function CARD:OnCursorEntered()
    if not self.itemId then return end

    local target = self:GetTarget()
    self.OnItemHovered(target)
end

function CARD.OnAdjust(target, delta) end
function CARD.OnItemHovered(target) end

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

    if self.max > 1 then
        local text = string.format("Picked %d out of %d.", self.count, self.max)
        Theme:DrawLabel(text, "Small", w * 0.5, h - pad, "textDim", TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    local size = Theme:TextSize(REMOVE, "Small") * 2
    if w - pad < size then return end
    Theme:DrawLabel(
        ADD, 
        "Small", 
        pad, h - pad, 
        "textDim",
        TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    Theme:DrawLabel(
        REMOVE, 
        "Small", 
        w - pad, h - pad, 
        "textDim",
        TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

vgui.Register("ZUI_LoadoutItemCard", CARD, "DButton")