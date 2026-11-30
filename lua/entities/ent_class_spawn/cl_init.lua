include("shared.lua")

function ENT:Draw()
    local wep = LocalPlayer():GetActiveWeapon()
    if IsValid(wep) 
        and (wep:GetClass() ~= "weapon_physgun" or wep:GetClass ~= "gmod_tool") then return end

    self:DrawModel()
end