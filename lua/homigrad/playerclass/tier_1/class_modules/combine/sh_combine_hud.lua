---@type CLASS_HUD
local CLASS_HUD = hg.module:GetType("class_module"):GetRegistered("class_hud")

---@class COMBINE_HUD : CLASS_HUD
local COMBINE_HUD 
    = CLASS_HUD:New(
        "Combine Hud", 
        "combine_hud", 
        "This module draws the HUD seen by Combine and Civil Protection units.")

if CLIENT then

    local SCREEN_COL = Color(25, 190, 190, 255)
    local SCREEN_COL_ALT = Color(255, 25, 25, 255)
    local TEXT_COL = Color(0, 220, 220, 230)
    local TEXT_COL_ALT = Color(165,15,15, 230)
    local TEXT_GLOW_COL = Color(15,165,165,0)
    local TEXT_GLOW_COL_ALT = Color(165,15,15, 0)
    local TEXT_SILENT_COL   = Color(0, 220, 220, 230)
    local TEXT_SILENT_COL_ALT = Color(165,15,15, 230)
    local DANGER_COL = Color(255, 70, 70, 240)
    local BG_COL = Color(0, 0, 0, 140)

    local UNIT_COL = Color(0, 220, 220)
    local LEAD_COL = Color(255, 230, 0)

    local hp_txt, pulse_txt, stamina_txt, ammo_txt = 0, 0, 0, 0
    local ammolerp = 0
    local old_hp_txt, old_ammo_txt = 0, 0

    local silentlerp = 0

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

    local function DrawGlowingText(txt, font, x, y, col, col_glow, col_glow2, align)
        local col = Color(col.r, col.g, col.b, col.a)
        local col_glow = Color(col_glow.r, col_glow.g, col_glow.b, col_glow.a)

        draw.DrawText(txt, font, x + 1, y + 1, col_glow, align)
        if col_glow2 then
            local col_glow2 = Color(col_glow2.r, col_glow2.g, col_glow2.b, col_glow2.a)
            draw.DrawText(txt, font, x + 2, y + 2, col_glow2, align)
        end
        draw.DrawText(txt, font, x, y, col, align)
    end

    local function DrawBGPanel(pos_x,pos_y,alpha)
        local size_w, size_h = ScrW() * 0.12, ScrH() * 0.075
        local pos_w, pos_h = ScrW() * pos_x, ScrH() * pos_y - size_h
        return {pos_w, pos_h}, {size_w, size_h}
    end

    ---@return string callSign
    ---@return Squad squad
    local function GetClientSquad()
        local class = LocalPlayer():GetPlayerClass()
        ---@type COMBINE_SQUADS
        local COMBINE_SQUADS = class:GetModule("class_squads")

        return COMBINE_SQUADS:GetPlayerSquad(LocalPlayer())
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
    COMBINE_HUD:AddScreenspaceEffect("CombineHelmet", function()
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

    local function TracePlayers(player, target) 
        local trace = util.TraceLine({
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
    local memberHalos = {}
    ---Adds a halo to squad members that are not visible
    COMBINE_HUD:AddHalo("SquadMemberHalo", function()
        local client = LocalPlayer()
        local squad = select(2, GetClientSquad())
        if not squad then return end

        local time = CurTime()
        if time - lastHaloUpdate >= haloUpdateInterval then 
            lastHaloUpdate = time
            table.Empty(memberHalos)

            for _, member in ipairs(squad.members) do
                if client == member then continue end

                -- We use this instead of `ent:IsDormant()` as the PVS system
                -- is not efficient in checking actual visibility between two
                -- players in real time.
                local trace = TracePlayers(client, member)
                if not (trace.Hit and (trace.MatType or 0) ~= 71) then continue end

                memberHalos[#memberHalos + 1] = member
            end
        end
        
        for _, member in ipairs(memberHalos) do 
            if not member:Alive() then continue end
            local chr = hg.GetCurrentCharacter(member)
            
            if squad.leader and member == squad.leader then 
                halo.Add(
                    {chr}, 
                    LEAD_COL, 
                    0, 
                    0, 
                    1, 
                    true, 
                    true)
            else 
                halo.Add(
                    {chr}, 
                    UNIT_COL, 
                    0, 
                    0, 
                    1, 
                    true, 
                    true)
            end
        end
    end)

    local HEIGHT_OFFSET = 28  -- above the chest bone
    local function Anchor(ply)
        local bone = ply:LookupBone("ValveBiped.Bip01_Spine2")
        local pos = bone and ply:GetBonePosition(bone) or ply:GetPos() + Vector(0, 0, 48)
        return pos + Vector(0, 0, HEIGHT_OFFSET)
    end

    local BASE_SCALE   = 0.0004
    local MIN_SCALE    = 0.04
    local MAX_SCALE    = 0.3
    COMBINE_HUD:AddTransluscentRenderables("SquadMateTag", function(bDepth, bSkybox, b3DSkybox)
        if bSkybox then return end

        local client = LocalPlayer()
        local eye = client:EyePos()
        local eyeAng = EyeAngles()
        local ang = Angle(eyeAng)
        ang:RotateAroundAxis(ang:Forward(), 90)
        ang:RotateAroundAxis(ang:Right(), 90)

        local squad = select(2, GetClientSquad())
        if not squad then return end

        for _, member in ipairs(squad.members) do
            if member == client then continue end
            local chr = hg.GetCurrentCharacter(member)
            local pos = Anchor(chr)
            local dist = eye:Distance(pos)

            local name = member:GetNWString("PlayerName", "OVERWATCH-UNIT")
            local blood = GetBloodPercent(member)
            local color = squad.leader == member and LEAD_COL or UNIT_COL
            color = (not member:Alive() or blood < 50) and DANGER_COL or color

            local boxPos = pos

            local scale = math.Clamp(dist * BASE_SCALE * (1080 / ScrH()), MIN_SCALE, MAX_SCALE)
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
    
    COMBINE_HUD:AddHUDElement("UnitInfo", function()
        local client = LocalPlayer()
        local name = client:GetNWString("PlayerName")
        local callSign = GetClientSquad() or "AUTONOMOUS-UNIT"
        
        local pos, size = DrawBGPanel(0.5, 0.9)
        surface.SetFont("CMBFontDefault")

        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)

        draw.DrawText(name .. " | " .. string.upper(callSign) , "CMBFontSmall",
            pos[1] + 1,
            pos[2] + (size[2] / 2) + 1,
            BG_COL,
            TEXT_ALIGN_CENTER
        )
        draw.DrawText(name .. " | " .. string.upper(callSign), "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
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
    
    COMBINE_HUD:AddHUDElement("SquadInfo", function()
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

    COMBINE_HUD:AddHUDElement("HPDisplay", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.065,0.98)
        surface.SetFont("CMBFontDefault")
        local bloodcount = tostring(GetBloodPercent(client))
        local _, txt_size_y = surface.GetTextSize(bloodcount)
        hp_txt = math.min(hp_txt + 1, bloodcount)

        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)
        draw.DrawText("000","CMBFontDefaultBG",
            pos[1] + size[1] * 0.08 + 1,
            pos[2] + (size[2] / 2) - txt_size_y / 2 + 1,
            BG_COL,
            TEXT_ALIGN_RIGHT
        )

        local TEXT_GLOW_COL 
            = GetSubclassColor(TEXT_GLOW_COL_ALT, TEXT_GLOW_COL)
        TEXT_GLOW_COL.a 
            = math.Round(Lerp(COMBINE_HUD.frt, TEXT_GLOW_COL.a, (old_hp_txt ~= hp_txt and 255) or 0))
        DrawGlowingText(hp_txt,
                        "CMBFontDefault",
                        pos[1] + size[1] * 0.08,
                        pos[2] + (size[2] / 2) - txt_size_y / 2,
                        GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
                        TEXT_GLOW_COL,
                        nil,
                        TEXT_ALIGN_RIGHT)
        old_hp_txt = hp_txt

        draw.DrawText("% | BLOOD","CMBFontSmall",
            pos[1] + size[1] * 0.085 + 1,
            pos[2] + (size[2] / 1.8) + 1,
            BG_COL,
            TEXT_ALIGN_LEFT
        )
        draw.DrawText("% | BLOOD","CMBFontSmall",
            pos[1] + size[1] * 0.085,
            pos[2] + (size[2] / 1.8),
            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
            TEXT_ALIGN_LEFT
        )
    end)

    COMBINE_HUD:AddHUDElement("PulseDisplay", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.035,0.925)
        surface.SetFont("CMBFontSmall")

        local pulse = GetPulse(client)
        pulse_txt = math.Round(math.min(pulse_txt + 1, pulse))

        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)
        draw.DrawText(pulse_txt,"CMBFontSmall",
            pos[1] + size[1] * -0.09,
            pos[2] + (size[2] / 2),
            BG_COL,
            TEXT_ALIGN_LEFT
        )
        draw.DrawText(pulse_txt,"CMBFontSmall",
            pos[1] + size[1] * -0.095,
            pos[2] + (size[2] / 2),
            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
            TEXT_ALIGN_LEFT
        )

        draw.DrawText("| HEART.B/MIN","CMBFontSmall",
            pos[1] + size[1] * 0.06 + 1 + 10,
            pos[2] + (size[2] / 2) + 1,
            BG_COL,
            TEXT_ALIGN_LEFT
        )
        draw.DrawText("| HEART.B/MIN","CMBFontSmall",
            pos[1] + size[1] * 0.06 + 12,
            pos[2] + (size[2] / 2),
            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
            TEXT_ALIGN_LEFT
        )
    end)

    COMBINE_HUD:AddHUDElement("StaminaDisplay", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.035,0.895)
        surface.SetFont("CMBFontSmall")

        local stamina = GetStamina(client)
        stamina_txt = math.Round(math.min(stamina_txt + 1, stamina))

        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)

        draw.DrawText(stamina_txt,"CMBFontSmall",
            pos[1] + size[1] * -0.09,
            pos[2] + (size[2] / 2),
            BG_COL,
            TEXT_ALIGN_LEFT
        )
        draw.DrawText(stamina_txt,"CMBFontSmall",
            pos[1] + size[1] * -0.095,
            pos[2] + (size[2] / 2),
            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
            TEXT_ALIGN_LEFT
        )

        draw.DrawText("| STAMINA","CMBFontSmall",
            pos[1] + size[1] * 0.065 + 1 + 10,
            pos[2] + (size[2] / 2) + 1,
            BG_COL,
            TEXT_ALIGN_LEFT
        )
        draw.DrawText("| STAMINA","CMBFontSmall",
            pos[1] + size[1] * 0.065 + 12,
            pos[2] + (size[2] / 2),
            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
            TEXT_ALIGN_LEFT
        )
    end)

    COMBINE_HUD:AddHUDElement("SilentMode", function()
        local client = LocalPlayer()
        local pos, size = DrawBGPanel(0.5,0.99)
        surface.SetFont("CMBFontSmall") 
        silentlerp = LerpFT(0.1,silentlerp,(client:KeyDown(IN_DUCK) or client:KeyDown(IN_WALK)) and 1 or 0)
        
        local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)
        BG_COL.a = 225 * silentlerp
        local SILENT_COL = GetSubclassColor(TEXT_SILENT_COL_ALT, TEXT_SILENT_COL)
        SILENT_COL.a = 225 * silentlerp

        draw.DrawText("SNEAK MODE", "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            BG_COL,
            TEXT_ALIGN_CENTER
        )
        draw.DrawText("SNEAK MODE", "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            SILENT_COL,
            TEXT_ALIGN_CENTER
        )
    end)

    COMBINE_HUD:AddHUDElement("AmmoDisplay", function()
        local client = LocalPlayer()
        local wep = client:GetActiveWeapon()

        if IsValid(wep) and wep.Clip1 then
            ammolerp = Lerp(COMBINE_HUD.frt,ammolerp,(wep:Clip1() < 0) and 0 or 1)
            local pos, size = DrawBGPanel(0.93,0.98)
            surface.SetFont("CMBFontDefault")
            local _,txt_size_y = surface.GetTextSize(client:Armor())

            local BG_COL = Color(BG_COL.r, BG_COL.g, BG_COL.b, 255)
            BG_COL.a = 225 * ammolerp

            draw.DrawText("000","CMBFontDefaultBG",
                pos[1] + size[1] * 0.08 + 1,
                pos[2] + (size[2] / 2) - txt_size_y / 2 + 1,
                BG_COL,
                TEXT_ALIGN_RIGHT
            )

            ammo_txt = math.min(ammo_txt + 1, wep:Clip1())
            local TEXT_GLOW_COL 
                = GetSubclassColor(TEXT_GLOW_COL_ALT, TEXT_GLOW_COL)
            TEXT_GLOW_COL.a 
                = math.Round(Lerp(COMBINE_HUD.frt, TEXT_GLOW_COL.a, (old_ammo_txt ~= ammo_txt and 255) or 0))
            DrawGlowingText(ammo_txt,
                            "CMBFontDefault",
                            pos[1] + size[1] * 0.08,
                            pos[2] + (size[2] / 2) - txt_size_y / 2,
                            GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
                            TEXT_GLOW_COL,
                            nil,
                            TEXT_ALIGN_RIGHT)
            old_ammo_txt = ammo_txt

            draw.DrawText("AMMO","CMBFontSmall",
                pos[1] + size[1] * 0.085 + 1,
                pos[2] + (size[2] / 1.8) + 1,
                BG_COL,
                TEXT_ALIGN_LEFT
            )
            draw.DrawText("AMMO","CMBFontSmall",
                pos[1] + size[1] * 0.085,
                pos[2] + (size[2] / 1.8),
                GetSubclassColor(TEXT_COL_ALT, TEXT_COL),
                TEXT_ALIGN_LEFT
            )
        end
    end)

    local directive = "NONE"
    COMBINE_HUD:AddHUDElement("DirectiveDisplay", function()
        if directive == "NONE" then return end
        local pos, size = DrawBGPanel(0.5,0.1)
        surface.SetFont("CMBFontSmall") 
        
        local bgCol = ColorAlpha(BG_COL, 255)
        local textCol = GetSubclassColor(TEXT_COL_ALT, TEXT_COL)

        local text = string.format("Directive: %s", directive)

        draw.DrawText(text, "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            bgCol,
            TEXT_ALIGN_CENTER
        )
        draw.DrawText(text, "CMBFontSmall",
            pos[1],
            pos[2] + (size[2] / 2),
            textCol,
            TEXT_ALIGN_CENTER
        )
    end)

    net.Receive("OverwatchDirective_combine", function(len)
        local msg = net.ReadString()

        directive = msg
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

    COMBINE_HUD:AddScreenspaceEffect("CombineNVG_Screenspace", function()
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

    function COMBINE_HUD:Think()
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

function COMBINE_HUD:New(moduleName, uniqueID, description)
    error(string.format("The module %s is a leaf class.", self.moduleName))
end