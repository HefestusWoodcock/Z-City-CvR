---@class COMBINE : PLAYER_CLASS
local COMBINE = hg.player_class:New(
    "combine",
    "Overwatch Transhuman Arm",
    "The military arm of the Combine."
)

COMBINE.subClasses = {
    default = "OWS - Rifleman",
    shotgunner = "OWS - Breacher",
    elite = "EOW - Command",
    sniper = "OWM - Marksman",
    ordinal = "OWC - Ordinal",
    grunt = "OWP - Grunt",
    wallhammer = "OWR - Wallhammer",
    suppressor = "OWR - A.P.F."
}
COMBINE.modules = {
    "class_sounds",
    "class_appearance",
    "combine_tagline",
    "combine_hud"
}

COMBINE.NoFreeze = true
COMBINE.CanEmitRNDSound = false
COMBINE.CanUseDefaultPhrase = false

if CLIENT then

    hook.Add("ZC_DisableShootTinnitus", "NoCombineTinnitus", function(lply)
        if lply.PlayerClassName ~= "combine" then return end
        return true
    end)

    hook.Add("ZC_BodyTemperature", "CombineSuitWarming", function(ply, org, timeValue, changeRate, MaxWarmMul, warmLoseMul)
        if ply.PlayerClassName ~= "combine" then return end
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
        if sClassID ~= COMBINE.id then return false end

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
        if sClassID ~= COMBINE.id then return end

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
        if not eightbit then return end
        if speaker == listener then return end
        local sClassID = speaker.PlayerClassName
        if sClassID ~= COMBINE.id then return end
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
end

function COMBINE:On(ply, data) 
    if SERVER then
        if ply.organism then 
            SetTranshumanOrganism(ply.organism)
        end

        if eightbit then eightbit.EnableEffect(ply:UserID(), 42263) end
    end

    self:Super("On", ply, data)
end

function COMBINE:Off(ply)
    if SERVER then 
        ply.organism.CantCheckPulse = nil
        hg.organism.Clear(ply.organism)

        if eightbit then eightbit.ClearPlayer(ply:UserID()) end
    end

    self:Super("Off", ply)
end

hook.Add("HG_CanThoughts", "CombineCantDumat", function(ply)
    if ply.PlayerClassName == "Combine" then
        return false
    end
end)