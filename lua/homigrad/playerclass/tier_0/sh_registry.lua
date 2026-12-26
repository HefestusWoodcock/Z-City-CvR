---@class PLAYER_CLASS_REGISTRY : REGISTRY_BASE
---@alias PlayerClassRegistry table<string, PLAYER_CLASS>
---@alias PlayerClassModuleRegistry table<string, PLAYER_CLASS_MODULE>
---@alias EntIndex string | number
---@alias PlayerClassAssigneesRegistry table<string, table<EntIndex, Player>>
---@field registry { class: PlayerClassRegistry, module: PlayerClassModuleRegistry, assignee: PlayerClassAssigneesRegistry }
local REGISTRY = hg.registry:New("player_class")

REGISTRY.registry = { class = { }, module = { }, assignee = { } }

---@protected
---Custom implementation for the registry structure that `PLAYER_CLASS_REGISTRY` uses.
---@param key string
---@return table|nil registry
---@return string? key
function REGISTRY:ParseKey(key)
    if not key then return end
    local categories = string.Split(key, "/")

    local registry, key = self.registry[categories[1]], categories[2]
    if not registry then return end

    for i = 2, #categories - 1 do
        local category = categories[i]
        registry = registry[category]
        if not registry then return end
        
        key = categories[i + 1]
    end

    return registry, key
end

---@protected
---Allows same entries to be entered once `InitPost` has ran.
---@param registry table
---@param key? string
---@param obj any
---@return true|false # Returns `false` if the validation fails.
function REGISTRY:ValidateEntry(registry, key, obj)
    if not registry then return false end

    if registry[key] and not hg.loaded then return false end

    return true
end

---Registers a `PLAYER_CLASS` object into the registry.
---@warning Will throw error if you try to add a non-`PLAYER_CLASS` object.
---@see CLASS_BASE:IsInstanceOf For internal type checking.
---@param class PLAYER_CLASS
---@return true|false
function REGISTRY:AddPlayerClass(class)
    if not class:IsInstanceOf(hg.player_class) then 
        Error("Tried to add non-`player_class` object to the `class` category.")
    end

    local key = "class/" .. class.id
    local ok = self:Register(key, class)
    if not ok then 
        Error("Class with id `", class.id, "` already registered.") 
    end

    key = "assignee/" .. class.id
    ok = self:Register(key, { })
    if not ok then 
        ErrorNoHalt("There is already an assignee entry with this id: ", class.id) 
    end

    return ok
end

---Deregisters a `PLAYER_CLASS` entry from the registry.
---@param classId string
---@return PLAYER_CLASS class
function REGISTRY:RemovePlayerClass(classId)
    local key = "class/" .. classId

    return self:Deregister(key)
end

---Returns a registered `PLAYER_CLASS` entry.
---@param classId string
---@return PLAYER_CLASS? class
function REGISTRY:GetPlayerClass(classId)
    if not classId then return end

    local key = "class/" .. classId

    return self:Get(key)
end

---Returns all registered `PLAYER_CLASS` entries.
---@return PlayerClassRegistry classes
function REGISTRY:GetAllPlayerClasses() 
    local classes = self.registry.class

    return classes
end

---Registers a new `PLAYER_CLASS_MODULE` for `PLAYER_CLASS` into the registry.
---@warning Will throw error if you try to add a non-`PLAYER_CLASS_MODULE` object.
---@see CLASS_BASE:IsInstanceOf For internal type checking.
---@param module PLAYER_CLASS_MODULE
---@return true|false
function REGISTRY:AddPlayerClassModule(module)
    if not module:IsInstanceOf(hg.player_class_module) then 
        Error("Tried to add non-`player_class_module` object to the `module` category.")
    end

    local key = "module/" .. module.id
    local ok = self:Register(key, module)
    if not ok then 
        Error("Module with id `", module.id, "` already registered.") 
    end

    return ok
end

---Deregisters a `PLAYER_CLASS_MODULE` entry from the registry.
---@param moduleId string
---@return PLAYER_CLASS_MODULE module
function REGISTRY:RemovePlayerClassModule(moduleId)
    local key = "module/" .. moduleId

    return self:Deregister(key)
end

---Returns a registered `PLAYER_CLASS_MODULE` object.
---@param moduleId string
---@return PLAYER_CLASS_MODULE? module
function REGISTRY:GetPlayerClassModule(moduleId)
    if not moduleId then return end

    local key = "module/" .. moduleId

    return self:Get(key)
end

---Registers a new player to their assigned class into the registry.
---@warning There is no internal check for the registry to see if the player is assigned to another class.
---@param classId string
---@param ply Player
---@return true|false
function REGISTRY:AddAssignee(classId, ply)
    local key = "assignee/" .. classId .. "/" .. tostring(ply:EntIndex())

    return self:Register(key, ply)
end

---Deregisters a player from their assigned class in the registry.
---@warning There is no internal check for the registry to see if the player is assigned to another class.
---@param classId string
---@param ply Player
function REGISTRY:RemoveAssignee(classId, ply)
    local key = "assignee/" .. classId .. "/" .. tostring(ply:EntIndex())

    return self:Deregister(key)
end

---Returns all players of the assigned class.
---@param classId string
---@return Player[]
function REGISTRY:GetAllAssignees(classId)
    local key = "assignee/" .. classId
    ---@type table<EntIndex, Player>
    local assigneeList = self:Get(key)
    if not assigneeList then return {} end

    local playerTbl = {}
    for entIdx, ply in pairs(assigneeList) do 
        if not IsValid(ply) then 
            local key = key .. "/" .. entIdx
            self:Deregister(key)
            continue 
        end

        playerTbl[#playerTbl + 1] = ply
    end

    return playerTbl
end

---@private Use the new `Get*()` methods to retrieve objects to this registry.
function REGISTRY:Get(key)
    return self:Super("Get", key)
end

---@private Use the new `Add*()` methods to register new entries to this registry.
function REGISTRY:Register(key, obj)
    return self:Super("Register", key, obj)
end

---@private Use the new `Remove*()` methods to deregister entries from this registry.
function REGISTRY:Deregister(key)
    return self:Super("Deregister", key)
end

---@deprecated This method is not implemented to use the current registry structure nor the new `ParseKey()` implementation.
function REGISTRY:Find() Error("Method is deprecated.") end

---@deprecated This method is not implemented to use the current registry structure nor the new `ParseKey()` implementation.
function REGISTRY:FindAll() Error("Method is deprecated.") end