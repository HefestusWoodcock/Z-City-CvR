---@class REBEL : PLAYER_CLASS
local REBEL = hg.player_class:New(
    "rebel",
    "Rebel",
    "The Resistance against the Combine."
)

REBEL.subClasses = {
    default = true,
    breacher = true,
    grenadier = true,
    heavy = true,
    sniper = true,
    medic = true
}
REBEL.modules = {
    "class_loadout",
    "rebel_appearance"
}

REBEL.CanUseDefaultPhrase = true
REBEL.CanEmitRNDSound = false
REBEL.CanUseGestures = true