---@class INSURGENT : PLAYER_CLASS
local INSURGENT = hg.player_class:New(
    "insurgent",    
    "Insurgent",
    "Chechen Fighters."
)

INSURGENT.subClasses = {
    default = "Rifleman",
    breacher = "Breacher",
    grenadier = "Grenadier",
    heavy = "Heavy Support",
    sniper = "Marksman",
    medic = "Medic"
}
INSURGENT.modules = {
    "rebel_appearance"
}

INSURGENT.CanUseDefaultPhrase = true
INSURGENT.CanEmitRNDSound = false
INSURGENT.CanUseGestures = true