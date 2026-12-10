---@class CITIZEN : PLAYER_CLASS
local CITIZEN = hg.player_class:New(
    "citizen",
    "Citizen",
    "A normal citizen of the city."
)

CITIZEN.modules = {
    "rebel_appearance"
}

CITIZEN.CanUseDefaultPhrase = true
CITIZEN.CanEmitRNDSound = false
CITIZEN.CanUseGestures = true