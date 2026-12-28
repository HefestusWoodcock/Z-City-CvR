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
local WEAPON_SLOTS = { "primary", "secondary" }
local ITEM_CATEGORIES = { "base", "utility", "items" }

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
    if not armors or table.IsEmpty(armors) then return end

    for placement, armor in pairs(armors) do
        ply.armors[placement] = armor
    end
    ply:SyncArmor()
end

local function GiveWeapon(ply, weapon)
    local id = weapon.id
    local ammo = weapon.ammo
    local attach = weapon.attach

    local wep = ply:Give(id) ---@type homigrad_base
    if IsValid(wep) then 
        if ammo and not table.IsEmpty(ammo) then
            local id = ammo.id
            wep:ApplyAmmoChanges(id)
            
            local amount = wep:GetMaxClip1() * ammo.count
            local type = wep:GetPrimaryAmmoType()
            ply:GiveAmmo(amount, type, true)
        end
        if attach and not table.IsEmpty(attach) then 
            for _, att in pairs(attach) do 
                hg.AddAttachmentForce(ply, wep, att)
            end
        end
    end
end

local function GiveItems(ply, items)
    for id, count in pairs(items) do 
        local item = ply:Give(id)
        if not IsValid(item) then continue end
        item.count = count
        if item.Use then
            item:Use(ply)
            continue
        end
    end
end

local function ClearPlayerLoadout(ply) 
    playerLoadout[ply] = nil
end

function PLUGIN.GivePlayerSelection(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled or not IsValid(ply) then return end

    local output = PLUGIN.GetPlayerLoadout(ply)
    if not output or table.IsEmpty(output) then return end

    local classId = output.class
    local subClass = output.subclass
    local isSamePair = ply.PlayerClassName == classId and ply.subClass == subClass
    if not isSamePair then return end

    local selected = output.selected
    if selected and not table.IsEmpty(selected) then 
        ClearArmor(ply)
        ClearItems(ply)

        local armors = selected.armor
        GiveArmor(ply, armors)

        for _, slot in ipairs(WEAPON_SLOTS) do 
            local weapon = selected[slot]
            if not weapon or table.IsEmpty(weapon) then continue end
            GiveWeapon(ply, weapon)
        end

        for _, category in ipairs(ITEM_CATEGORIES) do 
            local items = selected[category]
            if not items or table.IsEmpty(items) then continue end
            GiveItems(ply, items)
        end
    end
end

function PLUGIN.GivePlayerLoadout(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled or not IsValid(ply) then return end

    local output = PLUGIN.GetPlayerLoadout(ply)
    if not output or table.IsEmpty(output) then return end

    local classId = output.class
    if classId ~= ply.PlayerClassName or DISABLED_CLASSES[classId] then 
        ClearPlayerLoadout(ply) 
        return 
    end

    local selected = output.selected
    if selected and not table.IsEmpty(selected) then 
        ClearArmor(ply)
        ClearItems(ply)

        local armors = selected.armor
        GiveArmor(ply, armors)

        for _, slot in ipairs(WEAPON_SLOTS) do 
            local weapon = selected[slot]
            if not weapon or table.IsEmpty(weapon) then continue end
            GiveWeapon(ply, weapon)
        end

        for _, category in ipairs(ITEM_CATEGORIES) do 
            local items = selected[category]
            if not items or table.IsEmpty(items) then continue end
            GiveItems(ply, items)
        end
    end

    local extras = output.extras
    if extras then 
        local renderHelm = extras.renderHelm
        local renderBody = extras.renderBody
        ply:SetNetVar("PlayerHideHelm", not renderHelm)
        ply:SetNetVar("PlayerHideVest", not renderBody)
    end

    local subClass = output.subclass
    if classId and subClass then 
        ply:SetPlayerClass(classId, subClass)
    end
    --[[
    local class = ply:GetPlayerClass()
    local moduleId = class:HasModule("class_appearance")
    ---@type CLASS_APPEARANCE
    local module = registry:GetPlayerClassModule(moduleId)
    local appearance = output.appearance
    local c = appearance.color
    appearance.color = Color(c.r, c.g, c.b)
    if module and appearance then 
        module:SetAppearance(ply, appearance)
    end
    ]]

    PLUGIN.ClearForceLoadout(ply)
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

    if PLUGIN.GetForceLoadout(ply) then 
        PLUGIN.GivePlayerLoadout(ply)
    end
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
    if not classId or DISABLED_CLASSES[classId] then return end

    local loadouts = PLUGIN.GetClassLoadouts(classId)
    local limits = PLUGIN.GetClassPoints(classId)
    PLUGIN.SetForceLoadout(ply, force)

    netstream.Start(ply, "OpenLoadoutMenu", loadouts, limits, classId)
end

netstream.Hook("SetLoadoutFromClient", function(ply, output)
    PLUGIN.SetPlayerLoadout(ply, output)
end)

COMMANDS.loadout = {
    function(ply, args)
        local classId = ply.PlayerClassName
        if not classId or DISABLED_CLASSES[classId] then 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Your class does not have loadouts.")
            return 
        end

        PLUGIN.OpenLoadoutMenu(ply)
    end,
    0
}

COMMANDS.forceloadout = { 
    function(ply, args) 
        if not args[1] then 
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "Enter a player name.")
            return
        end

        local plyTbl = player.GetListByName(args[1] or "")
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
        local _, aPly = next(plyTbl)

        PLUGIN.OpenLoadoutMenu(aPly, true)

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "A forced loadout has been given to `", aPly:Nick(),"`.")
    end, 
    1
}