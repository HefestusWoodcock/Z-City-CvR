ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["cleaner"] = ZBox.Plugins["cleaner"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["cleaner"]

PLUGIN.Name = "Cleaner"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = {
    enabled = {
        value = 1,
        helptext = "Enables entity checks for clean-up.",
        min = 0,
        max = 1
    },
    entity_logging = {
        value = 1,
        helptext = "Enables entity spawn time logging (make sure this is enabled for the clean-up checks and commands to work).",
        min = 0,
        max = 1
    },
    cleanup_interval = {
        value = 60,
        helptext = "The time interval for when the plugin should clean-up entities.",
        min = 0
    },
    entity_lifetime = {
        value = 60,
        helptext = "The lifetime of an entity until it should be removed.",
        min = 0
    },
    check_radius = {
        value = 1,
        helptext = "Enables the check for whether an alive player is within a clean-up candidate's radius; skips clean-up if true.",
        min = 0,
        max = 1
    },
    radius = {
        value = 250,
        helptext = "The radius that a candidate will check for alive player near it.",
        min = 0
    }
}
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = {}
local Hook = PLUGIN.Hooks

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
    local entityLogging = ConVars.entity_logging:GetBool()
    if not entityLogging then return end

    if ent:GetClass() == "prop_ragdoll" then
        AddEntitySpawnTime(ent, entitySpawnTimes.ragdoll)
    elseif ent:IsWeapon() then
        AddEntitySpawnTime(ent, entitySpawnTimes.weapon)
    end
end

---Removes the entity entry from their respective `spawnTimes` table.
---@param ent Entity
function Hook.OnEntityRemoved(ent)
    local entityLogging = ConVars.entity_logging:GetBool()
    if not entityLogging then return end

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
    local radiusCheck = ConVars.check_radius:GetBool()
    if not radiusCheck then return false end

    local radius = ConVars.check_radius:GetInt()
    local r2 = math.pow(radius, 2)
    local pos = ent:GetPos()
    for _, ply in ipairs(player:GetAll()) do 
        local chr = hg.GetCurrentCharacter(ply)
        if ply:IsAlive() and chr:GetPos():DistToSqr(pos) <= r2 then 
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
    local entityLifetime = ConVars.entity_lifetime:GetInt()

    for type, spawnTimes in pairs(entitySpawnTimes) do 
        for ent, spawnTime in pairs(spawnTimes) do 
            if not IsValid(ent) then 
                RemoveEntitySpawnTime(ent, spawnTimes)
                continue
            end

            if CurTime() - spawnTime >= entityLifetime then 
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
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    local cleanupInterval = ConVars.cleanup_interval:GetInt()
    if CurTime() - lastCleanupTick < cleanupInterval then return end
    lastCleanupTick = CurTime()

    CleanupEntities()
end

function Hook.PostCleanupMap()
    entitySpawnTimes = {
        ragdoll = {},
        weapon = {}
    }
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