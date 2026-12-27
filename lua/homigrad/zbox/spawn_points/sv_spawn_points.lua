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

local defSpawns = { }
local clsSpawns = { }

local function CreateSpawn(pos, ang, prio, ply) 
    local spawn = ents.Create("ent_class_spawn")
    spawn:SetPos(pos)
    spawn:SetAngles(ang)
    spawn:Spawn()

    local prio = prio or 1
    local prioIndex = prio > #defSpawns and #defSpawns + 1 or prio
    local spawns = defSpawns[prioIndex] or { enabled = true }
    local index = #spawns + 1
    spawns[index] = spawn

    defSpawns = spawns

    if ply then 
        undo.Create("Spawn Point")
            undo.AddEntity(spawn)
            undo.AddFunction(function(_, index) 
                table.remove(spawns, index)
            end, index)
            undo.SetPlayer(ply)
        undo.Finish()
    end

    return spawn
end

local function CreateClassSpawn(classId, pos, ang, prio, ply)
    if DISABLED_CLASSES[classId] then return false end
    local prios = clsSpawns[classId] or { }

    local spawn = ents.Create("ent_class_spawn")
    spawn:SetPos(pos)
    spawn:SetAngles(ang)
    spawn:Spawn()

    local prio = prio or 1
    local prioIndex = prio > #prios and #prios + 1 or prio
    local spawns = prios[prioIndex] or { enabled = true }
    local index = #spawns + 1
    spawns[index] = spawn

    prios[prioIndex] = spawns
    clsSpawns[classId] = prios

    if ply then 
        undo.Create("Class Spawn Point")
            undo.AddEntity(spawn)
            undo.AddFunction(function(_, index) 
                table.remove(spawns, index)
            end, index)
            undo.SetPlayer(ply)
        undo.Finish()
    end

    return spawn
end

---@param spawn ent_class_spawn
local function ValidateCache(classId, spawn) 
    local enabled = ConVars.cache_proximity:GetBool()
    if not enabled or not classId then return true end

    local enemyId = ENEMY_CLASS[classId]
    local pos = spawn:GetPos()
    local inEnemyRadius = LOADOUT.InCacheRadius(enemyId, pos, CACHE_DIST)
    if inEnemyRadius then return false end

    local inAllyRadius = LOADOUT.InCacheRadius(classId, pos, CACHE_DIST)
    if isbool(inAllyRadius) and not inAllyRadius then return false end

    return true
end

local function FindSpawn(classId, prios)
    local candidates = { }

    for prio = #prios, 1, -1 do 
        local spawns = prios[prio]
        candidates = { }
        if not spawns or not spawns.enabled then continue end

        for i, candidate in ipairs(spawns) do 
            if not IsValid(candidate) then 
                spawns[i] = nil
                continue
            end

            local tr = util.TraceHull({
                start = candidate:GetPos(),
                endpos = candidate:GetPos(),
                maxs = Vector(4, 4, 36),
                mins = Vector(-4, -4, 4),
                filter = candidate
            })

            if not tr.Hit then 
                candidates[#candidates + 1] = candidate
            end
        end

        if #candidates > 0 then break end
    end

    local spawn = candidates[math.random(#candidates)]
    return spawn
end

function Hook.PlayerSelectSpawn(ply)
    if not ConVars.enabled:GetBool() then return end

    local classId = ply.PlayerClassName or "default"
    local spawn = FindSpawn(nil, defSpawns)
    if ConVars.class_enabled:GetBool() and not DISABLED_CLASSES[classId] then 
        local spawns = clsSpawns[classId] or { }
        spawn = FindSpawn(classId, spawns) or spawn 
    end

    return spawn
end

local function GetSpawnPos() 
    local mapData = { }

    local defPos = { }
    for prio, spawns in ipairs(defSpawns) do 
        local pos = { }
        for _, spawn in ipairs(spawns) do 
            if not IsValid(spawn) then continue end

            pos[#pos + 1] = { pos = spawn:GetPos(), ang = spawn:GetAngles() }
        end
        defPos[prio] = pos
    end
    mapData.def = defPos

    local clsPos = { }
    for classId, prios in pairs(clsSpawns) do 
        local priosPos = { }
        for prio, spawns in ipairs(prios) do 
            local pos = { }
            for _, spawn in ipairs(spawns) do 
                if not IsValid(spawn) then continue end

                pos[#pos + 1] = { pos = spawn:GetPos(), ang = spawn:GetAngles() }
            end
            priosPos[prio] = pos
        end
        clsPos[classId] = priosPos
    end
    mapData.cls = clsPos
    
    return mapData
end

local function ClearSpawns() 
    for _, spawns in ipairs(defSpawns) do 
        local pos = { }
        for _, spawn in ipairs(spawns) do 
            if not IsValid(spawn) then continue end

            spawn:Remove()
        end
    end
    defSpawns = { }

    for _, prios in pairs(clsSpawns) do 
        for _, spawns in ipairs(prios) do 
            for _, spawn in ipairs(spawns) do 
                if not IsValid(spawn) then continue end

                spawn:Remove()
            end
        end
    end
    clsSpawns = { }
end

local function PopulateSpawns(mapData)
    if table.IsEmpty(mapData) then return end

    defSpawns = { }
    clsSpawns = { }

    local defPos = mapData.def
    for prio, entries in ipairs(defPos) do 
        for _, entry in ipairs(entries) do 
            local pos, ang = entry.pos, entry.ang
            CreateSpawn(pos, ang, prio)
        end
    end

    local clsPos = mapData.cls
    for classId, prios in pairs(clsPos) do 
        for prio, entries in ipairs(prios) do 
            for _, entry in ipairs(entries) do 
                local pos, ang = entry.pos, entry.ang
                CreateClassSpawn(classId, pos, ang, prio)
            end
        end
    end
end

local tempData = { }
function Hook.PreCleanupMap()
    if not ConVars.enabled:GetBool() then return end

    local mapData = GetSpawnPos()
    tempData = mapData
end

function Hook.PostCleanupMap()
    if not ConVars.enabled:GetBool() then return end

    local mapData = tempData
    tempData = { }

    PopulateSpawns(mapData)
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

    local mapData = GetSpawnPos()
    local content = util.TableToJSON(mapData, true)

    local fileName = dir .. mapName .. ".json"

    file.CreateDir(dir)
    file.Write(fileName, content)
end

function Hook.ZBoxStart()
    if not ConVars.enabled:GetBool() then return end

    local mapName = game.GetMap()
    local mapData = ReadSpawnPoints(mapName)

    PopulateSpawns(mapData)
end

COMMANDS.setspawn = {
    function(ply, args)
        local pos = ply:GetPos()
        local ang = Angle(0, ply:EyeAngles().y, 0)
        local prio = tonumber(args[1])

        local spawn = CreateSpawn(pos, ang, prio, ply)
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
        local prio = tonumber(args[2])

        local spawn = CreateClassSpawn(classId, pos, ang, prio, ply)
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

COMMANDS.disableprio = {
    function(ply, args)
        local prio = tonumber(args[1])
        local classId = args[2] or ""
        local prios = clsSpawns[classId] or defSpawns

        local spawns = prios[prio]
        if not spawns then 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "No spawns of this priority exist.")
            return
        end

        local enabled = not spawns.enabled
        spawns.enabled = enabled

        ply:zChatPrint(
            Color(0, 200, 0), "[SUCCESS] ", 
            color_white, "Spawn points have been ", enabled and "enabled" or "disabled", ".")
    end,
    1
}

COMMANDS.readspawns = { 
    function(ply, args) 
        local mapName = game.GetMap()
        local mapData = ReadSpawnPoints(mapName)
        ClearSpawns()
        PopulateSpawns(mapData)

        ply:zChatPrint(
            Color(0, 200, 0), "[SUCCESS] ", 
            color_white, "Spawn point have been repopulated from file.")
    end,
    1
}

COMMANDS.writespawns = { 
    function(ply, args) 
        local mapName = game.GetMap()
        WriteSpawnPoints(mapName)

        ply:zChatPrint(
            Color(0, 200, 0), "[SUCCESS] ", 
            color_white, "Spawn point have been written to file.")
    end,
    1
}