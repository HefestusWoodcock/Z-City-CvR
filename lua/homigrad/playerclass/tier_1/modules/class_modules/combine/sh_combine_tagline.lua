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

---Returns a random number string.
---@param max number
---@return string number
local function RandomNumber(max) 
    local number = math.random(max)
    local isSingle = number / 10 < 1

    return (isSingle and "0" or "") .. number
end

function MODULE:GenerateTagline(tag, config)
    local prefix = config.prefix
    local serial = RandomNumber(20)

    local tagline = string.format("%s:%s-%s", prefix, string.upper(tag), serial)

    return tagline
end