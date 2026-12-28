local PlayerMeta = FindMetaTable("Player")
---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")

---Returns the player class instance assigned to a player.
---@generic T : PLAYER_CLASS
---@return T
function PlayerMeta:GetPlayerClass()
	local classId = self.PlayerClassName or "default"

	local class = registry:GetPlayerClass(classId)
	if not class then 
		Error(self:Nick(), " has been assigned a non-existing class with ID: ", classId) 
	end

	return class
end

---Runs a method of the player class instance that is assigned to a player.
---@generic T : PLAYER_CLASS
---@param methodName string Identifier of the method stored on the class instance.
---@param ...? any Any additional arguments to be supplied.
---@return fun(class: T, self: Player, ...: any?) func
function PlayerMeta:PlayerClassEvent(methodName, ...)
	--if name == "Think" then return end
	local class = self:GetPlayerClass()
	local func = class and class[methodName]

	if func then
		return func(class, self, ...)
	end
end

---@deprecated Not used anywhere. Don't even understand how it's supposed to be used.
function player.EventPoint(pos, name, radius, ...)
	for i, ply in player.Iterator() do
		if ply:GetPos():Distance(pos) > radius then continue end
		ply:PlayerClassEvent("EventPoint", name, pos, radius, ...)
	end
end

---@deprecated Not used anywhere. Don't even understand how it's supposed to be used.
function player.Event(ply, name, ...)
	ply:PlayerClassEvent("Event", name, ...)
end

hook.Add("Player Think", "ClassPlyThink", function(ply, time, dtime)
	ply:PlayerClassEvent("Think", time, dtime)
end)

if CLIENT then 

	net.Receive("SetupClass", function()
		local ply = net.ReadPlayer()
		if not IsValid(ply) then return end

		local oldClassId = ply.PlayerClassName or "default"
		local classId = net.ReadString()
		local class = registry:GetPlayerClass(classId)
		if not class then return end

		registry:RemoveAssignee(oldClassId, ply)
		registry:AddAssignee(classId, ply)

		local subClass = net.ReadString()
		local data = net.ReadTable()
		
		if LocalPlayer() ~= ply then
			ply.PlayerClassName = classId
			ply.subClass = subClass
			return
		end

		ply:PlayerClassEvent("Off")
		ply.PlayerClassName = classId
		ply.subClass = subClass
		ply:PlayerClassEvent("On", data)
	end)

	---@deprecated Doesn't seem to do anything aside from being related to another thing called PluvTown.
	hook.Add("PostDrawAppearance", "PlayerClass", function(ent, ply) end)

end