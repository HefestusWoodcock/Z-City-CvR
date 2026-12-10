---@class PLAYER_CLASS_MODULE : CLASS_BASE
---@field id string
---@field name string
---@field description string
local MODULE = hg.class:CreateClass("player_class_module")

MODULE.id = "module"
MODULE.name = "Module"
MODULE.description = "Description of what this module does."

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")

---This method attaches a module instance to a class object.
---@generic T : PLAYER_CLASS
---@param instance T A class instance for the module to attach to.
---@return true bool Returns true if it encounter no errors.
---@deprecated Might cause issues with the load order of modules.
function MODULE:Attach(instance)
    if not instance:IsInstanceOf(hg.class) then 
        Error("Module `", self.id, "` tried to attach to non-class instance.")
    end

    local moduleId, index = instance:HasModule(self.id)
    if moduleId and not hg.loaded then 
        Error("Instance `", instance.type, "` already has a module `", self.id, "` attached.")
    elseif moduleId and hg.loaded then
        local modules = instance.modules
        modules[index] = self.id
    else 
        local modules = instance.modules
        modules[#modules + 1] = self.id
    end

    return true
end

---Runs at game initialization.
---@param class PLAYER_CLASS
function MODULE:Init(class)
    return
end

---Checks if a player's class has the module attached.
---@param ply Player
---@return true | false # Returns true if player passes validation.
function MODULE:ValidatePlayer(ply)
    if not IsValid(ply) then return end

    local class = ply:GetPlayerClass()
    local moduleId = class:HasModule(self.id)
    if not moduleId or moduleId ~= self.id then return false end

    return true
end

---Player class module method called when the class is assigned.
---@param player? Player Player on which the module method is called on. 
---@param data? any A table of module-specific data to be processed.
function MODULE:On(player, data)
    return
end

---Player class module method called when the class is removed.
---@param player? Player Player on which the module method is called on. 
function MODULE:Off(player)
    return
end

---Player class event that runs when the player has spawned.
---@param player? Player Player on which the module method is called on.
function MODULE:PlayerSpawn(player)
    return
end

---Player class event that runs when the player has spawned.
---@param player? Player Player on which the module method is called on.
function MODULE:PlayerDeath(player)
    return
end

---Player class event that runs every think tick.
---@param player Player
---@param time number
---@param dTime number
function MODULE:Think(player, time, dTime)
    return
end

---Create a new player class module instance and 
---store in the player class module registry.
---@generic T : PLAYER_CLASS_MODULE
---@generic U : T
---@overload fun(id: string, name: string, description: string): T
---@overload fun(id: string, name: string, description: string, base: T): U
---@param id string Unique ID of the new instance module.
---@param name string Name of the module.
---@param description string Description of its function.
---@param base T Instance to inherit fields and methods from.
function MODULE:New(id, name, description, base)
    if base and not base:IsInstanceOf(self) then 
        Error("Tried to copy from non-`player_class_module` instance.")
    end

    local new = self:Super("New")

    new.id = id
    new.name = name
    new.description = description

    ---@type PLAYER_CLASS_MODULE
    new = setmetatable(new, self)

    new.New = function()
        Error("Cannot instantiate new module object from a module instance.")
    end

    if base then
        -- Have to do this so it doesn't mess with the CLASS_BASE meta-chain methods.
        base.__index = base
        new = setmetatable(new, base)
    end

    registry:AddPlayerClassModule(new)

    return new
end

hg.player_class_module = MODULE