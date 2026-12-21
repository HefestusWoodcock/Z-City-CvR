ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["loadout"] = ZBox.Plugins["loadout"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["loadout"]

PLUGIN.Name = "Loadout"

local ConVars = PLUGIN.ConVars or { }

PLUGIN.Hooks = PLUGIN.Hooks or { }
local Hook = PLUGIN.Hooks

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}

local dir = "zbox/loadout/"

local supplyPoints = { }

local function SetClassPoints(classId, subClass, points)
    local class = registry:GetPlayerClass(classId)
    if not class or DISABLED_CLASSES[classId] then return end

    local tbl = supplyPoints[classId] or { }

    if not subClass or table.IsEmpty(subClass) then
        tbl = { }

        for subClass, _ in pairs(class.subClasses) do 
            tbl[subClass] = points
        end
    elseif istable(subClass) then
        for _, subClass in ipairs(subClass) do
            if not class.subClasses[subClass] then 
                tbl[subClass] = nil
                continue
            end

            tbl[subClass] = points
        end
    else
        if not class.subClasses[subClass] then 
            tbl[subClass] = nil
            return
        end

        tbl[subClass] = points
    end

    supplyPoints[classId] = tbl
end

local function ResetClassPoints(classId, subClasses) 
    local basePoints = ConVars.points:GetInt()

    SetClassPoints(classId, subClasses, basePoints)
end

function PLUGIN.GetClassPoints(classId, subClass) 
    if DISABLED_CLASSES[classId] then return end

    local supplyPoints = supplyPoints[classId]
    local points = supplyPoints[subClass]

    return points
end

local function ReadClassPoints()
    local fileName = dir .. "supply_points.json"
    local gamePath = "DATA"
    if not file.Exists(fileName, gamePath) then return { } end

    local json = file.Read(fileName, gamePath)
    local supplyPoints = util.JSONToTable(json)

    return supplyPoints
end

local function WriteClassPoints() 
    local content = util.TableToJSON(supplyPoints, true)

    local tempName = dir .. "supply_points.tmp.json" 
    local fileName = dir .. "supply_points.json"
    local gamePath = "DATA"

    file.CreateDir(dir)
    -- Protects from data corruption on interrupted write.
    file.Write(tempName, content)
    if file.Exists(fileName, gamePath) then file.Delete(fileName, gamePath) end
    file.Rename(tempName, fileName)
end

function Hook.ZBoxStart()
    local classes = registry:GetAllPlayerClasses()
    for classId, class in pairs(classes) do 
        ResetClassPoints(classId, class.subClasses)
    end

    local saveEnabled = ConVars.save:GetBool()
    if saveEnabled then 
        local savedSupplyPoints = ReadClassPoints()

        for classId, subClassPoints in pairs(savedSupplyPoints) do
            for subClass, points in pairs(subClassPoints) do 
                SetClassPoints(classId, subClass, points)
            end
        end
    end
end

function Hook.ZBoxEnd()
    local saveEnabled = ConVars.save:GetBool()
    if saveEnabled then 
        WriteClassPoints()
    end 
end

concommand.Add("test_points", function()
    PrintTable(supplyPoints, 1)
end)