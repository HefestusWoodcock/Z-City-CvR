ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["respawn"] = ZBox.Plugins["respawn"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["respawn"]

PLUGIN.Name = "Respawn"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = {
    enabled = {
        value = 1,
        helptext = "Enables the respawn plugin for players with assigned classes.",
        min = 0,
        max = 1
    },
    time = {
        value = 10,
        helptext = "The amount of time that needs to pass before a player can respawn.",
        min = 0,
        max = 300
    }
}
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = {}
local Hook = PLUGIN.Hooks

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")

local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}

local classRespawnTimes = { }

local function ResetClassRespawnTime(classId) 
    if DISABLED_CLASSES[classId] then return end

    local baseTime = ConVars.time:GetInt()
    classRespawnTimes[classId] = baseTime

    return baseTime
end

local function SetClassRespawnTime(classId, time)
    if DISABLED_CLASSES[classId] then return end

    classRespawnTimes[classId] = time

    return time
end

local function GetClassRespawnTime(classId) 
    if DISABLED_CLASSES[classId] then return end

    local time = classRespawnTimes[classId]

    return time
end

local function ClearPlayerRespawnTime(ply) 
    ply.respawnAt = nil
end

local function SetPlayerRespawnTime(ply) 
    local classId = ply.PlayerClassName
    local classTime = GetClassRespawnTime(classId)
    if not classTime then return end
    local respawnTime = CurTime() + classTime
    

    ply.respawnAt = respawnTime
end

local function GetPlayerRespawnTime(ply) 
    local respawnTime = ply.respawnAt

    return respawnTime
end

function Hook.PlayerDeath(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    SetPlayerRespawnTime(ply)
end

function Hook.PlayerDeathThink(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    local respawnTime = GetPlayerRespawnTime(ply)
    if not respawnTime or CurTime() >= respawnTime then 
        return
    end

    return true
end

function Hook.PlayerSpawn(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    ClearPlayerRespawnTime(ply)
end

function Hook.ZBoxStart()
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    local classes = registry:GetAllPlayerClasses()
    for classId, _ in pairs(classes) do 
        ResetClassRespawnTime(classId)
    end

    SetGlobalBool("zbox_respawn_enabled", true)
    cvars.AddChangeCallback(ConVars.enabled:GetName(), function(_, oldValue, newValue)
        if oldValue == newValue then return end

        local enabled = tobool(newValue)
        if enabled then 
            SetGlobalBool("zbox_respawn_enabled", true)
        else 
            SetGlobalBool("zbox_respawn_enabled", false)
        end
    end, ConVars.enabled:GetName() .. "_callback")
end

function Hook.ZBoxEnd()
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    SetGlobalBool("zbox_respawn_enabled", false)

    cvars.RemoveChangeCallback(ConVars.enabled:GetName(), ConVars.enabled:GetName() .. "_callback")
end

COMMANDS.setrespawntime = {
    function(ply, args)
        local baseTime = ConVars.time
        local min, max = baseTime:GetMin(), baseTime:GetMax()
        local time = tonumber(args[1])
        if not time then 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "No <time : number> argument given.")
            return
        elseif time < min or time > max then 
            local postfix =  time < min and "low"  or "high"
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ",
                color_white, "Given timer is too ", postfix, ".")
            return
        end

        baseTime:SetInt(time)
        ply:zChatPrint(
            Color(0, 200, 0), "[SUCCESS] ", 
            color_white, "The base time for respawning has been set to ", time, ".")
    end,
    1
}

COMMANDS.setclassrespawntime = {
    function(ply, args) 
        local classId = string.lower(args[1] or "")
        if classId == "" then 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "No <classID : string> argument given.")
            return
        end
        
        local class = registry:GetPlayerClass(classId)
        if not class then 
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "Class `", classId, "` does not exist.")
            return 
        elseif DISABLED_CLASSES[classId] then
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Cannot set a respawn time for this class.")
            return
        end

        local baseTime = ConVars.time
        local min, max = baseTime:GetMin(), baseTime:GetMax()
        local time = tonumber(args[2])
        if not time then 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "No <time : number> argument given.")
            return
        elseif time < min or time > max then 
            local postfix =  time < min and "low"  or "high"
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ",
                color_white, "Given timer is too ", postfix, ".")
            return
        end

        SetClassRespawnTime(classId, time)
        ply:zChatPrint(
            Color(0, 200, 0), "[SUCCESS] ", 
            color_white, "The respawn time for `", classId, "` has been set to ", time, ".")
    end,
    1
}

COMMANDS.resetrespawntimes = {
    function(ply, args) 
        for classId, _ in pairs(classRespawnTimes) do 
            ResetClassRespawnTime(classId)
        end

        local baseTime = ConVars.time:GetInt()
        ply:zChatPrint(
            Color(0, 200, 0), "[SUCCESS] ", 
            color_white, "The respawn times for all classes has been set to the base amount (", baseTime, ").")
    end,
    1
}