---@type PLAYER_CLASS
local PLAYER_CLASS = hg.player_class
---@type CLASS_MODULE
local CLASS_MODULE = hg.module:GetType("class_module")

---@class CIVIL_PROTECTION : PLAYER_CLASS
local CIVIL_PROTECTION = PLAYER_CLASS:New(
    "Civil Protection",
    "civpro",
    "A police unit working as Civil Protection.")

CIVIL_PROTECTION.subClasses = {
    default = true,
    po = true,
    ci = true,
    so = true,
    pm = true,
    sgt = true,
    hi = true,
    lt = true
}

CIVIL_PROTECTION.moduleLoadOrder = {
    "class_sounds",
    --"class_squads",
    "class_loadouts",
    "class_appearance",
    "class_taglines",
    "class_hud",
    "class_spawn"
}

CLASS_MODULE:GetRegistered("class_sounds")
            :GetRegistered("combine_sounds")
            :Attach(CIVIL_PROTECTION)
--[[ CLASS_MODULE:GetRegistered("class_squads")
            :GetRegistered("civpro_squads")
            :Attach(CIVIL_PROTECTION) ]]
CLASS_MODULE:GetRegistered("class_appearance")
            :GetRegistered("civpro_appearance")
            :Attach(CIVIL_PROTECTION)
CLASS_MODULE:GetRegistered("class_loadouts")
            :Attach(CIVIL_PROTECTION)
CLASS_MODULE:GetRegistered("class_taglines")
            :GetRegistered("civpro_taglines")
            :Attach(CIVIL_PROTECTION)
CLASS_MODULE:GetRegistered("class_hud")
            :GetRegistered("civpro_hud")
            :Attach(CIVIL_PROTECTION)
CLASS_MODULE:GetRegistered("class_spawn")
            :Attach(CIVIL_PROTECTION)

CIVIL_PROTECTION.NoFreeze = true
CIVIL_PROTECTION.CanEmitRNDSound = false
CIVIL_PROTECTION.CanUseDefaultPhrase = false

if SERVER then 
    local ALLOWED_CLASSES = {
        combine = true,
        overwatch = true,
        gamemaster = true
    }

    local function CanListen(speaker, listener, isChat)
        if not IsValid(speaker) or not IsValid(listener) then 
            return false
        end

        local sClassID = speaker.PlayerClassName
        if sClassID ~= CIVIL_PROTECTION.uniqueID then return false end

        local lClassID = listener.PlayerClassName or "default"
        if not ALLOWED_CLASSES[lClassID] then return false end

        local speakerBreathing = ( speaker.organism.o2[1] >= 15 and not speaker.organism.holdingbreath )
        local canSpeak = speaker:Alive() and not speaker.organism.otrub and speakerBreathing
        local canListen = listener:Alive() and not listener.organism.otrub

        if not (canSpeak and canListen) then
            return false
        end

        return true
    end

    local function ParseText(text)
        local txt = text[1]
        local prefix = txt:sub(1, 1)
        if prefix ~= "/" then
            return text 
        end

        local split = string.Split(txt, " ")
        txt = table.concat(split, " ", 2)
        text[1] = txt

        return text
    end

    hook.Add("CanListenOverride", "TAC-Radio CP", function(speaker, listener, isChat, teamOnly, text)
        local sClassID = speaker.PlayerClassName
        if sClassID ~= CIVIL_PROTECTION.uniqueID then return end

        if CanListen(speaker, listener, isChat) then
            if isChat then
                local txt = ParseText({ text })[1]
                if txt == nil or txt == "" then return end

                local prefix = "[TAC-3 | " .. speaker:GetNWString("PlayerName")
                if speaker == listener then
                    speaker:zChatPrint(
                        Color(0, 200, 250),
                        prefix .. "]",
                        " <:: ",
                        txt,
                        " ::>"
                    )
                else 
                    listener:zChatPrint(
                        Color(0, 200, 250),
                        prefix .. "]",
                        " <:: ",
                        text,
                        " ::>"
                    )
                end

                return false
            else
                return true, false
            end
        end
    end)

    hook.Add("ModulateSpeakerVoice", "CP Vocoder", function(listener, speaker)
        if speaker == listener then return end
        local sClassID = speaker.PlayerClassName
        if sClassID ~= CIVIL_PROTECTION.uniqueID then return end
        local lClassID = listener.PlayerClassName or "default"

        if ALLOWED_CLASSES[lClassID] == nil then
            eightbit.SetShouldHearEffect(listener:UserID(), speaker:UserID(), true)
        else
            eightbit.SetShouldHearEffect(listener:UserID(), speaker:UserID(), false)
        end
    end)
end

function CIVIL_PROTECTION:On(player, data) 
    if SERVER then 
        player.organism.CantCheckPulse = true
        player.organism.recoilmul = 0.85

        eightbit.EnableEffect(player:UserID(), 14)
    end

    self:Super("On", player, data)
end

function CIVIL_PROTECTION:Off(player)
    if SERVER then 
        if IsValid(player.organism) then 
            player.organism.CantCheckPulse = nil
            hg.organism.Clear(player.organism)
        end

        eightbit.ClearPlayer(player:UserID())
    end

    self:Super("Off", player)
end

---@warning This is a leaf class, and as such, no new object can be instantiated.
CIVIL_PROTECTION.new = function()
    error(string.format("The class object %s is a leaf class.", self.className))
end