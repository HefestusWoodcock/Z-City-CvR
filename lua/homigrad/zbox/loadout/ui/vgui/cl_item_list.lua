ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutItemList : DScrollPanel
---@field category string
---@field cards table<string, ZUI_LoadoutItemCard>
---@field order ZUI_LoadoutItemCard[]
local LIST = { }
local Theme = LoadoutMenu.Theme

function LIST:Init()
    self.category = nil
    self.cards = { }
    self.order = { }

    self.layout = vgui.Create("DIconLayout", self)
    self.layout:Dock(TOP)
    self.layout:SetLayoutDir(TOP)
    self.layout:SetSpaceX(0)
    self.layout:SetSpaceY(0)

    self:StyleScrollBar()

    hook.Add("LoadoutThemeChange", self, function()
        self:InvalidateLayout(true)
    end)
end

function LIST:SetCategory(category)
    self.category = category

    self.cards = { }
    self.order = { }
    self.layout:Clear()

    self:InvalidateLayout(true)
end

function LIST:SetItems(items)
    self.layout:Clear()

    local items = items[self.category]
    local cards, order = { }, { } 
    for id, itemData in pairs(items) do 
        local card = self.layout:Add("ZUI_LoadoutItemCard")
        card:SetItem(id, itemData)

        card.OnItemLeftPress = function(target, delta)
            target.category = self.category
            self.OnItemLeftPress(target, delta)
        end
        card.OnItemRightPress = function(target, delta) 
            target.category = self.category
            self.OnItemRightPress(target, delta)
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

function LIST:PerformLayout(width, height)
    local gap = Theme:Space("sm")
    local _, cardH = Theme:Size("card")
    local cardW = width - Theme:SizeWidth("scrollbar") - gap

    for _, card in ipairs(self.order) do 
        card:SetSize(cardW, cardH)
    end

    self.layout:SetSpaceX(gap)
    self.layout:SetSpaceY(gap)
    self.layout:InvalidateLayout(true)
    self:GetCanvas():SizeToChildren(false, true)

    self.BaseClass.PerformLayout(self, width, height)
end

---@param model ZUI.LoadoutMenu.Model
function LIST:Refresh(model)
    local selection = model:GetSelection()
    selection = selection[self.category] or { }

    for id, card in pairs(self.cards) do
        if selection.id == id then 
            card:SetSelected(true)
            --card:SetCount(count)
        else 
            card:SetSelected(false)
            --card:SetCount(count)
        end
    end
end

function LIST.OnItemLeftPress(target) end
function LIST.OnItemRightPress(target) end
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