ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["loadout"] = ZBox.Plugins["loadout"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["loadout"]

PLUGIN.Name = "Loadout"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = PLUGIN.ConVars or { }
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = PLUGIN.Hooks or { }
local Hook = PLUGIN.Hooks

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}

local playerLoadout = { }
local playerForce = { }

function PLUGIN.ClearForceLoadout(ply)
    playerForce[ply] = nil
end

function PLUGIN.SetForceLoadout(ply, bool)
    if IsValid(ply) and bool then 
        playerForce[ply] = true
    end
end

function PLUGIN.GetForceLoadout(ply)
    if not IsValid(ply) then PLUGIN.ClearForceLoadout(ply) end

    local force = playerForce[ply]
    return force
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

function PLUGIN.GivePlayerLoadout(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled or not IsValid(ply) then return end

    local output = PLUGIN.GetPlayerLoadout(ply)
    if not output or table.IsEmpty(output) then return end

    local classId = output.class
    local subClass = output.subclass
    if classId and subClass then 
        ply:SetPlayerClass(classId, subClass)
    end

    local class = ply:GetPlayerClass()
    local moduleId = class:HasModule("class_appearance")
    ---@type CLASS_APPEARANCE
    local module = registry:GetPlayerClassModule(moduleId)
    local appearance = output.appearance
    if module and appearance then 
        module:SetAppearance(ply, appearance)
    end

    local selected = output.selected
    if selected and not table.IsEmpty(selected) then 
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

    local extras = output.extras
    if extras then 
        local renderHelm = extras.renderHelm
        local renderBody = extras.renderBody


    end
end

local function ClearPlayerLoadout(ply) 
    playerLoadout[ply] = nil
end

function PLUGIN.SetPlayerLoadout(ply, output) 
    local enabled = ConVars.enabled:GetBool()
    if not enabled or not IsValid(ply) then return end

    local classId = output.class
    local subClass = output.subclass
    local selected = output.selected
    local loadouts = PLUGIN.GetClassLoadouts(classId)
    local loadout = loadouts[subClass]
    local limits = PLUGIN.GetClassPoints(classId)
    local limit = limits[subClass]

    if not PLUGIN.IsValidLoadout(selected, loadout, limit) then
        ClearPlayerLoadout(ply)    
        return 
    end

    playerLoadout[ply] = output

    return false
end

function PLUGIN.GetPlayerLoadout(ply)
    if not IsValid(ply) then 
        ClearPlayerLoadout(ply)
        return 
    end

    local selected = playerLoadout[ply]

    return selected
end

function PLUGIN.OpenLoadoutMenu(ply, force)
    local classId = ply.PlayerClassName
    local loadouts = PLUGIN.GetClassLoadouts(classId)
    local limits = PLUGIN.GetClassPoints(classId)
    PLUGIN.SetForceLoadout(ply, force)

    netstream.Start(ply, "OpenLoadoutMenu", loadouts, limits, classId)
end

netstream.Hook("SetLoadoutFromClient", function(ply, output)
    PLUGIN.SetPlayerLoadout(ply, output)
end)

COMMANDS.openloadout = {
    function(ply, args)
        PLUGIN.OpenLoadoutMenu(ply, true)
    end,
    0
}

COMMANDS.forceloadout = { 
    function(ply, args) 

    end, 
    1
}