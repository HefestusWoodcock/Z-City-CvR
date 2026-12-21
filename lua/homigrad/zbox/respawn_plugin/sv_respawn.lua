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
        helptext = "Enables disabling respawn when ticket count is at 0 (or lower).",
        min = 0,
        max = 1
    },
    time = {
        value = 30,
        helptext = "The amount of time that needs to pass before a player can respawn.",
        min = 0,
        max = 300
    }
}
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = {}
local Hook = PLUGIN.Hooks

local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}

local classRespawnTimes = { }

local function ClearPlayerRespawnTime(ply) 
    ply.respawnAt = nil
end

local function SetPlayerRespawnTime(ply) 
    local classId = ply.PlayerClassName
    local classTime = classTimers[classId]
    if not classTime then return end
    local respawnTime = CurTime() + classTime
    

    ply.respawnAt = respawnTime
end

local function GetPlayerRespawnTime(ply) 
    local respawnTime = ply.respawnAt

    return respawnTime
end

function Hook.PlayerDeath(ply)
    SetPlayerRespawnTime(ply)
end

function Hook.PlayerDeathThink(ply)
    local respawnTime = GetPlayerRespawnTime(ply)
    if not respawnTime or CurTime() >= respawnTime then 
        return
    end

    return true
end

function Hook.PlayerSpawn(ply)
    ClearPlayerRespawnTime(ply)
end

function Hook.ZBoxStart()
    ---@type PLAYER_CLASS_REGISTRY
    local registry = hg.registry:GetInstance("player_class")
    local classes = registry:GetAllPlayerClasses()

    local time = ConVars.time:GetInt()
    for classId, _ in pairs(classes) do 
        if DISABLED_CLASSES[classId] then continue end

        classTimers[classId] = time
    end

    PrintTable(classTimers)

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
    classTimers = { }

    SetGlobalBool("zbox_respawn_enabled", false)

    cvars.RemoveChangeCallback(ConVars.enabled:GetName(), ConVars.enabled:GetName() .. "_callback")
    PrintTable(classTimers)
end