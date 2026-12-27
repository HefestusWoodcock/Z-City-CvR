ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["loadout"] = ZBox.Plugins["loadout"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["loadout"]

PLUGIN.Name = "Loadout"

local WEAPON_SLOTS = { "primary", "secondary" }
local ITEM_CATEGORIES = { "utility", "items" }

function PLUGIN.IsValidLoadout(selected, config, limit)         
    local total = 0

    local armor = selected.armor
    if armor and config.armor then
        local config = config.armor
        for placement, id in pairs(armor) do
            local config = config[placement]
            if not config then continue end

            local data = config[id]
            if not data then continue end

            total = total + data.cost or 0
        end
    end

    for _, slot in ipairs(WEAPON_SLOTS) do 
        local weapon = selected[slot]
        if not weapon or table.IsEmpty(weapon) then continue end

        local id = weapon.id
        local config = config[slot]
        local wData = config[id]
        total = total + wData.cost or 0

        local ammo = weapon.ammo
        if ammo and not table.IsEmpty(ammo) then 
            local id = ammo.id
            local count = ammo.count or 0
            local data = wData.ammoTypes[id]
            total = total + data.cost * count
        end

        local attach = weapon.attach
        local attachments = wData.attachments
        if attach and attachments then 
            for placement, id in pairs(attach) do 
                local data = attachments[placement][id]
                total = total + data.cost or 0
            end
        end
    end

    for _, category in ipairs(ITEM_CATEGORIES) do 
        local items = selected[category]
        if not items or table.IsEmpty(items) then continue end

        local config = config[category]
        for id, count in pairs(items) do 
            local data = config[id]
            total = total + data.cost * count
        end
    end
    
    if total > limit then return false end
    return true
end