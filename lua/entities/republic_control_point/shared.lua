---Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=2764500087

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Control Point Base"
ENT.Spawnable = true
ENT.Author = "Stoneman"
ENT.PointCache = {}
// Non SBTM
ENT.TeamEntities = {} -- Entities inside the control point per team.

function ENT:Initialize()
    // Invisible model
    self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
    self:ManipulateBoneScale(0, Vector(0, 0, 0))
    self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_BBOX)

    RepublicConquest.Point[self] = table.Count(RepublicConquest.Point) + 1

    if SERVER then
        self:SetTrigger(true)
    end
end

function ENT:CreateFakeProp(model)
    local prop = ents.Create("prop_physics")
    if not model then
        model = "models/props_c17/oildrum001.mdl"
    end
    prop:SetModel(model)
    prop:SetPos(self:GetPos())
    prop:SetAngles(self:GetAngles())
    prop:SetMoveType(MOVETYPE_VPHYSICS)
    prop:SetSolid(SOLID_VPHYSICS)
    prop:SetCollisionGroup(COLLISION_GROUP_NONE)
    prop:PhysicsInit(SOLID_VPHYSICS)
    local phys = prop:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
        phys:Wake()
    end
    prop:Spawn()
    prop:Activate()
    
    RepublicConquest:TieToEntity(prop, self, true)
end

function ENT:OnRemove()
    if SERVER then
        if self:GetTiedEntity() then
            if self:GetTiedEntity().CreatedByControlPoint == self then
                self:GetTiedEntity():Remove()
            end
        end
    end

    RepublicConquest.Point[self] = nil
end

// Tag the entity as a tie when we copy.
function ENT:PreEntityCopy()
    // We need to tag both entity and the control point with a unique identifier so we can tie them together when they are pasted.
    duplicator.StoreEntityModifier(self, "TiedControlPoint", {self:EntIndex()})
    duplicator.StoreEntityModifier(self:GetTiedEntity(), "TiedControlPoint", {self:EntIndex()})
end

function ENT:PostEntityPaste(ply, ent, createdEntities)
    timer.Simple(0, function()
        // Check if both the control point and tied entity have matching TiedControlPoint data.
        local dupedIndex = ent.TiedControlPoint[1]

        // If dupedIndex is nil, then we don't have a tied entity.
        if not dupedIndex then return end

        local newTiedEntity
        for _, entity in pairs(createdEntities) do
            if entity:GetClass() == "republic_control_point" then continue end
            local propIndex = entity.EntityMods.TiedControlPoint[1]

            // If the index matches, we have found the tied entity.
            if propIndex == dupedIndex then
                newTiedEntity = entity
                break
            end
        end

        local model = "models/props_c17/oildrum001.mdl"
        if newTiedEntity then
            model = newTiedEntity:GetModel()
        end

        local data = {
            radius = self:GetPointRadius(),
            owner = self:GetOwner(),
            time = self:GetTimeToCapture(),
            icon = self:GetPointIcon(),
            expectation = self:GetPlayerExpectation(),
            model = model,
            circle = self:GetPointCircle(),
            model_active = self:GetPointModelActive(),
            useproximity = self:GetUseProximity(),
            proximity = self:GetProximityDistance(),
        }

        // Re-run creation.
        RepublicConquest:AddPoint(self:GetPos(), data, newTiedEntity)
        
        self:Remove()
    end)
end

duplicator.RegisterEntityModifier("TiedControlPoint", function(ply, ent, data)
    ent.TiedControlPoint = data
end)

function ENT:CreateCustomCollision()
    local points = {}
    local radius = self:GetPointRadius()
    local height = 360  -- Total height of the cylinder
    local numPoints = 12  -- Reduced from 16 for optimization
    local topBottomOffset = height / 2

    -- Create bottom circle
    for i = 0, numPoints do
        local angle = math.rad((i / numPoints) * 360)
        local x = math.cos(angle) * radius
        local y = math.sin(angle) * radius
        table.insert(points, Vector(x, y, -topBottomOffset))
    end

    -- Create top circle
    for i = 0, numPoints do
        local angle = math.rad((i / numPoints) * 360)
        local x = math.cos(angle) * radius
        local y = math.sin(angle) * radius
        table.insert(points, Vector(x, y, topBottomOffset))
    end

    self:PhysicsInitConvex(points)
    self:EnableCustomCollisions()
end

---@deprecated Not used
function ENT:IsFriendlyNPC(ent)
    if not ent:IsNPC() then return false end
    if not self:GetUseNPCTeam() then return false end
    local anyPlayer = Entity(1)

    -- Use pcall to safely call Disposition
    local success, disposition = pcall(function()
        return ent:Disposition(anyPlayer)
    end)

    -- If pcall failed or disposition is not set, return false
    if not success or not disposition then return false end

    -- Check disposition
    return disposition == D_LI or disposition == D_NU
end

local GAMEMASTER_CLASSES = {
    overwatch = true,
    gamemaster = true
}

local CLASS_TEAMS = {
    combine = 2,
    civpro = 2,
    rebel = 3,
    refugee = 3,
    citizen = 3,
    insurgent = 3
}

function ENT:GetControlTeam(ent)
    if ent:IsPlayer() then 
        local classID = ent.PlayerClassName
        if GAMEMASTER_CLASSES[classID] then return nil end

        return CLASS_TEAMS[classID]
    end

    return nil
end

function ENT:StartTouch(ent)
    local entTeam = self:GetControlTeam(ent)
    // If a player is in a team..
    if entTeam then
        // Add them to their team table!
        self.TeamEntities[entTeam] = (self.TeamEntities[entTeam] or 0) + 1
    end

    if ent:IsPlayer() then
        ent:SetNWEntity("Conquest_ControlPoint", self)
    end
end

function ENT:EndTouch(ent)
    local entTeam = self:GetControlTeam(ent)
    // If a player is in a team..
    if entTeam and self.TeamEntities[entTeam] then
        // Remove them from their team table!
        self.TeamEntities[entTeam] = self.TeamEntities[entTeam] - 1

        // Cleaning up the table.
        if self.TeamEntities[entTeam] <= 0 then
            self.TeamEntities[entTeam] = nil
        end
    end

    if ent:IsPlayer() then
        if ent:GetNWEntity("Conquest_ControlPoint") == self then
            ent:SetNWEntity("Conquest_ControlPoint", ent)
        end
    end
end

function ENT:SetupDataTables()
    // Creation Data (Unchanged):
    self:NetworkVar("Float", 0, "PointRadius")
    self:NetworkVar("Vector", 0, "PointPosition")
    self:NetworkVar("String", 0, "PointIcon")
    self:NetworkVar("Int", 0, "PlayerExpectation")
    self:NetworkVar("Bool", 0, "PointModelActive")
    self:NetworkVar("Bool", 1, "PointCircle")
    self:NetworkVar("Bool", 2, "UseProximity")
    self:NetworkVar("Float", 1, "ProximityDistance")
    self:NetworkVar("Entity", 0, "TiedEntity")
    self:NetworkVar("String", 1, "PointModel")
    --self:NetworkVar("Bool", 3, "UseNPCTeam")

    // Capture Data:
    self:NetworkVar("Int", 1, "TeamOwner")
    self:NetworkVar("Float", 2, "Progress")
    self:NetworkVar("Float", 3, "TimeToCapture")
    self:NetworkVar("Int", 2, "TeamProgressing")
    self:NetworkVar("Bool", 4, "Contested")

    --self:SetTeamOwner(1) -- Set the owner to default.
    self:SetProgress(0) -- Starts at 0 progress.
    self:SetTeamProgressing(1) -- Starts at none.
    self:SetContested(false) -- Not contested.
end

function ENT:GetPointColor()
    return RepublicConquest.Teams[self:GetTeamOwner()].Color
end

function ENT:GetProgressorColor()
    return RepublicConquest.Teams[self:GetTeamProgressing()].Color
end