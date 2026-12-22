ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI.LoadoutMenu.Theme
---@field activeId string
---@field active ZUI.LoadoutMenu.Theme.Palette
local Theme = { }
LoadoutMenu.Theme = Theme

Theme.activeId = nil
Theme.active = nil

---@class ZUI.LoadoutMenu.Theme.Palette
---@field sizes table<string, { w: number, h: number }>
---@field spacing table<string, number>
---@field radius number
---@field colors table<string, Color>
---@field fontDefs table<string, FontData>

---@type table<string, ZUI.LoadoutMenu.Theme.Palette>
local palettes = {
    default = {
        sizes = { 
            test = { w = 100, h = 200 },
            test_screen = { w = ScrW() / 2, h = ScrH() / 2 }
        },
        spacing = {
            test = 8
        },
        radius = 0,
        colors = {
            test = Color(100, 100, 100, 100)
        },
        fontDefs = {
            test = {
                font = "Arial",
                size = 14,
                weight = 500,
                antialias = true
            },
        }
    }
}

---@param id string
---@param overrides ZUI.LoadoutMenu.Theme.Palette
---@param baseId? string
function Theme.RegisterPalette(id, overrides, baseId)
    local base = palettes[baseId or "default"]
    local palette = table.Copy(base)

    for key, override in pairs(overrides) do 
        palette[key] = override
    end

    palettes[id] = palette

    self:BuildFonts()
end

function Theme.GetPalette(paletteId)
    local palette = palettes[paletteId]
    if not palette then return end

    return palette, paletteId
end

function Theme:SetActivePalette(paletteId)
    if paletteId == self.activeId then return end

    local palette = palettes[paletteId]
    if not palette then return end

    self.activeId = paletteId
    self.active = palette
end

function Theme:ResetActivePalette() 
    self:SetActivePalette("default")
end

Theme:SetActivePalette("default")

function Theme:GetActivePalette()
    local palette = self.active
    local paletteId = self.activeId

    return palette, paletteId
end

local classMap = { 

}
function Theme:SetPaletteForClass(classId)
    local paletteId = classMap[classId] or "default"

    self:SetActivePalette(paletteId)
end

function Theme.Scale(n)
    return math.Round(n * ScrH() / 1080)
end

function Theme:Size(key) 
    local palette = self:GetActivePalette()
    local sizes = palette.sizes
    local size = sizes[key]
    if not size then return end

    return self.Scale(size.w), self.Scale(size.h)
end

function Theme:SizeWidth(key)
    return select(1, self:Size(key))
end

function Theme:SizeHeight(key)
    return select(2, self:Size(key))
end

function Theme:Space(key)
    local palette = self:GetActivePalette()
    local spacing = palette.spacing
    local space = spacing[key]
    if not space then return end

    return self.Scale(space)
end

function Theme:Radius() 
    local palette = self:GetActivePalette()
    local radius = palette.radius

    return self.Scale(radius)
end

function Theme:Color(key)
    local palette = self:GetActivePalette()
    local colors = palette.colors
    local color = colors[key]
    if not color then return end

    return color
end

function Theme:BuildFonts()
    local palette, paletteId = self:GetActivePalette()
    local fonts = palette.fontDefs

    for name, def in pairs(fonts) do 
        local fontName = name .. "_" .. paletteId

        surface.CreateFont(fontName, {
            font = def.font,
            size = self.Scale(def.size),
            weight = def.weight,
            antialias = def.antialias
        })
    end
end

Theme:BuildFonts()

function Theme:Font(key)
    local palette, paletteId = self:GetActivePalette()
    local fontDefs = palette.fontDefs
    local fontDef = fontDefs[key]
    if not fontDef then return end

    local fontName = key .. "_" .. paletteId
    return fontName
end

---@param key Color|string
function Theme:DrawBox(w, h, key)
    local color = IsColor(key) and key or self:Color(key)
    local r = self:Radius()

    if r == 0 then
        surface.SetDrawColor(color)
        surface.DrawRect(0, 0, w, h)
    else 
        draw.RoundedBox(r, 0, 0, w, h, color)
    end
end

---@param t? number
---@param bKey Color|string
---@param fKey? Color|string
function Theme:DrawBorder(w, h, t, bKey, fKey)
    local bCol = IsColor(bKey) and bKey or self:Color(bKey)
    local fCol = IsColor(fKey) and fKey or self:Color(fKey)
    local t = self.Scale(t or 1)
    local r = self:Radius()

    if r == 0 then 
        surface.SetDrawColor(bCol)
        surface.DrawOutlinedRect(0, 0, w, h, t)
    else 
        if fCol and t > 0 then 
            draw.RoundedBox(r, 0, 0, w, h, bCol)
            r = math.max(r - t, 0)
            draw.RoundedBox(r, t, t, w - 2 * t, h - 2 * t, fCol)
        else 
            draw.RoundedBox(r, 0, 0, w, h, bCol)
        end
    end
end

---@param colorKey Color|string
---@param xAlign? TEXT_ALIGN
---@param yAlign? TEXT_ALIGN
function Theme:DrawLabel(text, fontKey, x, y, colorKey, xAlign, yAlign)
    local font = Theme:Font(fontKey)
    local color = IsColor(colorKey) and colorKey or self:Color(colorKey)
    xAlign = xAlign or TEXT_ALIGN_LEFT
    yAlign = yAlign or TEXT_ALIGN_TOP

    local w, h = draw.SimpleText(text, font, x, y, color, xAlign, yAlign)

    return w, h
end