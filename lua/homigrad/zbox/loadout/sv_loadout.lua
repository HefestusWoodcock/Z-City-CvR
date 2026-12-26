ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["loadout"] = ZBox.Plugins["loadout"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["loadout"]

PLUGIN.Name = "Loadout"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = PLUGIN.ConVars or { }
local ConVars = PLUGIN.ConVars
---@type ConVar
ConVars.enabled = {
    value = 1,
    helptext = "Enables loadout selection.",
    min = 0,
    max = 1
}
---@type ConVar
ConVars.save = {
    value = 1,
    helptext = "Saves and loads the point amount for each class:subclass pair.",
    min = 0,
    max = 1
}
---@type ConVar
ConVars.points = { 
    value = 20,
    helptext = "The amount of points each class:subclass pair starts with.",
    min = 0,
    max = 100
}

PLUGIN.Hooks = PLUGIN.Hooks or { }
local Hook = PLUGIN.Hooks

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}

local dir = "data_static/zbox/loadout/"

local loadouts = { }

function PLUGIN.GetClassLoadouts(classId)
    if DISABLED_CLASSES[classId] then return end

    local loadouts = loadouts[classId]

    return loadouts
end

function Hook.PostPlayerSpawn(ply)
    PLUGIN.GivePlayerLoadout(ply)
end

local function ReadClassLoadout(classId)
    if DISABLED_CLASSES[classId] then return end

    local fileName = dir .. classId .. ".json"
    local gamePath = "GAME"
    if not file.Exists(fileName, gamePath) then return end

    local json = file.Read(fileName, gamePath)
    local loadout = util.JSONToTable(json)

    return loadout
end

function PLUGIN.ReadLoadouts() 
    local classes = registry:GetAllPlayerClasses()
    for classId, _ in pairs(classes) do 
        local loadout = ReadClassLoadout(classId)
        loadouts[classId] = loadout
    end
end

function Hook.ZBoxStart() 
    PLUGIN.ReadLoadouts()
    PLUGIN.ReadPoints()
    PLUGIN.PlaceCaches()
end

function Hook.ZBoxEnd()
    PLUGIN.SavePoints()
end