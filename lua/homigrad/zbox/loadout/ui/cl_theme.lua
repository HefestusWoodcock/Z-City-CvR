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
---@field sizes table<string, { w: number?, h: number? }>
---@field spacing table<string, number>
---@field radius number
---@field colors table<string, Color>
---@field fontDefs table<string, FontData>

---@type table<string, ZUI.LoadoutMenu.Theme.Palette>
local palettes = {
    default = {
        sizes = {
            -- Frame
            frame = { w = 1100, h = 700 },
            
            -- Frame Regions
            header = { h = 64 },
            footer = { h = 64 },
            sidebar = { w = 380 },
            confirm = { w = 200 },

            --- Category Sheet
            tab = { h = 32 },

            -- List and Cards
            card = { w = 150, h = 110 },
            scrollbar = { w = 8 },
            settingRow = { h = 44 },
            settingHeading = { h = 30 },

            -- Appearance
            combo = { w = 220, h = 30 },
            wang = { w = 96, h = 30},
            check = { w = 24, h = 24 },

            -- Points
            bar = { h = 6 },

            -- Strokes
            border = { w = 1 },
            outline = { w = 2 }
        },
        spacing = {
            xs = 4,
            sm = 8,
            md = 16,
            lg = 32,
            xl = 48,
        },
        radius = 0,
        colors = {
            -- surfaces: one hue (215), lighter = closer to the viewer
            bg            = Color(13, 17, 23),     -- hsl(215, 28%,  7%)
            bgFrame       = Color(13, 17, 23, 240),
            panelDisabled = Color(17, 22, 28),     -- hsl(215, 24%,  9%)
            panel         = Color(23, 29, 38),     -- hsl(215, 24%, 12%)
            panelHover    = Color(34, 42, 53),     -- hsl(215, 22%, 17%)
            panelActive   = Color(28, 59, 74),     -- hsl(200, 45%, 20%)  selected, tinted by the accent
            border        = Color(50, 59, 72),     -- hsl(215, 18%, 24%)

            -- text: three levels
            text          = Color(236, 239, 244),  -- hsl(215, 25%, 94%)
            textDim       = Color(156, 166, 180),  -- hsl(215, 14%, 66%)
            textFaint     = Color(101, 112, 129),  -- hsl(215, 12%, 45%)

            -- accent: a bright shade and a darker shade
            accent        = Color(43, 189, 238),   -- hsl(195, 85%, 55%)
            accentDim     = Color(37, 130, 177),   -- hsl(200, 65%, 42%)

            -- semantic
            danger        = Color(236, 86, 81),    -- hsl(2, 80%, 62%)
            ok            = Color(81, 205, 139),   -- hsl(148, 55%, 56%)

            -- effects
            shadow        = Color(3, 6, 10, 170),
            ambient       = Color(60, 70, 86),
            light         = Color(205, 220, 240),
        },
        fontDefs = {
            Title = {
                font = "Arial",
                size = 24,
                weight = 700,
                antialias = true
            },
            Body = {
                font = "Arial",
                size = 16,
                weight = 600,
                antialias = true
            },
            Small = {
                font = "Arial",
                size = 14,
                weight = 500,
                antialias = true
            }
        }
    }
}

local ELLIPSIS = "..."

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

    local w = size.w and self.Scale(size.w)
    local h = size.h and self.Scale(size.h)

    return w, h
end

function Theme:SizeWidth(key)
    return select(1, self:Size(key))
end

function Theme:SizeHeight(key)
    return select(2, self:Size(key))
end

function Theme:Stroke(key)
    local t = self:Size(key)

    return math.max(1, t)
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

function Theme:ButtonColor(disabled, selected, hovered) 
    local active = self:GetActivePalette()
    local colors = active.colors
    local color = colors.panel

    if disabled then 
        return colors.panelDisabled or color
    elseif selected then 
        return colors.panelActive or color
    elseif hovered then 
        return colors.panelHover or color
    end

    return color
end

function Theme:ButtonTextColor(selected, disabled)
    local active = self:GetActivePalette()
    local colors = active.colors
    local color = colors.text

    if disabled then 
        return colors.textDim or color
    elseif selected then 
        return colors.textActive or color
    end

    return color
end

function Theme:DrawButton(w, h, disabled, selected, hovered)
    local color = self:ButtonColor(disabled, selected, hovered)

    self:DrawBox(w, h, color)

    if selected then 
        local accent = self:Color("accent")
        self:DrawBorder(w, h, 2, accent)
    elseif hovered and not disabled then 
        local border = self:Color("border")
        self:DrawBorder(w, h, 1, border)
    end
end

function Theme:TextSize(text, font)
    local fontName = self:Font(font)

    surface.SetFont(fontName)
    local w, h = surface.GetTextSize(text)

    return self.Scale(w), self.Scale(h)
end

local function Prefix(text, k, isUtf8) 
    if not isUtf8 then
        return string.sub(text, 1, k)
    end

    local nextStart = utf8.offset(text, k + 1) or (#text + 1)
    return string.sub(text, 1, nextStart - 1)
end

function Theme:FitText(text, font, maxWidth, withEllipsis)
    if not isstring(text) then return tostring(text or "") end
    if text == "" or maxWidth <= 0 then return "" end

    local fullWidth = self:TextSize(text, font)
    if fullWidth <= maxWidth then return text end

    local dotsWidth = withEllipsis and self:TextSize(ELLIPSIS, font) or 0
    if dotsWidth > maxWidth then return "" end

    local budget = maxWidth - dotsWidth

    local n = utf8.len(text)
    local isUtf8 = n ~= nil
    n = n or #text

    local lo, hi = 0, n
    while lo < hi do 
        local mid = math.ceil((lo + hi) / 2)
        local w = self:TextSize(Prefix(text, mid, isUtf8), font)

        if w <= budget then 
            lo = mid
        else 
            hi = mid - 1
        end
    end
    local cut = string.match(Prefix(text, lo, isUtf8), "^(.-)%s*$")

    return cut .. (withEllipsis and ELLIPSIS or "")
end

hook.Add("OnScreenSizeChanged", "LoadoutScreenChange", function()
    hook.Run("LoadoutThemeChange")
end)