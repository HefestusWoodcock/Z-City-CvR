AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local USE_COOLDOWN = 1

---@param ply Player
---@param classID string
local function ApplyClass(ply, classID)
    ply:SetPlayerClass(classID)
end

function ENT:Initialize()
    self:SetModel(self.Model or "models/props_junk/cardboard_box001a.mdl")
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then phys:Wake() end
end

function ENT:Use(activator)
    if not (IsValid(activator) and activator:IsPlayer() and activator:Alive()) then return end
    if (self.nextUse or 0) > CurTime() then return end
    self.nextUse = CurTime() + USE_COOLDOWN

    local classID = self:GetClassID()
    if classID == "" then return end
    if activator.PlayerClassName == classID then return end -- already that class

    ApplyClass(activator, classID)

    if self:GetRespawnPlayer() then 
        activator:Spawn()
    end
end