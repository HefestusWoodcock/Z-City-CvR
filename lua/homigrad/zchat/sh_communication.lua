local COMMUNICATION = {}
hg.communication = COMMUNICATION or {}

local MODES = {
	["YELL"] = "hg_dist_yell",
	["NORMAL"] = "hg_dist_normal",
	["WHISPER"] = "hg_dist_whisper"
}

---Returns the thickness of the walls (brush-only) between two points, or nil if there is no wall.
---@param from Vector
---@param to Vector
---@param filter? Entity|Entity[]
---@return number? thickness
---@warning This does not measure the thickness of multiple walls, and instead
---returns the distance between the first wall encountered and the last.
function COMMUNICATION.GetWallThickness(from, to, filter) 
	local mask = MASK_SOLID_BRUSHONLY

	local enter = util.TraceLine( {
		start = from,
		endpos = to,
		filter = filter,
		mask = mask,
	} )
	if not enter.Hit then return nil end

	local exit = util.TraceLine({
		start = to,
		endpos = from,
		filter = filter,
		mask = mask,
	})
	if not exit.hit then return nil end

	return enter.HitPos:Distance(exit.HitPos)
end

if SERVER then 
	util.AddNetworkString("DisableVolumeProximity")

	function COMMUNICATION.PhysicalModifier(ply, txt)
		if not ply:Alive() or not ply.organism then return end

		if ply.organism.pain > 80 then
			txt = table.Random(hg.sharp_pain)
		end

		local bJawBroken = ply.organism.jaw == 1 or ply.organism.jawdislocation
		local bUnintelligeble = ply.organism.brain > 0.05
		local bHasMassiveBrainDamage = ply.organism.brain > 0.14

		txt = utf8.force(txt)

		if bJawBroken then
			local iter = utf8.codes(txt)
			local len = 0
			local chars = {}
			local minus = utf8.codepoint("-", 1, 1)
			for i, code in iter do
				if math.random(3) == 1 then -- max dist 640
					code = minus
				end

				len = len + 1
				chars[len] = utf8.char(code)
			end
			txt = table.concat(chars)
		end

		if bUnintelligeble then
			local iter = utf8.codes(txt)
			local len = 0
			local chars = {}

			for _, code in iter do
				len = len + 1
				chars[len] = utf8.char(code)
			end

			for i, _ in ipairs(chars) do
				if i > 1 and math.random(bHasMassiveBrainDamage and 2 or 3) == 1 then
					local old = chars[i]
					chars[i] = chars[i - 1]
					chars[i - 1] = old
				end

				if bHasMassiveBrainDamage and math.random(3) == 1 then
					chars[i] = math.random(1, 2) == 1 and "m" or "b"
				end
			end

			txt = table.concat(chars)

			if bHasMassiveBrainDamage and math.random(2) == 1 then txt = hg.utf8_reverse(utf8.codes(txt), utf8.len(txt)) end
		end

		--if ply.organism.o2[1] < 15 or (ply.organism.brain > 0.15 and math.random(4) == 1) then return "..." end

		return txt
	end

	---The VoIP logic used to determine if a player can be heard.
	---@param speaker Player
	---@param listener Player
	---@param mode string
	---@param isChat boolean
	---@param teamOnly boolean
	---@param text string?
	---@return boolean canListen
	---@return boolean? is3D
	function COMMUNICATION.CanListen(speaker, listener, mode, isChat, teamOnly, text)
		if not IsValid(speaker) and not IsValid(listener) then return end

		local result, is3D 
			= hook.Run("CanListenOverride", speaker, listener, isChat, teamOnly, text)

		if result ~= nil then 
			local speak = speaker:IsSpeaking()
			speaker.IsSpeak = speak

			if speaker.IsOldSpeak ~= speaker.IsSpeak then
				speaker.IsOldSpeak = speak
				if speak then 
					hook.Run( "StartVoice", speaker, listener ) 
				else 
					hook.Run( "EndVoice", speaker, listener )
				end
			end

			return result, is3D
		end

		local append = (isChat and "_chat") or "_voice"
		local conVar = GetConVar(MODES[mode] .. append)
		local maxDist = conVar:GetInt()
		local dist = listener:GetPos():Distance(speaker:GetPos())

		local bothAlive = ( speaker:Alive() and listener:Alive() )
		local bothDead = ( not speaker:Alive() and not listener:Alive() )
		local bothConscious = ( not speaker.organism.otrub and not listener.organism.otrub )
		local speakerBreathing = ( speaker.organism.o2[1] >= 15 and not speaker.organism.holdingbreath )

		if bothAlive and bothConscious and speakerBreathing and dist < maxDist and not teamOnly then
			return true, true
		elseif bothDead then
			return true, false
		else
			return false
		end

	end

	COMMANDS.globalvoice = {
		function(ply, args) 
			local bool = ply:GetNWBool("GlobalVoice", false)
			ply:SetNWBool("GlobalVoice", not bool)

			local prefix = ply:GetNWBool("GlobalVoice") and "enabled" or "disabled"
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "Global speaking is now " .. prefix ..  " for you.")
		end,
		1
	}

end