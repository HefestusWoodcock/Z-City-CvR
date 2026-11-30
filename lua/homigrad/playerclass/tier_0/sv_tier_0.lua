local PLAYER_CLASS = hg.player_class
local Player = FindMetaTable("Player")

---Player meta-method that sets a player class based on the given ID.
---@param classID? string The unique id string of a registered class.
---@param subClass? string A sub-class of the class.
---@param data? table Table of data to be passed over to the class set-up method.
function Player:SetPlayerClass(classID, subClass, data)
	classID = classID or "default"
	data = data or {}

	self:PlayerClassEvent("Off")
	local class = PLAYER_CLASS:GetClass(classID)
	subClass = class.subClasses[subClass] and subClass or "default"
	if class then 
		self.PlayerClassName = classID
		self.subClass = subClass
		self:PlayerClassEvent("On", data)
	end

	net.Start("SetupClass")
		net.WritePlayer(self)
		net.WriteString(classID)
		net.WriteString(subClass)
		net.WriteTable(data)
	net.Broadcast()
end


util.AddNetworkString("SetupClass")
---Syncs player classes on new spawn.
hook.Add("PlayerInitializeSpawn", "PlayerClass", function(plySend)
	for i, ply in player.Iterator() do
		if not ply:GetPlayerClass() then continue end
		print(ply:GetNWString("Class"))
		net.Start("SetupClass")
			net.WritePlayer(ply)
			net.WriteString(ply:GetNWString("Class"))
		net.Send(plySend)
	end
end)

hook.Add("PostPlayerSpawn", "PlayerClass", function(ply)
	hook.Run("PlayerClassSpawn", ply)
	ply:PlayerClassEvent("PlayerSpawn")
end)

hook.Add("PostPostPlayerDeath", "PlayerClass", function(ply, ragdoll)
	hook.Run("PlayerClassDeath")
	ply:PlayerClassEvent("PlayerDeath")
end)

hook.Add("Player Think", "ClassPlyThink", function(ply, time, dtime)
	ply:PlayerClassEvent("Think", player, time, dtime)
end)

COMMANDS.assignclass = {
	function(ply, args)
		local classID = string.lower(args[1] or "")
		if classID == "" then 
			ply:zChatPrint(
				Color(255, 150, 0), "[WARNING] ", 
				color_white, "No <classID : string> argument given.")
			return
		end

		local ok, class = pcall(PLAYER_CLASS.GetClass, PLAYER_CLASS, classID)
		if not ok and not class then 
			ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Class `" .. classID .. "` does not exist.")
			return 
		end
		
		local plyApply
		if #args > 1 then
			local plyTbl = player.GetListByName(args[2])
			if #plyTbl == 0 then 
				ply:zChatPrint(
					Color(255, 150, 0), "[WARNING] ", 
					color_white, "No player with this nickname were found.")
				return
			elseif #plyTbl > 1 then 
				ply:zChatPrint(
					Color(255, 150, 0), "[WARNING] ", 
					color_white, "Too many players were found with a similar name.")
				return
			end

			for _, ply2 in ipairs(plyTbl) do
				ply2:SetPlayerClass(classID)
				plyApply = ply2
			end
		else 
			ply:SetPlayerClass(classID)
			plyApply = ply
		end

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The class for player `" .. plyApply:Nick() .. "` has been set to `" .. class.className .. "`.")
	end,
	1
}

COMMANDS.removeclass = {
	function(ply, args)		
		local plyApply
		if #args > 0 then
			local plyTbl = player.GetListByName(args[2])
			if #plyTbl == 0 then 
				ply:zChatPrint(
					Color(255, 150, 0), "[WARNING] ", 
					color_white, "No player with this nickname were found.")
				return
			elseif #plyTbl > 1 then 
				ply:zChatPrint(
					Color(255, 150, 0), "[WARNING] ", 
					color_white, "Too many players were found with a similar name.")
				return
			end

			for _, ply2 in ipairs(plyTbl) do
				ply2:SetPlayerClass("default")
				plyApply = ply2
			end
		else 
			ply:SetPlayerClass("default")
			plyApply = ply
		end

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The class for player `" .. plyApply:Nick() .. "` has been reset.")
	end,
	1
}

local function CreateClassGiver(classID, pos, ang, respawnPlayer)
	---@type ent_class_giver
	local ent = ents.Create("ent_class_giver")
	print(ent, IsValid(ent), scripted_ents.Get("ent_class_giver"))
	ent:SetClassID(classID)
	ent:SetRespawnPlayer(respawnPlayer)
	ent:SetPos(pos)
	ent:SetAngles(ang or angle_zero)
	ent:Spawn()
	return ent
end

COMMANDS.setclassgiver = {
	function(ply, args) 
        local classID = string.lower(args[1] or "")
		if classID == "" then 
			ply:zChatPrint(
				Color(255, 150, 0), "[WARNING] ", 
				color_white, "No <classID : string> argument given.")
			return
		end

		local ok, class = pcall(PLAYER_CLASS.GetClass, PLAYER_CLASS, classID)
		if not ok and not class then 
			ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Class `" .. classID .. "` does not exist.")
			return 
		end
		local respawnPlayer = tobool(args[2] or false)

        local tr = ply:GetEyeTrace()
        local ent 
			= CreateClassGiver(
				class.uniqueID,
				tr.HitPos + tr.HitNormal * 10,
				nil,
				respawnPlayer)
        undo.Create("Class Giver")
            undo.AddEntity(ent)
            undo.SetPlayer(ply)
        undo.Finish()

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The class giver entity for class `" .. class.className .. "` has been placed.",
			color_white, "\n The respawn feature for the entity is " .. (respawnPlayer and "enabled" or "disabled") .. ".")
	end,
	1
}