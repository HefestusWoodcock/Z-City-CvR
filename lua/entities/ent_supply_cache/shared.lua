ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Supply Cache"
ENT.Spawnable = false
ENT.Model = "models/props/de_prodigy/ammo_can_01.mdl"

function ENT:SetupDataTables() 
    self:NetworkVar("String", 0, "PlayerClass")
end