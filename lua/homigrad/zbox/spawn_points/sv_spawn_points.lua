ZBox = ZBox or { }
ZBox.Plugins = ZBox.Plugins or { }
ZBox.Plugins["spawn_points"] = ZBox.Plugins["spawn_points"] or { }

local PLUGIN = ZBox.Plugins["spawn_points"]

PLUGIN.Name = "Spawn Points"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = {
    enabled = {
        value = 1,
        helptext = "Enables custom spawn points for a map.",
        min = 0,
        max = 1
    },
    class_enabled = {
        value = 1,
        helptext = "Enables custom spawn points for specific classes.",
        min = 0,
        max = 1
    },
    cache_proximity = {
        value = 1,
        helptext = "Only allow those spawns that are near an active supply cache.",
        min = 0,
        max = 1
    }
}
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = { }
local Hook = PLUGIN.Hooks

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}
local ENEMY_CLASS = {
    rebel = "combine",
    combine = "rebel"
}
local LOADOUT = ZBox.Plugins["loadout"]
local CACHE_DIST =  1000 * 1000

local dir = "zbox/spawnpoints/"

local spawnPoints = { }
local classSpawnPoints = { }

---@param spawn ent_class_spawn
local function ValidateCache(classId, spawn) 
    local enabled = ConVars.cache_proximity:GetBool()
    if not enabled then return true end

    local pos = LOADOUT.GetFirstCache(classId)
    if isbool(pos) and not pos then return false end

    local dist = pos:DistToSqr(spawn:GetPos())
    if dist < CACHE_DIST then return false end

    return true
end

local function FindSpawnPoint(classId, spawnPoints) 
    if table.IsEmpty(spawnPoints) then return end
    
    local spawns = { }
    for i, spawn in ipairs(spawnPoints) do
        if not IsValid(spawn) then
            spawnPoints[i] = nil
            continue
        end 

        local tr = util.TraceHull({
            start = spawn:GetPos(),
            endpos = spawn:GetPos(),
            maxs = Vector(16, 16, 36),
            mins = Vector(-16, -16, 4),
            filter = spawn
        })

        if not tr.Hit and ValidateCache(classId, spawn) then
            spawns[i] = spawn
        end
    end

    if #spawns > 0 then return spawns[math.random(#spawns)] end
end

function Hook.PlayerSelectSpawn(ply)
    if not ConVars.enabled:GetBool() then return end

    local classId = ply.PlayerClassName
    local spawnPoints = spawnPoints
    if ConVars.class_enabled:GetBool() and not DISABLED_CLASSES[classId] then 
        spawnPoints = classSpawnPoints[classId] or spawnPoints
    end

    local spawn = FindSpawnPoint(classId, spawnPoints)
    return spawn
end

local function CreateSpawnPoint(pos, ang, ply)
    local spawn = ents.Create("ent_class_spawn")
    spawn:SetPos(pos)
    spawn:SetAngles(ang)
    spawn:Spawn()

    local index = #spawnPoints + 1
    spawnPoints[index] = spawn

    if ply then 
        undo.Create("Spawn Point")
            undo.AddEntity(spawn)
            undo.AddFunction(function(_, index) 
                table.remove(spawnPoints, index)
            end, index)
            undo.SetPlayer(ply)
        undo.Finish()
    end

    return spawn
end

local function CreateClassSpawnPoint(classId, pos, ang, ply)
    if DISABLED_CLASSES[classId] then return end
    local spawnPoints = classSpawnPoints[classId]
    if not spawnPoints then 
        spawnPoints = { }
        classSpawnPoints[classId] = spawnPoints
    end

    local spawn = ents.Create("ent_class_spawn")
    spawn:SetPos(pos)
    spawn:SetAngles(ang)
    spawn:Spawn()

    local index = #spawnPoints + 1
    spawnPoints[index] = spawn

    if ply then 
        undo.Create("Class Spawn Point")
            undo.AddEntity(spawn)
            undo.AddFunction(function(_, index) 
                table.remove(spawnPoints, index)
            end, index)
            undo.SetPlayer(ply)
        undo.Finish()
    end

    return spawn
end

local function GetSpawnPointsPos() 
    local mapData = { }

    local spawnPointsPos = { }
    for i, ent in ipairs(spawnPoints) do 
        if not IsValid(ent) then continue end
        spawnPointsPos[i] = { pos = ent:GetPos(), ang = ent:GetAngles() }
    end
    mapData.default = spawnPointsPos

    local classSpawnPointsPos = { }
    for classId, spawnPoints in pairs(classSpawnPoints) do
        local spawnPointsPos = { }
        for i, ent in ipairs(spawnPoints) do 
            if not IsValid(ent) then continue end
            spawnPointsPos[i] = { pos = ent:GetPos(), ang = ent:GetAngles() }
        end
        classSpawnPointsPos[classId] = spawnPointsPos
    end
    mapData.class = classSpawnPointsPos
    
    return mapData
end

local function PopulateSpawnPoints(mapData)
    if table.IsEmpty(mapData) then return end

    spawnPoints = { }
    classSpawnPoints = { }

    local spawnPointsPos = mapData.default
    for _, spawnPointData in ipairs(spawnPointsPos) do 
        local pos, ang = spawnPointData.pos, spawnPointData.ang
        CreateSpawnPoint(pos, ang)
    end

    local classSpawnPointsPos = mapData.class
    for classId, spawnPointsPos in pairs(classSpawnPointsPos) do 
        for _, spawnPointData in ipairs(spawnPointsPos) do 
            local pos, ang = spawnPointData.pos, spawnPointData.ang
            CreateClassSpawnPoint(classId, pos, ang)
        end
    end
end

local tempData = { }
function Hook.PreCleanupMap()
    if not ConVars.enabled:GetBool() then return end

    local mapData = GetSpawnPointsPos()
    tempData = mapData
end

function Hook.PostCleanupMap()
    if not ConVars.enabled:GetBool() then return end

    local mapData = tempData
    tempData = { }

    PopulateSpawnPoints(mapData)
end

local function ReadSpawnPoints(mapName)
    local maps = ZBox.Maps
    if not maps[mapName] then return { } end

    local fileName = dir .. mapName .. ".json"
    local gamePath = "DATA"
    if not file.Exists(fileName, gamePath) then return { } end

    local json = file.Read(fileName, gamePath)
    local mapData = util.JSONToTable(json)

    return mapData
end

local function WriteSpawnPoints(mapName) 
    local maps = ZBox.Maps
    if not maps[mapName] then return end

    local mapData = GetSpawnPointsPos()
    local content = util.TableToJSON(mapData, true)

    local tempName = dir .. mapName .. ".tmp" .. ".json"
    local fileName = dir .. mapName .. ".json"
    local gamePath = "DATA"
    file.CreateDir(dir)
    -- Protects from data corruption on interrupted write.

    file.Write(tempName, content)
    if file.Exists(fileName, gamePath) then file.Delete(fileName, gamePath) end
    file.Rename(tempName, fileName)
end

function Hook.ZBoxStart()
    if not ConVars.enabled:GetBool() then return end

    local mapName = game.GetMap()
    local mapData = ReadSpawnPoints(mapName)

    PopulateSpawnPoints(mapData)
end

function Hook.ZBoxEnd() 
    if not ConVars.enabled:GetBool() then return end

    local mapName = game.GetMap()

    WriteSpawnPoints(mapName)
end

COMMANDS.setspawn = {
    function(ply, args)
        local pos = ply:GetPos()
        local ang = Angle(0, ply:EyeAngles().y, 0)

        local spawn = CreateSpawnPoint(pos, ang, ply)
        if not IsValid(spawn) then 
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "Spawn point could not be placed.")
        else 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "Spawn point has been placed.")
        end
    end,
    0
}

COMMANDS.setclassspawn = {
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
                color_white, "Cannot place spawn points for this class.")
            return
        end

        local pos = ply:GetPos()
        local ang = Angle(0, ply:EyeAngles().y, 0)

        local spawn = CreateClassSpawnPoint(classId, pos, ang, ply)
        if not IsValid(spawn) then 
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "Spawn point could not be placed.")
        else 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "Spawn point has been placed.")
        end
    end,
    1
}