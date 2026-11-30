---@type CLASS_MODULE
local CLASS_MODULE = hg.module:GetType("class_module")

---@class CLASS_SQUADS : CLASS_MODULE
---@field activeSquads table<string, Squad>
---@field defaultSize number
---@field hasLeader boolean
---@field keepNamesUnique boolean
---@field callSigns string[]
---@field usedCallSigns table<string, boolean>
---@field squadsSync boolean Used to determine if squads are synced accross realms.
---@field callSignSync boolean Used to determine if call signs are synced accross realms.
local CLASS_SQUADS = CLASS_MODULE:New(
        "Class Squads", 
        "class_squads", 
        "A module used to create player squads of the same class.")
CLASS_SQUADS.__index = CLASS_SQUADS

CLASS_SQUADS.activeSquads = {}

CLASS_SQUADS.defaultSize = 5
CLASS_SQUADS.hasLeader = true
CLASS_SQUADS.keepNamesUnique = true

CLASS_SQUADS.callSigns = {}
CLASS_SQUADS.usedCallSigns = {}

---@class Squad
---@field callSign string
---@field leader? Player
---@field members Player[]
---@warning Do not call squad structure methods outside of module,
---as there is no internal validation.
CLASS_SQUADS.structure = {
    leader = nil,
    members = {},
    AddMember = function(self, player)
        table.insert(self.members, player)
        return player
    end,
    RemoveMember = function(self, player)
        local player = table.RemoveByValue(self.members, player)
        return player
    end,
    MakeLeader = function(self, player)
        self.leader = player
        return player
    end,
    RemoveLeader = function(self)
        local player = self.leader
        self.leader = nil
        return player
    end
}
CLASS_SQUADS.structure.__index = CLASS_SQUADS.structure

function CLASS_SQUADS:Attach(classInstance)
    local uniqueID = CLASS_SQUADS.uniqueID
    self:Super("Attach", classInstance, uniqueID)
end

function CLASS_SQUADS:Init()
    if SERVER then

        hook.Add("PlayerInitialSpawn", "SyncSquadsOnConnect_" .. self.uniqueID, function(ply)
            local squads = self:GetAllSquads()

            local netstreamID = "SyncSquads_" .. self.uniqueID
            for callSign, squad in pairs(squads) do 
                local leader = squad.leader or nil
                local members = squad.members or {}

                netstream.Start(
                ply, 
                netstreamID, 
                callSign,
                leader,
                members)
            end
        end)

        hook.Add("PlayerDisconnected", "RemoveSquadOnDC_" .. self.uniqueID, function(ply)
            local callSign = self:GetPlayerSquad(ply)
            if not callSign then return end

            self:DeassignPlayerFromSquad(ply)
        end)
        
    else
        
        netstream.Hook("SyncSquads_" .. self.uniqueID, function(callSign, leader, members)
            local squad = setmetatable({ leader = nil, members = { } }, self.structure)

            for _, member in ipairs(members) do 
                squad:AddMember(member)
            end
            squad:MakeLeader(leader)

            self.activeSquads[callSign] = squad
            self.usedCallSigns[callSign] = true
        end)

        netstream.Hook("CreateSquad_" .. self.uniqueID, function(callSign)
            local squad = setmetatable({ leader = nil, members = { } }, self.structure)

            self.activeSquads[callSign] = squad
            self.usedCallSigns[callSign] = true
        end)

        netstream.Hook("DeleteSquad_" .. self.uniqueID, function(callSign)
            self.activeSquads[callSign] = nil
            self.usedCallSigns = nil
        end)

        netstream.Hook("AssignSquad_" .. self.uniqueID, function(callSign, player)
            local squad = self:GetSquad(callSign)
            player.squad = callSign

            squad:AddMember(player)
        end)

        netstream.Hook("DeassignSquad_" .. self.uniqueID, function(callSign, player)
            local squad = self:GetSquad(callSign)

            player.squad = nil
            squad:RemoveMember(player)
        end)

        netstream.Hook("UpdateSquadLead_" .. self.uniqueID, function(callSign, player)
            local squad = self:GetSquad(callSign)
            
            squad:MakeLeader(player)
        end)

        netstream.Hook("RemoveSquadLead_" .. self.uniqueID, function(callSign, player)
            local squad = self:GetSquad(callSign)
            
            squad:RemoveLeader()
        end)

    end
end

---Returns the call signs of all active squads.
---@return string[] callSigns
function CLASS_SQUADS:GetAllCallSigns()
    local callSigns = table.GetKeys(self.activeSquads)

    return callSigns
end

---Returns the found squad, or throws an error if not found.
---@param callSign string The call sign of the squad being requested.
---@return Squad squad The found squad object.
function CLASS_SQUADS:GetSquad(callSign)
    local squad = self.activeSquads[callSign]

    if not squad then
        ErrorNoHalt(string.format("Squad %s doesn't exist", callSign))
        return
    end

    return squad
end

---Returns all active squads.
---@return table<string, Squad> squads
function CLASS_SQUADS:GetAllSquads()
    local squads = table.Copy(self.activeSquads)

    return squads
end

---Returns the squad that a player belongs to, or `nil`.
---@see `CLASS_SQUADS:GetSquad(callSign)` - Uses this method internally.
---@param player Player
---@return string|false callSign
---@return Squad? squad
function CLASS_SQUADS:GetPlayerSquad(player)
    local callSign = player.squad
    if not callSign then return false end
    local squad = self:GetSquad(callSign)

    return callSign, squad
end

---Returns a `true` if the player is the leader of their squad.
---Will return false if player isn't in a squad.
---@param player Player
---@return boolean
function CLASS_SQUADS:IsPlayerSquadLead(player)
    local squad = select(2, self:GetPlayerSquad(player))
    if not squad then return false end

    return squad.leader == player
end

---Finds the next open valid squad for the player.
---@param player Player
---@return string|false callSign
---@return Squad? squad
function CLASS_SQUADS:GetOpenSquad(player) 
    for callSign, squad in pairs(self.activeSquads) do 
        if pcall(self.ValidateSquadMember, self, player, squad) then 
            return callSign, squad
        end
    end

    return false
end

---Generates a random call sign based on stored call signs.
---@warning If you run out of call signs, this method will throw an error.
---@return string callSign A unique call sign string.
function CLASS_SQUADS:GenerateCallSign()
    local totalCallSigns = #self.callSigns * 9
    if #self.usedCallSigns >= totalCallSigns then 
        error("The module `" .. self.uniqueID .. "` has run out of available callsigns.")
    end

    local callSign = nil
    repeat
        local tag = self.callSigns[math.random(#self.callSigns)]
        local candidateCallSign = tag .. "-0" .. math.random(9)

        if not self.usedCallSigns[candidateCallSign] then
            self.usedCallSigns[candidateCallSign] = true
            callSign = candidateCallSign
        end

    until callSign ~= nil
    
    return callSign
end

if SERVER then 

    ---Creates a new squad and syncs it on both realms.
    ---@return string callSign Unique, case-sensitive call sign key of the squad object.
    ---@return Squad squad The newly created squad object.
    function CLASS_SQUADS:CreateNewSquad()
        local callSign = self:GenerateCallSign()
        local squad = setmetatable({ leader = nil, members = { } }, self.structure)

        self.activeSquads[callSign] = squad

        local netstreamID = "CreateSquad_" .. self.uniqueID
        netstream.Start(
            nil, 
            netstreamID, 
            callSign)

        return callSign, squad
    end

    ---Deletes the squad object of the given callsign and syncs
    ---changes across the realms.
    ---
    ---Will also do cascade removal of all assigned members to that squad.
    ---@param callSign string Unique, case-sensitive call sign key.
    function CLASS_SQUADS:DeleteSquad(callSign)
        local squad = self:GetSquad(callSign)

        self.activeSquads[callSign] = nil
        self.usedCallSigns[callSign] = nil

        if #squad.members > 0 then 
            for _, member in ipairs(squad.members) do 
                self:DeassignPlayerFromSquad(member)
            end
        end
        
        local netstreamID = "DeleteSquad_" .. self.uniqueID
        netstream.Start(nil, netstreamID, callSign)
    end

    ---Internal function for unique name/tagline validation.
    ---@param members Player[] Sequential table of members of a squad.
    ---@param player Player Player entity that will be compared.
    ---@return boolean bool Will return either true or false, if
    ---the passed player's name matches another member's name.
    local function IsUniqueName(player, members)
        for _, member in ipairs(members) do 
            if member:GetNWString("PlayerName") == player:GetNWString("PlayerName") then 
                return false
            end
        end

        return true
    end

    ---Makes sure that a squad is valid for a new member to join into.
    ---@warning Will throw an error otherwise.
    ---@param player Player
    ---@param squad Squad
    ---@return true
    function CLASS_SQUADS:ValidateSquadMember(player, squad) 
        if self.defaultSize <= #squad.members then 
            ErrorNoHalt("Adding exceeds squad size.")
            return false
        end
        if self.keepNamesUnique and not IsUniqueName(player, squad.members) then 
            ErrorNoHalt("Another member has this tagline.")
            return false
        end

        return true
    end

    ---Adds a player to a squad based on:
    ---1. The given callsign;
    ---2. To a random, open one;
    ---@warning Will throw an error if either fails.
    ---@param player Player
    ---@param callSign? string
    ---@return true
    function CLASS_SQUADS:AssignPlayerToSquad(player, callSign)
        local squad
        if callSign then 
            squad = self:GetSquad(callSign)
            self:ValidateSquadMember(player, squad)
        else 
            callSign, squad = self:GetOpenSquad(player) ---@diagnostic disable-line:assign-type-mismatch
            if not callSign then 
                ErrorNoHalt(string.format(
                    "There are no open squads in %s.",
                    self.moduleName))
                return
            end
        end

        player.squad = callSign
        squad:AddMember(player)

        local netstreamID = "AssignSquad_" .. self.uniqueID
        netstream.Start(
            nil, 
            netstreamID, 
            callSign,
            player)

        player:zChatPrint(
            Color(0, 150, 255), "[INFO] ",
            color_white, "You were added to squad `" .. callSign .. "`."
        )

        return true
    end

    ---Removes a player from their assigned squad.
    ---@param player Player
    ---@return string|false callSign
    ---@return Squad squad
    function CLASS_SQUADS:DeassignPlayerFromSquad(player)
        local callSign, squad = self:GetPlayerSquad(player)
        if not squad then return false, nil end

        if player == squad.leader then 
            self:RemoveSquadLead(player)
        end

        local netstreamID = "DeassignSquad_" .. self.uniqueID
        netstream.Start(
            nil, 
            netstreamID, 
            callSign,
            player)

        player.squad = nil
        squad:RemoveMember(player)

        if #squad.members <= 0 then 
            self:DeleteSquad(callSign)
        end

        player:zChatPrint(
            Color(0, 150, 255), "[INFO] ",
            color_white, "You were removed from squad `" .. callSign .. "`."
        )

        return callSign, squad
    end

    ---Make a player the leader of their assigned squad.
    ---
    ---Throws an error if:
    ---1. The squad module cannot have leaders.
    ---2. The player is not in a squad.
    ---@param player Player
    ---@return true
    function CLASS_SQUADS:MakeSquadLead(player)
        if not self.hasLeader then 
            ErrorNoHalt(string.format("%s cannot have leaders.", self.moduleName))
            return
        end

        local callSign, squad = self:GetPlayerSquad(player)
        if not squad then
            ErrorNoHalt(string.format(
                    "%s is not in a squad.", 
                    player:GetNWString("PlayerName")))
            return
        end

        squad:MakeLeader(player)

        local netstreamID = "UpdateSquadLead_" .. self.uniqueID
        netstream.Start(
            nil, 
            netstreamID,
            callSign,
            player)

        player:zChatPrint(
            Color(0, 150, 255), "[INFO] ",
            color_white, "You have been made leader of squad `" .. callSign .. "`."
        )

        return true
    end

    ---Remove the leader from a player's assigned squad.
    ---
    ---Throws an error if:
    ---1. The squad module cannot have leaders.
    ---2. The player is not in a squad.
    ---@param player Player
    ---@return true
    function CLASS_SQUADS:RemoveSquadLead(player)
        if not self.hasLeader then 
            ErrorNoHalt(string.format("%s cannot have leaders.", self.moduleName))
            return
        end

        local callSign, squad = self:GetPlayerSquad(player)
        if not squad then
            ErrorNoHalt(string.format(
                    "%s is not in a squad.", 
                    player:GetNWString("PlayerName")))
            return
        end

        squad:RemoveLeader()

        local netstreamID = "RemoveSquadLead_" .. self.uniqueID
        netstream.Start(
            nil, 
            netstreamID, 
            callSign)

        player:zChatPrint(
            Color(0, 150, 255), "[INFO] ",
            color_white, "You have been removed as leader of squad `" .. callSign .. "`."
        )

        return true
    end

    ---Functions detects if a player has the `class_squads` module mounted,
    ---and returns the found module. Otherwise, returns nil.
    ---@param ply Player
    ---@return CLASS_SQUADS? squadModule
    local function CheckSquadModule(ply) 
        ---@type PLAYER_CLASS
        local class = ply:GetPlayerClass()
        if not class then 
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "Player `" .. ply:Nick() .. "` does not have a class.")
            return 
        end
        ---@type CLASS_SQUADS
        local squadModule = class:GetModule(CLASS_SQUADS.uniqueID)
        if not squadModule then 
            ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Class `" .. class.uniqueID .. "` does not have the `" .. CLASS_SQUADS.uniqueID .. "` module mounted.")
            return 
        end

        return squadModule
    end

    COMMANDS.createsquad = {
        function(ply, args)
            local squadModule = CheckSquadModule(ply)
            if not squadModule then return end

            local callSign = squadModule:CreateNewSquad()

            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "New squad with name \'" .. callSign .. "\' has been created.")

            if squadModule:GetPlayerSquad(ply) then 
                squadModule:DeassignPlayerFromSquad(ply)
            end

            squadModule:AssignPlayerToSquad(ply, callSign)
            squadModule:MakeSquadLead(ply)
        end,
        0
    }

    ---Returns the first player the given player is looking at.
    ---@param ply Player
    ---@return Player? target
    local function GetLookedAtPlayer(ply)
        local tr = util.TraceLine({
            start  = ply:EyePos(),
            endpos = ply:EyePos() + ply:GetAimVector() * 512,
            filter = ply,
            mask   = MASK_SHOT, -- hits world, players and hitboxes
        })

        local ent = tr.Entity
        if IsValid(ent) and ent:IsPlayer() then
            return ent, tr
        end

        return nil
    end

    COMMANDS.invitesquad = {
        function(ply, args)
            local squadModule = CheckSquadModule(ply)
            if not squadModule then return end

            local callSign, squad = squadModule:GetPlayerSquad(ply)
            if not callSign then
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "You are not currently in a squad.")
                return
            elseif not squadModule:IsPlayerSquadLead(ply) then 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Unable to invite. You are not the leader of squad `" .. callSign .. "`.")  
                return 
            elseif #squad.members >= squadModule.defaultSize then 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Unable to invite. Squad is at max size.")
                return 
            end
            
            local newMember
            if #args ~= 0 then 
                for _, ply2 in ipairs(player.GetListByName(args[1])) do
                    local squadModule = CheckSquadModule(ply2)
                    if not squadModule then return end

                    if squadModule:GetPlayerSquad(ply2) then 
                        squadModule:DeassignPlayerFromSquad(ply2)
                    end

                    squadModule:AssignPlayerToSquad(ply2, callSign)
                    newMember = ply2
                end
            else 
                local ply2 = GetLookedAtPlayer(ply)

                local squadModule = CheckSquadModule(ply2)
                if not squadModule then return end

                if squadModule:GetPlayerSquad(ply2) then 
                    squadModule:DeassignPlayerFromSquad(ply2)
                end

                squadModule:AssignPlayerToSquad(ply2, callSign)
                newMember = ply2
            end

            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "Member `" .. newMember:GetNWString("PlayerName") .. "` has been invited to squad.")
        end,
        0
    }

    COMMANDS.removesquad = {
        function(ply, args)
            local squadModule = CheckSquadModule(ply)
            if not squadModule then return end

            local callSign, squad = squadModule:GetPlayerSquad(ply)
            if not (squad and squad.leader == ply) then return end
            
            local removedMember
            if #args ~= 0 then 
                for i, ply2 in pairs(player.GetListByName(args[1])) do
                    local squadModule = CheckSquadModule(ply2)
                    if not squadModule then return end

                    if select(1, squadModule:GetPlayerSquad(ply2)) == callSign then 
                        squadModule:DeassignPlayerFromSquad(ply2)
                    end

                    removedMember = ply2
                end
            else 
                local ply2 = GetLookedAtPlayer(ply)

                local squadModule = CheckSquadModule(ply2)
                if not squadModule then return end

                if select(1, squadModule:GetPlayerSquad(ply2)) == callSign then 
                    squadModule:DeassignPlayerFromSquad(ply2)
                end

                removedMember = ply2
            end

            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "Member `" .. removedMember:GetNWString("PlayerName") .. "` has been removed from the squad.")
        end,
        0
    }

    COMMANDS.leavesquad = {
        function(ply, args)
            local squadModule = CheckSquadModule(ply)
            if not squadModule then return end

            local callSign = squadModule:GetPlayerSquad(ply)
            if callSign then 
                squadModule:DeassignPlayerFromSquad(ply)
                ply:zChatPrint(
                    Color(0, 200, 0), "[SUCCESS] ", 
                    color_white, "You have left the squad.")
            else 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "You are not currently in a squad.")
                return
            end
        end,
        0
    }


end

function CLASS_SQUADS:New(moduleName, uniqueID, description)
    local new = setmetatable({}, self)

    new.moduleName = moduleName
    new.uniqueID = uniqueID
    new.description = description
    new.attachedTo = {}

    new.activeSquads = {}
    new.callSigns = {}
    new.usedCallSigns = {}

    self:Register(new)

    return new
end