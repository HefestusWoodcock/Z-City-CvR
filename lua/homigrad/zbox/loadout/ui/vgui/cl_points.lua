ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutPoints : DPanel
---@field total number
---@field limit number
---@field text string
---@field remaining string
---@field flashText string
local POINTS = { }
local Theme = LoadoutMenu.Theme

local FLASH_TIME = 1.2
local BAR_SPEED = 10

function POINTS:Init()
    self.total = 0
    self.limit = 0

    self.text = ""
    self.remaining = ""

    self.flashText = nil
    self.flashAt = 0

    self.target = 0
    self.shown = 0
    self.hasValue = false
    self.scratch = Color(255, 255, 255, 255)
    self.barRect = { x = 0, y = 0, w = 0, h = 0 }

    hook.Add("LoadoutThemeChange", self, function()
        self:InvalidateLayout(true)
    end)
end

function POINTS:SetPoints(total, limit)
    if total == self.total and limit == self.limit and self.hasValue then return end

    self.total = total
    self.limit = limit
    self.text = total .. " / " .. limit
    self.remaining = ( limit - total ) .. " left"

    self.target = (limit > 0) and math.Clamp(total / limit, 0, 1) or 0
    if not self.hasValue then 
        self.shown = self.target
        self.hasValue = true
    end
end

function POINTS:Flash(text)
    self.flashText = text
    self.flashAt = SysTime()
end

function POINTS:PerformLayout(width, height)
    local pad = Theme:Space("sm")
    local barH = select(2, Theme:Size("bar"))

    self.barRect.x = pad
    self.barRect.w = width - pad * 2
    self.barRect.h = barH
    self.barRect.y = height - pad - barH
end

function POINTS:Paint(w, h)
    local pad = Theme:Space("sm")
    local full = self.total >= self.limit and self.limit > 0
    local t = (SysTime() - self.flashAt) / FLASH_TIME

    local bCol = Theme:Color("accentDim")

    local alpha = 255 * (1 - t)
    local scratch = ColorAlpha(Theme:Color("danger"), alpha)
    bCol = self.flashText and scratch or bCol

    local numCol = full and Theme:Color("accent") or Theme:Color("text")
    local remainCol = Theme:Color("textDim")

    Theme:DrawBox(w, h, "panel")
    local th = Theme:Stroke("outline")
    Theme:DrawBorder(w, h, th, bCol)

    if self.flashText then         
        if not t or t >= 1 then 
            self.flashText = nil
        else 
            local color = Theme:Color("danger")
            local alpha = 255 * (1 - t)
            local scratch = ColorAlpha(color, alpha)
            Theme:DrawLabel(
                self.flashText, 
                "Title", 
                w / 2, h / 2, 
                scratch, 
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            return
        end
    end

    Theme:DrawLabel(
        self.text,
        "Title", 
        pad, pad, 
        numCol)
    Theme:DrawLabel(
        self.remaining, 
        "Body", 
        w - pad, pad, 
        remainCol, 
        TEXT_ALIGN_RIGHT)

    self.shown = Lerp(FrameTime() * BAR_SPEED, self.shown, self.target)
    local r = self.barRect
    surface.SetDrawColor(Theme:Color("panelHover"))
    surface.DrawRect(r.x, r.y, r.w, r.h)
    surface.SetDrawColor(full and Theme:Color("accent") or Theme:Color("accentDim"))
    surface.DrawRect(r.x, r.y, r.w * self.shown, r.h)

end

vgui.Register("ZUI_LoadoutPoints", POINTS, "DPanel")