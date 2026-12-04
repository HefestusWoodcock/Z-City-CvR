ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Maps = {
    ["rp_truenorth_v1a"] = true,
}

local enableZBox = CreateConVar("zbox_enable", 1, FCVAR_ARCHIVE, "Enables the ZBox plugin loader", 0, 1)

---Iterates through all ZBox Plugins and adds their implemented hooks.
---
---Runs the `ZBoxStart` hook event.
function ZBox.Enable()
    for _id, plugin in pairs(ZBox.Plugins) do 
        for eventName, func in pairs(plugin.Hooks) do 
            local identifier = eventName .. plugin.Name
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
    if engine.ActiveGamemode() == "sandbox" and enableZBox:GetBool() then
        ZBox.Enable()
    end
end)

---Disables or enables the ZBox system on `zbox_enable` ConVar change.
cvars.AddChangeCallback("zbox_enable", function(_, oldValue, newValue)
    if oldValue == newValue then return end

    if tobool(newValue) then 
        ZBox.Enable()
    else 
        ZBox.Disable()
    end
end)