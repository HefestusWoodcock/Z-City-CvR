---@class DEFAULT : PLAYER_CLASS
local DEFAULT = hg.player_class:New(
    "default", 
    "Default", 
    "Default class of a player.")

DEFAULT.CanUseDefaultPhrase = true
DEFAULT.CanEmitRNDSound = true
DEFAULT.CanUseGestures = true

if SERVER then 

    function DEFAULT:Off(player, data)
        return true
    end

    function DEFAULT:On(player, data)
        ApplyAppearance(player)

        return true
    end

    function DEFAULT:Guilt(player, victim)
        return
    end

end