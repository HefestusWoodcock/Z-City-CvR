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
    ["models/dannio/pmcitizen/urbanmetrocop/male_merged.mdl"] = {
        ["default"] = { [1] = 9, [3] = 4 },
        ["lt"] = { [1] = 9, [3] = 5 }
    },
    ["models/dannio/pmcitizen/urbanmetrocop/female_merged.mdl"] = {
        ["default"] = { [1] = 5, [3] = 4 },
        ["lt"] = { [1] = 5, [3] = 5 }
    }
}

local GOOGLES = {
    ["models/wststr/hlvr/metrocop/metrocop_update_pm.mdl"] = 4
}

function MODULE:On(player, data)
    self:Super("On", player, data)

    local subClass = player.subClass
    local model = player:GetModel()
    local bodyGroupsTbl = HELMETS[model]
    local helmet = player.armors["head"]
    if helmet and bodyGroupsTbl then 
        local bodyGroups = bodyGroupsTbl[subClass] or bodyGroupsTbl["default"]
        for bodyGroupId, subModelId in pairs(bodyGroups) do 
            player:SetBodygroup(bodyGroupId, subModelId)
        end
    end
end

if SERVER then 
    function MODULE:PlayerDeath(player)
        local chr = hg.GetCurrentCharacter(player)
        local model = chr:GetModel()
        local subModelId = chr:GetBodygroup(GOOGLES[model])
        if not subModelId then return end

        if subModelId % 2 == 1 then
            subModelId = subModelId - 1
            chr:SetBodygroup(GOOGLES[model], subModelId)
        end
    end
end

--[[
function CIVPRO_APPEARANCE:Think(player)
    local model = player:GetModel()
    local subModelId = player:GetBodygroup(GOOGLES[model])
    if not subModelId then return end

    local nvg = LocalPlayer():GetNWBool("NVG", false)
    if nvg and subModelId % 2 == 0 then 
        subModelId = subModelId + 1
        player:SetBodygroup(GOOGLES[model], subModelId)
    elseif subModelId % 2 == 1 then
        subModelId = subModelId - 1
        player:SetBodygroup(GOOGLES[model], subModelId)
    end
end
]]