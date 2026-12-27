---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_APPEARANCE
local CLASS_APPEARANCE = registry:GetPlayerClassModule("class_appearance")

---@class CIVPRO_APPEARANCE : CLASS_APPEARANCE
local MODULE = hg.player_class_module:New(
    "civpro_appearance",
    "Civil Protection Appearance",
    "This module is used to set the appearance of Civil Protection units.",
    CLASS_APPEARANCE
)

local HELMETS = {
    metrocop_helmet = { [2] = 5 }
}

local ARMORS = {
    none = { [1] = 2, [5] = 0 },
    metrocop_armor = { [1] = 0, [5] = 0},
    metrocop_heavy_armor = { [1] = 2, [5] = 1 }
}

---Generates a table of models based on the data given.
---@param modelData RebelModelTable
---@return ModelTable models
local function GenerateModelsTable(modelData)
    local models = {}

    for model, data in pairs(modelData) do 
        for i = 1, data.count do
            -- Have to do this ugly thing cause modelers skip numbers.
            if data.ignoreCount and data.ignoreCount[i] then continue end
            local isSingle = i / 10 < 1
            local number = (isSingle and "0" or "") .. i
            local postFix = data.postFix or ""

            local modelPath 
                = string.format("%s%s%s.mdl", model, number, postFix)

            models[modelPath] = {
                name = data.name .. number,
                skin = data.skin or nil,
                bodygroups = data.bodygroups or nil,
                mats = data.mats or nil
            }
        end
    end

    return models
end

function MODULE:GetAppearances(class, subClass)
    ---@type RebelAppearances
    local appearances = self:Super("GetAppearances", class, subClass)

    local newAppearances = { }

    newAppearances.models = GenerateModelsTable(appearances.models)
    newAppearances.color = appearances.color

    return newAppearances
end

function MODULE:SetAppearance(ply, appearance)
    self:Super("SetAppearance", ply, appearance)

    local helmet = ply.armors["head"]
    if helmet then 
        local bodyGroups = HELMETS[helmet]
        for bodyGroupId, subModelId in pairs(bodyGroups) do 
            ply:SetBodygroup(bodyGroupId, subModelId)
        end
    end

    local armor = ply.armors["torso"] or "none"
    if armor then 
        local bodyGroups = ARMORS[armor]
        for bodyGroupId, subModelId in pairs(bodyGroups) do 
            ply:SetBodygroup(bodyGroupId, subModelId)
        end
    end
end