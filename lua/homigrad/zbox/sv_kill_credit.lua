ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["kill_credit"] = ZBox.Plugins["kill_credit"] or {}

local PLUGIN = ZBox.Plugins["kill_credit"]

PLUGIN.Name = "Kill Credit"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = {
    enabled = {
        value = 1,
        helptext = "Enables setting kill credits for players.",
        min = 0,
        max = 1
    },
    score = {
        value = 1,
        helptext = "Enables updating the player's score after the credit is assigned.",
        min = 0,
        max = 1
    },
    penalise_suicide = {
        value = 0,
        helptext = "Enables suicide penalisation.",
        min = 0,
        max = 1
    },
    penalise_teamkill = {
        value = 0,
        helptext = "Enables team-killing penalisation.",
        min = 0,
        max = 1
    },
    window = {
        value = 60,
        helptext = "The time window for when a death will be attributed as a kill to the damaging player.",
        min = 0
    }
}
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = {}
local Hook = PLUGIN.Hooks

local credit = {}

---Returns whether the player that last attacked the victim, and when.
---@param victim Player
---@return Player? attacker
---@return number? attackTime
local function GetCredit(victim)
    if credit[victim] then 
        local creditTable = credit[victim]
        return creditTable.attacker, creditTable.time
    end
end

---Stores a data pair of attacker:time, using the victim player as a record key.
---@param victim Player
---@param attacker Player
local function AssignCredit(victim, attacker)
    credit[victim] = {
        attacker = attacker,
        time = CurTime()
    }
end

---Saves the time at which a player used the `kill` console command.
---@param ply Player
function Hook.CanPlayerSuicide(ply)
    ply.suicideRequestedAt = CurTime()
end

---Assigns credit to the attacking player, whenever a player
---takes Z-City damage.
---
---Ignores NPC damage and physics damage.
---@param ply Player Player who took damage.
---@param dmgInfo CTakeDamageInfo
function Hook.HomigradDamage(ply, dmgInfo)
    if not (IsValid(ply) and ply:IsPlayer()) then return end

    local attacker = dmgInfo:GetAttacker()
    if not (IsValid(attacker) and attacker:IsPlayer()) then
        attacker = ply:GetPhysicsAttacker()
    end

    if IsValid(attacker) and attacker:IsPlayer() and attacker ~= ply then
        AssignCredit(ply, attacker)
    end
end

---Function to classify what the victim player died from.
---
---Will only return a player entity if there was a recent attacker in the window period.
---@param victim Player Player who died.
---@param inflictor CTakeDamageInfo
---@param attacker Entity The entity which inflicted death.
---@return "player"|"suicide"|"other" kind
---@return Player? attacker
local function ClassifyDeath(victim, inflictor, attacker)
    if IsValid(attacker) and attacker:IsPlayer() and attacker ~= victim then 
        return "player", attacker
    end

    local suicideTime = victim.suicideRequestedAt
    local isSuicide = suicideTime and CurTime() - suicideTime < 1 or false

    local window = ConVars.window:GetInt()
    local inWindow = CurTime() - time <= window
    
    local attacker, time = GetCredit(victim)
    if isSuicide then 
        return "suicide", (inWindow and attacker) or nil
    elseif IsValid(attacker) and inWindow then
        return "player", attacker
    end

    return "other"
end

---Function that updates scoreboard score of players.
---@param kind "player"|"suicide"|"other"
---@param victim Player
---@param attacker Player
local function UpdateScore(kind, victim, attacker)
    local enabled = ConVars.score:GetBool()
    if not enabled then return end

    if kind == "other" then 
        victim:AddFrags(1)
    else 
        local penalise = ConVars.penalise_suicide:GetBool()
        if kind == "suicide" and penalise then 
            victim:AddFrags(-1)
        end

        if kind == "player" or attacker then 
            if victim == attacker then return end

            local penalise = ConVars.penalise_teamkill:GetBool()
            local teamkill = victim.PlayerClassName == attacker.PlayerClassName
            if penalise and teamkill then 
                attacker:AddFrags(-1)
            else 
                attacker:AddFrags(1) 
            end

            victim:AddFrags(1)
        end
    end
end

---Classifies the death of the player, and runs the `DeathClassify` hook after.
---@param victim Player
---@param inflictor CTakeDamageInfo
---@param attacker Entity
function Hook.PlayerDeath(victim, inflictor, attacker) 
    local kind, attacker = ClassifyDeath(victim, inflictor, attacker)

    hook.Run("DeathClassify", kind, victim, attacker)

    UpdateScore(kind, victim, attacker)
end

---Removes the entry of the player that just respawned from the credit table.
---
---Clears their suicide request var.
---@param ply Player
function Hook.PlayerSpawn(ply) 
    if credit[ply] then
        credit[ply] = nil
    end
    ply.suicideRequestedAt = nil
end

--- Commands that manipulate player scores:

COMMANDS.clearscoreboard = {
    function(ply, args) 
        for _, ply in ipairs(player.GetAll()) do 
            ply:SetFrags(0)
            ply:SetDeaths(0)
        end

        ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The scores have been reset to 0.")
    end,
    1
}

COMMANDS.clearplayerscore = {
    function(ply, args)
        local plyApply
		if #args > 0 then
			local plyTbl = player.GetListByName(args[2])
			if #plyTbl == 0 then 
				ply:zChatPrint(
					Color(255, 150, 0), "[WARNING] ", 
					color_white, "No player with this nickname were found.")
				return
			elseif #plyTbl > 1 then 
				ply:zChatPrint(
					Color(255, 150, 0), "[WARNING] ", 
					color_white, "Too many players were found with a similar name.")
				return
			end

			for _, ply2 in ipairs(plyTbl) do
				plyApply = ply2
			end
		else 
			plyApply = ply
		end

        plyApply:SetFrags(0)
        plyApply:SetDeaths(0)
		ply:zChatPrint(
			Color(0, 200, 0), "[SUCCESS] ", 
			color_white, "The score of `" .. plyApply:Nick() .. "` has been reset.")
    end,
    1
}