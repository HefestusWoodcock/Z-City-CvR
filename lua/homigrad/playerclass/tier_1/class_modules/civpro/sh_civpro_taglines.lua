---@type CLASS_TAGLINES
local CLASS_TAGLINES = hg.module:GetType("class_module"):GetRegistered("class_taglines")

---@class CIVPRO_TAGLINES : CLASS_TAGLINES
local CIVPRO_TAGLINES 
    = CLASS_TAGLINES:New(
        "Civil Protection Taglines", 
        "civpro_taglines", 
        "This module generates taglines for Civil Protection units.")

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

local function IsMasked(player) 
    local model = player:GetModel()
    local bodyGroups = HELMETS[model]
    if not bodyGroups then return true end 

    for bodyGroupId, subModels in pairs(bodyGroups) do 
        local subModelId = player:GetBodygroup(bodyGroupId)
        
        return subModels[subModelId]
    end
end

function CIVPRO_TAGLINES:On(player, data)
    local class = player.PlayerClassName
    local subClass = player.subClass

    ---@diagnostic disable-next-line:undefined-field
    local config = self:GetAttached(class).configs.tags[subClass]

    local prefix = config.prefix
    local tags = config.tags
    local isMasked = IsMasked(player)

    local tagLine
    if isMasked then 
        local tag = data.tagLine or self:GetRandomTag(tags)
        tagLine = string.format(
            "%s:%s-%s", 
            prefix,
            string.upper(tag),
            RandomNumber(99))
    else
        local name = player:GetNWString("PlayerName")
        local title = PREFIX_CONVERSIONS[prefix]
        tagLine = title .. " " .. name
    end

    self:Super("On", player, { tagLine = tagLine })
end

function CIVPRO_TAGLINES:New()
    error(string.format("The module %s is a leaf class.", self.moduleName))
end