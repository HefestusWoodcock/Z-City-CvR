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

local playerLoadout = { }

local function IsValidLoadout(selected, config, limit)         
    local total = 0

    local armor = selected.armor
    local armorConfig = config.armor or nil
    if armor and armorConfig then 
        for placement, armor in pairs(armor) do 
            local armorData = armorConfig[placement][armor]
            if not armorData then continue end
            total = total + armorData.points or 0
        end
    end

    local loadout = selected.loadout
    local configLoadout = config.loadout or nil
    if loadout and configLoadout then 

        local primary = loadout.primary
        local configPrimary = configLoadout.primary
        if primary and configPrimary and not table.IsEmpty(primary) then 
            local weapon = primary.weapon
            local weaponData = configPrimary[weapon]
            total = total + weaponData.points or 0

            local ammoType = primary.ammoType
            local ammoNum = primary.ammo or 0
            local ammoTypeData = weaponData.ammoTypes[ammoType]
            total = total + ammoTypeData.points * ammoNum

            local attachments = primary.attachments
            local attachmentsConfig = weaponData.attachments
            if attachments and attachmentsConfig then 
                for placement, attachment in pairs(attachments) do 
                    local attachmentData = attachmentsConfig[placement][attachment]
                    total = total + attachmentData.points or 0
                end
            end
        end

        local secondary = loadout.secondary
        local configSecondary = configLoadout.secondary
        if secondary and configSecondary and not table.IsEmpty(secondary) then 
            local weapon = secondary.weapon
            local weaponData = configSecondary[weapon]
            total = total + weaponData.points or 0

            local ammoType = secondary.ammoType
            local ammoNum = secondary.ammo or 0
            local ammoTypeData = weaponData.ammoTypes[ammoType]
            total = total + ammoTypeData.points * ammoNum

            local attachments = secondary.attachments
            local attachmentsConfig = weaponData.attachments
            if attachments and attachmentsConfig then 
                for placement, attachment in pairs(attachments) do 
                    local attachmentData = attachmentsConfig[placement][attachment]
                    total = total + (attachmentData.points or 0)
                end
            end
        end

        local utility = loadout.utility
        local utilityConfig = configLoadout.utility
        if utility and utilityConfig and not table.IsEmpty(utility) then 
            for utility, count in pairs(utility) do 
                local utilityData = utilityConfig[utility]
                total = total + utilityData.points * count
            end
        end

        local items = loadout.items
        local itemsConfig = configLoadout.items
        if items and itemsConfig and not table.IsEmpty(items) then 
            for item, bool in pairs(items) do 
                if not bool then continue end
                local itemData = itemsConfig[item]
                total = total + (itemData.points or 0)
            end
        end
    end

    if total > limit then return false end
    return true
end

local function SetPlayerLoadout(ply, selected) 
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    local classId = ply.PlayerClassName
    local subClass = ply.subClass
    local config = PLUGIN.GetClassLoadout(classId, subClass)
    local limit = PLUGIN.GetClassPoints(classId, subClass)

    if IsValidLoadout(selected, config, limit) then 
        playerLoadout[ply] = selected
    end
end

local function ClearPlayerLoadout(ply) 
    playerLoadout[ply] = nil
end

function PLUGIN.GetPlayerLoadout(ply)
    if not IsValid(ply) then 
        ClearPlayerLoadout(ply)
        return 
    end

    local selected = playerLoadout[ply]

    return selected
end