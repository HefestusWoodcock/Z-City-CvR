ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["loadout"] = ZBox.Plugins["loadout"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["loadout"]

PLUGIN.Name = "Loadout"

function PLUGIN.IsValidLoadout(selected, config, limit)         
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

    local primary = selected.primary
    local configPrimary = config.primary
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

    local secondary = selected.secondary
    local configSecondary = config.secondary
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

    local utility = selected.utility
    local utilityConfig = config.utility
    if utility and utilityConfig and not table.IsEmpty(utility) then 
        for utility, count in pairs(utility) do 
            local utilityData = utilityConfig[utility]
            total = total + utilityData.points * count
        end
    end

    local items = selected.items
    local itemsConfig = config.items
    if items and itemsConfig and not table.IsEmpty(items) then 
        for item, bool in pairs(items) do 
            if not bool then continue end
            local itemData = itemsConfig[item]
            total = total + (itemData.points or 0)
        end
    end

    if total > limit then return false end
    return true
end