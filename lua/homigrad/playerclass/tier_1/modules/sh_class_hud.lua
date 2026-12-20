---@class CLASS_HUD : PLAYER_CLASS_MODULE
---@field frt number
---@alias FuncTable table<string, function>
---@field hooks { screenspace: FuncTable, halo: FuncTable, element: FuncTable, translucent: FuncTable }
local MODULE = hg.player_class_module:New(
    "class_hud",
    "Class Hud",
    "A module used to create client-side HUDs for specific classes."
)

MODULE.frt = FrameTime() * 5
MODULE.hooks = {
    screenspace = { },
    halo = { },
    element = { },
    translucent = { }
}

MODULE.EFFECT_TYPE = {
    SCREENSPACE = "screenspace",
    HALO = "halo",
    HUD_ELEMENT = "element",
    TRANSLUCENT = "translucent"
}
local ADD_FUNCS = {
    [MODULE.EFFECT_TYPE.SCREENSPACE] = "AddScreenspaceEffect",
    [MODULE.EFFECT_TYPE.HALO] = "AddHalo",
    [MODULE.EFFECT_TYPE.HUD_ELEMENT] = "AddHUDElement",
    [MODULE.EFFECT_TYPE.TRANSLUCENT] = "AddTransluscentRenderables"
}
local REMOVE_FUNCS = {
    [MODULE.EFFECT_TYPE.SCREENSPACE] = "RemoveScreenspaceEffect",
    [MODULE.EFFECT_TYPE.HALO] = "RemoveHalo",
    [MODULE.EFFECT_TYPE.HUD_ELEMENT] = "RemoveHUDElement",
    [MODULE.EFFECT_TYPE.TRANSLUCENT] = "RemoveTransluscentRenderables"
}

if CLIENT then

    ---Takes a given client-side render function, and wraps
    ---a player class validation to it.
    ---@param func function
    ---@return function wrappedFunc
    function MODULE:WrapClassValidationTo(func)
        return function()
            if self:ValidatePlayer(LocalPlayer()) then 
                func()
            end
        end
    end

    ---Adds a new screen effect that can be toggable via a client-side convar.
    ---@param identifier string Name of the toggle.
    ---@param effects {flag: string, func: function}[] A table containing effect flags, and their respective functions.
    ---@param onToggle fun(enabled: boolean) A function that runs on change.
    ---@param default boolean The default state of the toggle.
    ---@return ConVar convar
    ---@deprecated Needs a rewrite as old implementation would encounter issues with toggled states.
    function MODULE:CreateToggleEffect(identifier, effects, onToggle, default)
        if true then error("Method is deprecated; marked for rewrite.") end

        for _, e in ipairs(effects) do 
            if not ADD_FUNCS[e.flag] then 
                error(string.format(
                    "Unknown effect flag %s has been supplied.",
                    e.flag))
            end
        end

        local applied = false
        local function ApplyState(enabled)
            enabled = enabled and true or false
            if applied == enabled then return end

            if onToggle then onToggle(enabled) end

            for _, e in ipairs(effects) do 
                local fnName = enabled and ADD_FUNCS[e.flag] or REMOVE_FUNCS[e.flag]
                -- This sends over an unnecessary param when a remove call is made.
                self[fnName](self, identifier, e.func)
            end
            
            applied = enabled
        end

        -- self.toggles[identifier] = { effects = effects, apply = ApplyState }

        ApplyState(default or false)

        return function(enabled)
            if enabled == nil then
                ApplyState(not applied)
            else
                ApplyState(enabled)
            end
        end
    end

    ---@param category "screenspace" | "halo" | "element" | "translucent"
    ---@param identifier string
    ---@param func function
    function MODULE:AddHookFunc(category, identifier, func)
        local hookFuncs = self.hooks[category]

        hookFuncs[identifier] = self:WrapClassValidationTo(func) 
    end

    ---@param category "screenspace" | "halo" | "element" | "translucent"
    ---@param identifier string
    function MODULE:RemoveHookFunc(category, identifier)
        local hookFuncs = self.hooks[category]

        hookFuncs[identifier] = nil
    end

    ---@param category "screenspace" | "halo" | "element" | "translucent"
    ---@param identifier string
    function MODULE:GetHookFunc(category, identifier)
        local hookFuncs = self.hooks[category]

        local func = hookFuncs[identifier]

        return func
    end

    ---Adds a new screenspace effect to be rendered.
    ---@param identifier string Name of the effect.
    ---@param func function The rendering function to be passed over.
    function MODULE:AddScreenspaceEffect(identifier, func)
        if self:GetHookFunc("screenspace", identifier) then 
            error(string.format(
                "Screenspace effect with name %s already exist for %s.", 
                identifier, 
                self.name))
        end

        self:AddHookFunc("screenspace", identifier, func)
    end

    ---Removes a screenspace effect from the render pool.
    ---@param identifier string Name of the effect.
    function MODULE:RemoveScreenspaceEffect(identifier)
        if not self:GetHookFunc("screenspace", identifier) then 
            error(string.format(
                "Screenspace effect with name %s could not be found for %s.", 
                identifier, 
                self.name))
        end

        self:RemoveHookFunc("screenspace", identifier)
    end

    ---Adds a new screenspace effect to be rendered.
    ---@param identifier string Name of the effect.
    ---@param func function The rendering function to be passed over.
    function MODULE:AddHalo(identifier, func)
        if self:GetHookFunc("halo", identifier) then 
            error(string.format(
                "Screenspace effect with name %s already exist for %s.", 
                identifier, 
                self.name))
        end

        self:AddHookFunc("halo", identifier, func)
    end

    ---Removes a screenspace effect from the render pool.
    ---@param identifier string Name of the effect.
    function MODULE:RemoveHalo(identifier)
        if not self:GetHookFunc("halo", identifier) then 
            error(string.format(
                "Screenspace effect with name %s could not be found for %s.", 
                identifier, 
                self.name))
        end

        self:RemoveHookFunc("halo", identifier)
    end

    ---Adds a new HUD element to be rendered.
    ---@param identifier string Name of the element.
    ---@param func function The rendering function to be passed over.
    function MODULE:AddHUDElement(identifier, func) 
        if self:GetHookFunc("element", identifier) then 
            error(string.format(
                "Screenspace effect with name %s already exist for %s.", 
                identifier, 
                self.name))
        end

        self:AddHookFunc("element", identifier, func)
    end

    ---Removes a hud element from the HUD render pool.
    ---@param identifier string Name of the element
    function MODULE:RemoveHUDElement(identifier)
        if not self:GetHookFunc("element", identifier) then 
            error(string.format(
                "Screenspace effect with name %s could not be found for %s.", 
                identifier, 
                self.name))
        end

        self:RemoveHookFunc("element", identifier)
    end

    ---@param identifier string
    ---@param func fun( bDrawingDepth: boolean, bDrawingSkybox: boolean, isDraw3DSkybox: boolean)
    function MODULE:AddTransluscentRenderables(identifier, func)
        if self:GetHookFunc("translucent", identifier) then 
            error(string.format(
                "Screenspace effect with name %s already exist for %s.", 
                identifier, 
                self.name))
        end

        self:AddHookFunc("translucent", identifier, func)
    end

    function MODULE:RemoveTransluscentRenderables(identifier)
        if not self:GetHookFunc("translucent", identifier) then 
            error(string.format(
                "Screenspace effect with name %s could not be found for %s.", 
                identifier, 
                self.name))
        end

        self:RemoveHookFunc("translucent", identifier)
    end

    function MODULE:On(player)
        local client = LocalPlayer()

        local screenspace = self.hooks.screenspace
        local halos = self.hooks.halo
        local elements = self.hooks.element
        local transluscent = self.hooks.translucent
        
        local screenspaceId = self.name .. "Screenspace"
        local haloId = self.name .. "Halo"
        local elementId = self.name .. "Element"
        local transluscentId = self.name .. "Transluscent"

        hook.Add("RenderScreenspaceEffects", screenspaceId, function()
            if not client:Alive() then return end

            for _, effect in pairs(screenspace) do
                if not isfunction(effect) then continue end
                effect()
            end
        end)

        hook.Add("PreDrawHalos", haloId, function()
            if not client:Alive() then return end

            for _, halo in pairs(halos) do 
                if not isfunction(halo) then continue end
                halo()
            end
        end)

        hook.Add("HUDPaint", elementId, function()
            if not client:Alive() then return end

            render.PushFilterMag(TEXFILTER.ANISOTROPIC)
            render.PushFilterMin(TEXFILTER.ANISOTROPIC)
            for _, element in pairs(elements) do
                if not isfunction(element) then continue end
                element()
            end
            render.PopFilterMag()
            render.PopFilterMin()
        end)

        hook.Add("PostDrawTranslucentRenderables", transluscentId, function( bDepth, bSkybox, isDraw3DSkybox)
            if not client:Alive() then return end

            for _, renderFunc in pairs(transluscent) do 
                if not isfunction(renderFunc) then continue end
                renderFunc(bDepth, bSkybox, isDraw3DSkybox)
            end
        end)
    end

    function MODULE:Off(player)
        local screenspaceId = self.name .. "Screenspace"
        local haloId = self.name .. "Halo"
        local elementId = self.name .. "Element"
        local transluscentId = self.name .. "Transluscent"

        hook.Remove("RenderScreenspaceEffects", screenspaceId)
        hook.Remove("PreDrawHalos", haloId)
        hook.Remove("HUDPaint", elementId)
        hook.Remove("PostDrawTranslucentRenderables", transluscentId)
    end

end