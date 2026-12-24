---@class REBEL : PLAYER_CLASS
local REBEL = hg.player_class:New(
    "rebel",
    "Rebel",
    "The Resistance against the Combine."
)

REBEL.subClasses = {
    default = "Rifleman",
    breacher = "Breacher",
    grenadier = "Grenadier",
    heavy = "Heavy Support",
    sniper = "Marksman",
    medic = "Medic"
}
REBEL.modules = {
    "rebel_appearance"
}

REBEL.CanUseDefaultPhrase = true
REBEL.CanEmitRNDSound = false
REBEL.CanUseGestures = true