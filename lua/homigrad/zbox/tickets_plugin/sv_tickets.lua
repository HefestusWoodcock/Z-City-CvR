ZBox = ZBox or {}
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Plugins["tickets"] = ZBox.Plugins["tickets"] or {}

---@type ZBOX_PLUGIN
local PLUGIN = ZBox.Plugins["tickets"]

PLUGIN.Name = "Tickets"

---@type table<string, { value: number, helptext?: string, min?: number, max?: number }|ConVar>
PLUGIN.ConVars = {
    enabled = {
        value = 1,
        helptext = "Enables disabling respawn when ticket count is at 0 (or lower).",
        min = 0,
        max = 1
    },
    base_amount = {
        value = 100,
        helptext = "The base amount of tickets assigned to each player class on initialisation.",
        min = 0
    },
    reduce_on_death = {
        value = 1,
        helptext = "Enables reducing ticket count on player death for player classes.",
        min = 0,
        max = 1
    },
    reduce_amount = {
        value = 1,
        helptext = "The amount by which to reduce ticket count on player death.",
        min = 0
    },
    bleed = {
        value = 0,
        helptext = "Enables reducing player class tickets on a set interval.",
        min = 0,
        max = 1
    },
    bleed_amount = {
        value = 1,
        helptext = "The amount by which to reduce ticket count on bleed tick.",
        min = 0
    },
    bleed_interval = {
        value = 5,
        helptext = "The time interval for ticket bleeding.",
        min = 0
    },
    second_wind = {
        value = 0,
        helptext = "Enables the second wind system.",
        min = 0,
        max = 1
    },
    second_wind_period = {
        value = 10,
        helptext = "The period of time where-in a player is in second wind state, and their death won't contribute to ticket-loss.",
        min = 0
    },
    second_wind_cooldown = {
        value = 60,
        helptext = "The cooldown period until the second wind state can be applie to a player again.",
        min = 0
    }
}
local ConVars = PLUGIN.ConVars

PLUGIN.Hooks = {}
local Hook = PLUGIN.Hooks

local tickets = {}
---Used to record when a player entity has entered the second wind state
---and be compared later to see if they are still under its effect.
local secondWind = {}
---Used to record when a player entity has exited the second wind state
---and be compared later to see if they are able to re-enter the state.
local secondWindCooldown = {}

-- Base Ticket Manipulation Functions:

---Pushes a serve-only integer to be stored globally. 
---@see Used by the `cl_ticker_counter` to display the amount of tickets when scoreboard is open.
---@param key string Index of the global variable.
---@param value number
local function PushGlobal(key, value)
    SetGlobalInt(key, value)
end

---Returns the amount of tickets a class has left.
---@param classId string
---@return number? total
local function GetClassTickets(classId)
    return tickets[classId]
end

---Sets the new ticket amount of class that stored on the local `tickets` table.
---@param classId string
---@param number number
---@return number? total If no class is registered with the given id, returns `nil`.
local function SetClassTickets(classId, number) 
    if not tickets[classId] then return end

    tickets[classId] = number
    PushGlobal("zbox_tickets_" .. classId, number)

    return number
end

---Resets the tickets of a class to the base value, stored in the `base_amount` CVar.
---@param classId string
---@return number? total If no class is registered with the given id, returns `nil`.
local function ResetClassTickets(classId)
    local baseAmount = ConVars.base_amount:GetInt()

    local total = SetClassTickets(classId, baseAmount)

    return total
end

---Adds the given ticket amount to the class total.
---@param classId string
---@return number? total If no class is registered with the given id, returns `nil`.
local function AddClassTickets(classId, amount)
    local total = GetClassTickets(classId)
    if not total then return end

    total = total + amount
    SetClassTickets(classId, total)

    return total
end

---Subtracts the given ticket amount to the class total.
---@param classId string
---@return number? total If no class is registered with the given id, returns `nil`.
local function SubtractClassTickets(classId, amount)
    local total = GetClassTickets(classId)
    if not total then return end

    total = total - amount
    SetClassTickets(classId, total)

    return total
end

-- Second Wind Logic Functions:

---Removes a recorded player key from the `secondWind` table.
---@param ply Player
local function ClearPlayerState(ply) 
    if secondWind[ply] then 
        secondWind[ply] = nil
    end
end

---Removes a recorded player key from the `secondWindCooldown` table.
---@param ply Player
local function ClearPlayerCooldown(ply) 
    if secondWindCooldown[ply] then 
        secondWindCooldown[ply] = nil
    end
end

---Removes a recorded player key from the `secondWind` and `secondWindCooldown` table.
---@see Uses `ClearPlayerState(ply)` and `ClearPlayerCooldown(ply)` internally.
---@param ply Player
local function ClearPlayerEntry(ply) 
    ClearPlayerState(ply)
    ClearPlayerEntry(ply)
end

---Returns the recorded time of when the player has entered the second wind state.
---
---If player is found to be invalid, then their entry is cleared.
---@param ply Player
---@return number? time
local function GetPlayerState(ply)
    if not IsValid(ply) then 
        ClearPlayerEntry(ply)
        return
    end

    return secondWind[ply]
end

---Saves the valid player entity into the `secondWind` table, with `CurTime()` as value.
---@param ply Player
local function SavePlayerState(ply)
    if not IsValid(ply) then return end

    secondWind[ply] = CurTime()
end

---Returns the recorded time of when the player has entered the second wind cooldown.
---
---If player is found to be invalid, then their entry is cleared.
---@param ply Player
local function GetPlayerCooldown(ply)
    if not IsValid(ply) then 
        ClearPlayerEntry(ply)
        return
    end

    return secondWindCooldown[ply]
end

---Saves the valid player entity into the `secondWindCooldown` table, with `CurTime()` as value.
---@param ply Player
local function SavePlayerCooldown(ply)
    if not IsValid(ply) then return end

    secondWindCooldown[ply] = CurTime()
end

---If the second wind system is enabled, the player will enter the second wind state based on:
--- 1. Them becoming unconscious;
--- 2. Their cooldown having passed.
---@param ply Player
function Hook.HG_OnOtrub(ply)
    local enabled = ConVars.second_wind:GetBool()
    if not enabled then return end

    local secondWindCooldown = ConVars.second_wind_cooldown:GetInt()
    local cooldown = GetPlayerCooldown(ply)
    if ( IsValid(ply) and not cooldown ) 
        or ( cooldown and CurTime() - cooldown > secondWindCooldown ) then
        ClearPlayerCooldown(ply)
        SavePlayerState(ply)
    end
end

---If the second wind system is enabled, the player will have their second wind state
---cleared; the cooldown will also be applied when they wake.
---@param ply Player
function Hook.HG_OnWakeOtrub(ply)
    local enabled = ConVars.second_wind:GetBool()
    if not enabled then return end

    local state = GetPlayerState(ply)
    if state then 
        ClearPlayerState(ply)
        SavePlayerCooldown(ply)
    end
end

---Checks if a player death is valid to have their class tickets reduced, based on:
--- 1. The death happened due to any other cause, except by another player.
--- 2. The attacking player was a teammate.
--- 3. Their death happened within 0.2 seconds of entering the second wind state.
--- 4. Their second wind state period had passed; or they weren't in it.
---@param kind "player"|"suicide"|"other"
---@param victim Player
---@param attacker Player
local function IsValidDeath(kind, victim, attacker) 
    if kind ~= "player" then return true end

    local vClassId = victim.PlayerClassName
    local aClassId = attacker.PlayerClassName
    if vClassId == aClassId then return true end

    local state = GetPlayerState(victim) or 0
    if not state or CurTime() - state <= 0.2 then return true end

    local period = ConVars.second_wind_period:GetInt()
    if CurTime() - state > period then return true end
end

local function NotifyPlayers(classId, amount)
    local shouldNotify = amount % 10 == 0
    if not shouldNotify then return end

    for _, ply in ipairs(player:GetAll()) do 
        if ply.PlayerClassName ~= classId then continue end

        local msg = string.format("Careful! The ticket count for your class has reached %d.", amount)
        ply:zChatPrint(
            Color(0, 220, 220), "[NOTICE] ", 
            color_white, msg)
    end
end

---Reduces the class tickets on death.
---@see If the second wind system is enabled, will run `IsValidDeath()` to see if the tickets should be reduced.
---@param kind "player"|"suicide"|"other"
---@param victim Player
---@param attacker Player
function Hook.DeathClassify(kind, victim, attacker)
    local enabled = ConVars.reduce_on_death:GetBool()
    if not enabled then return end

    local enabled = ConVars.second_wind:GetBool()
    if enabled then 
        local valid = IsValidDeath(kind, victim, attacker)
        if not valid then return end
    end

    local classId = victim.PlayerClassName
    local reduceAmount = ConVars.reduce_amount:GetInt()
    local amount = SubtractClassTickets(classId, reduceAmount)
    if not amount then return end

    NotifyPlayers(classId, amount)
end

---If there are no more class tickets left, and the ticket system 
---is enabled, the player of the class will not be able to respawn.
function Hook.PlayerDeathThink(ply)
    local enabled = ConVars.enabled:GetBool()
    if not enabled then return end

    local classId = ply.PlayerClassName
    local amount = GetClassTickets(classId)
    if not amount then return end

    local noTickets = amount < 0
    if noTickets then return noTickets end
end

local lastBleedTick = 0
---If the `bleed` CVar is enabled, the hook will lower the ticket
---amount of all classes based on a set interval and amount.
function Hook.Think()
    local enabled = ConVars.bleed:GetBool()
    if not enabled then return end

    local bleedInterval = ConVars.bleed_interval:GetInt()
    if CurTime() - lastBleedTick < bleedInterval then return end
    lastBleedTick = CurTime()

    local bleedAmount = ConVars.bleed_amount:GetInt()
    for classId, _ in pairs(tickets) do 
        SubtractClassTickets(classId, bleedAmount)
    end
end


local DISABLED_CLASSES = {
    gamemaster = true,
    overwatch = true,
    default = true
}
---Generates the base ticket amount for all classes, with a few exceptions in `DISABLED_CLASSES`.
---
---Creates two new CVarChangeCallback functions for `enabled` and `base_amount` to update the
---score board UI.
function Hook.ZBoxStart()
    ---@type PLAYER_CLASS_REGISTRY
    local registry = hg.registry:GetInstance("player_class")
    local classes = registry:GetAllPlayerClasses()

    local baseAmount = ConVars.base_amount:GetInt()
    for classId, _ in pairs(classes) do 
        if DISABLED_CLASSES[classId] then continue end
        tickets[classId] = baseAmount

        PushGlobal("zbox_tickets_" .. classId, baseAmount)
    end

    PushGlobal("zbox_tickets_base", baseAmount)
    SetGlobalBool("zbox_tickets_active", true)

    cvars.AddChangeCallback(ConVars.enabled:GetName(), function(_, oldValue, newValue)
        if oldValue == newValue then return end

        local enabled = tobool(newValue)
        if enabled then 
            SetGlobalBool("zbox_tickets_active", true)
        else 
            SetGlobalBool("zbox_tickets_active", false)
        end
    end, ConVars.enabled:GetName() .. "_callback")

    cvars.AddChangeCallback(ConVars.base_amount:GetName(), function(_, oldValue, newValue)
        if oldValue == newValue then return end

        PushGlobal("zbox_tickets_base", tonumber(newValue))
    end, ConVars.base_amount:GetName() .. "_callback")
end

---Clears the `ticket` table. Removes all CVarCallback functions. Disables scoreboard UI element.
function Hook.ZBoxEnd()
    tickets = {}

    SetGlobalBool("zbox_tickets_active", false)

    cvars.RemoveChangeCallback(ConVars.enabled:GetName(), ConVars.enabled:GetName() .. "_callback")
    cvars.RemoveChangeCallback(ConVars.base_amount:GetName(), ConVars.base_amount:GetName() .. "_callback")
end

---Admin commands for manipulating class tickets below:

COMMANDS.getclasstickets = {
    function(ply, args)
        local classId = string.lower(args[1] or "")
        
        if classId == "" then
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The ticket amounts of all classes are:")
            for classId, _ in pairs(tickets) do
                local total = GetClassTickets(classId)
                ply:zChatPrint(color_white, classId, ": ", tostring(total))
            end
            return
        end

        local total = GetClassTickets(classId)
        if total then 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The ticket amount of class `", classId, "` is: ", tostring(total))
        else 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Class `", classId, "` not found to be registered.")
        end
    end,
    0
}

COMMANDS.resetclasstickets = {
    function(ply, args)
        local classId = string.lower(args[1] or "")
        
        if classId == "" then 
            for classId, _ in pairs(tickets) do 
                ResetClassTickets(classId)
            end
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The tickets of all classes have been reset.")
            return
        end

        if ResetClassTickets(classId) then 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The tickets of class `", classId, "` have been reset.")
        else 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Class `", classId, "` not found to be registered.")
        end
    end,
    1
}

COMMANDS.setclasstickets = {
    function(ply, args)
        local number = tonumber(args[1])
        if not number then 
            ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Invalid number entered.")
            return
        end

        local classId = string.lower(args[2] or "")
        if classId == "" then 
            for classId, _ in pairs(tickets) do 
                SetClassTickets(classId, number)
            end
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The tickets of all classes have been set to ", tostring(number), ".")
            return
        end

        if SetClassTickets(classId, number) then 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The tickets of class `", classId, "` have been set to ", tostring(number), ".")
        else 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Class `", classId, "` not found to be registered.")
        end
    end,
    1
}

COMMANDS.addclasstickets = {
    function(ply, args)
        local number = tonumber(args[1])
        if not number then 
            ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Invalid number entered.")
            return
        end

        local classId = string.lower(args[2] or "")
        if classId == "" then 
            for classId, _ in pairs(tickets) do 
                AddClassTickets(classId, number)
            end
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, tostring(number), " tickets have been added to all classes.")
            return
        end

        local total = AddClassTickets(classId, number)
        if total then 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, tostring(number), " tickets have been added to class `", classId, "`, summing up to ", tostring(total), ".")
        else 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Class `", classId, "` not found to be registered.")
        end
    end,
    1
}

COMMANDS.subclasstickets = {
    function(ply, args)
        local number = tonumber(args[1])
        if not number then 
            ply:zChatPrint(
				Color(255, 0, 0), "[ERROR] ", 
				color_white, "Invalid number entered.")
            return
        end

        local classId = string.lower(args[2] or "")
        if classId == "" then 
            for classId, _ in pairs(tickets) do 
                SubtractClassTickets(classId, number)
            end
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, tostring(number), " tickets have been subtracted from all classes.")
            return
        end

        local total = SubtractClassTickets(classId, number)
        if total then 
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, tostring(number), " tickets have been subtracted from class `", classId, "`, with the difference being ", tostring(total), ".")
        else 
            ply:zChatPrint(
                Color(255, 150, 0), "[WARNING] ", 
                color_white, "Class `", classId, "` not found to be registered.")
        end
    end,
    1
}