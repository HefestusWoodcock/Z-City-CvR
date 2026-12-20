---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_TAGLINE
local CLASS_TAGLINE = registry:GetPlayerClassModule("class_tagline")

---@class CIVPRO_TAGLINE : CLASS_TAGLINE
local MODULE = hg.player_class_module:New(
    "civpro_tagline",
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

---Returns a random number string.
---@param max number
---@return string number
local function RandomNumber(max) 
    local number = math.random(max)
    local isSingle = number / 10 < 1
    local isDouble = number / 100 < 1

    number = (isSingle and "00") or (isDouble and "0") or "" .. number

    return number
end

local isMasked = false
local name = ""
local function IsMasked(ply)
    local helmet = ply.armors["head"]

    local isMasked = helmet or false

    return isMasked
end

function MODULE:GenerateTagline(tag, config)
    local prefix = config.prefix

    print("ran")

    local tagline
    if isMasked then 
        local serial = RandomNumber(999)
        tagline = string.format("%s:%s-%s", prefix, string.upper(tag), serial)
    else 
        local title = PREFIX_CONVERSIONS[prefix]
        tagline = string.format("%s %s", title, name)
    end

    return tagline
end

if SERVER then 

    function MODULE:On(ply, data)
        isMasked = IsMasked(ply)
        name = ply:GetNWString("PlayerName", ply:Nick())

        self:Super("On", ply, data)
    end

end