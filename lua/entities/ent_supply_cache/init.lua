AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local MODEL = "models/items/ammocrate_smg1.mdl"
local MAX_HEALTH = 300
local USE_COOLDOWN = 1   

function ENT:Initialize()
    self:SetModel(MODEL)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)

    self:SetMaxHealth(MAX_HEALTH)
    self:SetHealth(MAX_HEALTH)

    self:Activate()

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then phys:Wake() end
end

local function IsExplosion(dmg)
    return dmg:IsExplosionDamage() or dmg:IsDamageType(DMG_BLAST)
end

function ENT:OnTakeDamage(dmg)
    if self.destroyed or not IsExplosion(dmg) then return end

    local damage = math.Clamp(dmg:GetDamage(), 50, 100)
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
    return ply:Alive() and ply.PlayerClassName == self:GetClass()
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

    local plugin = ZBox and ZBox.Plugins and ZBox.Plugins["loadout"]
    if not plugin or not plugin.OpenLoadoutMenu then return end

    plugin.OpenLoadoutMenu(activator, true)
end