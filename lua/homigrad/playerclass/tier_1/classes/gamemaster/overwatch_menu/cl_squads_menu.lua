---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type PLAYER_CLASS
local OVERWATCH = registry:GetPlayerClass("overwatch")
local DERMA = hg.derma

local SquadSelector = {}
local COL = {
    bg     = Color(8, 14, 16, 240),
    panel  = Color(0, 0, 0, 140),
    text   = Color(0, 220, 220),
    dim    = Color(0, 220, 220, 120),
    edge   = Color(0, 220, 220, 110),
    hover  = Color(0, 220, 220, 30),
    check  = Color(0, 220, 220, 255),
}

surface.CreateFont("SquadSelectorFont", { font = "Roboto Light", extended = true, size = 20, weight = 500, antialias = true })
surface.CreateFont("SquadSelectorTitle", { font = "Roboto Light", extended = true, size = 26, weight = 600, antialias = true })

local function StyleButton(btn)
    btn:SetFont("SquadSelectorFont")
    btn:SetTextColor(COL.text)
    btn.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and COL.hover or COL.panel)
        surface.SetDrawColor(COL.edge)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
end

local function CreateRow(parent, title, subtitle, onToggle)
    local row = vgui.Create("DButton", parent)
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 4)
    row:SetTall(36)
    row.Checked = false
    row.Locked = false

    function row:SetChecked(state, silent)
        self.Checked = state
        if not silent and onToggle then onToggle(self, state) end
    end

    function row:DoClick()
        if self.Locked then return end
        self:SetChecked(not self.Checked)
    end

    function row:Paint(w, h)
        draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and not self.Locked and COL.hover or COL.panel)
        surface.SetDrawColor(COL.edge)
        surface.DrawOutlinedRect(0, 0, w, h, 1)

        -- checkbox
        local s = 16
        surface.SetDrawColor(self.Locked and COL.dim or COL.text)
        surface.DrawOutlinedRect(10, (h - s) / 2, s, s, 1)
        if self.Checked then
            surface.SetDrawColor(self.Locked and COL.dim or COL.check)
            surface.DrawRect(13, (h - s) / 2 + 3, s - 6, s - 6)
        end

        local col = self.Locked and COL.dim or COL.text
        draw.SimpleText(title, "SquadSelectorFont", 38, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if subtitle then
            draw.SimpleText(subtitle, "SquadSelectorFont", w - 10, h / 2, COL.dim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    return row
end

---@param squads table<string, Squad>
---@param func function
local function DrawMenu(self, squads, func)
    if IsValid(SquadSelector.Frame) then SquadSelector.Frame:Remove() end

    local callSigns = table.GetKeys(squads)
    table.sort(callSigns)

    local frame = vgui.Create("DFrame")
    SquadSelector.Frame = frame
    frame:SetSize(math.max(ScrW() * 0.22, 360), math.max(ScrH() * 0.5, 380))
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:SetDraggable(true)
    frame:MakePopup()
    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, COL.bg)
        surface.SetDrawColor(COL.edge)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("SELECT SQUADS", "SquadSelectorTitle", 14, 20, COL.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local close = vgui.Create("DButton", frame)
    close:SetText("X")
    close:SetSize(30, 30)
    close:SetPos(frame:GetWide() - 38, 6)
    StyleButton(close)
    close.DoClick = function() frame:Remove() end

    local body = vgui.Create("DPanel", frame)
    body:Dock(FILL)
    body:DockMargin(10, 44, 10, 10)
    body.Paint = nil

    -- Bottom bar
    local bottom = vgui.Create("DPanel", body)
    bottom:Dock(BOTTOM)
    bottom:SetTall(40)
    bottom:DockMargin(0, 8, 0, 0)
    bottom.Paint = nil

    local broadcast = vgui.Create("DButton", bottom)
    broadcast:SetText("BROADCAST")
    broadcast:Dock(FILL)
    StyleButton(broadcast)

    local counter = vgui.Create("DLabel", bottom)
    counter:SetFont("SquadSelectorFont")
    counter:SetTextColor(COL.dim)
    counter:SetWide(120)
    counter:Dock(LEFT)

    -- List
    local scroll = vgui.Create("DScrollPanel", body)
    scroll:Dock(FILL)
    local vbar = scroll:GetVBar()
    vbar:SetWide(6)
    vbar.Paint = function(_, w, h) draw.RoundedBox(0, 0, 0, w, h, COL.panel) end
    vbar.btnUp.Paint, vbar.btnDown.Paint = function() end, function() end
    vbar.btnGrip.Paint = function(_, w, h) draw.RoundedBox(0, 0, 0, w, h, COL.text) end

    local canvas = scroll:GetCanvas()
    local rows = {}   -- [callSign] = row

    local function Refresh()
        local n = 0
        for _, row in pairs(rows) do if row.Checked then n = n + 1 end end
        counter:SetText(n .. " / " .. #callSigns .. " SELECTED")
    end

    local allRow
    allRow = CreateRow(canvas, "ALL ACTIVE SQUADS", #callSigns .. " SQUADS", function(self, state)
        -- selecting "all" checks and locks every squad row
        for _, row in pairs(rows) do
            row.Checked = state
            row.Locked = state
        end
        Refresh()
    end)

    if #callSigns == 0 then
        local lbl = vgui.Create("DLabel", canvas)
        lbl:SetFont("SquadSelectorFont")
        lbl:SetTextColor(COL.dim)
        lbl:SetText("No active squads.")
        lbl:Dock(TOP)
        lbl:DockMargin(4, 10, 0, 0)
        lbl:SizeToContents()
    end

    for _, callSign in ipairs(callSigns) do
        local squad = squads[callSign]
        local count = squad and squad.members and #squad.members or 0
        local row = CreateRow(canvas, callSign, count .. " MEMBERS", Refresh)
        rows[callSign] = row
    end
    Refresh()

    broadcast.DoClick = function()
        local selected = {}

        for _, callSign in ipairs(callSigns) do
            if allRow.Checked or rows[callSign].Checked then
                selected[#selected + 1] = callSign
            end
        end

        if #selected == 0 then
            surface.PlaySound("buttons/button10.wav")
            return
        end

        frame:Remove()
        func(selected)
    end
end

OVERWATCH.DrawSquadMenu = DrawMenu