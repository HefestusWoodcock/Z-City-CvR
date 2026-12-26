---@class CLASS_APPEARANCE : PLAYER_CLASS_MODULE
local MODULE = hg.player_class_module:New(
    "class_appearance", 
    "Class Appearance", 
    "A module used to set custom player appearances, on class assign."
)

---@alias BodygroupConfig number|false
---@alias MaterialPath string
---@alias MatsConfig table<MaterialPath, MaterialPath>
---@alias ModelConfig { name: string, skin?: number, bodygroups?: BodygroupConfig[], mats?: MatsConfig }
---@alias ModelPath string
---@alias ModelTable table<ModelPath, ModelConfig>
---@alias ColorConfig { r: number, g: number, b: number }
---@alias Appearances { models: ModelTable, color: ColorConfig }
---@alias Appearance { model: ModelPath, skin?: number, bodygroups?: BodygroupConfig[], mats?: MatsConfig, color: Color }

---Calls and returns all loaded `appearances` data from the provided class.
---@see PLAYER_CLASS:GetConfig Calls the config category from the class.
---@param class PLAYER_CLASS
---@param subClass string
---@return Appearances appearances
function MODULE:GetAppearances(class, subClass)
    local appearances = class:GetConfig("appearances", subClass)

    return appearances
end

---Returns `Appearance` generated from a random selection of a `ModelConfig`.
---@param appearances Appearances
---@return Appearance appearance
function MODULE:GetAppearance(appearances)
    local appearance = {}
    
    local color = appearances.color
    appearance.color = Color(color.r, color.g, color.b)

    local modelConfig, modelPath = table.Random(appearances.models)

    appearance.model = modelPath
    appearance.skin = modelConfig.skin or 0
    appearance.bodygroups = modelConfig.bodygroups or { }
    appearance.mats = modelConfig.mats or { }

    return appearance
end

if SERVER then 

    ---Reads the `Appearance` config and applies it to the provided player.
    ---
    ---Clears all Z-City Appearance attachments.
    ---@param ply Player
    ---@param appearance Appearance
    function MODULE:SetAppearance(ply, appearance)
        local name = ply:GetNWString("PlayerName", ply:Nick())
        ApplyAppearance(ply,nil,nil,nil,true)
        ply:SetNWString("PlayerName", name)
        local Appearance = ply.CurAppearance or hg.Appearance.GetRandomAppearance()
        Appearance.AAttachments = nil
        Appearance.AColthes = ""
        ply:SetNetVar("Accessories", "")

        ply:SetModel(appearance.model)

        if appearance.color then 
            local color = appearance.color:ToVector()
            ply:SetPlayerColor(color)
        end

        if appearance.skin then 
            ply:SetSkin(appearance.skin)
        end

        if appearance.bodygroups then 
            for id, value in ipairs(appearance.bodygroups) do 
                if not value then continue end

                ply:SetBodygroup(id, value)
            end
        end

        ply:SetSubMaterial()
        if appearance.mats then 
            for strName, material in pairs(appearance.mats) do
                ply:SetSubMaterial(ply:GetSubMaterialIdByName(strName), material)
            end
        end

        ply.CurAppearance = Appearance
    end

    ---Sets the appearance of the player when the class is assigned.
    ---
    ---Will generate a random appearance if no `Appearance` data provided.
    ---@see ValidatePlayer For internal player validation.
    ---@see GetAppearances For getting the appearances from a player's class.
    ---@see GetAppearance For generating a random appearance from given appearances.
    ---@see SetAppearance For setting a player's appearance.
    ---@param ply Player
    ---@param data { appearance?: Appearance }
    function MODULE:On(ply, data)
        if not self:ValidatePlayer(ply) then return end

        local class = ply:GetPlayerClass()
        local subClass = ply.subClass
        local appearance = data.appearance
        if not appearance then 
            local appearances = self:GetAppearances(class, subClass)
            appearance = self:GetAppearance(appearances)
        end

        self:SetAppearance(ply, appearance)
    end

end