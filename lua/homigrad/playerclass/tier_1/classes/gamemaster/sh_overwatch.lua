---@type PLAYER_CLASS
local PLAYER_CLASS = hg.player_class
---@type CLASS_MODULE
local CLASS_MODULE = hg.module:GetType("class_module")
local CHAT_COMMANDS = hg.commands or {}

---@class OVERWATCH : PLAYER_CLASS
local OVERWATCH = PLAYER_CLASS:New(
    "Overwatch",
    "overwatch",
    "The lordship of the Combine.")

OVERWATCH.subClasses = {
    default = true
}
OVERWATCH.moduleLoadOrder = {
    "class_hud"
}

CLASS_MODULE:GetRegistered("class_hud")
            :GetRegistered("overwatch_hud")
            :Attach(OVERWATCH)

OVERWATCH.CanUseDefaultPhrase = false
OVERWATCH.CanEmitRNDSound = false
OVERWATCH.CanUseGestures = false

local COMBINE_CLASSES = {
    combine = true,
    civpro = true
}

---@type CLASS_SQUADS
local combineSquads = PLAYER_CLASS:GetClass("combine"):GetModule("class_squads")
---@type CLASS_SQUADS
local civSquads = PLAYER_CLASS:GetClass("civpro"):GetModule("class_squads")


if CLIENT then

    ---Draws a menu to select squad(s) and push over a directive.
    ---@param squads table<string, Squad>
    ---@param func function
    function OVERWATCH:DrawSquadMenu(squads, func)
        return
    end

    ---Draws a menu to select active unit(s) and push over a directive.
    ---@param players Player[]
    function OVERWATCH:DrawUnitMenu(players)
        return
    end

    CHAT_COMMANDS["/broadcast"] = {
        func = function(msg, ply)
            if ply.PlayerClassName ~= "overwatch" then return end
            local squads = combineSquads:GetAllSquads()

            ---@param selection Squad[]
            OVERWATCH:DrawSquadMenu(squads, function(selection)
                for _, squad in ipairs(selection) do 
                    for _, member in ipairs(squad.members) do 
                        net.Start("OverwatchBroadcast")
                            net.WritePlayer(member)
                            net.WriteString(msg)
                        net.SendToServer()
                    end
                end
            end)
        end,
        noPrint = true
    }
    CHAT_COMMANDS["/directive"] = { 
        func = function(msg, ply)
            if ply.PlayerClassName ~= "overwatch" then return end
            local squads = combineSquads:GetAllSquads()

            ---@param selection Squad[]
            OVERWATCH:DrawSquadMenu(squads, function(selection)
                for _, squad in ipairs(selection) do 
                    for _, member in ipairs(squad.members) do 
                        net.Start("OverwatchDirective")
                            net.WritePlayer(member)
                            net.WriteString(msg)
                        net.SendToServer()
                    end
                end
            end)
        end,
        noPrint = true
    }
    CHAT_COMMANDS["/cleardirective"] = {
        func = function(msg, ply)
            if ply.PlayerClassName ~= "overwatch" then return end
            local squads = combineSquads:GetAllSquads()

            ---@param selection Squad[]
            OVERWATCH:DrawSquadMenu(squads, function(selection)
                for _, squad in ipairs(selection) do 
                    for _, member in ipairs(squad.members) do 
                        net.Start("OverwatchDirective")
                            net.WritePlayer(member)
                            net.WriteString("NONE")
                        net.SendToServer()
                    end
                end
            end)
        end,
        noPrint = true
    }

else 

    util.AddNetworkString("OverwatchBroadcast")
    util.AddNetworkString("OverwatchDirective")

    net.Receive("OverwatchDirective", function(len, ply)
        if not ply.PlayerClassName == OVERWATCH.uniqueID then return end
    
        local unit = net.ReadPlayer()
        local msg = net.ReadString()

        local classID = unit.PlayerClassName
        if not COMBINE_CLASSES[classID] then return end

        net.Start("OverwatchDirective_combine")
            net.WriteString(msg)
        net.Send(unit)
    end)

    net.Receive("OverwatchBroadcast", function(len, ply)
        if not ply.PlayerClassName == OVERWATCH.uniqueID then return end
    
        local unit = net.ReadPlayer()
        local msg = net.ReadString()

        local classID = unit.PlayerClassName
        if not COMBINE_CLASSES[classID] then return end

        net.Start("HGNotificate")
            net.WriteString(msg)
            net.WriteColor(Color(0, 220, 220, 230))
        net.Send(unit)
    end)

    local ALLOWED_CLASSES = {
        civpro = true,
        combine = true,
        overwatch = true,
        gamemaster = true
    }

    local function CanListen(speaker, listener, isChat)
        if not IsValid(speaker) or not IsValid(listener) then 
            return false
        end

        local sClassID = speaker.PlayerClassName
        if sClassID ~= OVERWATCH.uniqueID then return false end

        local lClassID = listener.PlayerClassName
        if not ALLOWED_CLASSES[lClassID] then return false end

        local canListen = listener:Alive() and not listener.organism.otrub
        if not canListen then
            return false
        end

        return true
    end

    local function ParseText(text)
        local txt = text[1]
        local prefix = txt:sub(1, 1)
        if prefix ~= "/" then
            return text 
        end

        local split = string.Split(txt, " ")
        txt = table.concat(split, " ", 2)
        text[1] = txt

        return text
    end

    ---Speaker: Overwatch
    ---Listener: Combine
    hook.Add("CanListenOverride", "TAC-Radio Overwatch", function(speaker, listener, isChat, teamOnly, text)
        local sClassID = speaker.PlayerClassName
        if sClassID ~= OVERWATCH.uniqueID then return end

        if CanListen(speaker, listener, isChat) then
            if isChat then
                local txt = ParseText({ text } )[1]
                if txt == nil or txt == "" then return end

                if listener.PlayerClassName == "combine" then 
                    listener:zChatPrint(
                        Color(0, 200, 250),
                        "[TAC-3 | OVERWATCH -> GROUND-UNITS]",
                        " <:: ",
                        txt,
                        " ::>"
                    )
                elseif listener.PlayerClassName == "civpro" then 
                    listener:zChatPrint(
                        Color(0, 200, 250),
                        "[TAC-3 | DISPATCH -> PROTECTION-TEAMS]",
                        " <:: ",
                        txt,
                        " ::>"
                    )
                else 
                    listener:zChatPrint(
                        Color(0, 200, 250),
                        "[TAC-3 | OVERWATCH]",
                        " <:: ",
                        txt,
                        " ::>"
                    )
                end
                
                return false
            else
                return true, false
            end
        else
            return false
        end
    end)

    hook.Add("ModulateSpeakerVoice", "Overwatch Encryption", function(listener, speaker)
        if speaker == listener then return end
        local sClassID = speaker.PlayerClassName
        if sClassID ~= OVERWATCH.uniqueID then return end
        local lClassID = listener.PlayerClassName or "default"

        if ALLOWED_CLASSES[lClassID] == nil then
            eightbit.SetShouldHearEffect(listener:UserID(), speaker:UserID(), true)
        else
            eightbit.SetShouldHearEffect(listener:UserID(), speaker:UserID(), false)
        end
    end)

end

function OVERWATCH:SetDisposition(player)
    for _, npc in ipairs(ents.FindByClass("npc_*")) do
        if not npc:IsNPC() then continue end
        npc:AddEntityRelationship(player, D_LI, 0)
        npc:ClearEnemyMemory()
    end

    local index = player:EntIndex()
    hook.Add( "OnEntityCreated", "relation_shipdo" .. index, function( ent )
        if not IsValid(player) then 
            hook.Remove("OnEntityCreated", "relation_shipdo" .. index) 
            return 
        end
        if (ent:IsNPC()) and not ent.IsRelationProbe then
            ent:AddEntityRelationship(player, D_LI, 0)
            ent:ClearEnemyMemory()
        end
    end )
end

function OVERWATCH:ResetDisposition(player)
    for _, npc in ipairs(ents.FindByClass("npc_*")) do
        if not npc:IsNPC() then continue end
        local disp, prio = npc:GetBaseDisposition(player)

        npc:AddEntityRelationship(player, disp, prio)
        npc:ClearEnemyMemory()
    end

    hook.Remove("OnEntityCreated", "relation_shipdo" .. player:EntIndex())
end

local color = Color(0,220,220)
function OVERWATCH:On(player, data)
    if SERVER then
        player.oldName = player:GetNWString("PlayerName")
        player:SetNWString("PlayerName", "OVERWATCH")
        player:SetPlayerColor(color:ToVector())

        player:Give("weapon_physgun")
        player:Give("gmod_tool")

        if not player.cloak then COMMANDS.zc_cloak[1](player) end
        if not player.organism.godmode then COMMANDS.zc_god[1](player) end

        eightbit.EnableEffect(player:UserID(), 51694)
    end

    self:Super("On", player, data)
end

function OVERWATCH:Off(player)
    if SERVER then
        local name = player.oldName
        player.oldName = nil
        player:SetNWString("PlayerName", name or player:GetNWSring("PlayerName"))

        player:StripWeapon("weapon_physgun")
        player:StripWeapon("gmod_tool")

        if player.cloak then COMMANDS.zc_cloak[1](player) end
        if player.organism.godmode then COMMANDS.zc_god[1](player) end

        eightbit.ClearPlayer(player:UserID())
    end

    self:Super("Off", player)   
end

---@warning This is a leaf class, and as such, no new object can be instantiated.
OVERWATCH.new = function()
    error(string.format("The class object %s is a leaf class.", self.className))
end