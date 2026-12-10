---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_TAGLINE
local CLASS_TAGLINE = registry:GetPlayerClassModule("class_tagline")

---@class COMBINE_TAGLINE : CLASS_TAGLINE
local MODULE = hg.player_class_module:New(
    "combine_tagline",
    "Combine Tagline",
    "This module generates taglines for Combine players.",
    CLASS_TAGLINE
)

---@alias CombineTags { prefix: string, tags: string[] }

---Returns a random number string.
---@param max number
---@return string number
local function RandomNumber(max) 
    local number = math.random(max)
    local isSingle = number / 10 < 1

    return (isSingle and "0" or "") .. number
end

function MODULE:On(ply, data)
    local class = ply:GetPlayerClass()
    local subClass = ply.subClass

    ---@type CombineTags
    local combineTags = self:GetTags(class, subClass)

    local prefix = combineTags.prefix
    local tags = combineTags.tags

    local tag = data.tagLine or self:GenerateTagline(tags)
    local tagLine = string.format(
        "%s.%s-%s", 
        prefix,
        string.upper(tag),
        RandomNumber(20))

    self:Super("On", ply, { tagLine = tagLine })
end