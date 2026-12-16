---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_HUD
local CLASS_HUD = registry:GetPlayerClassModule("class_hud")

---@class COMBINE_HUD : CLASS_HUD
local MODULE = hg.player_class_module:New(
    "combine_hud",
    "Combine Hud",
    "This module draws the HUD seen by Combine units.",
    CLASS_HUD
)

MODULE.hooks = table.Copy(CLASS_HUD.hooks)

if CLIENT then

    local TraceLine = util.TraceLine
    local AddHalo = halo.Add
    local GetCurrentCharacter = hg.GetCurrentCharacter
    local DrawText = draw.DrawText

    local SCREEN_COL = Color(25, 190, 190, 255)
    local SCREEN_COL_ALT = Color(255, 25, 25, 255)
    local TEXT_COL = Color(0, 220, 220, 230)
    local TEXT_COL_ALT = Color(165,15,15, 230)
    local TEXT_SILENT_COL   = Color(0, 220, 220, 230)
    local TEXT_SILENT_COL_ALT = Color(165,15,15, 230)
    local DANGER_COL = Color(255, 70, 70, 240)
    local BG_COL = Color(0, 0, 0, 140)

    local UNIT_COL = Color(0, 220, 220)
    local LEAD_COL = Color(255, 230, 0)

    local hpTxt, pulseTxt, staminaTxt, ammoTxt = 0, 0, 0, 0
    local ammoLerp = 0
    local oldHpTxt, oldAmmoTxt = 0, 0

    local silentLerp = 0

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

    local function DrawBGPanel(pos_x,pos_y,alpha)
        local size_w, size_h = ScrW() * 0.12, ScrH() * 0.075
        local pos_w, pos_h = ScrW() * pos_x, ScrH() * pos_y - size_h
        return {pos_w, pos_h}, {size_w, size_h}
    end

    ---@return string callSign
    ---@return Squad squad
    local function GetClientSquad()
        local client = LocalPlayer()
        local class = client:GetPlayerClass()
        local moduleId = class:HasModule("combine_squads")
        if not moduleId then return end

        ---@class COMBINE_SQUADS
        local module = registry:GetPlayerClassModule(moduleId)

        return module:GetPlayerSquad(client)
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

    local function GetStamina(ply) 
        local org = ply.organism
        if not org or not org.stamina then return end
        local stamina = org.stamina[1] or 180
        return math.Round(stamina)
    end

    local function ShortName(ply)
        local n = ply:GetNWString("PlayerName", "")
        return n ~= "" and n or ply:Nick()
    end

    local cmbMat = Material("sprites/mat_jack_helmoverlay_r")
    MODULE:AddScreenspaceEffect("CombineHelmet", function()
        surface.SetDrawColor(GetSubclassColor(SCREEN_COL_ALT, SCREEN_COL))
        
        surface.SetMaterial(cmbMat)
        surface.DrawTexturedRectRotated(
            (ScrW() / 2) - 5,
            (ScrH() / 2) - 5,
            ScrW() + 10,
            ScrH() + 450,
            180
        )
    end)

    local function TracePlayer(player, target) 
        local trace = TraceLine({
            start = player:EyePos(),
            endpos = target:EyePos(),
            filter = function(ent)
                return ent ~= player and ent ~= target 
                    and not ent:IsPlayer() and not ent:IsNPC() 
                    and ent:GetClass() ~= "prop_physics"
            end
        })

        return trace
    end

    local haloUpdateInterval = 0.2
    local lastHaloUpdate = 0
    local entHalos = { }
    ---Adds a halo to squad members that are not visible
    MODULE:AddHalo("CombineUnitHalo", function()
        local client = LocalPlayer()

        if CurTime() - lastHaloUpdate >= haloUpdateInterval then 
            lastHaloUpdate = CurTime()
            entHalos = { } 

            local combineUnits = registry:GetAllAssignees("combine")
            for _, unit in ipairs(combineUnits) do 
                if unit == client then continue end

                local tr = TracePlayer(client, unit)
                if not (tr.Hit and (tr.MatType or 0) ~= 71) then continue end

                local chr = GetCurrentCharacter(unit)
                entHalos[#entHalos + 1] = chr
            end
        end

        AddHalo(entHalos, UNIT_COL, 0, 0, 1, true, true)
    end)

    local HEIGHT_OFFSET = 28  -- above the chest bone
    local function Anchor(ply)
        local bone = ply:LookupBone("ValveBiped.Bip01_Spine2")
        local pos = bone and ply:GetBonePosition(bone) or ply:GetPos() + Vector(0, 0, 48)
        return pos + Vector(3, 0.5, HEIGHT_OFFSET)
    end

    local BASE_SCALE   = 0.00045
    local MIN_SCALE    = 0.06
    local MAX_SCALE    = 0.4
    MODULE:AddTransluscentRenderables("CombineUnitTagline", function(_, bSkybox, _)
        if bSkybox then return end

        local client = LocalPlayer()
        local eye = client:EyePos()
        local eyeAng = EyeAngles()
        local ang = Angle(eyeAng)
        ang:RotateAroundAxis(ang:Forward(), 90)
        ang:RotateAroundAxis(ang:Right(), 90)

        local combineUnits = registry:GetAllAssignees("combine")
        for _, unit in ipairs(combineUnits) do
            if unit == client then continue end

            local chr = GetCurrentCharacter(unit)
            local pos = Anchor(chr)
            local dist = eye:Distance(pos)

            local name = unit:GetNWString("PlayerName", "GROUNDWATCH-UNIT")
            local blood = GetBloodPercent(unit)
            local color = UNIT_COL
            color = (not unit:Alive() or blood < 50) and DANGER_COL or color

            local scale = math.Clamp(dist * BASE_SCALE * (1080 / ScrH()), MIN_SCALE, MAX_SCALE)
            local distHeight = math.Clamp(12 * dist * 0.001, 0, 12)
            local boxPos = pos + Vector(0, 0, distHeight)
            local bg = ColorAlpha(BG_COL, 170)
            local edge = ColorAlpha(color, 120)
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
    
    MODULE:AddHUDElement("UnitInfo", function()
        local client = LocalPlayer()
        local name = client:GetNWString("PlayerName", "GROUNDWATCH-UNIT")
        local callSign = "AUTONOMOUS-UNIT"
        
        local pos, size = DrawBGPanel(0.5, 0.9)

        local bgColor = ColorAlpha(BG_COL, 255)
        local txtColor = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

        DrawText(name .. " | " .. string.upper(callSign) , "CMBFontSmall",
            pos[1] + 1,
            pos[2] + (size[2] / 2) + 1,
            bgColor,
            TEXT_ALIGN_CENTER
        )
        DrawText(name .. " | " .. string.upper(callSign), "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            txtColor,
            TEXT_ALIGN_CENTER
        )
    end)

    local function Layout()
        local sw, sh = ScrW(), ScrH()
        local pad = sh * 0.006
        return {
            x = sw * 0.855, y = sh * 0.727, w = sw * 0.14, h = sh * 0.185,
            rx = sw * 0.828, ry = sh * 0.727, rw = sw * 0.024, rh = sh * 0.185,
            pad = pad,
        }
    end

    local radioMat = Material("icon16/sound.png")
    local RADIO_COL  = Color(0, 0, 255, 255)
    ---@param lply Player
    ---@param members Player[]
    ---@param leader Player
    local function DrawSquadHUD(lply, members, leader)
        if not members or #members == 0 then return end
        local L = Layout()

        -- Roster box
        draw.RoundedBox(0, L.x, L.y, L.w, L.h, BG_COL)
        local edgeCol = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)
        edgeCol = ColorAlpha(edgeCol, 90)
        surface.SetDrawColor(edgeCol)
        surface.DrawOutlinedRect(L.x, L.y, L.w, L.h, 1)

        surface.SetFont("CMBFontSmall")
        local _, lineH = surface.GetTextSize("A")
        local rowH = lineH + L.pad
        local maxRows = math.floor((L.h - L.pad) / rowH)

        local anyTalking = false
        local row = 0
        for _, member in ipairs(members) do
            row = row + 1
            if row > maxRows then break end

            local blood = GetBloodPercent(member)
            local pulse = GetPulse(member)
            local alive = member:Alive()

            local statsTxt 
                = alive and string.format(
                        "%s  %s", 
                        blood and (blood .. "%") or "--", 
                        pulse and tostring(pulse) or "--")
                    or "KIA"

            local low = alive and blood and blood < 50
            local col = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)
            local col = member == leader and LEAD_COL or col
            local col = (low or not alive) and DANGER_COL or col
            local rowY = L.y + L.pad + rowH * (row - 1)
            local innerL = L.x + L.pad * 2
            local innerR = L.x + L.w - L.pad * 2

            surface.SetFont("CMBFontSmall")
            local statsW = surface.GetTextSize(statsTxt)
            local nameMax = (innerR - innerL) - statsW - L.pad * 2

            local name = ShortName(member)
            if surface.GetTextSize(name) > nameMax then
                while #name > 1 and surface.GetTextSize(name .. "..") > nameMax do
                    name = string.sub(name, 1, #name - 1)
                end
                name = name .. ".."
            end

            draw.SimpleText(
                name, 
                "CMBFontSmall", 
                innerL, 
                rowY, 
                col, 
                TEXT_ALIGN_LEFT, 
                TEXT_ALIGN_TOP)
            draw.SimpleText(
                statsTxt, 
                "CMBFontSmall", 
                innerR, 
                rowY, col, 
                TEXT_ALIGN_RIGHT, 
                TEXT_ALIGN_TOP)
        
            if member:IsSpeaking() and member ~= lply then 
                local pulse = 0.65 + 0.35 * math.abs(math.sin(CurTime() * 6))
                draw.RoundedBox(0, L.rx, L.ry, L.rw, L.rh, BG_COL)
                surface.SetDrawColor(edgeCol)
                surface.DrawOutlinedRect(L.rx, L.ry, L.rw, L.rh, 1)

                local icon = math.min(L.rw, L.rh) * 0.6
                surface.SetDrawColor(ColorAlpha(RADIO_COL, 200))
                surface.SetMaterial(radioMat)
                surface.DrawTexturedRect(L.rx + (L.rw - icon) / 2, L.ry + (L.rh - icon) / 2, icon, icon)  
            end
        end
    end
    
    --[[ Deprecated until Squad module rewrite
    MODULE:AddHUDElement("SquadInfo", function()
        local client = LocalPlayer()
        local squad = select(2, GetClientSquad())
        if not squad or not squad.members then return end

        ---@type Player[]
        local others = {}
        for _, member in ipairs(squad.members) do
            if IsValid(member) and member ~= client then
                others[#others + 1] = member
            end
        end

        DrawSquadHUD(client, others, squad.leader)
    end)
    ]]

    MODULE:AddHUDElement("HPDisplay", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.065,0.98)

        local bgCol = ColorAlpha(BG_COL, 255)
        local txtColor = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

        local bloodcount = GetBloodPercent(client)
        surface.SetFont("CMBFontDefault")
        local _, txtSizeY = surface.GetTextSize(tostring(bloodcount))
        hpTxt = math.min(hpTxt + 1, bloodcount)
       
        DrawText("000","CMBFontDefaultBG",
            pos[1] + size[1] * 0.08 + 1,
            pos[2] + (size[2] / 2) - txtSizeY / 2 + 1,
            bgCol,
            TEXT_ALIGN_RIGHT
        )
        DrawText(hpTxt, "CMBFontDefault", 
            pos[1] + size[1] * 0.08, 
            pos[2] + (size[2] / 2) - txtSizeY / 2, 
            txtColor, 
            TEXT_ALIGN_RIGHT)

        oldHpTxt = hpTxt

        DrawText("% | BLOOD","CMBFontSmall",
            pos[1] + size[1] * 0.085 + 1,
            pos[2] + (size[2] / 1.8) + 1,
            bgCol,
            TEXT_ALIGN_LEFT
        )
        DrawText("% | BLOOD","CMBFontSmall",
            pos[1] + size[1] * 0.085,
            pos[2] + (size[2] / 1.8),
            txtColor,
            TEXT_ALIGN_LEFT
        )
    end)

    MODULE:AddHUDElement("PulseDisplay", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.035,0.925)

        local pulse = GetPulse(client)
        pulseTxt = math.Round(math.min(pulseTxt + 1, pulse))

        local bgColor = ColorAlpha(BG_COL, 255)
        local txtColor = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

        DrawText(pulseTxt,"CMBFontSmall",
            pos[1] + size[1] * -0.09,
            pos[2] + (size[2] / 2),
            bgColor,
            TEXT_ALIGN_LEFT
        )
        DrawText(pulseTxt,"CMBFontSmall",
            pos[1] + size[1] * -0.095,
            pos[2] + (size[2] / 2),
            txtColor,
            TEXT_ALIGN_LEFT
        )

        DrawText("| HEART.B/MIN","CMBFontSmall",
            pos[1] + size[1] * 0.06 + 1 + 10,
            pos[2] + (size[2] / 2) + 1,
            bgColor,
            TEXT_ALIGN_LEFT
        )
        DrawText("| HEART.B/MIN","CMBFontSmall",
            pos[1] + size[1] * 0.06 + 12,
            pos[2] + (size[2] / 2),
            txtColor,
            TEXT_ALIGN_LEFT
        )
    end)

    MODULE:AddHUDElement("StaminaDisplay", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.035,0.895)

        local stamina = GetStamina(client)
        staminaTxt = math.Round(math.min(staminaTxt + 1, stamina))

        local bgColor = ColorAlpha(BG_COL, 255)
        local txtColor = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

        DrawText(staminaTxt,"CMBFontSmall",
            pos[1] + size[1] * -0.09,
            pos[2] + (size[2] / 2),
            bgColor,
            TEXT_ALIGN_LEFT
        )
        DrawText(staminaTxt,"CMBFontSmall",
            pos[1] + size[1] * -0.095,
            pos[2] + (size[2] / 2),
            txtColor,
            TEXT_ALIGN_LEFT
        )

        DrawText("| STAMINA","CMBFontSmall",
            pos[1] + size[1] * 0.065 + 1 + 10,
            pos[2] + (size[2] / 2) + 1,
            bgColor,
            TEXT_ALIGN_LEFT
        )
        DrawText("| STAMINA","CMBFontSmall",
            pos[1] + size[1] * 0.065 + 12,
            pos[2] + (size[2] / 2),
            txtColor,
            TEXT_ALIGN_LEFT
        )
    end)

    MODULE:AddHUDElement("SilentMode", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.5,0.99)
        silentLerp = LerpFT(0.1,silentLerp,(client:KeyDown(IN_DUCK) or client:KeyDown(IN_WALK)) and 1 or 0)
        
        local bgColor = ColorAlpha(BG_COL, 225 * silentLerp)
        local txtColor = GetSubclassColor(TEXT_SILENT_COL_ALT, TEXT_SILENT_COL)
        txtColor = ColorAlpha(txtColor, 225 * silentLerp)

        DrawText("SNEAK MODE", "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            bgColor,
            TEXT_ALIGN_CENTER
        )
        DrawText("SNEAK MODE", "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            txtColor,
            TEXT_ALIGN_CENTER
        )
    end)

    MODULE:AddHUDElement("AmmoDisplay", function()
        local client = LocalPlayer()
        local wep = client:GetActiveWeapon()

        if IsValid(wep) and wep.Clip1 then
            ammoLerp = Lerp(MODULE.frt, ammoLerp, (wep:Clip1() < 0) and 0 or 1)
            local pos, size = DrawBGPanel(0.93,0.98)
            surface.SetFont("CMBFontDefault")
            local _, txtSizeY = surface.GetTextSize(client:Armor())

            local bgCol = ColorAlpha(BG_COL, 255 * ammoLerp)
            local txtCol = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

            ammoTxt = math.min(ammoTxt + 1, wep:Clip1())

            DrawText("000","CMBFontDefaultBG",
                pos[1] + size[1] * 0.08 + 1,
                pos[2] + (size[2] / 2) - txtSizeY / 2 + 1,
                bgCol,
                TEXT_ALIGN_RIGHT
            )
            DrawText(ammoTxt, "CMBFontDefault", 
                pos[1] + size[1] * 0.08, 
                pos[2] + (size[2] / 2) - txtSizeY / 2, 
                txtCol, 
                TEXT_ALIGN_RIGHT)

            oldAmmoTxt = ammoTxt

            DrawText("AMMO","CMBFontSmall",
                pos[1] + size[1] * 0.085 + 1,
                pos[2] + (size[2] / 1.8) + 1,
                BG_COL,
                TEXT_ALIGN_LEFT
            )
            DrawText("AMMO","CMBFontSmall",
                pos[1] + size[1] * 0.085,
                pos[2] + (size[2] / 1.8),
                GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
                TEXT_ALIGN_LEFT
            )
        end
    end)

    local directive = "NONE"
    MODULE:AddHUDElement("DirectiveDisplay", function()
        if directive == "NONE" then return end
        local pos, size = DrawBGPanel(0.5,0.1)
        surface.SetFont("CMBFontSmall") 
        
        local bgCol = ColorAlpha(BG_COL, 255)
        local textCol = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

        local text = string.format("Directive: %s", directive)

        DrawText(text, "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            bgCol,
            TEXT_ALIGN_CENTER
        )
        DrawText(text, "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            textCol,
            TEXT_ALIGN_CENTER
        )
    end)

    --[[
    net.Receive("OverwatchDirective_combine", function(len)
        local msg = net.ReadString()

        directive = msg
    end)
    ]]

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

    if IsValid(_G.CombineNVG_Light) then _G.CombineNVG_Light:Remove() end

    local function RemoveLight()
        if IsValid(light) then light:Remove() end
        light = nil
        _G.CombineNVG_Light = nil
    end

    local function UpdateLight()
        if not IsValid(light) then
            light = ProjectedTexture()
            _G.CombineNVG_Light = light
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

    hook.Add("PreRender", "CombineNVG_Update", function()
        local fade = enabled and FADE_IN or FADE_OUT
        blend = math.Approach(blend, enabled and 1 or 0, FrameTime() / fade)

        if blend <= 0 then
            RemoveLight()
        else
            UpdateLight()
        end
    end)

    MODULE:AddScreenspaceEffect("CombineNVG_Screenspace", function()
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

    function MODULE:Think()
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
    util.AddNetworkString("OverwatchBroadcast_combine")
    util.AddNetworkString("OverwatchDirective_combine")
end