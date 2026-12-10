---@class REFUGEE : PLAYER_CLASS
local REFUGEE = hg.player_class:New(
    "refugee",
    "Refugee",
    "An escapee from the cities."
)

REFUGEE.modules = {
    "class_loadout",
    "rebel_appearance"
}

REFUGEE.CanUseDefaultPhrase = true
REFUGEE.CanEmitRNDSound = false
REFUGEE.CanUseGestures = true