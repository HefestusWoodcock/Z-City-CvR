---@type PLAYER_CLASS
local PLAYER_CLASS = hg.player_class
---@type CLASS_MODULE
local CLASS_MODULE = hg.module:GetType("class_module")

---@class GAMEMASTER : PLAYER_CLASS
local GAMEMASTER = PLAYER_CLASS:New(
    "Gamemaster",
    "gamemaster",
    "The lordship of the game.")

GAMEMASTER.subClasses = {
    default = true
}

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

---@warning This is a leaf class, and as such, no new object can be instantiated.
GAMEMASTER.new = function()
    error(string.format("The class object %s is a leaf class.", self.className))
end