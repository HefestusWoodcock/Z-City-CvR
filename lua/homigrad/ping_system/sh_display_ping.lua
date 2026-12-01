--- Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=3077675962

_G.PING_TYPES = {
    ["default"] = {
        mat = Material("materials/ping/def.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    },
    ["enemy"] = {
        mat = Material("materials/ping/target.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/combine_gunship/gunship_ping_search.wav")
    },
    ["defend"] = {
        mat = Material("materials/ping/defend.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    },
    ["look"] = {
        mat = Material("materials/ping/look.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    },
    ["attack"] = {
        mat = Material("materials/ping/attack.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    },
    ["supply"] = {
        mat = Material("materials/ping/supply.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    },
    ["assist"] = {
        mat = Material("materials/ping/assist.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    },
    ["missing"] = {
        mat = Material("materials/ping/missing.png"),
        color = Color(255, 255, 255, 255),
        sound = Sound("npc/metropolice/vo/off2.wav")
    }
}

if SERVER then
    local PingTime = CreateConVar("pingsystem_time", 5, FCVAR_NOTIFY + FCVAR_ARCHIVE, "Sets time for pings before they expire. (SERVER SETTING)", 5, 60)
    local function CollectPings()
        local PingData = {} 
        for _, ent in ipairs(ents.FindByClass("ent_ping_marker")) do
            local pingindex = ent:EntIndex()
            local data = {
                pos = ent:GetPos(),
                classID = ent:GetClassID(),
                type = ent:GetPingType(),
                who = ent:GetCreator():Nick()
            }
            PingData[pingindex] = data
        end

        return PingData
    end

    util.AddNetworkString("UpdatePingData")

    local function SendPingDataToClients()
        local PingData = CollectPings()
        
        net.Start("UpdatePingData")
            net.WriteTable(PingData)
        net.Broadcast()
    end

    local tickInterval = 0.5
    local lastTickUpdate = 0
    hook.Add("Tick", "UpdatePingDataHook", function()
        if CurTime() - lastTickUpdate < tickInterval then return end
        lastTickUpdate = CurTime()

        SendPingDataToClients()
    end)
end

if CLIENT then

    local COMBINE_CLASSES = {
        overwatch = true,
        combine = true,
        civpro = true
    }

    local REBEL_CLASSES = {
        rebel = true,
        refugee = true,
        citizen = true,
        insurgent = true
    }

    local PingData = {}
    local ArrowPing = Material("materials/ping/arrow.png")

    local function CalculateDistanceToPing( units, speed )
        local unit = 6
        if ( unit == 1 ) then // Kilometres/Kilometry
            if ( speed ) then return units * 1.905 / 100000 * 3600 end
            return units * 1.905 / 100000
        elseif ( unit == 2 ) then // Meters/Metry
            return units * 1.905 / 100
        elseif ( unit == 3 ) then // Centimetres/Centymetry
            return units * 1.905
        elseif ( unit == 4 ) then // Miles/Mile
            if ( speed ) then return units * ( 1 / 16 ) / 5280 * 3600 end
            return units * ( 1 / 16 ) / 5280
        elseif ( unit == 5 ) then // Inch/Cal
            return units * 0.75
        elseif ( unit == 6 ) then // Foot/Stopa
            return units * ( 1 / 16 )
        end
    
        return units
    end

    local function DisplayPings()
        local ply = LocalPlayer()
        local plycolor = team.GetColor(ply:Team())
        local classID = ply.PlayerClassName or "default"

        local HalfScreenX = ScrW() / 2
        local HalfScreenY = ScrH() / 2
        local PingArrowRadius = ScrH() * 0.46
        local PingRadius = math.max(ScrW(), ScrH())

        local SurfaceColor = surface.SetDrawColor
        local SurfaceMaterial = surface.SetMaterial
        local SurfaceDrawTexturedRectRotated = surface.DrawTexturedRectRotated
        local DrawSimpleText = draw.SimpleText

        for pingindex, ping in pairs(PingData) do
            ---@type ent_ping_marker
            local validping = Entity(pingindex)
            if IsValid(validping)
                and ( classID == "gamemaster" or classID == ping.classID
                or ( COMBINE_CLASSES[classID] and COMBINE_CLASSES[ping.classID] )
                or ( REBEL_CLASSES[classID] and REBEL_CLASSES[ping.classID] ) )  then

                ---@type Vector
                local PingPos = ping.pos
                local pingdist = math.floor(CalculateDistanceToPing(ply:GetPos():Distance(PingPos)))
                local PingScreen = PingPos:ToScreen()
                local PingType = ping.type
                local Owner = ping.who
                local OnScreenPingPosition = math.atan2(PingScreen.y - HalfScreenY, PingScreen.x - HalfScreenX)
                local PingArrowRotation = math.NormalizeAngle(0 - math.deg(OnScreenPingPosition))
                local PingX = HalfScreenX + math.cos(OnScreenPingPosition) * PingRadius
                local PingY = HalfScreenY + math.sin(OnScreenPingPosition) * PingRadius

                local margin = 50
                local arrowMargin = 25

                if math.abs(math.cos(OnScreenPingPosition)) * PingRadius > math.abs(math.sin(OnScreenPingPosition)) * PingRadius then
                    PingX = math.Clamp(PingX, margin, ScrW() - margin)
                    PingY = HalfScreenY + math.sin(OnScreenPingPosition) * ((PingX - HalfScreenX) / math.cos(OnScreenPingPosition))
                else
                    PingY = math.Clamp(PingY, margin, ScrH() - margin)
                    PingX = HalfScreenX + math.cos(OnScreenPingPosition) * ((PingY - HalfScreenY) / math.sin(OnScreenPingPosition))
                end

                local ClampedX = math.Clamp(PingX, margin, ScrW() - margin)
                local ClampedY = math.Clamp(PingY, margin, ScrH() - 200)
                
                if PingX ~= ClampedX then
                    PingX = ClampedX
                    PingY = HalfScreenY + math.sin(OnScreenPingPosition) * ((PingX - HalfScreenX) / math.cos(OnScreenPingPosition))
                end
            
                if PingY ~= ClampedY then
                    PingY = ClampedY
                    PingX = HalfScreenX + math.cos(OnScreenPingPosition) * ((PingY - HalfScreenY) / math.sin(OnScreenPingPosition))
                end

                PingX = math.Clamp(PingX, margin, ScrW() - margin)
                PingY = math.Clamp(PingY, margin, ScrH() - margin)

                local PingArrowX = PingX + math.cos(OnScreenPingPosition) * arrowMargin
                local PingArrowY = PingY + math.sin(OnScreenPingPosition) * arrowMargin

                if (PingScreen.x < 0 or PingScreen.x > ScrW() or PingScreen.y < 0 or PingScreen.y > ScrH()) then
                    SurfaceColor(PING_TYPES[PingType].color)
                    SurfaceMaterial(PING_TYPES[PingType].mat)
                    SurfaceDrawTexturedRectRotated(PingX, PingY, 35, 35, 0)
                    SurfaceColor(255,255,255,255)
                    SurfaceMaterial(ArrowPing)
                    SurfaceDrawTexturedRectRotated(PingArrowX, PingArrowY, 35, 35, PingArrowRotation - 90)
                    if PingY < 800 then
                        draw.SimpleTextOutlined(pingdist, "TargetID", PingX, PingY + 25, PING_TYPES[PingType].color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 0.5, Color(0,0,0, 255))
                    else
                        draw.SimpleTextOutlined(pingdist, "TargetID", PingX, PingY - 25, PING_TYPES[PingType].color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 0.5, Color(0,0,0, 255))
                    end
                else
                    SurfaceColor(PING_TYPES[PingType].color)
                    SurfaceMaterial(PING_TYPES[PingType].mat)
                    SurfaceDrawTexturedRectRotated(PingScreen.x, PingScreen.y, 35, 35, 0)
                    draw.SimpleTextOutlined(pingdist, "TargetID", PingScreen.x, PingScreen.y + 25, PING_TYPES[PingType].color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 0.5, Color(0,0,0, 255))
                end

                if not validping.PingSoundPlayed then
                    --[[
                    if Owner ~= ply:Nick() then
                        chat.AddText(Color(plycolor.r, plycolor.g, plycolor.b, 255), Owner, Color(255,255,255), " marked a location.")
                    else
                        chat.AddText(Color(plycolor.r, plycolor.g, plycolor.b, 255), "You", Color(255,255,255), " marked a location.")
                    end]]
                    validping.PingSoundPlayed = true
                    surface.PlaySound(PING_TYPES[PingType].sound)
                end
            end
        end
    end
    
    net.Receive("UpdatePingData", function()
        PingData = net.ReadTable()
    end)

    hook.Add("HUDPaint", "DisplayTeamPings", DisplayPings)
end
