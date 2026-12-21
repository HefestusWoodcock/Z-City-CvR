if true then return end
---@diagnostic disable

---@type CLASS_SQUADS
local CLASS_SQUADS = hg.module:GetType("class_module"):GetRegistered("class_squads")

---@class CIVPRO_SQUADS : CLASS_SQUADS
local CIVPRO_SQUADS 
    = CLASS_SQUADS:New(
        "Civil Protection Squads", 
        "civpro_squads", 
        "This module is used to create squads for Civil Protection units.")

CIVPRO_SQUADS.callSigns = {
    "PT"
}

if CLIENT then 
    function CIVPRO_SQUADS:ValidatePlayer(player)
        if player.PlayerClassName == "overwatch" then return true end

        self:Super("ValidatePlayer", player)
    end
end

function CIVPRO_SQUADS:GenerateCallSign()
    local callSign = nil

    repeat
        local tag = self.callSigns[math.random(#self.callSigns)]
        local candidateCallSign = tag .. "-" .. math.random(100, 1000)

        if not self.usedCallSigns[candidateCallSign] then
            self.usedCallSigns[candidateCallSign] = true
            callSign = candidateCallSign
        end

    until callSign ~= nil
    
    return callSign
end

function CIVPRO_SQUADS:On(player, data)
    self:Super("On", player, data)

    if SERVER then 
        local callSign = data["squad"] or nil
        if not callSign or callSign == "none" then return end

        local squad
        if callSign == "new" then
            callSign, squad = self:CreateNewSquad()
            isLead = true
        else 
            squad = self:GetSquad(callSign)
            if not squad then return end
        end

        self:AssignPlayerToSquad(player, callSign)
        if isLead then
            self:MakeSquadLead(player)
        end
    end
end

function CIVPRO_SQUADS:New(moduleName, uniqueID, description)
    error(string.format("The module %s is a leaf class.", self.moduleName))
end