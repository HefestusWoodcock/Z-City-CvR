---@class CLASS_SOUNDS : PLAYER_CLASS_MODULE
---@alias SoundCategories "footsteps"|"pain"|"reload"|"death"
---@alias HookTable { hookName: string, func: fun(sounds, ...) }
---@field hooks table<SoundCategories, HookTable>
local MODULE = hg.player_class_module:New(
    "class_sounds", 
    "Class Sounds", 
    "A module used to set-up custom phrases and sound-effects for specific classes."
)

---@alias SoundConfig { footsteps: string[], pain: string[], reload: string[], death: string[] }

local VALID_HITGROUPS = {
    [HITGROUP_HEAD] = true,
    [HITGROUP_CHEST] = true,
    [HITGROUP_STOMACH] = true
}

MODULE.hooks = {
    footsteps = {
        hookName = "HG_PlayerFootstep",
        func = function(sounds, ply)
            local chr = hg.GetCurrentCharacter(ply)

            if ply:Alive() then
                if IsValid(ply.FakeRagdoll) and ply:GetNetVar("lastFake") == 0 then return end

                local sound = sounds[math.random(#sounds)]

                local isSneaking = not ply:IsSprinting() and ( ply:KeyDown(IN_DUCK) or ply:KeyDown(IN_WALK) )
                ply.lerpFootstep = LerpFT(0.5, ply.lerpFootstep or 60, isSneaking and 20 or 60)

                chr:EmitSound(sound, ply.lerpFootstep)
            end
        end
    },
    pain = {
        hookName = "HomigradDamage",
        func = function(sounds, ply, _, hitgroup)
            local chr = hg.GetCurrentCharacter(ply)
            local org = ply.organism

            local isResponsive = org and not org.otrub and ply:Alive()
            if isResponsive then
                local sound = sounds[math.random(#sounds)]

                local cooldown = ply.painCooldown or 0
                if VALID_HITGROUPS[hitgroup] and cooldown <= CurTime() then 
                    chr:EmitSound(sound, 100)
                    ply.painCooldown = CurTime() + SoundDuration(sound) + math.random(3)
                    ply.lastPhr = sound
                end
            end
        end
    },
    reload = {
        hookName = "HGReloading",
        ---@param weapon homigrad_base
        func = function(sounds, ply, wep)
            local chr = hg.GetCurrentCharacter(ply)
            local org = ply.organism

            local isResponsive = org and not org.otrub and ply:Alive()
            if isResponsive and wep.ShellEject ~= "ShotgunShellEject" then 
                local sound = sounds[math.random(#sounds)]

                chr:EmitSound(sound, 100)
                ply.phrCld = CurTime() + (SoundDuration(sound) or 0)
                ply.lastPhr = sound
                ply:Say("Reloading!")
            end
        end
    },
    death = {
        hookName = "PlayerDeath",
        func = function(sounds, ply, ply2)
            local chr = hg.GetCurrentCharacter(ply)
            local sound = sounds[math.random(#sounds)]

            if math.random() >= 0.7 then 
                chr:EmitSound(sound, 100)
            end
        end
    },
}

--[[
function MODULE:Init(classConfigs)
    util.AddNetworkString("PlayCharacterPhrase")
    net.Receive("PlayCharacterPhrase", function(len, player)
        if (player.phrCld or 0) > CurTime() then return end

        ---@type Entity
        ---@diagnostic disable-next-line
        local chr = hg.GetCurrentCharacter(player)

        local phrase = net.ReadString()
        local muffed = net.ReadBool()
        local pitch = net.ReadBool()
        chr:EmitSound(
            phrase, 
            muffed and 65 or 75,
            player.VoicePitch or 100,
            1,
            CHAN_AUTO, 
            0, 
            pitch and 56 or muffed and 14 or 0
        )

        if string.match( phrase, ".ogg" ) then // ogg doesn't return the right soundduration
            player.phrCld = CurTime() + 1
        else
            player.phrCld = CurTime() + (SoundDuration(phrase) or 0)
        end
        player.lastPhr = phrase
    end)

    return true
end
]]


---@see PLAYER_CLASS.GetConfig For calling sounds paths from a player's class.
---@param ply Player
---@return SoundConfig config
function MODULE:GetSoundConfig(ply)
    local class = ply:GetPlayerClass()
    local subClass = ply.subClass

    local config = class:GetConfig("sounds", subClass)

    return config
end

if CLIENT then 

    --[[
    - Implementing this feature is entirely dependent on how the sound files are structured
    - inside the content packs, and as such, I am not gonna bother with it until I've set
    - up my own content pack of sounds that we use so I have a base line to work with
    - and not have to cobble together novel solutions for each content pack.
    -
    - I also hate working with the current phrase system.

    function CLASS_SOUNDS:GetRandomPhrase(phrases)
        return table.Random(phrases)
    end

    function CLASS_SOUNDS:RecursiveAssign(tbl)
        local client = LocalPlayer()
		local new_tbl = {}
        local count = #new_tbl + 1

		for context, phrases in pairs(tbl) do	
			local soundName = phrases["soundName"] or nil

            if not soundName then 
                new_tbl[count] = {
					[1] = function(mouseClick)
						self:RecursiveAssign(phrases)
					end,
					[2] = context
				}
            else
                local targeted = phrases["targeted"]
                if targeted then 
                    new_tbl[count] = {
						[1] = function(mouseClick)
							if mouseClick == 1 then
								RunConsoleCommand("hg_phrase_context", context, SendRandomPhrase(value["Normal."]))
							else 
								MemberAssign(context, value["Order."])
							end
						end,
						[2] = context .. "\nRMB - Order Menu"
					}
                else 
                    new_tbl[count] = {
                        [1] = function()
                            self:PlayCharacterPhrase(client, self:GetRandomPhrase(phrases), nil, nil)
                        end,
                        [2] = context
                    }
                end
            end
		end

		hg.CreateRadialMenu(new_tbl)
		return new_tbl
    end

    ---Replaces the radial menu option for context phrases with a custom one.
    ---@param func fun(): boolean The function should return true if its replacing the option.
    function CLASS_SOUNDS:ReplaceContextPhrases(func)
        local identifier = self.uniqueID .. "_ContextRadial"
        hook.Add("HG_ReplacePhraseRadial", identifier, func)
    end

    ---Removes the custom radial menu option for phrases.
    function CLASS_SOUNDS:RemoveContextPhrases()
        local identifier = self.uniqueID .. "_ContextRadial"
        hook.Remove("HG_ReplacePhraseRadial", identifier)
    end

    
    function CLASS_SOUNDS:PlayCharacterPhrase(player, phrase, muffed, pitch)
        net.Start("PlayCharacterPhrase")
            net.WriteString(phrase)
            net.WriteBool(muffed or false)
            net.WriteBool(pitch or false)
        net.SendToServer()
    end
    ]]

else 

    ---This method allows for a sequence of sounds to be played.
    ---
    ---The parameters sent over match the internal `EmitSound()`.
    ---@param sounds string[] A table of ordered sound paths to play.
    ---@param position Vector The position where the sounds will play.
    ---@param entity? Entity The entity to emit the sounds from.
    ---@param channel? CHAN The sound channel.
    ---@param volume? number The volume of the sounds, from 0 to 1.
    ---@param soundLevel? SNDLVL The sound level of the sounds.
    ---@param soundFlags? SND The flags of the sounds.
    ---@param pitch? number The pitch of the sounds, from 0 to 255.
    ---@param dsp? number The DSP preset for the sounds.
    ---@param filter? CRecipientFilter If played serverside, 
    ---the sound will only be networked to the clients in the filter.
    function MODULE:PlaySequentialSounds(sounds, position, entity, channel, volume, soundLevel, soundFlags, pitch, dsp, filter) 
        local accumulator = 0
        for _, phrase in ipairs(sounds) do

            timer.Simple(accumulator, function ()
                EmitSound(
                    phrase, 
                    position, 
                    entity:EntIndex(), 
                    channel, 
                    volume, 
                    soundLevel, 
                    soundFlags, 
                    pitch, 
                    dsp, 
                    filter)
            end)
            accumulator = accumulator + SoundDuration(phrase) + 0.1

        end
    end

    function MODULE:Init(class)
        
        for category, hookTable in pairs(self.hooks) do 
            local classId = class.id
            local eventName = hookTable.hookName
            local identifier = eventName .. "_" .. classId
            local func = hookTable.func

            hook.Add(eventName, identifier, function(ply, ...)
                local isOfAssignedClass = class.id == ply.PlayerClassName 
                if not (self:ValidatePlayer(ply) and isOfAssignedClass) then return end

                local config = self:GetSoundConfig(ply)
                local sounds = config[category]
                if not sounds then return end

                local args = table.Pack(...)
                func(sounds, ply, unpack(args))
            end)
        end

    end

end