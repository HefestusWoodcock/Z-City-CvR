local function S(n) return math.floor(n * ScrH() / 1080) end

local function MakeFonts()
    surface.CreateFont("Tickets_Num",  { font = "Roboto", size = S(44), weight = 800, extended = true })
    surface.CreateFont("Tickets_Name", { font = "Roboto", size = S(13), weight = 700, extended = true })
end
MakeFonts()
hook.Add("OnScreenSizeChanged", "Tickets_Fonts", MakeFonts)

local SIDES = {
    { name = "COMBINE",    classes = { "combine" }, color = Color(0, 220, 220) },
    { name = "RESISTANCE", classes = { "rebel" },    color = Color(255, 150, 0) },
}

local function GetTicketData()
    if not GetGlobalBool("zbox_tickets_active", false) then return end

    local base = GetGlobalInt("zbox_tickets_base", 100)
    local out = {}
    for i, side in ipairs(SIDES) do
        local count = 0
        for _, classId in ipairs(side.classes) do
            count = count + GetGlobalInt("zbox_tickets_" .. classId, 0)
        end
        out[i] = { name = side.name, count = count, max = base * #side.classes, color = side.color }
    end
    return out
end

local showing = false
hook.Add("ScoreboardShow", "Tickets_Show", function() showing = true end)
hook.Add("ScoreboardHide", "Tickets_Hide", function() showing = false end)

local COL_BG    = Color(8, 11, 16, 210)
local COL_TRACK = Color(255, 255, 255, 30)
local COL_TEXT  = Color(235, 240, 245)
local COL_LOW   = Color(255, 70, 60)
local LOW_FRAC  = 0.2
local FLASH_FOR = 0.4

local state, alpha = {}, 0
hook.Add("DrawOverlay", "Tickets_Draw", function()
    alpha = math.Approach(alpha, showing and 1 or 0, FrameTime() * 6)
    if alpha <= 0 then return end

    local data = GetTicketData()
    if not data or #data < 2 then return end

    local now = CurTime()
    local cx, y = ScrW() / 2, S(12)
    local numOff, barStart, barW = S(70), S(115), S(220)
    local barH = S(6)
    local halfW = barStart + barW + S(12)

    surface.SetAlphaMultiplier(alpha)

    draw.RoundedBox(S(6), cx - halfW, y - S(6), halfW * 2, S(58), COL_BG)

    for i = 1, 2 do
        local d = data[i]
        local st = state[i]
        if not st then
            st = { shown = d.count, last = d.count, dropAt = 0 }
            state[i] = st
        end

        if d.count < st.last then st.dropAt = now end
        st.last  = d.count
        st.shown = Lerp(math.min(1, FrameTime() * 6), st.shown, d.count)

        local frac = math.Clamp(st.shown / math.max(d.max, 1), 0, 1)
        local low  = frac <= LOW_FRAC
        local flashing = now - st.dropAt < FLASH_FOR

        local numCol = flashing and COL_TEXT or (low and COL_LOW or d.color)
        if low then numCol = ColorAlpha(numCol, 160 + 95 * math.abs(math.sin(now * 5))) end

        local side = (i == 1) and -1 or 1
        local nx = cx + side * numOff
        draw.SimpleText(tostring(math.Round(st.shown)), "Tickets_Num", nx, y + S(22),
            numCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        -- name above the bar, aligned to the inner edge
        local ix = cx + side * barStart
        draw.SimpleText(d.name, "Tickets_Name", ix, y + S(6), COL_TEXT,
            side == -1 and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        -- bar: track, then fill shrinking toward the outer edge
        local by = y + S(30)
        local trackX = side == -1 and (ix - barW) or ix
        draw.RoundedBox(S(2), trackX, by, barW, barH, COL_TRACK)

        local fw = math.floor(barW * frac)
        local fx = side == -1 and (ix - fw) or ix
        draw.RoundedBox(S(2), fx, by, fw, barH, low and COL_LOW or d.color)
    end

    surface.SetAlphaMultiplier(1)
end)