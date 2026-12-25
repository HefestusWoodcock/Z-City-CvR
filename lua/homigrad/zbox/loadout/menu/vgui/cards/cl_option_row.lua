ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutOptionRow : ZUI_LoadoutItemCard
local ROW = { }
local Theme = LoadoutMenu.Theme

function ROW:SetItem(id, data)
    self.BaseClass.SetItem(self, id, data)
    self:RefreshRight()
end

function ROW:SetCount(count, max)
    self.BaseClass.SetCount(self, count, max)

    self:RefreshRight()
end

function ROW:RefreshRight()
    local counted = self.max and self.max > 1 and self.count and self.count > 0
    self.costText = (counted and (self.count .. "/" .. self.max .. "  ") or "") .. "+" .. (self.cost or 0)
    self:InvalidateLayout()
end

function ROW:GetDesiredHeight() return Theme.Scale(40) end

function ROW:Paint(w, h)
    local hovered = self:IsHovered()
    local selected = self.selected
    local disabled = self.disabled

    Theme:DrawButton(w, h, disabled, selected, hovered)

    local pad = Theme:Space("sm")
    local color = Theme:ButtonTextColor(selected, disabled)
    Theme:DrawLabel(self.nameText, "Body", pad, h * 0.5, 
        color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    Theme:DrawLabel(self.costText, "Small", w - pad, h * 0.5, 
        color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    if self.max > 1 then 
        local text = string.format("Picked %d out of %d.", self.count, self.max)
        Theme:DrawLabel(text, "Small", w * 0.5, h * 0.5, 
            "textDim", TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("ZUI_LoadoutOptionRow", ROW, "ZUI_LoadoutItemCard")