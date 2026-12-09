---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")

---@class CLASS_LOADOUTS : PLAYER_CLASS_MODULE
---@field cache table<Player, table>
local MODULE = hg.player_class_module:New(
    "class_loadout",
    "Class Loadout",
    "A module used to give loadouts to their respective classes."
)

MODULE.cache = {}

local respawnOnLoadout = CreateConVar("hg_respawn_on_loadout", 0, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "This convar disables respawns for classes with the `class_loadouts` module mounted until they set their respawn.", 0, 1)

---@param classInstance PLAYER_CLASS
---@deprecated There is no implementation for this method. Needs to be migrated to `Init`.
function MODULE:Attach(classInstance)
    local uniqueID = self.id
    local classId = classInstance.id

    for subClass, _ in pairs(classInstance.subClasses) do 
        CreateConVar("hg_points_" .. classId .. "_" .. subClass,
                20, 
                {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_PROTECTED}, 
                "This convar is used to set the number of acquisition points for a class::subClass pair.", 
                0)

        CreateConVar("hg_enabled_class_" .. classId .. "_" .. subClass,
                1, 
                {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_PROTECTED}, 
                "This convar is used to disable a class::subClass pair from being picked in the selector.", 
                0, 
                1)
    end

    self:Super("Attach", classInstance, uniqueID)
end

---Below are methods that are used to set loadout limits,
---and to be used by the loadout menu.

---Returns if a class::subClass pair can be picked or not.
---@param classId string
---@param subClass string
---@return boolean enabled
function MODULE:GetEnabledFor(classId, subClass)
    local class = registry:GetPlayerClass(classId)
    if not class then return end

    local enabled = GetConVar("hg_enabled_class_" .. class.id .. "_" .. subClass):GetBool()
    return enabled
end

---Runs through all subclasses for a class, and if none of its subclasses are enabled, returns false.
---@param classId string
---@return boolean enabled
function MODULE:IsClassEnabled(classId)
    local class = registry:GetPlayerClass(classId)
    if not class then return end

    local subClasses = class.subClasses
    for subClass, _ in pairs(subClasses) do 
        local enabled = self:GetEnabledFor(class.id, subClass)
        if enabled then return enabled end
    end
    return false
end

---Returns the point total convar for a class::subClass pair.
---@param classId string
---@param subClass string
---@return number pointTotal
function MODULE:GetPointsFor(classId, subClass)
    local class = registry:GetPlayerClass(classId)
    if not class then return end

    local pointTotal = GetConVar("hg_points_" .. class.id .. "_" .. subClass):GetInt()
    return pointTotal
end

if CLIENT then 

    local presetsDir = "zcity/playerclass/presets/"

    function MODULE.GetPresetList(classId, subClass)
        local dir = presetsDir .. classId .. "/" .. subClass .. "/"
        file.CreateDir(dir)
        local files = file.Find(dir .. "*.json", "DATA")
        local presets = {}
        for _, f in ipairs(files or {}) do
            if f == "current.json" then continue end
            table.insert(presets, string.StripExtension(f))
        end

        return presets
    end

    function MODULE.ReadPreset(classId, subClass, name)
        local f = presetsDir .. classId .. "/" .. subClass .. "/" .. name .. ".json"
        if not file.Exists(f, "DATA") then return nil end

        return util.JSONToTable(file.Read(f, "DATA"))
    end

    function MODULE.WritePreset(classId, subClass, name, data)
        local dir = presetsDir .. classId .. "/" .. subClass .. "/"
        
        data.presetName = name

        file.CreateDir(dir)
        file.Write(dir .. name .. ".json", util.TableToJSON(data, true))
    end

    function MODULE.DeletePreset(classId, subClass, name) 
        local f = presetsDir .. classId .. "/" .. subClass .. "/" .. name .. ".json"
        if file.Exists(f, "DATA") then 
            file.Delete(f, "DATA")
        end
    end

    function MODULE.GetLastPreset(classId, subClass) 
        local f = presetsDir .. classId .. "/" .. subClass .. "/current.json"
        if not file.Exists(f, "DATA") then return nil end

        local data = util.JSONToTable(file.Read(f, "DATA"))
        return data
    end

    function MODULE.SetLastPreset(classId, subClass, data) 
        local dir = presetsDir .. classId .. "/" .. subClass .. "/"
        file.CreateDir(dir)
        file.Write(dir .. "current.json", util.TableToJSON(data, true))
    end

    function MODULE.DrawMenu() 
        return
    end

    net.Receive("OpenLoadoutManager", function(len)
        MODULE.DrawMenu()
    end)

else 

    util.AddNetworkString("OpenLoadoutManager")

    ---Set whether a class::subClass pair can be picked in the selector.
    ---@param classId string
    ---@param subClass string
    ---@param enabled boolean
    function MODULE:SetEnabledFor(classId, subClass, enabled) 
        local class = registry:GetPlayerClass(classId)
        if not class then return end

        local enabledConVar = GetConVar("hg_enabled_class_" .. class.id .. "_" .. subClass)
        enabledConVar:SetBool(enabled)
    end

    ---Set the point total convar for a class::subClass pair.
    ---@param classId string
    ---@param subClass string
    ---@param points number
    function MODULE:SetPointsFor(classId, subClass, points)  
        local class = registry:GetPlayerClass(classId)
        if not class then return end
    
        local pointConVar = GetConVar("hg_points_" .. class.id .. "_" .. subClass)
        pointConVar:SetInt(points)
    end

    ---Below are methods for checking and giving loadouts.

    ---Reads weapon table and gives the player the weapon, 
    ---applying ammo changes, and giving required ammunition.
    ---@param ply Player Player to give weapon to.
    ---@param tbl table Table containing weapon class, and other configs.
    local function GiveWeapon(ply, tbl)
        ---@type homigrad_base
        local wep = ply:Give(tbl.weapon)

        if IsValid(wep) then
            if tbl.ammoType then
                wep:ApplyAmmoChanges(tbl.ammoType)
            end
            if tbl.ammo then
                ply:GiveAmmo(wep:GetMaxClip1() * tbl.ammo, wep:GetPrimaryAmmoType(), true)
            end
            if tbl.attachments then 
                for _, att in pairs(tbl.attachments) do 
                    hg.AddAttachmentForce(ply, wep, att)
                end
            end
        end
    end

    ---Reads weapon table and gives the player the weapon, 
    ---applying ammo changes, and giving required ammunition.
    ---@param ply Player Player to give item to.
    ---@param item string Class name of item.
    ---@param count? number Number of items to give.
    local function GiveItem(ply, item, count)
        local wep = ply:Give(item)
        if wep.Use then 
            wep:Use(ply)
            return
        end
        if IsValid(wep) then
            if count then
                wep.count = count
            end
        end
    end

    ---Runs through the loadout list and gives items to the player.
    ---@param ply Player Player to give loadout to.
    ---@param loadout table Table containing loadout data.
    local function GiveLoadout(ply, loadout)
        local base = loadout.base or {}
        for _, item  in ipairs(base) do 
            GiveItem(ply, item, 1)
        end

        local primary = loadout.primary or {}
        if not table.IsEmpty(primary) then 
            GiveWeapon(ply, primary) 
        end
        local secondary = loadout.secondary or {}
        if not table.IsEmpty(secondary) then 
            GiveWeapon(ply, secondary) 
        end

        local utility = loadout.utility or {}
        for util, count in pairs(utility) do
            if count == 0 then continue end
            GiveItem(ply, util, count)
        end

        local items = loadout.items or {}
        for item, bVal in pairs(items) do
            if not bVal then continue end
            GiveItem(ply, item, 1)
        end
    end

    local function ClearItems(ply) 
        ply:StripWeapons()
        ply:RemoveAllAmmo()
        ply:Give("weapon_hands_sh")
    end

    local function SetArmor(ply, config)
        ply.armors = {}
        for placement, armor in pairs(config) do
            ply.armors[placement] = armor
        end
        ply:SyncArmor()
    end

    local function ClearArmor(ply) 
        ply.armors = {}
        ply:SyncArmor()
    end

    ---Calculates the cost of the chosen loadout and returns false,
    ---if it extends the allocated acqusition points.
    ---@param class PLAYER_CLASS
    ---@param subClass string
    ---@param data { armor: { head?: string, face?: string, torso?: string }, loadout: { primary?, secondary?, utility?, items? }, pointLimit: number }
    ---@return boolean
    local function IsValidLoadout(class, subClass, data)
        local config = class:GetConfig("loadout", subClass)
        
        local pointLimit = data.pointLimit
        if not pointLimit then 
            ErrorNoHalt("No point total logged in class data.")
            return false
        end

        local totalPoints = 0
        local armor = data.armor
        local armorConfig = config.armor or nil
        if armor and armorConfig then 
            for placement, armor in pairs(armor) do 
                local armorData = armorConfig[placement][armor]
                if not armorData then continue end
                totalPoints = totalPoints + armorData.points or 0
            end
        end

        local loadout = data.loadout
        local configLoadout = config.loadout or nil
        if loadout and configLoadout then 

            local primary = loadout.primary
            local configPrimary = configLoadout.primary
            if primary and configPrimary and not table.IsEmpty(primary) then 
                local weapon = primary.weapon
                local weaponData = configPrimary[weapon]
                totalPoints = totalPoints + weaponData.points or 0

                local ammoType = primary.ammoType
                local ammoNum = primary.ammo or 0
                local ammoTypeData = weaponData.ammoTypes[ammoType]
                totalPoints = totalPoints + ammoTypeData.points * ammoNum

                local attachments = primary.attachments
                local attachmentsConfig = weaponData.attachments
                if attachments and attachmentsConfig then 
                    for placement, attachment in pairs(attachments) do 
                        local attachmentData = attachmentsConfig[placement][attachment]
                        totalPoints = totalPoints + attachmentData.points or 0
                    end
                end
            end

            local secondary = loadout.secondary
            local configSecondary = configLoadout.secondary
            if secondary and configSecondary and not table.IsEmpty(secondary) then 
                local weapon = secondary.weapon
                local weaponData = configSecondary[weapon]
                totalPoints = totalPoints + weaponData.points or 0

                local ammoType = secondary.ammoType
                local ammoNum = secondary.ammo or 0
                local ammoTypeData = weaponData.ammoTypes[ammoType]
                totalPoints = totalPoints + ammoTypeData.points * ammoNum

                local attachments = secondary.attachments
                local attachmentsConfig = weaponData.attachments
                if attachments and attachmentsConfig then 
                    for placement, attachment in pairs(attachments) do 
                        local attachmentData = attachmentsConfig[placement][attachment]
                        totalPoints = totalPoints + (attachmentData.points or 0)
                    end
                end
            end

            local utility = loadout.utility
            local utilityConfig = configLoadout.utility
            if utility and utilityConfig and not table.IsEmpty(utility) then 
                for utility, count in pairs(utility) do 
                    local utilityData = utilityConfig[utility]
                    totalPoints = totalPoints + utilityData.points * count
                end
            end

            local items = loadout.items
            local itemsConfig = configLoadout.items
            if items and itemsConfig and not table.IsEmpty(items) then 
                for item, bool in pairs(items) do 
                    if not bool then continue end
                    local itemData = itemsConfig[item]
                    totalPoints = totalPoints + (itemData.points or 0)
                end
            end
        end

        if totalPoints > pointLimit then return false end
        return true
    end

    function MODULE:PlayerSpawn(ply)
        local class = ply:GetPlayerClass()
        local moduleId = class:HasModule(self.id)
        if not moduleId then return end

        if self.cache[ply] then 
            local data = self.cache[ply]
            subClass = data.subClass
            ply:SetPlayerClass(class.id, subClass, data)
            self:ApplyLoadout(ply, class, subClass, data)
        else
            ply.forceLoadout = true
            net.Start("OpenLoadoutManager"); net.Send(ply)
        end
    end

    function MODULE:PlayerDeath(ply)
        if not respawnOnLoadout:GetBool() then return end

        local class = ply:GetPlayerClass()
        local moduleId = class:HasModule(self.id)
        if not moduleId then return end

        net.Start("OpenLoadoutManager"); net.Send(ply)
    end

    ---@param ply Player
    ---@param class PLAYER_CLASS
    ---@param subClass string
    ---@param data table
    function MODULE:ApplyLoadout(ply, class, subClass, data)
        local class = ply:GetPlayerClass()
    
        ClearItems(ply)
        ClearArmor(ply)

        ---@diagnostic disable-next-line:unchecked-nil-access
        local armor = data["armor"] or class.configs.presets[subClass].armor
        ply:SetNetVar("PlayerHideVest", not data.renderArmor)
        SetArmor(ply, armor)
        

        ---@diagnostic disable-next-line:unchecked-nil-access
        local loadout = data.loadout or class.configs.presets[subClass].loadout
        GiveLoadout(ply, loadout)

        self.cache[ply] = nil
    end

    ---Either saves the loadout data in the module cache to be called later, or
    ---it applies it if `player.forceLoadout` is `true`.
    ---@param ply Player
    ---@param classId string
    ---@param subClass string
    ---@param data table
    function MODULE:SetLoadout(ply, classId, subClass, data)
        local enabled = self:GetEnabledFor(classId, subClass)
        if not enabled then 
            ErrorNoHalt("Tried to set loadout for disabled class.")
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "The loadout you set is for a blocked class::subclass pair. Try again via `!loadout`.")
            return
        end

        local class = registry:GetPlayerClass(classId)
        data.pointLimit = self:GetPointsFor(classId, subClass)
        if not IsValidLoadout(class, subClass, data) then 
            ply:zChatPrint(
                Color(255, 0, 0), "[ERROR] ", 
                color_white, "Server failed to record your loadout. Try again via `!loadout`.")
            return
        end

        data.loadoutSet = true
        if ply.forcedLoadout then
            ply:SetPlayerClass(classId, subClass, data)
            self:ApplyLoadout(ply, class, subClass, data)
            ply.forcedLoadout = false
        else 
            data.subClass = subClass
            self.cache[ply] = data
        end
    end

    netstream.Hook("SetLoadout", function(ply, classId, subClass, data)
        MODULE:SetLoadout(ply, classId, subClass, data)
    end)

    hook.Add("PlayerDeathThink", "StopRespawnWithoutLoadout", function(ply)
        if not respawnOnLoadout:GetBool() then return end

        local class = ply:GetPlayerClass()
        local moduleId = class:HasModule(MODULE.id)
        if not moduleId then return end

        if MODULE.cache[ply] then 
            return
        end

        return true
    end)

    COMMANDS.loadout = {
        function(ply, args)
            local class = ply:GetPlayerClass()
            local moduleId = class:HasModule(MODULE.id)
            if not moduleId then 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Your class does not have the `Loadouts` module mounted.")
                return
            end

            net.Start("OpenLoadoutManager")
            net.Send(ply)

            if not respawnOnLoadout:GetBool() then ply.forcedLoadout = true end
        end,
        0
    }

    COMMANDS.forceloadout = {
        function(ply, args)
            ---@type Player
            local plyForced = nil

            if #args > 0 then 
                for _, ply2 in ipairs(player.GetListByName(args[1])) do
                    plyForced = ply2
                end
            else 
                plyForced = ply
            end
        
            if plyForced then
                net.Start("OpenLoadoutManager")
                net.Send(plyForced)

                plyForced.forceLoadout = true

                ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The player `" .. plyForced:GetNWString("PlayerName") .. "` has been granted a forced loadout change.")
            else 
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "Player `" .. args[1] .. "` could not be found.")
            end
        end,
        2
    }

    COMMANDS.enablespawnonloadout = {
        function(ply, args)
            if not ply:IsAdmin() then return end

            local bool
            if args[1] then 
                bool = tobool(args[1])
            else 
                bool = not respawnOnLoadout:GetBool()
            end
            respawnOnLoadout:SetBool(bool)

            local prefix = bool and "enabled" or "disabled"
            ply:zChatPrint(
                Color(0, 200, 0), "[SUCCESS] ", 
                color_white, "The respawn on loadout being set system has been " .. prefix ..  ".")
        end,
        0
    }

    COMMANDS.setclassenabled = {
        function(ply, args)
            if not ply:IsAdmin() then return end
            local bVal = tobool(args[1])
            local classId = string.lower(args[2] or "")
            local subClass = string.lower(args[3] or "")

            local class = registry:GetPlayerClass(classId)
            if class and subClass ~= "" then 
                local subClasses = class.subClasses
                if not subClasses[subClass] then 
                    ply:zChatPrint(
                        Color(255, 0, 0), "[ERROR] ", 
                        color_white, "Sub-class `" .. subClass .. "` could not be found.")
                    return
                end
                MODULE:SetEnabledFor(classId, subClass, bVal)
                ply:zChatPrint(
                    Color(0, 200, 0), "[SUCCESS] ", 
                    color_white, "Sub-class has been successfuly " .. (bVal and "enabled" or "disabled") .. " .")
            else
                if not class then 
                    ply:zChatPrint(
                        Color(255, 0, 0), "[ERROR] ", 
                        color_white, "Class `" .. classId .. "` could not be found.")
                    return
                end
                local prefix = classId == "" and "class" or "sub-class"
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "The " .. prefix .. " argument hasn't been provided.")
            end
        end,
        0
    }

    COMMANDS.setclasspoints = {
        function(ply, args)
            if not ply:IsAdmin() then return end
            local points = tonumber(args[1])
            local classId = string.lower(args[2] or "")
            local subClass = string.lower(args[3] or "")
            
            local class = registry:GetPlayerClass(classId)
            if class then
                local subClasses = class.subClasses
                if subClass and subClass ~= "" then 
                    if not subClasses[subClass] then 
                        ply:zChatPrint(
                            Color(255, 0, 0), "[ERROR] ", 
                            color_white, "Sub-class `" .. subClass .. "` could not be found.")
                        return
                    end
                    MODULE:SetPointsFor(classId, subClass, points)
                    ply:zChatPrint(
                        Color(0, 200, 0), "[SUCCESS] ", 
                        color_white, "Points for sub-class `" .. subClass .. "` have been set to " .. points .. ".")
                else 
                    for subClass, _ in pairs(subClasses) do 
                        MODULE:SetPointsFor(classId, subClass, points)
                    end
                    ply:zChatPrint(
                        Color(0, 200, 0), "[SUCCESS] ", 
                        color_white, "Points for all sub-classes of `" .. class.name .. "` have been set to " .. points .. ".")
                end
            else
                if not class then 
                    ply:zChatPrint(
                        Color(255, 0, 0), "[ERROR] ", 
                        color_white, "Class `" .. classId .. "` could not be found.")
                    return
                end
                ply:zChatPrint(
                    Color(255, 150, 0), "[WARNING] ", 
                    color_white, "The `class` argument hasn't been provided.")
            end
        end,
        0
    }

end    

---Sets a player's loadout on class assignment.
---@param ply Player
---@param data { loadoutSet: boolean?, renderArmor: boolean?, armor: { head?: string, torso?: string }, loadout: { base?, primary?, secondary?, utility?, items? }, pointLimit: number }
function MODULE:On(ply, data)
    if not self.cache[ply] and not data.loadoutSet then
        if SERVER then 
            ply.forcedLoadout = true
        else 
            self:DrawMenu()
        end
    end
end