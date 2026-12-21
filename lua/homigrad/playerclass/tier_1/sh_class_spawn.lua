if true then return end

---Disable diagnostics as this module will be turned into a Z-Box plugin.
---@diagnostic disable

---@type PLAYER_CLASS
local PLAYER_CLASS = hg.player_class
---@type CLASS_MODULE
local CLASS_MODULE = hg.module:GetType("class_module")

---@class CLASS_SPAWN : CLASS_MODULE
---@field spawns table<string, Entity[]>
local CLASS_SPAWN
    = CLASS_MODULE:New(
        "Class Spawn", 
        "class_spawn", 
        "A module used to crate spawn entities for class-specific spawn locations.")
CLASS_SPAWN.__index = CLASS_SPAWN

CLASS_SPAWN.spawns = {}

local keepSpawns = CreateConVar("hg_keep_spawns", 1, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Replaces the spawns when the map is cleaned", 0, 1)
local cooldownEnable = CreateConVar("hg_respawn_cooldown_enable", 0, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enable the respawn cooldown system.", 0, 1)

function CLASS_SPAWN:Attach(classInstance)
    local uniqueID = CLASS_SPAWN.uniqueID
    local classID = classInstance.uniqueID

    CreateConVar(
        "hg_respawn_timer_" .. classID, 
        30, 
        {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_PROTECTED}, 
        "Sets the respawn timer for a class.", 
        0, 300
    )

    self:Super("Attach", classInstance, uniqueID)
end

function CLASS_SPAWN:Init()
    
    if SERVER then 
        local tempSpawns = {}

        hook.Add("PreCleanupMap", "ClassSpawnPreClean", function()
            if not keepSpawns:GetBool() then return end

            for classID, spawns in pairs(self.spawns) do 
                tempSpawns[classID] = {}
                local classSpawns = tempSpawns[classID]
                for _, spawn in ipairs(spawns) do 
                    if not IsValid(spawn) then continue end

                    table.insert(classSpawns, { spawn:GetPos(), spawn:GetAngles() })
                end
            end
        end)

        hook.Add("PostCleanupMap", "ClassSpawnPostClean", function()
            if not keepSpawns:GetBool() then return end

            for classID, spawnData in pairs(tempSpawns) do 
                self.spawns[classID] = {}
                for _, tbl in ipairs(spawnData) do 
                    self:CreateClassSpawnEnt(classID, tbl[1], tbl[2])
                end
            end

            tempSpawns = {}
        end)

        hook.Add("PlayerSelectSpawn", "ClassSpawn", function(ply)
            local class = ply:GetPlayerClass()
            ---@type CLASS_SPAWN
            local attached = class:GetModule(self.uniqueID)
            if not attached then return end

            local spawn = self:RespawnLogic(class.uniqueID, ply)
            return spawn
        end)
    end

end

if SERVER then

    ---Creates a new `class_spawn` entity on the position given. 
    ---@param classID string
    ---@param pos Vector
    ---@param angle Angle
    function CLASS_SPAWN:CreateClassSpawnEnt(classID, pos, angle)
        local spawn = ents.Create("ent_class_spawn")

        spawn:SetPos(pos)
        spawn:SetAngles(angle)
        spawn:Spawn()

        classSpawns = self.spawns[classID] or {}
        if table.IsEmpty(classSpawns) then 
            self.spawns[classID] = classSpawns
        end
        table.insert(classSpawns, spawn)
    end

    function CLASS_SPAWN:PlayerDeath(player)
        if not cooldownEnable:GetBool() then return end

        local classID = player.PlayerClassName or "default"
        local conVar = GetConVar("hg_respawn_timer_" .. classID)

        player.respawnAt = classID == "default" and CurTime() or (CurTime() + conVar:GetFloat())
    end

    hook.Add("PlayerDeathThink","ClassStopRespawn",function(ply)
        local respawnAt = ply.respawnAt
        if not respawnAt then return end

        if CurTime() >= respawnAt then 
            ply.respawnAt = nil
            ply:Spawn()
        end
        return true
    end)

    hook.Add("PlayerSpawn", "ClassRespawnTimerReset", function(ply)
        ply.respawnAt = nil
    end)

    ---The respawn logic used for players of whose class this module is mounted on.
    ---@param classID string
    ---@param player Player
    ---@return ent_class_spawn spawn
    function CLASS_SPAWN:RespawnLogic(classID, player)
        local classSpawns = self.spawns[classID] or {}
        if table.IsEmpty(classSpawns) then return end
        
        local spawns = {}
        for i, spawn in ipairs(classSpawns) do
            if not IsValid(spawn) then
                classSpawns[i] = nil
                continue
            end 
            local tr = util.TraceHull({
                start = spawn:GetPos(),
                endpos = spawn:GetPos(),
                maxs = Vector(16, 16, 36),
                mins = Vector(-16, -16, 0),
                filter = spawn
            })
            if not tr.Hit then
                table.insert(spawns, spawn)
            end
        end
        if #spawns > 0 then 
            print("Valid Spawn Found")
            return spawns[math.random(1, #spawns)] 
        end

        player:zChatPrint(
            Color(255, 150, 0), "[WARNING] ", 
            color_white, "No valid spawns for class `" .. classID .. "` were found.")
    end

    COMMANDS.forcespawn = {
        function(ply, args)		
            local plyApply
            if #args > 0 then
                local plyTbl = player.GetListByName(args[2])
                if #plyTbl == 0 then 
                    ply:zChatPrint(
                        Color(255, 150, 0), "[WARNING] ", 
                        color_white, "No player with this nickname were found.")
                    return
                elseif #plyTbl > 1 then 
                    ply:zChatPrint(
                        Color(255, 150, 0), "[WARNING] ", 
                        color_white, "Too many players were found with a similar name.")
                    return
                end

                for _, ply2 in ipairs(plyTbl) do
                    plyApply = ply2
                end
            else 
                plyApply = ply
            end

            plyApply:Spawn()
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The player `" .. plyApply:Nick() .. "` has been respawned.")
        end,
        1
    }
    
    COMMANDS.keepspawns = {
        function(ply, args)
            if not ply:IsAdmin() then return end

            local bool
            if args[1] then 
                bool = tobool(args[1])
            else 
                bool = not keepSpawns:GetBool()
            end
            keepSpawns:SetBool(bool)

            local prefix = bool and "enabled" or "disabled"
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The keep spawns system has been " .. prefix ..  ".")
        end,
        0
    }

    COMMANDS.setspawnpoint = {
        function(ply, args)
            if not ply:IsAdmin() then return end

            local classID = string.lower(args[1] or "")
            if classID == "" then 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "No <classID : string> argument given.")
                return
            end
            
            local ok, class = pcall(PLAYER_CLASS.GetClass, PLAYER_CLASS, classID)
            if not ok or not class then 
                ply:zChatPrint(
                    Color(255, 0, 0), "[ERROR] ", 
                    color_white, "Class `" .. classID .. "` does not exist.")
                return 
            end
            if not class:GetModule(CLASS_SPAWN.uniqueID) then
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Class `" .. classID .. "`` does not have the `class_spawn` module mounted.")
                return
            end

            CLASS_SPAWN:CreateClassSpawnEnt(
                classID, 
                ply:GetPos() + Vector(0, 0, 1), 
                Angle(0, ply:EyeAngles().y, 0))
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "Spawn point for \'" .. class.className .. "\' has been placed.")
        end,
        0
    }

    COMMANDS.enablespawntimer = {
        function(ply, args)
            if not ply:IsAdmin() then return end

            local bool
            if args[1] then 
                bool = tobool(args[1])
            else 
                bool = not cooldownEnable:GetBool()
            end
            cooldownEnable:SetBool(bool)

            local prefix = bool and "enabled" or "disabled"
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The respawn timer system has been " .. prefix ..  ".")
        end,
        0
    }

    COMMANDS.setspawntimer = {
        function(ply, args)
            if not ply:IsAdmin() then return end
            
            local classID = string.lower(args[1] or "")
            if classID == "" then 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "No <classID : string> argument given.")
                return
            end
            
            local ok, class = pcall(PLAYER_CLASS.GetClass, PLAYER_CLASS, classID)
            if not ok or not class then 
                ply:zChatPrint(
                    Color(255, 0, 0), "[ERROR] ", 
                    color_white, "Class `" .. classID .. "` does not exist.")
                return 
            end
            if not class:GetModule(CLASS_SPAWN.uniqueID) then
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Class `" .. classID .. "`` does not have the `class_spawn` module mounted.")
                return
            end

            local spawnTimer = tonumber(args[2])
            if not spawnTimer then 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "No <time : number> argument given.")
                return
            elseif spawnTimer < 0 or spawnTimer > 300 then 
                local prefix =  spawnTimer < 0 and "low"  or "high"
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ",
                    color_white, "Given timer is too " .. prefix .. ".")
                return
            end

            local conVar = GetConVar("hg_respawn_timer_" .. classID)
            conVar:SetInt(spawnTimer)

            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The timer for \'" .. class.className .. "\' has been set to " .. tostring(spawnTimer) .. ".")
        end,
        0
    }

end

function CLASS_SPAWN:New(moduleName, uniqueID, description)
    error(string.format("The module %s is a leaf class.", self.moduleName))
end