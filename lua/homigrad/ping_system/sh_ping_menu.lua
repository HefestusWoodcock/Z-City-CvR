--- Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=3077675962

if SERVER then
    util.AddNetworkString("SendPingPosition")

    net.Receive("SendPingPosition", function(len, ply)
        local pingPos = net.ReadVector()
        local pingType = net.ReadString()
        local classID = net.ReadString()
        local lifetime = net.ReadUInt(6)
        local HitNonWorld = net.ReadBool()

        local pingMarker = ents.Create("ent_ping_marker")
        pingMarker:SetPos(pingPos)
        pingMarker:SetCreator(ply)
        pingMarker:SetPingType(pingType)
        pingMarker:SetClassID(classID)
        pingMarker:SetLifetime(CurTime() + lifetime)

        if HitNonWorld then
            local entIndex = net.ReadUInt(16)
            local hitEnt = Entity(entIndex)
            pingMarker:SetParent(IsValid(hitEnt) and hitEnt or nil)
        end

        pingMarker:Spawn()

        --[[
        net.Start("VManip_SimplePlay")
        net.WriteString("PingFinger")
        net.Send(Anim)
        ]]
    end)
end


if CLIENT then

    local pingLife = CreateClientConVar("hg_ping_life", 15, true, false, "Sets how long a placed ping will live for.", 0, 60)

    local pingDelay = 1
    local lastPing = 0
    ---@param ply Player
    ---@param pingType string
    ---@param classID string
    ---@param pingLife number
    local function PingMarker(ply, pingType, classID, pingLife)
        if CurTime() - lastPing < pingDelay then return end
        lastPing = CurTime()

        local tr = util.TraceLine({
            start = ply:EyePos(),
            endpos = ply:EyePos() + ply:GetAimVector() * 100000,
            filter = ply
        })

        net.Start("SendPingPosition")
            net.WriteVector(tr.HitPos)
            net.WriteString(pingType)
            net.WriteString(classID)
            net.WriteUInt(pingLife, 6)
            net.WriteBool(tr.HitNonWorld)
            if tr.HitNonWorld then
                local ent = tr.Entity
                net.WriteUInt(ent:EntIndex(), 16)
            end
        net.SendToServer()
    end

    local PingMenu = nil
    local pingDefMat = Material("materials/ping/def.png")
    local pingEnemyMat = Material("materials/ping/target.png")
    local pingDefendMat = Material("materials/ping/defend.png")
    local pingLookMat = Material("materials/ping/look.png")
    local pingAttackMat = Material("materials/ping/attack.png")
    local pingSupplyMat = Material("materials/ping/supply.png")
    local pingAssistMat = Material("materials/ping/assist.png")
    local pingMissingMat = Material("materials/ping/missing.png")

    function CreatePingMenu()
        local User = LocalPlayer()
        local classID = User.PlayerClassName or "default"

        local frame = vgui.Create("DPanel")
        frame:SetSize(300, 300)
        frame:Center()
        frame:MakePopup()
        frame:SetAlpha(150)
        frame:SetKeyboardInputEnabled(false)
        frame:SetBackgroundColor(Color(50,50,50))

        local pingDef = vgui.Create("DImageButton", frame)
        pingDef:SetMaterial(pingDefMat)
        pingDef:SetSize(50, 50)
        pingDef:SetPos(frame:GetWide() / 2 - pingDef:GetWide() / 2, 10)
        pingDef.DoClick = function()
            PingMarker(User, "default", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        local pingEnemy = vgui.Create("DImageButton", frame)
        pingEnemy:SetMaterial(pingEnemyMat)
        pingEnemy:SetSize(50, 50)
        pingEnemy:SetPos(frame:GetWide() / 2 - pingEnemy:GetWide() / 2, 230)
        pingEnemy.DoClick = function()
            PingMarker(User, "enemy", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end   

        local pingDefend = vgui.Create("DImageButton", frame)
        pingDefend:SetMaterial(pingDefendMat)
        pingDefend:SetSize(50, 50)
        pingDefend:SetPos(frame:GetWide() / 2 + 90, 125)
        pingDefend.DoClick = function()
            PingMarker(User, "defend", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        local pingLook = vgui.Create("DImageButton", frame)
        pingLook:SetMaterial(pingLookMat)
        pingLook:SetSize(50, 50)
        pingLook:SetPos(frame:GetWide() / 2 - 140, 125)
        pingLook.DoClick = function()
            PingMarker(User, "look", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        local pingAttack = vgui.Create("DImageButton", frame)
        pingAttack:SetMaterial(pingAttackMat)
        pingAttack:SetSize(50, 50)
        pingAttack:SetPos(frame:GetWide() / 2 + 90, 10)
        pingAttack.DoClick = function()
            PingMarker(User, "attack", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        local pingSupply = vgui.Create("DImageButton", frame)
        pingSupply:SetMaterial(pingSupplyMat)
        pingSupply:SetSize(50, 50)
        pingSupply:SetPos(frame:GetWide() / 2 - 140, 10)
        pingSupply.DoClick = function()
            PingMarker(User, "supply", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        local pingAssist = vgui.Create("DImageButton", frame)
        pingAssist:SetMaterial(pingAssistMat)
        pingAssist:SetSize(50, 50)
        pingAssist:SetPos(frame:GetWide() / 2 - 140, 230)
        pingAssist.DoClick = function()
            PingMarker(User, "assist", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        local pingMissing = vgui.Create("DImageButton", frame)
        pingMissing:SetMaterial(pingMissingMat)
        pingMissing:SetSize(50, 50)
        pingMissing:SetPos(frame:GetWide() / 2 + 90, 230)
        pingMissing.DoClick = function()
            PingMarker(User, "missing", classID, pingLife:GetInt())
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
            frame:Remove()
        end

        return frame
    end

    function OpenPingMenu(ply)
        if not IsValid(PingMenu) then
            PingMenu = CreatePingMenu()
        end
    end

    function ClosePingMenu(ply)
        if IsValid(PingMenu) then
            PingMenu:Remove()
            surface.PlaySound("weapons/ar2/ar2_empty.wav")
        end
    end

    concommand.Add("+pingmenu", function(ply, command, arguments)
        OpenPingMenu(ply)
        surface.PlaySound("common/wpn_select.wav")
    end)

    concommand.Add("-pingmenu", function(ply, command, arguments)
        ClosePingMenu(ply)
    end)

    --QuickPings
    concommand.Add("quickping_def", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "default", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

    concommand.Add("quickping_enemy", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "enemy", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

    concommand.Add("quickping_defend", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "defend", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

    concommand.Add("quickping_look", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "look", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

    concommand.Add("quickping_supply", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "supply", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

    concommand.Add("quickping_assist", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "assist", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

    concommand.Add("quickping_missing", function(ply, command, arguments)
        PingMarker(LocalPlayer(), "missing", LocalPlayer().PlayerClassName or "default", pingLife:GetInt())
    end)

end