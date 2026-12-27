ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutArmorList : ZUI_LoadoutItemList
---@field order { heading: string, card: ZUI_LoadoutItemCard }[] | { }
local ALIST = { }
local Theme = LoadoutMenu.Theme

local BaseClass = baseclass.Get("DScrollPanel")
local PLACEMENTS = { 
    { title = "Head", placement = "head"}, 
    { title = "Body", placement = "torso"} 
}

local function Measure(self)
    local gapH, gap = Theme:Space("xs"), Theme:Space("sm")
    -- local headH, rowH = Theme:SizeHeight("panel"), Theme:SizeHeight("row")
    local headH, rowH = Theme.Scale(30), Theme:SizeHeight("card")
    return gapH, gap, headH, rowH
end

function ALIST:Init()
    self:GetCanvas().PaintOver = function(_, w, h)
        local _, _, headH = Measure(self)

        for _, entry in ipairs(self.order) do
            if entry.heading then
                local x = entry.x
                local y = entry.y + headH * 0.5

                Theme:DrawLabel(entry.heading, "Title", x, y, "text", 
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end
end

---@param self ZUI_LoadoutArmorList
local function Section(self, title, placement, entries) 
    if not entries or table.IsEmpty(entries) then return end
    local cards = self.cards
    local order = self.order

    order[#order + 1] = { heading = title }

    for id, data in pairs(entries) do 
        local card = vgui.Create("ZUI_LoadoutItemCard", self)
        card:SetItem(id, data)
        card.GetTarget = function(self) 
            return { id = self.id, kind = "armor", placement = placement} 
        end
        card.OnAdjust = function(target, delta) 
            target.category = self.category
            self.OnAdjust(target, delta) 
        end
        card.OnItemHovered = function(target)
            target.category = self.category
            self.OnItemHovered(target)
        end

        cards[id] = card
        order[#order + 1] = { card = card }
    end
end

function ALIST:ClearItems()
    if #self.order == 0 then return end
    for _, entry in ipairs(self.order) do 
        local card = entry.card
        if not card then continue end
        card:Remove()
    end 
end

function ALIST:SetItems(items)
    self:ClearItems()
    self.cards, self.order = { }, { }

    for _, PLACEMENT in ipairs(PLACEMENTS) do 
        local title = PLACEMENT.title
        local placement = PLACEMENT.placement
        local entries = items and items[placement] or { }

        Section(self, title, placement, entries)
    end

    self:InvalidateLayout(true)
end

function ALIST:PerformLayout()
    local width = self:GetWide()
    local height = self:GetTall()

    local gapH, gap, headH, cardH = Measure(self)
    local cardW = width - Theme:SizeWidth("scrollbar") - gap

    local y = 0
    for _, entry in ipairs(self.order) do 
        if entry.heading then 
            entry.x = width * 0.5
            entry.y = y
            y = y + headH + gapH
        else 
            local card = entry.card ---@type ZUI_LoadoutItemCard
            local h = card.GetDesiredHeight and card:GetDesiredHeight() or cardH
            card:SetPos(0, y)
            card:SetSize(cardW, h)
            y = y + h + gap
        end
    end

    BaseClass.PerformLayout(self, width, height)
end

vgui.Register("ZUI_LoadoutArmorList", ALIST, "ZUI_LoadoutItemList")