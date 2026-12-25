ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutSettingRow : DPanel
local ROW = { }
local Theme = LoadoutMenu.Theme

function ROW:Init()
    self.label = ""
    self.labelText = ""
    self.fitW = nil
    self.control = nil
    self.sizeKey = nil
    self.locked = false
end

function ROW:SetLabel(text)
    if text == self.label then return end
    self.label = text
    self.fitW = nil
    self:InvalidateLayout()
end

function ROW:SetControl(panel, sizeKey)
    self.control = panel
    self.sizeKey = sizeKey
    self:InvalidateLayout()
end

function ROW:SetLocked(locked)
    if locked == self.locked then return end
    self.locked = locked

    if IsValid(self.control) then
        self.control:SetEnabled(not locked)
        self.control:SetMouseInputEnabled(not locked)
    end
end

function ROW:PerformLayout(w, h)
    local control = self.control
    if not IsValid(control) then return end

    local pad = Theme:Space("sm")
    local cw, ch = Theme:Size(self.sizeKey)
    control:SetSize(cw, ch)
    control:SetPos(w - cw - pad, (h - ch) * 0.5)

    local maxW = w - cw - pad * 3
    if maxW == self.fitW then return end
    
    self.fitW = maxW
    self.labelText = Theme:FitText(self.label, "Body", maxW)
end

function ROW:Paint(w, h)
    Theme:DrawBox(w, h, "panel")
    Theme:DrawLabel(self.labelText, "Body", Theme:Space("sm"), h * 0.5,
        self.locked and "textDim" or "text", TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("ZUI_LoadoutSettingRow", ROW, "DPanel")