AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    self:DrawShadow(false)
    self:SetNoDraw(true)
    self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
end

function ENT:Think()
    local parent = self:GetParent()
    if IsValid(parent) and (parent:IsPlayer() or parent.IsLambdaPlayer) and not parent:Alive() then
        self:Remove()
    end

    if IsValid(self) and self:GetLifetime() < CurTime() then 
        self:Remove()
    end
end

function ENT:UpdateTransmitState()
	return TRANSMIT_ALWAYS
end