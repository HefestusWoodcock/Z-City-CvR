ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutWeaponCard : ZUI_LoadoutItemCard
---@alias AmmoTypes table<number, { name: string, cost: number }>
---@alias AttachmentData table<string, { name: name, cost: number }>
---@alias Attachments table<string, AttachmentData>
---@field data { name: string, cost: number, ammoTypes: AmmoTypes, attachments: Attachments }
---@field config ZUI_LoadoutWeaponPanel
local WCARD = { }
local Theme = LoadoutMenu.Theme

local EXPAND_SPEED = 14

function WCARD:Init()
    self.expand = 0
    self.expanded = false
    self.hasState = false
    self.config = nil
end

function WCARD:SetItem(id, item)
    self.BaseClass.SetItem(self, id, item)
    self:EnsureConfig()
end

function WCARD:GetTarget()
    local target = { id = self.id, kind = "weapon" }

    return target
end

function WCARD:EnsureConfig()
    if IsValid(self.config) then return end

    self.config = vgui.Create("ZUI_LoadoutWeaponPanel", self)
    self.config:SetWeaponData(self.data)
    self.config.OnAdjust = function(target, delta) 
        self:OnConfigAdjust(target, delta) 
    end
end

function WCARD:Refresh(model, target)
    self.BaseClass.Refresh(self, model, target)

    local selected = self.selected
    if self.hasState and selected == self.expanded then return end

    if selected then self:EnsureConfig() end
    self.expanded = selected
    if not self.hasState then self.expand = selected and 1 or 0 end
    self.hasState = true

    self:InvalidateLayout()
end

---@param model ZUI.LoadoutMenu.Model
---@param target ResolveTarget
function WCARD:RefreshRows(model, target)
    if self.expanded and IsValid(self.config) then 
        self.config:Refresh(model, target)
    end
end

function WCARD:GetDesiredHeight()
    local sm = Theme:Space("sm")
    local headerH = Theme:SizeHeight("card")
    if self.expand <= 0 or not IsValid(self.config) then return headerH end

    local content = self.config:GetDesiredHeight()
    if content <= 0 then return headerH end

    return headerH + math.Round((content + sm) * self.expand)
end

function WCARD:Think()
    local target = self.expanded and 1 or 0
    if self.expand == target then return end

    local nextValue = Lerp(FrameTime() * EXPAND_SPEED, self.expand, target)
    if math.abs(nextValue - target) < 0.003 then nextValue = target end
    self.expand = nextValue

    self:InvalidateLayout()
    self:OnHeightChanged()
end

function WCARD:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    if not IsValid(self.config) then return end

    local cardH = Theme:SizeHeight("card")
    local pad = Theme:Space("sm")
    self.config:SetPos(pad, cardH)
    self.config:SetSize(w - pad * 2, self.config:GetDesiredHeight())
    self.config:SetVisible(self.expand > 0.01)
end

local function InHeader(self)
    local _, y = self:CursorPos()
    return y <= Theme:SizeHeight("card")
end

function WCARD:IsHeaderHovered() 
    return self:IsHovered() and InHeader(self) 
end

function WCARD:DoClick() 
    if self:IsHeaderHovered() then self.BaseClass.DoClick(self) end 
end

function WCARD:DoRightClick()
    if self:IsHeaderHovered() then self.BaseClass.DoRightClick(self) end 
end

function WCARD:OnConfigAdjust(target, delta) 
    self.OnAdjust(target, delta)
end
function WCARD:OnHeightChanged() end

function WCARD:Paint(w, h)
    local headerH = Theme:SizeHeight("card")
    self.BaseClass.Paint(self, w, headerH)

    if h > headerH then
        surface.SetDrawColor(Theme:Color("bg"))
        surface.DrawRect(0, headerH, w, h - headerH)
    end
end

vgui.Register("ZUI_LoadoutWeaponCard", WCARD, "ZUI_LoadoutItemCard")