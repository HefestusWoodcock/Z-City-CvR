---@class CIVIL_PROTECTION : PLAYER_CLASS
local CIVIL_PROTECTION = hg.player_class:New(
    "civpro",
    "Civil Protection",
    "A police unit working as Civil Protection."
)

CIVIL_PROTECTION.subClasses = {
    default = "Recruit",
    po = "Patrol Officer",
    ci = "Civil Investigator",
    so = "Supply Officer",
    pm = "Paramedic",
    sgt = "Sergeant",
    hi = "Head Investigator",
    lt = "Lieutenant"
}
CIVIL_PROTECTION.modules = {
    "class_sounds",
    "civpro_appearance",
    "civpro_tagline",
    "civpro_hud"
}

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
        if sClassID ~= CIVIL_PROTECTION.id then return false end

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
        if sClassID ~= CIVIL_PROTECTION.id then return end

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
        if not eightbit then return end
        if speaker == listener then return end
        local sClassID = speaker.PlayerClassName
        if sClassID ~= CIVIL_PROTECTION.id then return end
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

        if eightbit then eightbit.EnableEffect(player:UserID(), 14) end
    end

    self:Super("On", player, data)
end

function CIVIL_PROTECTION:Off(player)
    if SERVER then 
        if IsValid(player.organism) then 
            player.organism.CantCheckPulse = nil
            hg.organism.Clear(player.organism)
        end

        if eightbit then eightbit.ClearPlayer(player:UserID()) end
    end

    self:Super("Off", player)
end