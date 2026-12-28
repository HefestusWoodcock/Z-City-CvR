local Player = FindMetaTable("Player")

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")

---Player meta-method that sets a player class based on the given ID.
---@overload fun(self: Player): nil
---@overload fun(self: Player, classId: string)
---@overload fun(self: Player, classId: string, subClass: string)
---@overload fun(self: Player, classId: string, subClass: string, data: table)
---@param classId string The unique id string of a registered class.
---@param subClass string A sub-class of the class.
---@param data table Table of data to be passed over to the class set-up method.
function Player:SetPlayerClass(classId, subClass, data)
	classId = classId or "default"
	subClass = subClass or "default"
	data = data or {}

	local class = registry:GetPlayerClass(classId)
	if not class then 
		Error("Tried to assign to player `", self:Nick(), "` non-existing class with ID: ", classId)
	end

	local oldClassId = self.PlayerClassName or "default"
	self:PlayerClassEvent("Off")
	registry:RemoveAssignee(oldClassId, self)

	self.PlayerClassName = classId
	self.subClass = class.subClasses[subClass] and subClass or "default"
	self:PlayerClassEvent("On", data)
	registry:AddAssignee(classId, self)

	local Loadout = ZBox.Plugins["loadout"]
	local output = Loadout.GetPlayerLoadout(self)
	if not output or output.class ~= classId then 
		Loadout.OpenLoadoutMenu(self, true)
	end

	net.Start("SetupClass")
		net.WritePlayer(self)
		net.WriteString(classId)
		net.WriteString(subClass)
		net.WriteTable(data)
	net.Broadcast()
end


util.AddNetworkString("SetupClass")
---Syncs player classes on new spawn.
hook.Add("PlayerInitializeSpawn", "PlayerClass", function(plySend)
	for _, ply in player.Iterator() do
		if not ply:GetPlayerClass() then continue end

		local classId = ply.PlayerClassName
		local subClass = ply.subClass
		net.Start("SetupClass")
			net.WritePlayer(ply)
			net.WriteString(classId)
			net.WriteString(subClass)
			net.WriteTable({ })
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

COMMANDS.assignclass = {
	function(ply, args)
		local classId = string.lower(args[1] or "")
		if classId == "" then 
			ply:zChatPrint(
				Color(255, 150, 0), "[WARNING] ", 
				color_white, "No <classId : string> argument given.")
			return
		end

		local class = registry:GetPlayerClass(classId)
		if not class then 
			ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Class `" .. classId .. "` does not exist.")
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
				ply2:SetPlayerClass(classId)
				plyApply = ply2
			end
		else 
			ply:SetPlayerClass(classId)
			plyApply = ply
		end

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The class for player `" .. plyApply:Nick() .. "` has been set to `" .. class.name .. "`.")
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
        local classId = string.lower(args[1] or "")
		if classId == "" then 
			ply:zChatPrint(
				Color(255, 150, 0), "[WARNING] ", 
				color_white, "No <classID : string> argument given.")
			return
		end

		local class = registry:GetPlayerClass(classId)
		if not class then 
			ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Class `" .. classId .. "` does not exist.")
			return 
		end
		local respawnPlayer = tobool(args[2] or false)

        local tr = ply:GetEyeTrace()
        local ent 
			= CreateClassGiver(
				class.id,
				tr.HitPos + tr.HitNormal * 10,
				nil,
				respawnPlayer)
		
        undo.Create("Class Giver")
            undo.AddEntity(ent)
            undo.SetPlayer(ply)
        undo.Finish()

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The class giver entity for class `" .. class.name .. "` has been placed.",
			color_white, "\n The respawn feature for the entity is " .. (respawnPlayer and "enabled" or "disabled") .. ".")
	end,
	1
}