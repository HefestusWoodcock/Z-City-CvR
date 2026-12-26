ZBox = ZBox or {}
---@type table<string, ZBOX_PLUGIN>
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Maps = {
    ["rp_buhriz"] = true,
    ["gm_kandagal_insurgency"] = true,
    ["rp_taliur_city9"] = true,
    ["gm_somewhere_in_yugoslavia"] = true
}

local enabled = CreateConVar("zbox_enabled", 1, FCVAR_ARCHIVE, "Enables the ZBox plugin loader", 0, 1)

---Iterates through all ZBox Plugins and adds their implemented hooks.
---
---Runs the `ZBoxStart` hook event.
function ZBox.Enable()
    for id, plugin in pairs(ZBox.Plugins) do 
        for name, params in pairs(plugin.ConVars) do
            local conVarName = "zbox_" .. id .. "_" .. name

            if ConVarExists(conVarName) then 
                local conVar = GetConVar(conVarName)
                plugin.ConVars[name] = conVar
                continue 
            end

            local conVar 
                = CreateConVar(
                    conVarName, 
                    params.value, 
                    FCVAR_ARCHIVE, 
                    params.helptext, 
                    params.min, 
                    params.max)

            plugin.ConVars[name] = conVar
        end

        for eventName, func in pairs(plugin.Hooks) do 
            local identifier = eventName .. string.gsub(plugin.Name, "%s+", "")
            hook.Add(eventName, identifier, func)
        end
    end

    timer.Simple(1, function()
        hook.Run("ZBoxStart")
    end)
end

---Iterates through all ZBox Plugins and removes their hooks.
---
---Runs the `ZBoxEnd` hook event.
function ZBox.Disable()
    for _id, plugin in pairs(ZBox.Plugins) do 
        --[[
        for name, conVar in pairs(plugin.ConVars) do
            local params = {}

            params.value = conVar:GetDefault()
            params.helptext = conVar:GetHelpText()
            params.min = conVar:GetMin()
            params.max = conVar:GetMax()

            plugin.ConVars[name] = params
        end
        ]]

        for eventName, _ in pairs(plugin.Hooks) do 
            local identifier = eventName .. plugin.Name
            hook.Remove(eventName, identifier)
        end
    end

    timer.Simple(1, function()
        hook.Run("ZBoxEnd")
    end)
end

hook.Add("InitPostEntity", "InitZBox", function()
    if engine.ActiveGamemode() == "sandbox" and enabled:GetBool() then
        ZBox.Enable()
    end
end)

hook.Add("ShutDown", "ShutDownZBox", function()
    if engine.ActiveGamemode() == "sandbox" and enabled:GetBool() then
        ZBox.Disable()
        -- Has to be called here due to timers not running after the Lua environment has ended.
        local shutdown = true
        hook.Run("ZBoxEnd", shutdown)
    end
end)

---Disables or enables the ZBox system on `zbox_enabled` ConVar change.
cvars.AddChangeCallback(enabled:GetName(), function(_, oldValue, newValue)
    if oldValue == newValue then return end

    if tobool(newValue) then 
        ZBox.Enable()
    else 
        ZBox.Disable()
    end
end)

---@class ZBOX_PLUGIN
---@field Name string
---@field ConVars table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
---@field Hooks table<string, function>