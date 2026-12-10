---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_TAGLINE
local CLASS_TAGLINE = registry:GetPlayerClassModule("class_tagline")

---@class CIVPRO_TAGLINE : CLASS_TAGLINE
local MODULE = hg.player_class_module:New(
    "civpro_taglines",
    "Civil Protection Taglines",  
    "This module generates taglines for Civil Protection units.",
    CLASS_TAGLINE
)

local PREFIX_CONVERSIONS = {
    ["RCT"] = "Recruit",
    ["P.O."] = "Patrol Officer",
    ["C.I."] = "Civil Investigator",
    ["S.O."] = "Supply Officer",
    ["P.M."] = "Paramedic",
    ["SGT"] = "Sergeant",
    ["LT"] = "Lieutenant"
}

local HELMETS = {
    ["models/dannio/pmcitizen/urbanmetrocop/male_merged.mdl"] = {
        [3] = { [0] = true, [6] = true }
    },
    ["models/dannio/pmcitizen/urbanmetrocop/female_merged.mdl"] = {
        [3] = { [0] = true, [6] = true }
    }
}

---Returns a random number string.
---@param max number
---@return string number
local function RandomNumber(max) 
    local number = math.random(max)
    local isSingle = number / 10 < 1

    return (isSingle and "0" or "") .. number
end

local function IsMasked(ply) 
    local model = ply:GetModel()
    local bodyGroups = HELMETS[model]
    if not bodyGroups then return true end 

    for bodyGroupId, subModels in pairs(bodyGroups) do 
        local subModelId = ply:GetBodygroup(bodyGroupId)
        
        return subModels[subModelId]
    end
end

function MODULE:On(ply, data)
    local class = ply:GetPlayerClass()
    local subClass = ply.subClass

    ---@type CombineTags
    local civproTags = self:GetTags(class, subClass)

    local prefix = civproTags.prefix
    local tags = civproTags.tags
    local isMasked = IsMasked(ply)

    local tagLine
    if isMasked then 
        local tag = data.tagLine or self:GenerateTagline(tags)
        tagLine = string.format(
            "%s:%s-%s", 
            prefix,
            string.upper(tag),
            RandomNumber(99))
    else
        local name = ply:GetNWString("PlayerName")
        local title = PREFIX_CONVERSIONS[prefix]
        tagLine = title .. " " .. name
    end

    self:Super("On", ply, { tagLine = tagLine })
end