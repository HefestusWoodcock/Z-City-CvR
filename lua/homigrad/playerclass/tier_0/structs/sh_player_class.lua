---@class PLAYER_CLASS : CLASS_BASE
---@field id string
---@field name string
---@field subClasses table<string, true> A table to check what subclasses a class object contains.
---@field configs table<string, table> Configurations and data of the class instance.
---@alias moduleId string
---@field modules moduleId[] An ordered array of module IDs, in-case their load ordering matters.
local PLAYER_CLASS = hg.class:CreateClass("player_class")
PLAYER_CLASS.id = "player_class"
PLAYER_CLASS.name = "Player Class"
PLAYER_CLASS.description = "An instance object used to apply class configurations to a player."
PLAYER_CLASS.subClasses = { default = true }
PLAYER_CLASS.configs = { }
PLAYER_CLASS.modules = { }

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")

---Checks if a `PLAYER_CLASS` instance containts an attached module with the
---given id; or is an instace of it. Returns both id and index of module
---@see PLAYER_CLASS_REGISTRY:GetPlayerClassModule Used to find the called module.
---@param moduleId moduleId
---@return string|false moduleId
---@return number? index
function PLAYER_CLASS:HasModule(moduleId)
    local baseModule = registry:GetPlayerClassModule(moduleId)
    if not baseModule then return false end

    for i, moduleId in ipairs(self.modules) do 
        local module = registry:GetPlayerClassModule(moduleId)
        if not module then 
            ErrorNoHaltWithStack("Attached module `", moduleId, "` not found.")
            continue
        end

        local isSame = module.id == baseModule.id
        if isSame then return module.id, i end

        local isOfType = module:IsInstanceOf(baseModule)
        if isOfType then return baseModule.id, i end
    end 

    return false
end

---Returns the config data stored for the class.
---
---If config has sub-class specific data, will return the `default`
---data if no `subClass` (or incorrect `subClass`) argument provided.
---@overload fun(configName: string)
---@overload fun(configName: string, subClass: string)
---@param configName string
---@param subClass string
---@return table config
function PLAYER_CLASS:GetConfig(configName, subClass)
    local configs = self.configs

    local config
    if not subClass then 
        config = configs[configName]
        if config["default"] then config = config["default"] end
    else 
        config = configs[configName]
        config = config[subClass] or config["default"]
    end

    return config
end

---Runs through the modules and runs the contained method, if defined.
---@see PLAYER_CLASS_REGISTRY:GetPlayerClassModule Calls the module via its ID.
---@param modules moduleId[]
---@param methodName string
---@param ... any
local function RunModuleMethod(modules, methodName, ...)
    --- Have to do this for nested functions that use varargs (pcall for example).
    local params = table.Pack(...) 

    for _, moduleId in ipairs(modules) do 
        local module = registry:GetPlayerClassModule(moduleId)
        if not module then continue end

        local func = module[methodName]
        if not func or type(func) ~= "function" then continue end

        local ok, err = pcall(func, module, unpack(params))
        if not ok then ErrorNoHaltWithStack(err) end
    end
end

---This function recursively reads through all the files inside a directory.
---@param dir string A string directory path.
---@param configTable table The table reference to store the JSON data into.
local function ReadDir(dir, configTable)
    local dir = dir .. "/"
	local files, directories = file.Find(dir .. "*", "GAME")
	if files then
		for k, v in ipairs(files) do
            local fileJSON = file.Read(dir .. v, "GAME")
			local fileName = string.Split(v, ".")
            configTable[fileName[1]] = util.JSONToTable(fileJSON)
		end
	end

	if directories then
		for k, v in ipairs(directories) do
			ReadDir(dir .. v, configTable)
		end
	end
end

---This method runs at start-up reads all the stored JSON data for
---the class and assigns them to the player class config table.
---@see RunModuleMethod Runs the `Init()` method of attached modules.
function PLAYER_CLASS:Init()
    local dirPath = "data_static/classes/" .. self.id
    ReadDir(dirPath, self.configs)

    RunModuleMethod(self.modules, "Init", self)
end

---Sets class-specific NPC dispositions for the player.
---@param ply Player
---@param dispositions { allies: string[], enemies: string[] }
function PLAYER_CLASS:SetDisposition(ply, dispositions)
    if not dispositions then return end
    local allies = dispositions["allies"]
    local enemies = dispositions["enemies"]
    
    for _, npc in ipairs(ents.FindByClass("npc_*")) do
        if not npc:IsNPC() then continue end

        if table.HasValue(allies, npc:GetClass()) then
            npc:AddEntityRelationship(ply, D_LI, 0)
            npc:AddEntityRelationship(ply.bull, npc:Disposition(ply))
            npc:ClearEnemyMemory()
        elseif table.HasValue(enemies, npc:GetClass()) then
            npc:AddEntityRelationship(ply, D_HT, 99)
            npc:AddEntityRelationship(ply.bull, npc:Disposition(ply))
            npc:ClearEnemyMemory()
        end
    end

    local idx = ply:EntIndex()
    local identifier = "SetClassDisposition" .. idx
    hook.Add( "OnEntityCreated", identifier, function( ent )
        if not IsValid(ply) then 
            hook.Remove("OnEntityCreated", identifier)
            return 
        end

        if ent:IsNPC() and not ent.IsRelationProbe then
            if table.HasValue(allies,ent:GetClass()) then
                ent:AddEntityRelationship(ply, D_LI, 0)
                ent:AddEntityRelationship(ply.bull, ent:Disposition(ent))
            end
            if table.HasValue(enemies,ent:GetClass()) then
                ent:AddEntityRelationship(ply, D_HT, 99)
                ent:AddEntityRelationship(ply.bull, ent:Disposition(ent))
            end
        end
    end )
end

---Resets class-specific NPC dispositions set for a player.
---@param ply Player
---@param dispositions { allies: string[], enemies: string[] }
function PLAYER_CLASS:ResetDisposition(ply, dispositions) 
    if not dispositions then return end
    local allies = dispositions["allies"]
    local enemies = dispositions["enemies"]

    for _, npc in ipairs(ents.FindByClass("npc_*")) do
        if not npc:IsNPC() then continue end

        if table.HasValue(allies, npc:GetClass()) then
            npc:AddEntityRelationship(ply, D_HT, 99)
            npc:AddEntityRelationship(ply.bull, npc:Disposition(npc))
            npc:ClearEnemyMemory()
        elseif table.HasValue(enemies, npc:GetClass()) then
            npc:AddEntityRelationship(ply, D_LI, 0)
            npc:AddEntityRelationship(ply.bull, npc:Disposition(npc))
            npc:ClearEnemyMemory()
        end
    end

    local idx = ply:EntIndex()
    local identifier = "SetClassDisposition" .. idx
    hook.Remove("OnEntityCreated", identifier)
end

---Player class event method that runs when the player is assigned the class.
---@see SetDisposition Sets the NPC dispositions to the player on class assign.
---@see RunModuleMethod Runs the `On()` method of attached modules.
---@see PLAYER_CLASS_REGISTRY:AddAssignee Adding player to registry on assign.
---@param ply Player The player to assign the class to.
---@param data table A table of data to be processed.
function PLAYER_CLASS:On(ply, data)
    if IsValid(ply.FakeRagdoll) then
        hg.FakeUp(ply, true, true)
    end
    
    if SERVER then
        local dispositions = self:GetConfig("dispositions")
        self:SetDisposition(ply, dispositions)
    end

    RunModuleMethod(self.modules, "On", ply, data)

    registry:AddAssignee(self.id, ply)
end

---Player class event method that runs when player is deassigned from the class.
---@see ResetDisposition Resets the NPC dispositions to the player on class deassign.
---@see RunModuleMethod Runs the `Off()` method of attached modules.
---@see PLAYER_CLASS_REGISTRY:RemoveAssignee Removing player from the registry on deassign.
---@param ply Player The player to remove the class from.
function PLAYER_CLASS:Off(ply)
    if SERVER then
        local dispositions = self:GetConfig("dispositions")
        self:ResetDisposition(ply, dispositions)
    end

    RunModuleMethod(self.modules, "On", ply)

    registry:RemoveAssignee(self.id, ply)
end

---Player class event method that runs when a player kills another player of the same class.
---@param ply Player
---@param victim Player
function PLAYER_CLASS:Guilt(ply, victim)
    if victim:GetPlayerClass() == ply:GetPlayerClass() then
        return 1
    end
end

---Player class event method that runs when the player has spawned.
---@param ply Player
function PLAYER_CLASS:PlayerSpawn(ply)
    RunModuleMethod(self.modules, "PlayerSpawn", ply)
end

---Player class event method that runs when the player has died.
---@param ply Player
function PLAYER_CLASS:PlayerDeath(ply)
    RunModuleMethod(self.modules, "PlayerDeath", ply)
end

---Player class event method that runs every think tick.
---@param ply Player
---@param time number
---@param dTime number
function PLAYER_CLASS:Think(ply, time, dTime)
    RunModuleMethod(self.modules, "Think", ply, time, dTime)
end

---@private
---Create a new player class instance and store in the player class registry.
---@generic T : PLAYER_CLASS
---@param id string An unique ID of the class without spaces.
---@param name string Name of player class.
---@param description string Description of the player class.
---@return T new Newly instantiated player class object.
function PLAYER_CLASS:New(id, name, description)
    ---@type CLASS_BASE
    local new = self:Super("New")

    new.id = id
    new.name = name
    new.description = description
    new.subClasses = table.Copy(self.subClasses)
    new.configs = { }
    new.modules = { }

    ---@type PLAYER_CLASS
    new = setmetatable(new, self)

    local identifier = "Init" .. new.name
    hook.Add("InitPostEntity", identifier, function()
        new:Init()
    end)

    new.New = function()
        Error("Cannot instantiate a new player class object from a player class instance.")
    end

    if not registry:AddPlayerClass(new) then 
        Error("A player class with id `", id, "` is already registered.")
    end

    return new
end

hg.player_class = PLAYER_CLASS