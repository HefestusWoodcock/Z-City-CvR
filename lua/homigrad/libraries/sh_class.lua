---@class CLASS_BASE
---@field type string The type of the created class.
local CLASS_BASE = {}
CLASS_BASE.__index = CLASS_BASE
CLASS_BASE.type = "class"

---Checks if `other` is a member of self's ancestry chain.
---@param other CLASS_BASE An instance or a class to compare to.
---@return boolean bVal Returns true if other is member of the ancestry chain.
function CLASS_BASE:IsInstanceOf(other)
    for _, meta in ipairs(self:GetChain()) do
        if meta == other then 
            return true
        end
    end

    return false
end

---Returns the metatable membership chain for an instance.
---@return CLASS_BASE[] metaChain The metatable chain for the instance.
function CLASS_BASE:GetChain()
    local metaChain = { self }

    local meta = getmetatable(self)
    while (meta) do 
        table.insert(metaChain, meta)

        meta = getmetatable(meta)
    end

    return metaChain
end

---This method calls the super method of the next table up.
---@param methodName string Name of the method shared by both the parent and child instance.
---@param ... any Any argumets to be passed through the method.
---@return any? # Returns the method's return values.
function CLASS_BASE:Super(methodName, ...)
    local chain = self:GetChain()

    local callerInfo = debug.getinfo(2, "f")
    local callerFunc = callerInfo and callerInfo.func

    local startIndex = 2
    if callerFunc then 
        for i, cls in ipairs(chain) do 
            if rawget(cls, methodName) == callerFunc then 
                startIndex = i + 1
                break
            end
        end
    end

    for i = startIndex, #chain do 
        local fn = rawget(chain[i], methodName)
        if fn then
            return fn(self, ...)
        end
    end

    local message = string.format("Super method `%s` could not be found.", methodName)
    error(message)
end

---Debugging methods.

---Prints out the name of object, and all its indexed fields.
function CLASS_BASE:Dump()
    print(tostring(self))

    for k, v in pairs(self) do 
        print(string.format(
            "Key: %s | Value: %s",
            tostring(k),
            tostring(v)))
    end
end

---Returns a string which includes the object name.
---@return string str A string representation of the table.
function CLASS_BASE:__tostring()
    return "Object of type " .. self.type
end

---@private
---Create a new class type using `parent` as inheritance, if provided.
---@generic T : CLASS_BASE
---@generic U : T
---@overload fun(type: string): T
---@overload fun(type: string, parent: T): U
---@param type string Replaces the name field for the new class type.
---@param parent T A parent class to inherit from.
---@return U new The newly created class type.
function CLASS_BASE:CreateClass(type, parent)
    parent = parent or hg.class

    local new = setmetatable({}, parent)
    new.__index = new
    new.type = type

    return new
end

---@protected
---Instantiate a new object by applying the class' meta on a new table.
---@generic T : CLASS_BASE
---@return T new The newly instantiated object.
function CLASS_BASE:New()
    local new = setmetatable({}, self)

    new.CreateClass = function()
        Error("Cannot create new classes from an instantiated object.")
    end

    return new
end

hg.class = CLASS_BASE