---@class GAMEMASTER : PLAYER_CLASS
local GAMEMASTER = hg.player_class:New(
    "gamemaster",
    "Gamemaster",
    "The lordship over the game."
)

GAMEMASTER.CanUseDefaultPhrase = false
GAMEMASTER.CanEmitRNDSound = false
GAMEMASTER.CanUseGestures = false

function GAMEMASTER:SetDisposition(player)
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

function GAMEMASTER:ResetDisposition(player)
    for _, npc in ipairs(ents.FindByClass("npc_*")) do
        if not npc:IsNPC() then continue end
        local disp, prio = npc:GetBaseDisposition(player)

        npc:AddEntityRelationship(player, disp, prio)
        npc:ClearEnemyMemory()
    end

    hook.Remove("OnEntityCreated", "relation_shipdo" .. player:EntIndex())
end

function GAMEMASTER:On(player, data)
    self:Super("On", player, data)

    if SERVER then 
        if not player.cloak then COMMANDS.zc_cloak[1](player) end
        if not player.organism.godmode then COMMANDS.zc_god[1](player) end

        player:Give("weapon_physgun")
        player:Give("gmod_tool")
    end
end

function GAMEMASTER:Off(player)
    self:Super("Off", player)    

    if SERVER then 
        if player.cloak then COMMANDS.zc_cloak[1](player) end
        if player.organism.godmode then COMMANDS.zc_god[1](player) end

        player:StripWeapon("weapon_physgun")
        player:StripWeapon("gmod_tool")
    end
end