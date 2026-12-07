---@type CLASS_HUD
local CLASS_HUD = hg.module:GetType("class_module"):GetRegistered("class_hud")

---@class CIVPRO_HUD : CLASS_HUD
local CIVPRO_HUD 
    = CLASS_HUD:New(
        "Civil Protection Hud", 
        "civpro_hud", 
        "This module draws the HUD seen by Civil Protection units.")

if CLIENT then

    local SCREEN_COL = Color(200, 200, 200, 255)
    local TEXT_COL = Color(0, 220, 220, 230)
    local DANGER_COL = Color(255, 70, 70, 240)
    local BG_COL = Color(0, 0, 0, 140)

    local UNIT_COL = Color(0, 220, 220)
    local LEAD_COL = Color(255, 230, 0)

    surface.CreateFont("CMBFontDefault",{
        font = "Roboto Light",
        extended = true,
        size = ScreenScale(24),
        weight = 500,
        scanlines = 3,
        antialias = true
    })

    surface.CreateFont("CMBFontSmall",{
        font = "Roboto Light",
        extended = true,
        size = ScreenScale(7.5),
        weight = 1500,
        scanlines = 3,
        antialias = true
    })

    surface.CreateFont("CMBFontSmallBG",{
        font = "Roboto Light",
        extended = true,
        size = ScreenScale(7.5),
        weight = 500,
        blursize = 1,
        scanlines = 3,
        antialias = true
    })

    surface.CreateFont("CMBFontDefaultBG",{
        font = "Roboto Light",
        extended = true,
        size = ScreenScale(24.5),
        weight = 1500,
        blursize = 1,
        scanlines = 3,
        antialias = true
    })

    ---@return string callSign
    ---@return Squad squad
    local function GetClientSquad()
        local class = LocalPlayer():GetPlayerClass()
        ---@type COMBINE_SQUADS
        local squadModule = class:GetModule("class_squads")
        if not squadModule then return false, nil end

        return squadModule:GetPlayerSquad(LocalPlayer())
    end

    local function DrawBGPanel(pos_x,pos_y,alpha)
        local size_w, size_h = ScrW() * 0.12, ScrH() * 0.075
        local pos_w, pos_h = ScrW() * pos_x, ScrH() * pos_y - size_h
        return {pos_w, pos_h}, {size_w, size_h}
    end

    local function ShortName(ply)
        local n = ply:GetNWString("PlayerName", "")
        return n ~= "" and n or ply:Nick()
    end

    local cmbMat = Material("sprites/mat_jack_helmoverlay_r")
    CIVPRO_HUD:AddScreenspaceEffect("CivProHelmet", function()
        surface.SetDrawColor(SCREEN_COL)
        
        surface.SetMaterial(cmbMat)
        surface.DrawTexturedRectRotated(
            (ScrW() / 2) - 5,
            (ScrH() / 2) - 5,
            ScrW() + 10,
            ScrH() + 450,
            180
        )
    end)
    
    CIVPRO_HUD:AddHUDElement("UnitInfo", function()
        local client = LocalPlayer()
        local name = client:GetNWString("PlayerName")
        local callSign = "AUTONOMOUS-UNIT"
        local text = name .. " | " .. string.upper(callSign)
        
        local pos, size = DrawBGPanel(0.5, 0.9)
        surface.SetFont("CMBFontDefault")

        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)

        draw.DrawText(text , "CMBFontSmall",
            pos[1] + 1,
            pos[2] + (size[2] / 2) + 1,
            BG_COL,
            TEXT_ALIGN_CENTER
        )
        draw.DrawText(text, "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            TEXT_COL,
            TEXT_ALIGN_CENTER
        )
    end)

    local function Layout()
        local sw, sh = ScrW(), ScrH()
        local pad = sh * 0.006
        return {
            x = sw * (1 - 0.855), y = sh * (1 - 0.727), w = sw * 0.14, h = sh * 0.185,
            rx = sw * (1 - 0.828), ry = sh * (1 - 0.727), rw = sw * 0.024, rh = sh * 0.185,
            pad = pad,
        }
    end

    local radioMat = Material("icon16/sound.png")
    local RADIO_COL  = Color(255, 220, 0)
    ---@param members Player[]
    ---@param leader Player
    local function DrawSquadHUD(members, leader)
        if not members or #members == 0 then return end
        local L = Layout()
        local edgeCol = TEXT_COL
        edgeCol = ColorAlpha(edgeCol, 90)

        -- Roster box
        draw.RoundedBox(0, L.x, L.y, L.w, L.h, BG_COL)
        surface.SetDrawColor(edgeCol)
        surface.DrawOutlinedRect(L.x, L.y, L.w, L.h, 1)

        -- Calculates the max rows.
        surface.SetFont("CMBFontSmall")
        local _, lineH = surface.GetTextSize("A")
        local rowH = lineH + L.pad
        local maxRows = math.floor((L.h - L.pad) / rowH)

        local row = 0
        for _, member in ipairs(members) do
            row = row + 1
            if row > maxRows then break end

            local col = TEXT_COL
            local col = member == leader and LEAD_COL or col
            local col = (low or not alive) and DANGER_COL or col
            local rowY = L.y + L.pad + rowH * (row - 1)
            local innerL = L.x + L.pad * 2

            local name = ShortName(member)
            draw.SimpleText(
                name, 
                "CMBFontSmall", 
                innerL, 
                rowY, 
                col, 
                TEXT_ALIGN_LEFT, 
                TEXT_ALIGN_TOP)
        
            if member:IsSpeaking() then 
                local pulse = 0.65 + 0.35 * math.abs(math.sin(CurTime() * 6))
                draw.RoundedBox(0, L.rx, L.ry, L.rw, L.rh, BG_COL)
                surface.SetDrawColor(edgeCol)
                surface.DrawOutlinedRect(L.rx, L.ry, L.rw, L.rh, 1)

                local icon = math.min(L.rw, L.rh) * 0.6
                surface.SetDrawColor(ColorAlpha(RADIO_COL, RADIO_COL.a * pulse))
                surface.SetMaterial(radioMat)
                surface.DrawTexturedRect(L.rx + (L.rw - icon) / 2, rowY, icon, icon)  
            end
        end
    end

    --[[
    CIVPRO_HUD:AddHUDElement("SquadInfo", function()
        local client = LocalPlayer()
        local squad = select(2, GetClientSquad())
        if not squad then return end

        local members = squad:GetMembers()
        local leader = squad:GetLeader()
        ---@type Player[]
        local others = {}
        for _, member in ipairs(members) do
            if not IsValid(member) or member == client then continue end
            
            others[#others + 1] = member
        end

        DrawSquadHUD(others, leader)
    end)]]

    local TOGGLE_KEY = KEY_N
    local COOLDOWN = 0.3
    local FADE_IN = 0.8
    local FADE_OUT = 0.4

    local LIGHT_BRIGHTNESS = 2
    local LIGHT_FOV = 70
    local LIGHT_FARZ = 1000

    local GRADE_DEFAULT = {
        ["$pp_colour_addr"] = 0,
        ["$pp_colour_addg"] = 0.07,
        ["$pp_colour_addb"] = 0.1,
        ["$pp_colour_brightness"] = 0.01,
        ["$pp_colour_contrast"] = 0.6,
        ["$pp_colour_colour"] = 0.08,
        ["$pp_colour_mulr"] = 0,
        ["$pp_colour_mulg"] = 0.1,
        ["$pp_colour_mulb"] = 0.2,
    }
    local GRADE_ALT = {
        ["$pp_colour_addr"] = 0.06,
        ["$pp_colour_addg"] = 0,
        ["$pp_colour_addb"] = 0,
        ["$pp_colour_brightness"] = 0.05,
        ["$pp_colour_contrast"] = 0.6,
        ["$pp_colour_colour"] = 0.08,
        ["$pp_colour_mulr"] = 0.2,
        ["$pp_colour_mulg"] = 0,
        ["$pp_colour_mulb"] = 0,
    }

    local NEUTRAL = {
        ["$pp_colour_addr"] = 0,
        ["$pp_colour_addg"] = 0,
        ["$pp_colour_addb"] = 0,
        ["$pp_colour_brightness"] = 0,
        ["$pp_colour_contrast"] = 1,
        ["$pp_colour_colour"] = 1,
        ["$pp_colour_mulr"] = 0,
        ["$pp_colour_mulg"] = 0,
        ["$pp_colour_mulb"] = 0,
    }

    local enabled    = false
    local blend      = 0          -- 0 = off, 1 = fully on
    local wasDown    = false
    local nextToggle = 0
    local scratch    = {}

    local light = nil

    if IsValid(_G.CivProNVG_Light) then _G.CivProNVG_Light:Remove() end

    local function RemoveLight()
        if IsValid(light) then light:Remove() end
        light = nil
        _G.CivProNVG_Light = nil
    end

    local function UpdateLight()
        if not IsValid(light) then
            light = ProjectedTexture()
            _G.CivProNVG_Light = light
            light:SetTexture("effects/flashlight001")
            light:SetEnableShadows(false)
            light:SetConstantAttenuation(0.02)
            light:SetNearZ(12)
            light:SetFarZ(LIGHT_FARZ)
            light:SetFOV(LIGHT_FOV)
        end

        local client = LocalPlayer()
        local pos, ang = client:EyePos(), client:EyeAngles()
        light:SetPos(pos)
        light:SetAngles(ang)
        light:SetBrightness(LIGHT_BRIGHTNESS * blend)
        light:Update()
    end

    hook.Add("PreRender", "CivProNVG_Update", function()
        local fade = enabled and FADE_IN or FADE_OUT
        blend = math.Approach(blend, enabled and 1 or 0, FrameTime() / fade)

        if blend <= 0 then
            RemoveLight()
        else
            UpdateLight()
        end
    end)

    CIVPRO_HUD:AddScreenspaceEffect("CivProNVG_Screenspace", function()
        if blend <= 0.001 then return end

        local target = GRADE_DEFAULT
        for key, neutral in pairs(NEUTRAL) do
            scratch[key] = Lerp(blend, neutral, target[key])
        end

        DrawColorModify(scratch)
        DrawBloom(0.1 * blend, 1 * blend, 2, 2, 1, 0.4 * blend, 1, 1, 1)
    end)

    local function ToggleNVG(state)
        state = state and true or false
        if state == enabled then return end
        enabled = state
        surface.PlaySound(state and "items/nvg_on.wav" or "items/nvg_off.wav")
    end

    function CIVPRO_HUD:Think()
        local client = LocalPlayer()
        if not IsValid(client) then return end

        if not ( client:Alive() and self:ValidatePlayer(client) ) then
            ToggleNVG(false)
            wasDown = false
            RemoveLight()
            return
        end

        local down = input.IsKeyDown(TOGGLE_KEY)
            and not gui.IsGameUIVisible()
            and not IsValid(vgui.GetKeyboardFocus())

        if down and not wasDown and CurTime() >= nextToggle then
            nextToggle = CurTime() + COOLDOWN
            ToggleNVG(not enabled)
        end
        wasDown = down
    end

end

function CIVPRO_HUD:New(moduleName, uniqueID, description)
    error(string.format("The module %s is a leaf class.", self.moduleName))
end