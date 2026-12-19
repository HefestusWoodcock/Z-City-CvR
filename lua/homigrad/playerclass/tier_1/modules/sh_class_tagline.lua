---@class CLASS_TAGLINE : PLAYER_CLASS_MODULE
local MODULE = hg.player_class_module:New(
    "class_tagline", 
    "Class Tagline",
    "A module used to generate custom tagline and assign it to a player, on class assign."
)

---@alias TagsConfig { prefix: string, tags: string[] }

---@param config TagsConfig
---@return string tag
local function GetRandomTag(config) 
    local tags = config.tags

    local tag = tags[math.random(#tags)]

    return tag
end

---Calls and returns all loaded `tags` data from the provided class.
---@see PLAYER_CLASS:GetConfig Calls the config category from the class.
---@param class PLAYER_CLASS
---@return TagsConfig config
function MODULE:GetConfig(class, subClass)
    local config = class:GetConfig("tags", subClass)

    return config
end

---Generates a random tagline from a `tags` table;
---or uses the provided `tag` string.
---@overload fun(tag: string): string
---@overload fun(tags: string[]): string
function MODULE:GenerateTagline(data)
    local tagline

    if type(data) == "string" then 
        tagline = data
    elseif type(data) == "table" then 
        local tag = data[math.random(#data)]

        tagline = tag
    end

    return tagline
end

if SERVER then 

    ---@param ply Player
    ---@param name string
    function MODULE:SetPlayerName(ply, name)
        local oldName = ply:GetNWString("PlayerName", ply:Nick())
        ply:SetNWString("PlayerName", name)
        ply.oldName = oldName
    end

    ---@param ply Player
    function MODULE:ResetPlayerName(ply)
        local oldName = ply.oldName or ply:Nick()
        ply.oldName = nil
        ply:SetNWString("PlayerName", oldName)
    end

    ---Assigns a newly generated tagline as the player's name.
    ---
    ---Stores the old name in `player.oldName` for when it should be called again.
    ---@see ValidatePlayer For internal player validation.
    ---@see GetTags For getting the tags from a player's class.
    ---@see GenerateTagline For generating new taglines from given tag(s).
    ---@param ply Player
    ---@param data { tag?: string }
    function MODULE:On(ply, data)
        if not self:ValidatePlayer(ply) then return end

        local class = ply:GetPlayerClass()
        local subClass = ply.subClass

        local config = self:GetConfig(class, subClass)
        local tag = data.tag or GetRandomTag(config)
        local tagline = self:GenerateTagline(tag, config)

        self:SetPlayerName(ply, tagline)
    end

    ---Returns the old name to the player on class deassign;
    ---or using `player:Nick()` when none is found.
    ---@param ply Player
    function MODULE:Off(ply)
        self:ResetPlayerName(ply)
    end

end