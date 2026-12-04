ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["cleaner"] = ZBox.Plugins["cleaner"] or {}

local PLUGIN = ZBox.Plugins["cleaner"]

PLUGIN.Name = "Cleaner"
PLUGIN.Hooks = {}
local Hook = PLUGIN.Hooks

local CLEANUP_INTERVAL = 60
local ENTITY_LIFETIME  = 60
local RADIUS_CHECK     = 128

---Stores when an entity was spawned, to be compared later with the running
---timer to see if they have surpassed their lifetime (not exact, as the timer
---is liable to be updated if the clean-up fails).
---@type { weapon: table<SWEP, number>, ragdoll: table<prop_ragdoll, number> }
local entitySpawnTimes = {
    ragdoll = {},
    weapon = {}
}

---Adds an entity as key to the given `spawnTimes` table, 
---with the `CurTime()` return as their value.
---@param ent Entity
---@param spawnTimes table<Entity, number>
local function AddEntitySpawnTime(ent, spawnTimes)
    spawnTimes[ent] = CurTime()
end

---Removes an entity from the given `spawnTimes` table, if they are present.
---@param ent Entity
---@param spawnTimes table<Entity, number>
local function RemoveEntitySpawnTime(ent, spawnTimes) 
    if spawnTimes[ent] then 
        spawnTimes[ent] = nil
    end
end

---Adds the newly created entity to their respective `spawnTimes` table.
---@param ent Entity
function Hook.OnEntityCreated(ent)
    if ent:GetClass() == "prop_ragdoll" then
        AddEntitySpawnTime(ent, entitySpawnTimes.ragdoll)
    elseif ent:IsWeapon() then
        AddEntitySpawnTime(ent, entitySpawnTimes.weapon)
    end
end

---Removes the entity entry from their respective `spawnTimes` table.
---@param ent Entity
function Hook.OnEntityRemoved(ent)
    if ent:GetClass() == "prop_ragdoll" then
        RemoveEntitySpawnTime(ent, entitySpawnTimes.ragdoll)
    elseif ent:IsWeapon() then
        RemoveEntitySpawnTime(ent, entitySpawnTimes.weapon)
    end
end

---Based on entity type, it checks whether the entity can be removed safely,
---without harming gameplay or causing errors.
---@param ent Entity
local function CanRemoveSafely(ent) 
    if ent:GetClass() == "prop_ragdoll" then 
        local org = ent.organism
        if org and org.isPly then 
            return false
        end
    elseif ent:IsWeapon() then 
        local owner = ent:GetOwner()
        if IsValid(owner) and ( owner:IsPlayer() or owner:IsNPC() ) then 
            return false
        end
    end

    return true
end

---Checks if an alive player is within the sphere radius of the given entity.
---
---Internally, iterates over all players and compares the squared distance with the ent.
---@param ent Entity
local function IsPlayerInRadius(ent)
    local r2 = math.pow(RADIUS_CHECK, 2)
    local pos = ent:GetPos()

    for _, ply in ipairs(player:GetAll()) do 
        if ply:GetPos():DistToSqr(pos) <= r2 then 
            return true
        end
    end
    
    return false
end

---Runs through the spawn times of all entities stored in `entitySpawnTimes`,
---based on an interval.
---
---It removes invalid entity keys; and those entities that pass the removal checks.
---
---As of current, entities that cannot be safely removed and entities within an
---alive player's radius are skipped by it.
local function CleanupEntities()
    for type, spawnTimes in pairs(entitySpawnTimes) do 
        for ent, spawnTime in pairs(spawnTimes) do 
            if not IsValid(ent) then 
                RemoveEntitySpawnTime(ent, spawnTimes)
                continue
            end

            if CurTime() - spawnTime >= ENTITY_LIFETIME then 
                if not CanRemoveSafely(ent) or IsPlayerInRadius(ent) then 
                    AddEntitySpawnTime(ent, spawnTimes)
                    continue
                end

                RemoveEntitySpawnTime(ent, spawnTimes)
                ent:Remove()
            end
        end
    end
end

local lastCleanupTick = 0
---Normal think hook that runs the `CleanupEntities()` function on an interval.
function Hook.Think()
    if CurTime() - lastCleanupTick < CLEANUP_INTERVAL then return end
    lastCleanupTick = CurTime()

    CleanupEntities()
end

---Force removes all entities within the given `spawnTimes` table.
---
---Will still ignore those entities that are not safe to remove.
---@see `CanRemoveSafely(ent)` on what entities are skipped.
---@param spawnTimes table<Entity, number>
local function ClearEntities(spawnTimes)
    for ent, _ in pairs(spawnTimes) do 
        if not IsValid(ent) then 
            RemoveEntitySpawnTime(ent, spawnTimes)
            continue
        end

        if CanRemoveSafely(ent) then 
            RemoveEntitySpawnTime(ent, spawnTimes)
            ent:Remove()
        end
    end
end

---Admin commands for force cleaning entities below:

COMMANDS.clearragdolls = {
	function(ply, args) 
		ClearEntities(entitySpawnTimes.ragdoll)

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "All dead ragdolls have been cleared.")
	end,
	1
}

COMMANDS.clearweapons = {
	function(ply, args) 
		ClearEntities(entitySpawnTimes.weapon)

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "All weapons have been cleared.")
	end,
	1
}

COMMANDS.clearentities = {
	function(ply, args) 
		ClearEntities(entitySpawnTimes.ragdoll)
        ClearEntities(entitySpawnTimes.weapon)

		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "All entities (weapons and dead ragdolls) have been cleared.")
	end,
	1
}