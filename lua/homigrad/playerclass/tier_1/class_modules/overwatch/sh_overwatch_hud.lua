---@type PLAYER_CLASS
local PLAYER_CLASS = hg.player_class
---@type CLASS_HUD
local CLASS_HUD = hg.module:GetType("class_module"):GetRegistered("class_hud")

---@class OVERWATCH_HUD : CLASS_HUD
local OVERWATCH_HUD 
    = CLASS_HUD:New(
        "Overwatch HUD", 
        "overwatch_hud", 
        "This module draws the HUD seen by Combine and Civil Protection units.")

if CLIENT then

    local COMBINE_CLASSES = {
        combine = true,
        civpro = true
    }

    local SHOW_DIST = 400
    local FULL_DIST = 300
    local FADE_RANGE = SHOW_DIST - FULL_DIST
    local SIDE_OFFSET = 22
    local TAG_OFFSET = 30
    local HEIGHT_OFFSET = 8

    local SCREEN_COL = Color(25, 190, 190, 255)
    local TEXT_COL = Color(0, 220, 220, 230)
    local DANGER_COL = Color(255, 70, 70, 240)
    local BG_COL = Color(0, 0, 0, 140)
    local EDGE_COL = Color(0, 220, 220, 90)

    local UNIT_COL = Color(0, 220, 220, 255)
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

    surface.CreateFont("CMBUnitBox", { 
        font = "Roboto Light", 
        extended = true, 
        size = ScreenScale(20), 
        weight = 600, 
        antialias = true 
    })

    ---Checks the player's subclass and returns either of the supplied colours.
    ---@param color Color|table The colour to be returned if the subclass matches.
    ---@param default Color|table The default colour.
    ---@return Color col
    local function GetSubclassColor(color, default) 
        local client = LocalPlayer()
        local subClass = client.subClass
        local isOfSubclass = (subClass == "shotgunner" or subClass == "elite")

        return (isOfSubclass and color) or default
    end

    local function DrawBGPanel(pos_x, pos_y, alpha)
        local size_w, size_h = ScrW() * 0.12, ScrH() * 0.075
        local pos_w, pos_h = ScrW() * pos_x, ScrH() * pos_y - size_h
        return {pos_w, pos_h}, {size_w, size_h}
    end

    local function GetPlayerSquad(player) 
        local class = player:GetPlayerClass()
        ---@type COMBINE_SQUADS
        local COMBINE_SQUADS = class:GetModule("class_squads")

        return COMBINE_SQUADS:GetPlayerSquad(player)
    end

    local function GetBloodPercent(ply)
        local org = ply.organism
        if not org or not org.blood then return end
        return math.Clamp(math.Round(org.blood / 5000 * 100), 0, 100)
    end

    local function GetPulse(ply)
        local org = ply.organism
        if not org or not org.heartbeat then return end
        return math.Round(org.heartbeat)
    end

    local cmbMat = Material("sprites/mat_jack_helmoverlay_r")
    OVERWATCH_HUD:AddScreenspaceEffect("OverwatchScreen", function()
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

    OVERWATCH_HUD:AddHalo("ActiveUnitHalo", function()
        for _, ply in ipairs(player.GetAll()) do 
            if not ply:Alive() then continue end
            
            local class = ply:GetPlayerClass()
            if COMBINE_CLASSES[class.uniqueID] then 
                local chr = hg.GetCurrentCharacter(ply)

                local squad = select(2, GetPlayerSquad(ply))
                local color = ((squad and squad.leader == ply) and LEAD_COL) or UNIT_COL

                halo.Add(
                    {chr}, 
                    color, 
                    0, 
                    0, 
                    1, 
                    true, 
                    true)
            end
        end
    end)
    
    OVERWATCH_HUD:AddHUDElement("OverwatchDesignation", function()
        local pos, size = DrawBGPanel(0.5, 0.9)
        surface.SetFont("CMBFontDefault")

        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)

        draw.DrawText("DISPATCH", "CMBFontSmall",
            pos[1] + 1,
            pos[2] + (size[2] / 2) + 1,
            BG_COL,
            TEXT_ALIGN_CENTER
        )
        draw.DrawText("DISPATCH", "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            TEXT_COL,
            TEXT_ALIGN_CENTER
        )
    end)

    local function TagAnchor(ply)
        local bone = ply:LookupBone("ValveBiped.Bip01_Spine2")
        local pos = bone and ply:GetBonePosition(bone) or ply:GetPos() + Vector(0, 0, 48)
        return pos + Vector(0, 0, TAG_OFFSET)
    end

    local BASE_SCALE   = 0.0004
    local MIN_SCALE    = 0.05
    local MAX_SCALE    = 0.5
    OVERWATCH_HUD:AddTransluscentRenderables("UnitTag", function(bDepth, bSkybox, b3DSkybox)
        if bSkybox then return end

        local client = LocalPlayer()
        local eye = client:EyePos()
        local eyeAng = EyeAngles()
        local ang = Angle(eyeAng)
        ang:RotateAroundAxis(ang:Forward(), 90)
        ang:RotateAroundAxis(ang:Right(), 90)

        for _, ply in ipairs(player.GetAll()) do
            local classID = ply.PlayerClassName
            if not COMBINE_CLASSES[classID] then continue end
            local chr = hg.GetCurrentCharacter(ply)
            local squad = select(2, GetPlayerSquad(ply))
            local pos = TagAnchor(chr)
            local dist = eye:Distance(pos)

            if dist < FULL_DIST then continue end

            local name = ply:GetNWString("PlayerName", "OVERWATCH-UNIT")
            local color = ( (squad and squad.leader == ply) and LEAD_COL ) or UNIT_COL
            local blood = GetBloodPercent(ply)
            color = (not ply:Alive() or blood < 50) and DANGER_COL or color
            local alpha = math.Clamp((dist - FULL_DIST) / FADE_RANGE, 0, 1)

            local boxPos = pos

            local scale = math.Clamp(dist * BASE_SCALE * (1080 / ScrH()), MIN_SCALE, MAX_SCALE)
            color = ColorAlpha(color, color.a * alpha)
            local bg = ColorAlpha(BG_COL, 170 * alpha)
            local edge = ColorAlpha(color, 120 * alpha)
            surface.SetFont("CMBUnitBox")
            local tW, tH = surface.GetTextSize(name)
            local W, H = tW + 8, tH + 6

            cam.IgnoreZ(true)
            cam.Start3D2D(boxPos, ang, scale)
                draw.RoundedBox(0, -W / 2, -H / 2, W, H, bg)
                surface.SetDrawColor(edge)
                surface.DrawOutlinedRect(-W / 2, -H / 2, W, H, 1)

                draw.SimpleText(name, "CMBUnitBox", -W / 2 + 4, -H / 2 + 6, color)
            cam.End3D2D()
            cam.IgnoreZ(false)
        end
    end)

    local function Anchor(ply)
        local bone = ply:LookupBone("ValveBiped.Bip01_Spine2")
        local pos = bone and ply:GetBonePosition(bone) or ply:GetPos() + Vector(0, 0, 48)
        return pos + Vector(0, 0, HEIGHT_OFFSET)
    end

    local nextDbg = 0
    OVERWATCH_HUD:AddTransluscentRenderables("UnitInfo", function(bDepth, bSkybox, b3DSkybox)
        if bSkybox then return end

        local client = LocalPlayer()
        local eye = client:EyePos()
        local eyeAng = EyeAngles()
        local ang = Angle(eyeAng)
        ang:RotateAroundAxis(ang:Forward(), 90)
        ang:RotateAroundAxis(ang:Right(), 90)

        for _, ply in ipairs(player.GetAll()) do
            local class = ply:GetPlayerClass()
            ---@type CLASS_SQUADS
            local squadModule = class:GetModule("class_squads")
            if ply == client or not COMBINE_CLASSES[class.uniqueID] then continue end

            local chr = hg.GetCurrentCharacter(ply)
            local pos = Anchor(chr)
            local dist = eye:Distance(pos)
            if dist > SHOW_DIST then continue end

            local name = ply:GetNWString("PlayerName", "OVERWATCH-UNIT")
            local callSign = select(1, squadModule:GetPlayerSquad(ply)) or "AUTONOMOUS-UNIT"
            local blood = GetBloodPercent(ply)
            local pulse = GetPulse(ply)
            local organism = ply:Alive() and string.format("%s  |  %s BPM", blood .. "%", pulse) or "UNIT-DESERVICED"
            local color = (not ply:Alive() or blood < 50) and DANGER_COL or TEXT_COL

            local alpha = 1 - math.Clamp((dist - FULL_DIST) / FADE_RANGE, 0, 1)

            local boxPos = pos + eyeAng:Right() * SIDE_OFFSET

            local scale = 0.06
            color = ColorAlpha(color, color.a * alpha)
            local bg = ColorAlpha(BG_COL, 170 * alpha)
            local edge = ColorAlpha(color, 120 * alpha)
            surface.SetFont("CMBUnitBox")
            local tW, tH = surface.GetTextSize(callSign)
            local W, H = 200, tH + 6

            cam.IgnoreZ(true)
            cam.Start3D2D(boxPos, ang, scale)
                draw.RoundedBox(0, 0, -H / 2, W * 3, H * 3, bg)
                surface.SetDrawColor(edge)
                surface.DrawOutlinedRect(0, -H / 2, W * 3, H * 3, 1)

                draw.SimpleText(name, "CMBUnitBox", 8, -H / 2 + 6, color)
                draw.SimpleText(callSign or "AUTONOMOUS-UNIT", "CMBUnitBox", 8, -H / 2 + tH + 6, color)
                draw.SimpleText(organism, "CMBUnitBox", 8, -H / 2 + tH * 2 + 6, color)
            cam.End3D2D()
            cam.IgnoreZ(false)
        end
    end)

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
    local light      = nil
    local scratch    = {}

    if IsValid(_G.OverwatchNVG_Light) then _G.OverwatchNVG_Light:Remove() end

    local function RemoveLight()
        if IsValid(light) then light:Remove() end
        light = nil
        _G.OverwatchNVG_Light = nil
    end

    local function UpdateLight()
        if not IsValid(light) then
            light = ProjectedTexture()
            _G.OverwatchNVG_Light = light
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

    hook.Add("PreRender", "OverwatchNVG_Update", function()
        local fade = enabled and FADE_IN or FADE_OUT
        blend = math.Approach(blend, enabled and 1 or 0, FrameTime() / fade)

        if blend <= 0 then
            RemoveLight()
        else
            UpdateLight()
        end
    end)

    OVERWATCH_HUD:AddScreenspaceEffect("OverwatchNVG_Screenspace", function()
        if blend <= 0.001 then return end

        local target = GetSubclassColor(GRADE_ALT, GRADE_DEFAULT)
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

    function OVERWATCH_HUD:Think()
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

else 

end

function OVERWATCH_HUD:New(moduleName, uniqueID, description)
    error(string.format("The module %s is a leaf class.", self.moduleName))
end