AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local MAX_HEALTH = 300
local DAMAGE_AMOUNT = { [DMG_BLAST] = 100, [DMG_AIRBOAT] = 50 }
local USE_COOLDOWN = 1

function ENT:Initialize()
    self:SetModel(self.Model)
    self:PhysicsInitStatic(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)

    self:SetMaxHealth(MAX_HEALTH)
    self:SetHealth(MAX_HEALTH)

    self:Activate()

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then phys:EnableMotion(false) end
end

local function IsExplosion(dmg)
    return dmg:IsExplosionDamage() or dmg:IsDamageType(DMG_BLAST) or dmg:IsDamageType(DMG_AIRBOAT)
end

local dmgTick = 0
function ENT:OnTakeDamage(dmg)
    if self.destroyed or not IsExplosion(dmg) then return end

    local dmgTick = CurTime()
    if (self.lastDamageTick or 0) > dmgTick then return end
    self.lastDamageTick = dmgTick + 1

    local damage = DAMAGE_AMOUNT[dmg:GetDamageType()] or 50
    local health = self:Health() - damage
    self:SetHealth(math.max(health, 0))

    if health <= 0 then self:Destroy() end
end

function ENT:Destroy()
    if self.destroyed then return end
    self.destroyed = true

    local fx = EffectData()
    fx:SetOrigin(self:GetPos())
    util.Effect("Explosion", fx)

    self:Remove()
end

function ENT:CanUse(ply)
    return ply:Alive() and ply.PlayerClassName == self:GetPlayerClass()
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end

    local now = CurTime()
    if (activator.zcCacheNext or 0) > now then return end
    activator.zcCacheNext = now + USE_COOLDOWN

    if not self:CanUse(activator) then
        self:EmitSound("buttons/button10.wav")
        return
    end

    local Loadout = ZBox and ZBox.Plugins and ZBox.Plugins["loadout"]
    if not Loadout or not Loadout.GivePlayerSelection then return end

    Loadout.GivePlayerSelection(activator)
end