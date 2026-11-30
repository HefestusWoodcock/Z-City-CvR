local COMMUNICATION = hg.communication or {}
local PLAYER = FindMetaTable("Player")

CreateConVar("hg_dist_yell_chat", 4000, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum distance for listener to still be able to hear the speaker speaking.")
CreateConVar("hg_dist_normal_chat", 1500, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum distance for listener to still be able to hear the speaker speaking.")
CreateConVar("hg_dist_whisper_chat", 200, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum distance for listener to still be able to hear the speaker whispering.")

local maxLength = CreateConVar("zchat_maxmessagelength", "512", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Maximum message length allowed")

local MODES = {
	["YELL"] = "hg_dist_yell",
	["NORMAL"] = "hg_dist_normal",
	["WHISPER"] = "hg_dist_whisper"
}

---Returns true if the player is currently typing.
---@return boolean isTyping
function PLAYER:IsTyping()
	return self:GetNetVar("bIsTyping")
end

---@param speaker Player
---@param txtWrapper string[]
---@param mode string
local function UpdateText(speaker, txtWrapper, mode) 
	local txt = txtWrapper[1]
	
	local mode = speaker:GetNWString("CommunicationMode", "NORMAL")
	local conVar = GetConVar(MODES[mode] .. "_voice")
	local checkdist = conVar:GetInt()
	local dist = speaker:GetPos():Distance(lply:GetPos())

	if dist > checkdist then
		local cutdist = math.Clamp((dist - checkdist) / (checkdist), 0, 1)
		local cutamt = math.Round(cutdist * #txt)
		
		local iter = utf8.codes(txt)
		local len = 0
		local chars = {}
		local minus = utf8.codepoint("-", 1, 1)

		for i, code in iter do
			len = len + 1
			chars[len] = code--utf8.char(code)
		end

		for i, code in RandomPairs(chars) do
			if cutamt > 0 then
				cutamt = cutamt - 1

				code = minus
			end

			chars[i] = utf8.char(code)
		end

		txt = table.concat(chars)
	end

	txtWrapper[1] = txt
end

if CLIENT then

	hook.Add( "OnPlayerChat", "HGPlayerChat", function(speaker, text, mode, teamOnly, isDead) 
		if speaker:IsPlayer() and speaker:Alive() then
			local txtWrapper = { text }
			
			if hook.Run("HG_OnPlayerCommand", speaker, txtWrapper, text) then
				return true
			end

			UpdateText(speaker, txtWrapper, mode)

			if txtWrapper[2] then 
				text = string.format(" %s", txtWrapper[1])
			else 
				text = string.format(" says, \"%s\"", txtWrapper[1])
			end


			chat.AddText(speaker:GetPlayerColor():ToColor(), speaker:GetPlayerName(), txtWrapper[2] or color_white, text)
			
			return true ---Supresses normal chat.
		end
	end )
	

	local adminShow = ConVarExists("zb_admin_show_voicechat") and GetConVar("zb_admin_show_voicechat") or CreateClientConVar("zb_admin_show_voicechat","0",false,false,"Show voicechat panels for admins",0,1)
	hook.Add("PlayerStartVoice","RemoveVoicePanles",function(ply)
		if !IsValid(ply) then return end
		local lply = LocalPlayer()
		if IsValid(lply) and lply:IsAdmin() and adminShow:GetBool() then return end

		local other_alive = (ply:Alive() and LocalPlayer() != ply) or (ply.organism and (ply.organism.otrub or (ply.organism.brain and ply.organism.brain > 0.05)))

		return other_alive or nil
	end)

	-- CreateChat()

	hook.Add("PlayerBindPress", "ZChat", function(client, bind, pressed)
		bind = bind:lower()

		if (bind:find("messagemode") and pressed) then
			hg.chat:SetActive(true)

			return true
		end
	end)

	hook.Add("OnShowZCityPause", "ZChat", function()
		if !hg.chat:GetActive() then return end
		hg.chat:SetActive(false)

		return false
	end)

	hook.Add("HUDShouldDraw", "ZChat", function(name)
		if (name == "CHudChat") then
			return false
		end
	end)

	net.Receive("zChatMessage", function(len)
		local speaker = net.ReadEntity()
		local text = net.ReadString()
		local mode = net.ReadString()

		CHAT_SPEAKER = speaker

		local supressed = hook.Run("OnPlayerChat", speaker, text, mode, false, speaker:Alive())
		if !supressed then
			chat.AddText(speaker, ": ", text)
		end

		CHAT_SPEAKER = nil
	end)

	net.Receive("zChatGlobalMessage", function(len)
		local buffer = net.ReadTable()

		chat.AddText(unpack(buffer))
	end)

	hook.Add("ChatText", "ZChat", function(index, name, text, messageType)
		if (IsValid(hg.chat)) then
			hg.chat:AddMessage(text)
		end
	end)

	function chat.AddText(...)
		if (IsValid(hg.chat)) then
			hg.chat:AddMessage(...)
		end

		-- log chat message to console
		local textConsole = {}
		for _, v in ipairs({...}) do
			if (istable(v) or isstring(v)) then
				textConsole[#textConsole + 1] = v
			elseif (isentity(v) and v:IsPlayer()) then
				textConsole[#textConsole + 1] = team.GetColor(v:Team())
				textConsole[#textConsole + 1] = v:Name()
			elseif (type(v) != "IMaterial") then
				textConsole[#textConsole + 1] = tostring(v)
			end
		end
		textConsole[#textConsole + 1] = "\n"

		MsgC(unpack(textConsole))
	end

	hook.Add("ModifyMessageBuffer", "ChatFont", function(buffer, speaker)
		if !IsValid(speaker) or !speaker:IsPlayer() then return end

		if speaker.PlayerClassName == "furry" then
			buffer[#buffer + 1] = "<font=ZB_ProotOSChat>"
		elseif speaker:IsBerserk() then
			buffer[#buffer + 1] = "<font=BerserkChatFont>"
		end
	end)

	hook.Add("StartChat", "TypingBool", function()
		net.Start("zChatTyping")
			net.WriteBool(true)
		net.SendToServer()
	end)

	hook.Add("FinishChat", "TypingBool", function()
		net.Start("zChatTyping")
			net.WriteBool(false)
		net.SendToServer()
	end)

	local ghost = Color(118, 159, 255)
	local dead = Color(255, 0, 0)
	hook.Add("OnPlayerChat", "ZChatDead", function(ply, text, bTeam, bDead, bWhisper)
		if ( ply:IsPlayer() and !ply:Alive() ) then
			chat.AddText( dead, "*DEAD* ", ghost, ply:Nick(), ghost, ": "..text )
			return true
		end
	end)

	ZChatOpen = ZChatOpen or false

	hook.Add("StartChat", "ChatWhisper", function()		
		ZChatOpen = true
	end)
	
	hook.Add("FinishChat", "ChatWhisper", function()		
		ZChatOpen = false
	end)

else
	util.AddNetworkString("zChatMessage")
	util.AddNetworkString("zChatGlobalMessage")
	util.AddNetworkString("zChatTyping")

	net.Receive("zChatMessage", function(len, ply)
		local text = net.ReadString()

		local maxLen = maxLength:GetInt()

		if (text:utf8len() > maxLen) then
			ply:zChatPrint("The text has gone over the limit.") --- Test this
			return
		end

		hook.Run("PlayerSay", ply, text)
	end)

	net.Receive("zChatTyping", function(len, ply)
		ply:SetNetVar("bIsTyping", net.ReadBool())
	end)

	hook.Add("PlayerCanSeePlayersChat", "ProximityChat", function(text, teamOnly, listener, speaker)
		if not IsValid(speaker) then speaker = Entity(0) end

		local mode = speaker.chatMode or "NORMAL"
		local result 
			= COMMUNICATION.CanListen(speaker, listener, mode, true, teamOnly, text)

		return result
	end)

	hook.Add("HG_PlayerSay", "ChatModifier", function(ply, txtWrapper)
		local text = txtWrapper[1]

		txtWrapper[1] = COMMUNICATION.PhysicalModifier(ply, text)
	end)

	hook.Add("PlayerSay", "ZChat", function(speaker, text, teamOnly)
		local txtTbl = { text } ---Wrap the text in a table to pass it over for modifying.

		if hook.Run("HG_PlayerCommand", speaker, txtTbl, text) then 
			return ""
		end
		if hook.Run("HG_PlayerSay", speaker, txtTbl, text) then 
			return ""
		end

		text = isstring(txtTbl[1]) and txtTbl[1] or text
		if text == "" then return end
		
		
		if speaker:Alive() and speaker.organism and speaker.organism.otrub then return end

		local rf = RecipientFilter()
		for _, listener in player.Iterator() do
			if (hook.Run("PlayerCanSeePlayersChat", text, false, listener, speaker)) then
				rf:AddPlayer(listener)
			end
		end

		local mode = speaker.chatMode or "NORMAL"
		---Broadcasts the message to the player's on the Recipient Filter.
		net.Start("zChatMessage")
			net.WriteEntity(speaker)
			net.WriteString(text)
			net.WriteString(mode)
		net.Send(rf)

		---Logs chat message to console.
		local textConsole = {}
		textConsole[#textConsole + 1] = speaker:GetPlayerColor():ToColor()
		textConsole[#textConsole + 1] = speaker:GetNWString("PlayerName", speaker:Nick())
		textConsole[#textConsole + 1] = color_white
		textConsole[#textConsole + 1] = ": " .. text
		textConsole[#textConsole + 1] = "\n"
		MsgC(unpack(textConsole))

		---@diagnostic disable-next-line: undefined-global-assignment
		hook.Run("PostPlayerSay", client, chatType, text)

		speaker.chatMode = "NORMAL"

		return ""
	end)

	---Networks the buffer text to the player's client and prints it on their chat.
	---@param ... ... # Uses the `chat.AddText(...)` format.
	function PLAYER:zChatPrint(...)
		net.Start("zChatGlobalMessage")
			net.WriteTable({...})
		net.Send(self)
	end

	---Networks the buffer text to all connected clients and prints it on their chat.
	---@param ... string[] Uses the `chat.AddText(...)` format.
	function zChatPrint(...)
		net.Start("zChatGlobalMessage")
			net.WriteTable({...})
		net.Broadcast()
	end

end
