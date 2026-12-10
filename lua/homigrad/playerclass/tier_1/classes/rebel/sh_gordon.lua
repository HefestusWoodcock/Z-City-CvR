---@class GORDON : PLAYER_CLASS
local GORDON = hg.player_class:New(
    "gordon",
    "Gordon Freeman",
    "The One Free Man."
)

GORDON.CanUseDefaultPhrase = false
GORDON.CanEmitRNDSound = false
GORDON.CanUseGestures = true