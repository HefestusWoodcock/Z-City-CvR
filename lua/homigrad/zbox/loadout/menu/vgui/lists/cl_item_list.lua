ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutItemList : DScrollPanel
---@field category string
---@field cards table<string, ZUI_LoadoutItemCard>
---@field order ZUI_LoadoutItemCard[]
local LIST = { }
local Theme = LoadoutMenu.Theme

local CARD_TYPES = {
    primary = "ZUI_LoadoutWeaponCard",
    secondary = "ZUI_LoadoutWeaponCard",
    utility = "ZUI_LoadoutItemCard",
    items = "ZUI_LoadoutItemCard"
}

function LIST:Init()
    self.category = nil
    self.cards = { }
    self.order = { }

    self:StyleScrollBar()

    hook.Add("LoadoutThemeChange", self, function()
        self:InvalidateLayout(true)
    end)
end

function LIST:SetCategory(category)
    self.category = category

    self.cards = { }
    self.order = { }

    self:Clear()

    self:InvalidateLayout(true)
end

function LIST:ClearItems()
    if #self.order == 0 then return end
    for _, card in ipairs(self.order) do 
        card:Remove()
    end
end

function LIST:SetItems(items)
    self:ClearItems()

    local cards, order = { }, { }
    local cardType = CARD_TYPES[self.category]
    for id, data in pairs(items or { }) do 
        ---@type ZUI_LoadoutItemCard
        local card = vgui.Create(cardType, self)
        card:SetItem(id, data)

        card.OnAdjust = function(target, delta)
            target.category = self.category
            self.OnAdjust(target, delta)
        end
        card.OnItemHovered = function(target)
            target.category = self.category 
            self.OnItemHovered(target)
        end

        cards[id] = card
        order[#order + 1] = card
    end

    self.cards = cards
    self.order = order

    self:InvalidateLayout(true)
end

function LIST:GetCategory()
    local category = self.category

    return category
end

---@param model ZUI.LoadoutMenu.Model
function LIST:Refresh(model)
    local target = { category = self.category } ---@type ResolveTarget

    for id, card in pairs(self.cards) do
        card:Refresh(model, target)
        if card.RefreshRows then card:RefreshRows(model, target) end
    end

    self:InvalidateLayout(true)
end

function LIST:PerformLayout()
    local width = self:GetWide()
    local height = self:GetTall()
    local gap = Theme:Space("sm")
    local cardH = Theme:SizeHeight("card")
    local cardW = width - Theme:SizeWidth("scrollbar") - gap

    local y = 0
    for _, card in ipairs(self.order) do 
        local h = card.GetDesiredHeight and card:GetDesiredHeight() or cardH
        card:SetPos(0, y)
        card:SetSize(cardW, h)
        y = y + h + gap
    end

    self.BaseClass.PerformLayout(self, width, height)
end

function LIST.OnAdjust(target, delta) end
function LIST.OnItemHovered(target) end

function LIST:Paint(width, height)
    if #self.order == 0 then 
        Theme:DrawLabel(
            "No items available.", 
            "Title", 
            width / 2, height / 2, 
            "textDim", 
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function LIST:StyleScrollBar()
    local bar = self:GetVBar()
    bar:SetWide(Theme:Size("scrollbar"))

    bar.Paint = function(_, w, h)
        Theme:DrawBox(w, h, "panel")
    end

    bar.btnGrip.Paint = function(_, w, h)
        Theme:DrawBox(w, h, "accentDim")
    end

    bar.btnUp.Paint = function() end
    bar.btnDown.Paint = function() end
end

vgui.Register("ZUI_LoadoutItemList", LIST, "DScrollPanel")