ENT.Type = "anim"
ENT.Base = "base_anim"
 
ENT.Category = "Ping System"

ENT.PrintName = "Ping Marker"
ENT.Author = "Aaron"
ENT.Contact = "..."
ENT.Purpose = "Mark"
ENT.Instructions = "Ping"
ENT.Spawnable = false
ENT.AdminSpawnable = false

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "PingType")
    self:NetworkVar("String", 1, "ClassID")
    self:NetworkVar("Int", 0, "Lifetime")
end