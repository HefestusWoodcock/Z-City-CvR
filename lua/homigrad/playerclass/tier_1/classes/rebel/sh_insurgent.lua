---@class INSURGENT : PLAYER_CLASS
local INSURGENT = hg.player_class:New(
    "insurgent",    
    "Insurgent",
    "Chechen Fighters."
)

INSURGENT.subClasses = {
    default = true,
    breacher = true,
    grenadier = true,
    heavy = true,
    sniper = true,
    medic = true
}
INSURGENT.modules = {
    "class_loadout",
    "rebel_appearance"
}

INSURGENT.CanUseDefaultPhrase = true
INSURGENT.CanEmitRNDSound = false
INSURGENT.CanUseGestures = true