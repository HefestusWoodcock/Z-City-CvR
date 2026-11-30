---@type PLAYER_CLASS
local PLAYER_CLASS = hg.player_class
---@type CLASS_MODULE
local CLASS_MODULE = hg.module:GetType("class_module")

---@class COMBINE : PLAYER_CLASS
---@field configs {appearances: table, dispositions: table, loadouts: table, sounds: table, tags: table}
local COMBINE = PLAYER_CLASS:New(
    "Overwatch Transhuman Arm",
    "combine",
    "")

COMBINE.subClasses = {
    default = true,
    shotgunner = true,
    elite = true,
    sniper = true,
    ordinal = true,
    grunt = true,
    wallhammer = true,
    suppressor = true
}
COMBINE.moduleLoadOrder = {
    "class_sounds",
    "class_squads",
    "class_loadouts",
    "class_appearance",
    "class_taglines",
    "class_hud",
    "class_spawn"
}

CLASS_MODULE:GetRegistered("class_squads")
            :GetRegistered("combine_squads")
            :Attach(COMBINE)
CLASS_MODULE:GetRegistered("class_appearance")
            :Attach(COMBINE)
CLASS_MODULE:GetRegistered("class_loadouts")
            :Attach(COMBINE)
CLASS_MODULE:GetRegistered("class_taglines")
            :GetRegistered("combine_taglines")
            :Attach(COMBINE)
CLASS_MODULE:GetRegistered("class_sounds")
            :GetRegistered("combine_sounds")
            :Attach(COMBINE)
CLASS_MODULE:GetRegistered("class_hud")
            :GetRegistered("combine_hud")
            :Attach(COMBINE)
CLASS_MODULE:GetRegistered("class_spawn")
            :Attach(COMBINE)

COMBINE.NoFreeze = true
COMBINE.CanEmitRNDSound = false
COMBINE.CanUseDefaultPhrase = true

if CLIENT then

    hook.Add("ZC_DisableShootTinnitus", "NoCombineTinnitus", function(lply)
        if lply.PlayerClassName ~= "Combine" then return end
        return true
    end)

    hook.Add("ZC_BodyTemperature", "CombineSuitWarming", function(ply, org, timeValue, changeRate, MaxWarmMul, warmLoseMul)
        if ply.PlayerClassName ~= "Combine" then return end
        return changeRate, MaxWarmMul + 0.5, warmLoseMul - 0.4
    end)

else 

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
        if sClassID ~= COMBINE.uniqueID then return false end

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

    ---Speaker: Combine
    ---Listener: Player
    hook.Add("CanListenOverride", "TAC-Radio OTA", function(speaker, listener, isChat, teamOnly, text)
        local sClassID = speaker.PlayerClassName
        if sClassID ~= COMBINE.uniqueID then return end

        if CanListen(speaker, listener, isChat) then
            if isChat then
                local txt = ParseText({ text })[1]
                if txt == nil or txt == "" then return end

                local prefix = "[TAC-3 | " .. speaker:GetNWString("PlayerName")
                local postfix = " -> " .. listener:GetNWString("PlayerName") .. "]"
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

    hook.Add("ModulateSpeakerVoice", "OTA Vocoder", function(listener, speaker)
        if speaker == listener then return end
        local sClassID = speaker.PlayerClassName
        if sClassID ~= COMBINE.uniqueID then return end
        local lClassID = listener.PlayerClassName or "default"

        if ALLOWED_CLASSES[lClassID] == nil then
            eightbit.SetShouldHearEffect(listener:UserID(), speaker:UserID(), true)
        else
            eightbit.SetShouldHearEffect(listener:UserID(), speaker:UserID(), false)
        end
    end)

    --[[
    hook.Add("HG_StartVoice", "TAC-Radio OTA", function(output)
        for i, input in player.Iterator() do
            if CanListen(output, input, false) then
                if output == input then
                    RadioSoundOn(output, 100)
                    continue
                end

                RadioSoundOn(input, 100)
            end
        end
    end)

    hook.Add("HG_EndVoice", "TAC-Radio OTA", function(output)
        for i, input in player.Iterator() do
            if CanListen(output, input, false) then
                if output == input then
                    RadioSoundOff(output, 100)
                    continue
                end

                RadioSoundOff(input, 100)
            end
        end
    end)]]

end

local function SetTranshumanOrganism(org)
    if not IsValid(org) then return end

    org.CantCheckPulse = true
    org.bleedingmul = 0.75
    org.recoilmul = 0.6
    org.legstrength = 1.5
    org.stamina.range = 60 * 4
    org.stamina.max = 60 * 4
    org.stamina[1] = org.stamina.range

    org.shockMul = 0.4
    org.painMul = 0.6
    org.hurtMul = 0.8
    org.immobilizationMax = 10

    org.adrenalineStorage = 8

    org.CantCheckPulse = nil
end

function COMBINE:On(player, data) 
    if SERVER then
        if IsValid(player.organism) then 
            SetTranshumanOrganism(player.organism)
        end

        eightbit.EnableEffect(player:UserID(), 42263)
    end

    self:Super("On", player, data)
end

function COMBINE:Off(player)
    if SERVER then 
        player.organism.CantCheckPulse = nil
        hg.organism.Clear(player.organism)

        eightbit.ClearPlayer(player:UserID())
    end

    self:Super("Off", player)
end

hook.Add("HG_CanThoughts", "CombineCantDumat", function(ply)
    if ply.PlayerClassName == "Combine" then
        return false
    end
end)

---@warning This is a leaf class, and as such, no new object can be instantiated.
COMBINE.new = function()
    error(string.format("The class object %s is a leaf class.", self.className))
end