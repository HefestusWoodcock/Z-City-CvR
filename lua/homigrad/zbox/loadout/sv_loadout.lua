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

function PLUGIN.GetClassLoadout(classId, subClass)
    if DISABLED_CLASSES[classId] then return end

    local classLoadout = loadouts[classId]
    local loadout = classLoadout[subClass]

    return loadout
end

local function ClearArmor(ply) 
    ply.armors = { }
    ply:SyncArmor()
end

local function ClearItems(ply) 
    ply:StripWeapons()
    ply:RemoveAllAmmo()
    ply:Give("weapon_hands_sh")
end

local function GiveArmor(ply, armors)
    for placement, armor in pairs(armors) do
        ply.armors[placement] = armor
    end
    ply:SyncArmor()
end

local function GiveWeapon(ply, tbl)
    ---@type homigrad_base
    local wep = ply:Give(tbl.weapon)

    if IsValid(wep) then
        if tbl.ammoType then
            wep:ApplyAmmoChanges(tbl.ammoType)
        end
        if tbl.ammo then
            ply:GiveAmmo(wep:GetMaxClip1() * tbl.ammo, wep:GetPrimaryAmmoType(), true)
        end
        if tbl.attachments then 
            for _, att in pairs(tbl.attachments) do 
                hg.AddAttachmentForce(ply, wep, att)
            end
        end
    end
end

local function GiveItem(ply, item, count)
    local wep = ply:Give(item)
    if wep.Use then 
        wep:Use(ply)
        return
    end
    if IsValid(wep) then
        if count then
            wep.count = count
        end
    end
end

local function GivePlayerLoadout(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled or not IsValid(ply) then return end

    local selected = PLUGIN.GetPlayerLoadout(ply)
    if not selected or table.IsEmpty(selected) then return end

    ClearArmor(ply)
    ClearItems(ply)

    local armors = selected.armors
    GiveArmor(ply, armors)

    local base = selected.base or {}
    for _, item  in ipairs(base) do 
        GiveItem(ply, item, 1)
    end

    local primary = selected.primary or {}
    if not table.IsEmpty(primary) then 
        GiveWeapon(ply, primary) 
    end
    local secondary = selected.secondary or {}
    if not table.IsEmpty(secondary) then 
        GiveWeapon(ply, secondary) 
    end

    local utility = selected.utility or {}
    for util, count in pairs(utility) do
        if count == 0 then continue end
        GiveItem(ply, util, count)
    end

    local items = selected.items or {}
    for item, bVal in pairs(items) do
        if not bVal then continue end
        GiveItem(ply, item, 1)
    end
end

function Hook.PlayerSpawn(ply)
    GivePlayerLoadout(ply)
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

function Hook.ZBoxStart()
    local classes = registry:GetAllPlayerClasses()
    for classId, _ in pairs(classes) do 
        local loadout = ReadClassLoadout(classId)
        loadouts[classId] = loadout
    end
end

concommand.Add("test_loadouts", function()
    PrintTable(loadouts, 1)
end)