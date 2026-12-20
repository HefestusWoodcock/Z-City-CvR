---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_SOUNDS
local CLASS_SOUNDS = registry:GetPlayerClassModule("class_sounds")

---@class COMBINE_SOUNDS : CLASS_SOUNDS
local MODULE = hg.player_class_module:New(
    "combine_sounds",
    "Combine Sounds",
    "This module is used to generate sounds and phrases for Combine and Civil Protection units.",
    CLASS_SOUNDS
)

--[[ 
- Implementing this feature is entirely dependent on how the sound files are structured
- inside the content packs, and as such, I am not gonna bother with it until I've set
- up my own content pack of sounds that we use so I have a base line to work with
- and not have to cobble together novel solutions for each content pack.
-
- I also hate working with the current phrase system.

function CLASS_SOUNDS:On(player)
    
    
    if not table.IsEmpty(contextPhrases) then 
        self:ReplaceContextPhrases(function()
            local client = LocalPlayer()
            local class = client.PlayerClassName
            local subClass = client.subClass or "default"
            
            local organism = client.organism or {}
            local inPain = organism.pain > 60 ---@diagnostic disable-line:undefined-field

            local phraseID = self.uniqueID .. "_phrase"
            local sounds = self.sounds[subClass]
            local phrases = self.phrases[subClass]
            local contextPhrases = self.contextPhrases[subClass]

            if not lply:Alive() or organism.otrub or class ~= "combine" then
                return false
            end

            hg.radialOptions[#hg.radialOptions + 1] = {
                [1] = function(mouseClick)
                    if mouseClick == 1 or inPain then
                        self:PlayCharacterPhrase(player, inPain and sounds.pain[#sounds.pain] or phrases[math.random(#phrases)])
                    else
                        local tbl = {}
                        
                        tbl = self:RecursiveAssign(contextPhrases)

                        hg.CreateRadialMenu(tbl)
                    end
                end,
                [2] = organism.pain > 60 and (organism.pain <= 100 and "Yell in pain" or "Moan in pain") or "Do Phrase\nRMB - Menu"
            }
            
        end)
    end
    
end

function CLASS_SOUNDS:Off(player)
    
    if not table.IsEmpty(contextPhrases) then 
        self:RemoveContextPhrases()
    end
    
end
]]
