ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutWeaponPanel : DPanel
---@field rows ZUI_LoadoutOptionRow[]
---@field plan { heading: string, row: ZUI_LoadoutOptionRow } | { }
local PANEL = { }
local Theme = LoadoutMenu.Theme

function PANEL:Init()
    self.rows = { }
    self.plan = { }
    self.desiredH = nil

    self.Paint = nil

    hook.Add("LoadoutThemeChange", self, function()
        self.desiredH = nil
        self:InvalidateLayout(true)
    end)
end

---@param self ZUI_LoadoutWeaponPanel
local function Section(self, title, entries, GetTarget) 
    if not entries or table.IsEmpty(entries) then return end
    local rows = self.rows
    local plan = self.plan

    plan[#plan + 1] = { heading = title }

    for id, data in pairs(entries) do 
        local row = vgui.Create("ZUI_LoadoutOptionRow", self)
        row:SetItem(id, data)
        row.GetTarget = GetTarget
        row.OnAdjust = function(target, delta) self.OnAdjust(target, delta) end

        rows[#rows + 1] = row
        plan[#self.plan + 1] = { row = row }
    end
end

function PANEL:SetWeaponData(data)
    for _, row in ipairs(self.rows) do row:Remove() end
    self.rows = { }
    self.plan = { }
    self.desiredH = nil

    Section(self, "Ammo", data.ammoTypes, function(self)
        return { id = self.id, kind = "ammo" }
    end)

    local attachments = data.attachments or { }
    for attSlot, entries in pairs(attachments) do
        local title = string.NiceName(attSlot)
        Section(self, title, entries, function(self) 
            return { id = self.id, kind = "attachment", attSlot = attSlot }
        end)
    end
end

function PANEL.OnAdjust(target, delta) end

---@param model ZUI.LoadoutMenu.Model
---@param target ResolveTarget
function PANEL:Refresh(model, target)
    for _, row in ipairs(self.rows) do 
        row:Refresh(model, target) 
    end
end

local function Measure(self)
    local pad, gap = Theme:Space("sm"), Theme:Space("xs")
    -- local headH, rowH = Theme:SizeHeight("panel"), Theme:SizeHeight("row")
    local headH, rowH = Theme.Scale(30), Theme.Scale(40)
    return pad, gap, headH, rowH
end

function PANEL:GetDesiredHeight()
    if self.desiredH then return self.desiredH end
    if #self.plan == 0 then self.desiredH = 0; return 0 end

    local pad, gap, headH, rowH = Measure(self)
    local y = pad
    for _, entry in ipairs(self.plan) do
        y = y + (entry.heading and headH or rowH) + gap
    end

    self.desiredH = y - gap + pad
    return self.desiredH
end

function PANEL:PerformLayout(w, h)
    local pad, gap, headH, rowH = Measure(self)
    local y = pad

    for _, entry in ipairs(self.plan) do
        if entry.heading then
            entry.y = y
            y = y + headH + gap
        else
            entry.row:SetPos(pad, y)
            entry.row:SetSize(w - pad * 2, rowH)
            y = y + rowH + gap
        end
    end
end

function PANEL:PaintOver(w, h)
    local pad, _, headH = Measure(self)

    for _, entry in ipairs(self.plan) do
        if entry.heading then
            Theme:DrawLabel(entry.heading, "Small", pad, entry.y + headH / 2,
                "textDim", TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

vgui.Register("ZUI_LoadoutWeaponPanel", PANEL, "DPanel")