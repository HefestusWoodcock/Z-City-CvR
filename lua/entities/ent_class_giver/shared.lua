ENT.Type      = "anim"
ENT.Base      = "base_anim"
ENT.PrintName = "Class Giver"
ENT.Spawnable = false
ENT.Model     = "models/props_lab/hev_case.mdl"

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "ClassID")
    self:NetworkVar("Bool", 0, "RespawnPlayer")
end