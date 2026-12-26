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
ConVars.cache = { 
    value = 1,
    helptext = "Enables creation of caches on clean-up and map load.",
    min = 0,
    max = 1
}

PLUGIN.Hooks = PLUGIN.Hooks or { }
local Hook = PLUGIN.Hooks

local CACHE = "ent_supply_cache"
local dir = "data_static/zbox/loadout/caches/"

---@type table<string, { ent: ent_supply_cache, pos: Vector }[]>
local caches = { }

local function PlaceCache(classId, pos) 
    local cache = ents.Create(CACHE)
    cache:SetPos(pos)
    cache:SetPlayerClass(classId)
    cache:Spawn()

    local classCaches = caches[classId] or { }
    classCaches[#classCaches + 1] = { ent = cache, pos = pos }
    caches[classId] = classCaches
end

function PLUGIN.InCacheRadius(classId, pos, maxDist)
    local caches = caches[classId]
    if not caches then return end
    
    for _, entry in ipairs(caches) do 
        if not IsValid(entry.ent) then continue end
    
        local distSqr = entry.pos:DistToSqr(pos)
        if distSqr < maxDist then return true end
    end

    return false
end

function Hook.PostCleanupMap()
    local enabled = ConVars.enabled:GetBool() and ConVars.cache:GetBool()
    if not enabled then return end

    local old = caches
    caches = { }
    for classId, caches in pairs(old) do 
        for _, entry in ipairs(caches) do 
            PlaceCache(classId, entry.pos)
        end
    end 
end

local function ReadCachePositions(mapName)
    local maps = ZBox.Maps
    if not maps[mapName] then return { } end

    local fileName = dir .. mapName .. ".json"
    local gamePath = "GAME"
    if not file.Exists(fileName, gamePath) then return { } end

    local json = file.Read(fileName, gamePath)
    local mapData = util.JSONToTable(json)

    return mapData
end

function PLUGIN.PlaceCaches()
    local enabled = ConVars.cache:GetBool()
    if not enabled then return end

    local mapName = game:GetMap()
    local mapData = ReadCachePositions(mapName)

    for classId, caches in pairs(mapData) do 
        for _, pos in ipairs(caches) do 
            PlaceCache(classId, pos)
        end
    end
end