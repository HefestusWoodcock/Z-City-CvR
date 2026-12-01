include("shared.lua")

local VALID_WEAPONS = {
    ["weapon_physgun"] = true,
    ["gmod_tool"] = true
}

function ENT:Draw()
    local wep = LocalPlayer():GetActiveWeapon()
    if IsValid(wep) and not VALID_WEAPONS[wep:GetClass()] then return end

    self:DrawModel()
end