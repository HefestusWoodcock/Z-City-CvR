---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_APPEARANCE
local CLASS_APPEARANCE = registry:GetPlayerClassModule("class_appearance")

---@class REBEL_APPEARANCE : CLASS_APPEARANCE
local MODULE = hg.player_class_module:New(
    "rebel_appearance", 
    "Rebel Appearance",
    "This is used to read specific rebel appearances.",
    CLASS_APPEARANCE
)

---@alias RebelModelConfig { count: number, ignoreCount?: table<number, boolean>, name: string, postFix?: string, skin?: number, bodygroups?: BodygroupConfig[], mats?: MatsConfig }
---@alias IncompleteModelPath string
---@alias RebelModelTable table<IncompleteModelPath, RebelModelConfig>
---@alias RebelAppearances { models: RebelModelTable, color: ColorConfig }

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