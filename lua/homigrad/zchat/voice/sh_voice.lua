-- Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=3293939372

local COMMUNICATION = hg.communication or {}

CreateConVar("hg_dist_yell_voice", 4000, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum distance for listener to still be able to hear the speaker yelling.")
CreateConVar("hg_dist_normal_voice", 1500, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum distance for listener to still be able to hear the speaker speaking.")
CreateConVar("hg_dist_whisper_voice", 200, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum distance for listener to still be able to hear the speaker whispering.")
local proximity = CreateConVar("hg_proximity_enabled_voice", 1, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enables/disables voice proximity chat.", 0, 1)
local muteVolume = CreateConVar("hg_voice_proxmity_muted_volume", 0.4, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How muffled the voice is behind a wall. (0-1)", 0, 1)

local MODES = {
	["YELL"] = "hg_dist_yell",
	["NORMAL"] = "hg_dist_normal",
	["WHISPER"] = "hg_dist_whisper"
}

if CLIENT then

    local function UpdateVoiceDSP(speaker, listener)
        if not IsValid(listener) 
            or not IsValid(speaker) then return end

        if not proximity:GetBool() or speaker.radioEnable then
            speaker:SetVoiceVolumeScale(1)
            return
        end

        if IsValid(listener:GetObserverTarget()) then listener = listener:GetObserverTarget() end
        if IsValid(listener.fh_target_player) then listener = listener.fh_target_player end

        local mode = speaker:GetNWString("CommunicationMode", "NORMAL")
		local conVar = GetConVar(MODES[mode] .. "_voice")
		local maxDist = conVar:GetInt()
        local dist = listener:GetPos():Distance(speaker:GetPos())

        if dist > maxDist then return end

        local trace = util.TraceLine({
            start = listener:EyePos(),
            endpos = speaker:EyePos(),
            filter = function(ent)
                return ent ~= listener and ent ~= speaker 
                and not ent:IsPlayer() and not ent:IsNPC() 
                and ent:GetClass() ~= "prop_physics"
            end
        })

        local volume = mode == "YELL" and 2 or 1
        local mute = muteVolume:GetFloat()

        if mode == "YELL" then 
            mute = math.max(mute * 2, 1)
        end

        if speaker:WaterLevel() == 3 then
            mute = math.max(mute / 2, 0)
        end

        if ( trace.Hit and (trace.MatType or 0) ~= 71 ) or speaker:WaterLevel() == 3 then
            volume = ( ( (dist / maxDist) * -1 ) + 1 ) * mute
        else
            volume = ( ( (dist / maxDist) * -1 ) + 1 )
        end

        speaker:SetVoiceVolumeScale(volume)
    end

    ---@type table<Player, boolean>
    local speakers = {}
    hook.Add("PlayerStartVoice", "SpeakerAdd", function(speaker)
        local client = LocalPlayer()
        if client ~= speaker then 
            speakers[speaker] = true
        end

        hook.Run("HG_StartVoice", speaker)
        return true
    end)
    
    hook.Add("PlayerEndVoice", "SpeakerRemove", function(speaker)
        speakers[speaker] = nil
        speaker:SetVoiceVolumeScale(1)

        hook.Run("HG_StartVoice", speaker)
    end)

    local nextUpdate = 0
    hook.Add("Think", "SpeakerVoiceFilterThink", function()
        if next(speakers) == nil or CurTime() < nextUpdate then return end
        nextUpdate = CurTime() + 0.1

        local listener = LocalPlayer()
        for speaker in pairs(speakers) do
            if not IsValid(speaker) or speaker:IsMuted() or not speaker:IsSpeaking() then
                speakers[speaker] = nil
            else
                if speaker:GetNWBool("GlobalVoice", false) then 
                    speaker:SetVoiceVolumeScale(1)
                    continue 
                end
                UpdateVoiceDSP(speaker, listener)
            end
        end
    end)

    local x, y = ScrW() * 0.5, ScrH() * 0.95
    hook.Add("HUDPaint", "CommunicationModeVisual", function()
        local client = LocalPlayer()
        local mode = client:GetNWString("CommunicationMode", "NORMAL")
        if mode == "NORMAL" then return end


        draw.DrawText(
            mode .. "ING...", 
            "HomigradFont",
            x - 1 , y - 1,
            Color(0, 0, 0, 255),
            TEXT_ALIGN_CENTER )
        draw.DrawText(
            mode .. "ING...", 
            "HomigradFont",
            x, y,
            Color(255, 255, 255, 200),
            TEXT_ALIGN_CENTER )
    end)

    ---@param mode string
    local function ChangeCommunicationMode(mode) 
        net.Start("ChangeCommunicationMode")
            net.WriteString(mode)
        net.SendToServer()
    end

    concommand.Add("hg_switch_mode_voice", function(ply)
        local MODES = { "WHISPER", "NORMAL", "YELL" }
        local client = LocalPlayer()
        local clientMode = client:GetNWString("CommunicationMode", "NORMAL")

        for i, mode in ipairs(MODES) do
            if mode == clientMode then 
                i = (i  % #MODES) + 1
                ChangeCommunicationMode(MODES[i])
                return
            end
        end
    end)

    concommand.Add("hg_yell_voice", function(ply)
        ChangeCommunicationMode("YELL")
    end)

    concommand.Add("hg_normal_voice", function(ply)
        ChangeCommunicationMode("NORMAL")
    end)

    concommand.Add("hg_whisper_voice", function(ply)
        ChangeCommunicationMode("WHISPER")
    end)

else

    util.AddNetworkString("ChangeCommunicationMode")
    net.Receive("ChangeCommunicationMode", function(len, ply)
        local mode = net.ReadString()

        ply:SetNWString("CommunicationMode", mode)
    end)

    hook.Add("PlayerCanHearPlayersVoice", "VoiceProximity", function(listener, speaker)
        hook.Run("ModulateSpeakerVoice", listener, speaker)

        local bool = speaker:GetNWBool("GlobalVoice", false)
        if speaker:GetNWBool("GlobalVoice", false) then
            return true, false
        end

        local proxEnabled = proximity:GetBool()
        if not proxEnabled then
            return true, false
        end

        local mode = speaker:GetNWString("CommunicationMode", "NORMAL")
        local result, is3D 
            = COMMUNICATION.CanListen(speaker, listener, mode, false, false, nil)
            
        return result, is3D
    end)

end