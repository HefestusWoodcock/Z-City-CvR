---@class REGISTRY_BASE : CLASS_BASE
---@field id string
---@field registry table<string, any>
---@field registryInstances table<string, REGISTRY_BASE>
local REGISTRY_BASE = hg.class:CreateClass("registry")

REGISTRY_BASE.id = "base"
REGISTRY_BASE.registry = {}
REGISTRY_BASE.registryInstances = {}

---@protected
---Parses the key given by the `Register()` and returns the 
---correct registry and key to index the object with.
---@warning Should be set up to return `nil` if the key couldn't be parsed.
---@param key string
---@return table|nil registry
---@return string? key
function REGISTRY_BASE:ParseKey(key)
    if not key then return end

    return self.registry, key
end

---@protected
---Validates a new entry before it is added to the registry.
---@param registry table
---@param key? string
---@param obj any
---@return true|false # Returns `false` if the validation fails.
function REGISTRY_BASE:ValidateEntry(registry, key, obj)
    if not registry then return false end

    if registry[key] then return false end

    return true
end

---Registers a new object inside the registry.
---
---By default, it will refuse to register new entries under the same key.
---@see ParseKey Returns the correct registry to put the entry in.
---@see ValidateEntry For entry validation.
---@param key string
---@param obj any
---@return true|false # Returns either `false` if registration fails.
function REGISTRY_BASE:Register(key, obj)
    local registry, key = self:ParseKey(key)

    if not self:ValidateEntry(registry, key, obj) then return false end

    registry[key] = obj

    return true
end

---Finds and returns the first stored object that matches
---the conditions of the given predicate function.
---@param predicate fun(obj: any, key?: string): boolean The predicate function used for searching.
---@return any|nil obj Returns `nil` if none are found.
---@return string? key
function REGISTRY_BASE:Find(predicate)
    for key, obj in pairs(self.registry) do 
        if predicate(obj, key) then return obj, key end
    end

    return nil
end

---Finds and returns all stored object that match
---the conditions of the given predicate function.
---@param predicate fun(obj: any, key?: string): boolean The predicate function used for searching.
---@return any[]|nil tbl Returns `nil` if none are found.
function REGISTRY_BASE:FindAll(predicate)
    local tbl = {}

    for key, obj in pairs(self.registry) do
        if predicate(obj, key) then tbl[#tbl + 1] = obj end
    end

    if #tbl == 0 then return nil end
    return tbl
end

---Gets an object stored inside the registry with 
---the given key or `nil` if nothing is found.
---@see ParseKey Returns the correct registry to find the entry in.
---@param key string
---@return any|nil obj
function REGISTRY_BASE:Get(key)
    local registry, key = self:ParseKey(key)
    if not registry then return nil end

    local obj = registry[key]

    return obj
end

---Removes an entry from the registry.
---@see ParseKey Returns the correct registry to find the entry in.
---@param key string
---@return any|false obj # Returns `false` if entry doesn't exist.
function REGISTRY_BASE:Deregister(key)
    local registry, key = self:ParseKey(key)

    local obj = registry[key]
    if not obj then 
        return false
    else
        registry[key] = nil
    end

    return obj
end

---@private
---Returns the registry object instantiated with the given ID.
---@warning Will throw an error if there is no object instated with this ID.
---@param id string The unique ID that the registry is stored with.
---@return REGISTRY_BASE registry The called registry object.
function REGISTRY_BASE:GetInstance(id)
    local registry = self.registryInstances[id]

    if not registry then 
        Error("No registry instance with id `", id, "` exists.")
    end

    return registry
end

---@private
---Creates a new registry instance, and stores it on the base to be called later.
---@param id string The unique ID with which the registry instance will be called with.
---@return REGISTRY_BASE new
function REGISTRY_BASE:New(id)
    local new = setmetatable({ id = id, registry = {} }, self)

    if self.registryInstances[id] then 
        Error("Another registry instance with ID `", id, "` exists.")
    else 
        self.registryInstances[id] = new
    end

    new.New = function()
        Error("Cannot instantiate a new registry object from a registry instance.")
    end

    return new
end

hg.registry = REGISTRY_BASE