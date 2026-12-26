ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Supply Cache"
ENT.Spawnable = false

function ENT:SetupDataTables() 
    self:NetworkVar("String", 0, "PlayerClass")
end