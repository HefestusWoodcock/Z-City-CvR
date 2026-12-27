ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI.LoadoutMenu.Model
---@field appearances ModelTable
---@field appearance Appearance
local Model = { }
Model.__index = Model
LoadoutMenu.Model = Model

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
local presetDir = "zbox/loadout/preset/"
local currentDir = "zbox/loadout/current"
local WEAPON_SLOT = { primary = true, secondary = true }
local ITEM_CATEGORIES = { utility = true, items = true }
local ATTACHMENT_SLOTS = { sight = true, muzzle = true, underbarrel = true }

function Model:New(loadouts, limits)
    local new = setmetatable({ }, self)

    new.appearances = { }
    new.appearance = { }
    new.forceSkin = false
    new.color = Color(255, 255, 255)
    new.renderHelm = true
    new.renderBody = true

    new.loadouts = loadouts
    new.canSelectArmor = true
    new.canRender = true
    new.items = { }
    new.selected = { }

    new.total = 0
    new.limits = limits

    new.selectedClass = nil
    new.selectedSubClass = nil

    new.OnSubClassChanged = nil
    new.OnChanged = nil

    return new
end

---@param self ZUI.LoadoutMenu.Model
local function Notify(self) 
    if self.OnChanged then self.OnChanged() end
end

---@param self ZUI.LoadoutMenu.Model
---@param appearances Appearances
local function SetAppearances(self, appearances) 
    self.appearances = appearances.models
    local c = appearances.color
    self.color = Color(c.r, c.g, c.b)
end

function Model:GetAppearances() 
    local appearances = self.appearances

    return appearances
end

function Model:GetModelConfig(model)
    local appearances = self.appearances[model]

    return appearances
end

function Model:GetAppearance()
    local appearance = self.appearance    

    return appearance
end

function Model:SetAppearanceModel(model)
    local modelConfig = self:GetModelConfig(model)
    if not modelConfig then return false, "unknown" end

    local appearance = self:GetAppearance()
    appearance.model = model
    appearance.skin = 0
    if modelConfig.skin then
        appearance.skin = modelConfig.skin
        self.forceSkin = true
    else 
        self.forceSkin = false
    end
    appearance.bodygroups = table.Copy(modelConfig.bodygroups)
    appearance.mats = modelConfig.mats or { }
    appearance.color = self.color

    Notify(self)
end

function Model:GetAppearanceModel() 
    local appearance = self:GetAppearance()
    local model = appearance.model

    return model
end

function Model:GetSkinCount()
    local model = self:GetAppearanceModel()
    if not model then return end

    local ModelInfo = util.GetModelInfo(model)
    local skinCount = ModelInfo.SkinCount

    return skinCount
end

function Model:SetSkin(id)
    local count = self:GetSkinCount()
    if not count then return false, "no_model" end
    if self.forceSkin then return false, "force_skin" end
    if id > count or id < 0 then return false, "skin" end

    local appearance = self:GetAppearance()
    appearance.skin = id

    Notify(self)
end

function Model:GetSkin()
    local appearance = self:GetAppearance()
    local skin = appearance.skin

    return skin
end

function Model:GetBodyGroups()
    local appearance = self:GetAppearance()
    local bodyGroups = appearance.bodygroups

    return bodyGroups
end

function Model:SetBodyGroup(id, val)
    local bodyGroups = self:GetBodyGroups()
    if not bodyGroups then return false, "no_model" end

    local appearance = self:GetAppearance()
    local model = appearance.model
    local config = self:GetModelConfig(model)
    local hasVal = config.bodygroups[id]
    if hasVal then return false, "force_bodygroup" end

    bodyGroups[id] = val

    Notify(self)
end

---@param placement "head" | "body"
function Model:GetRender(placement)
    if placement == "head" then
        return self.renderHelm
    elseif placement == "body" then 
        return self.renderBody
    end
end

---@param placement "head" | "body"
function Model:SetRender(placement, render)
    if not self.canRender then return false, "render" end

    if placement == "head" then
        self.renderHelm = render
    elseif placement == "body" then 
        self.renderBody = render
    end

    Notify(self)
end

function Model:GetLoadout()
    local subClass = self:GetSubClass()
    local loadout = self.loadouts[subClass]

    return loadout
end

---@overload fun(): table
---@overload fun(category: string): table
function Model:GetItems(category)
    local items = self.items[category] or self.items

    return items
end

function Model:GetItem(category, id)
    local items = self:GetItems(category)
    if not items then return end

    local item = items[id]

    return item
end

local function PresetArmor(self, armors) 
    for placement, armors in pairs(armors) do 
        local id, data = next(armors)
        local target = { id = id, category = "armor", kind = "armor", placement = placement }
        self:SetCount(target, 1)
    end
end

---@param self ZUI.LoadoutMenu.Model
local function PopulateItems(self)
    local loadout = self:GetLoadout()

    local items = { }

    local armors = loadout["armor"]
    local armorOptions = loadout.armorOptions or { }
    local canSelect = armorOptions.canSelect
    local canRender = armorOptions.canRender
    if armors and not table.IsEmpty(armors) then 
        items["armor"] = armors
    end

    for category, _ in pairs(WEAPON_SLOT) do 
        local weapons = loadout[category]
        if not weapons or table.IsEmpty(weapons) then continue end

        items[category] = weapons
    end

    for category, _ in pairs(ITEM_CATEGORIES) do 
        local utility = loadout[category]
        if not utility or table.IsEmpty(utility) then continue end

        items[category] = utility
    end

    self.items = items

    if armors and not table.IsEmpty(armors) then 
        if isbool(canSelect) and not canSelect then
            PresetArmor(self, armors)
            self.canSelectArmor = false
        end
        if isbool(canRender) and not canRender then 
            self.canSelectRender = false
        end
    end
end

function Model:GetSelection()
    local selected = self.selected

    return selected
end

function Model:GetLimit()
    local subClass = self:GetSubClass()
    local limit = self.limits[subClass]

    return limit
end

function Model:GetTotal()
    local total = self.total

    return total
end

function Model:GetRemaining()
    local limit = self:GetLimit()
    local total = self:GetTotal()
    local remaining = limit - total

    return remaining
end

function Model:GetClass()
    local classId = self.selectedClass
    local class = registry:GetPlayerClass(classId)

    return classId, class.name
end

function Model:SetClass(classId)
    local class = registry:GetPlayerClass(classId)
    if not class then return end

    self.selectedClass = classId
end

function Model:GetSubClasses()
    local classId = self:GetClass()
    local class = registry:GetPlayerClass(classId)
    local subClasses = class.subClasses

    return subClasses
end

function Model:GetSubClass()
    local subClasses = self:GetSubClasses()
    local subClass = self.selectedSubClass

    return subClass, subClasses[subClass]
end

function Model:SetSubClass(subClass)
    local classId = self:GetClass()
    local subClasses = self:GetSubClasses()
    if not subClasses[subClass] then return end

    local class = registry:GetPlayerClass(classId)
    local moduleId = class:HasModule("class_appearance")
    if moduleId then 
        ---@type CLASS_APPEARANCE
        local module = registry:GetPlayerClassModule(moduleId)
        local appearances = module:GetAppearances(class, subClass)
        SetAppearances(self, appearances)
    end

    self.selectedSubClass = subClass

    self:ClearSelection(true)
    PopulateItems(self)
    if self.OnSubClassChanged then self:OnSubClassChanged() end
    self:ReadCurrent()
end

---@param self ZUI.LoadoutMenu.Model
local function CostOfArmor(self, selection) 
    local total = 0

    local armors = self:GetItems("armor")
    for placement, id in pairs(selection) do 
        if not id then continue end

        local byPlacement = armors and armors[placement]
        if not byPlacement then continue end

        local data = byPlacement and byPlacement[id]
        if not data then continue end

        total = total + data.cost or 0
    end

    return total
end

---@param self ZUI.LoadoutMenu.Model
local function CostOfWeapon(self, slot, selection) 
    local total = 0

    local data = self:GetItem(slot, selection.id)
    if not data then return total end

    local cost = data.cost
    total = total + cost

    local ammo = selection.ammo
    if not ammo or not ammo.id then return total end
    
    local ammoData = data.ammoTypes[ammo.id]
    if not ammoData then return total end

    local cost = ammoData.cost * (ammo.count or 0)
    total = total + cost

    local attach = selection.attach
    local attachments = data.attachments
    for slot, _ in pairs(ATTACHMENT_SLOTS) do 
        local att = attach[slot]
        if not att then continue end

        local attList = attachments[slot]
        if not attList then continue end

        local attData = attList[att]
        if not attData then continue end

        local cost = attData.cost
        total = total + cost
    end

    return total
end

local function CostOfItems(self, category, selection) 
    local total = 0

    for id, count in pairs(selection) do 
        local data = self:GetItem(category, id)
        if not data then continue end

        local cost = data.cost * (count or 0)
        total = total + cost
    end

    return total
end

---@param self ZUI.LoadoutMenu.Model
local function CostOf(self, selection) 
    local total = 0

    local aSel = selection["armor"]
    if aSel then 
        total = total + CostOfArmor(self, aSel)
    end

    for slot, _ in pairs(WEAPON_SLOT) do
        local selection = selection[slot]
        if not selection then continue end

        total = total + CostOfWeapon(self, slot, selection)
    end

    for category, _ in pairs(ITEM_CATEGORIES) do 
        local selection = selection[category]
        if not selection then continue end
        
        total = total + CostOfItems(self, category, selection)
    end

    return total
end

---@param self ZUI.LoadoutMenu.Model
local function UpdateTotal(self) 
    local selection = self:GetSelection()
    local total = CostOf(self, selection)

    self.total = total
end

---@alias ResolveTarget { kind: string, category: string, id: string, attSlot?: string, placement?: string }
---@type table<string, fun(self: ZUI.LoadoutMenu.Model, t: ResolveTarget)>
local Resolver = { }

Resolver.armor = function(self, t)
    local placement = t.placement
    local armor = self:GetItems("armor")
    local bySlot = armor and armor[placement]
    local data = bySlot and bySlot[t.id]
    if not data then return nil, "unknown" end

    return {
        data = data,
        max = 1,
        get = function(selection) 
            local worn = selection.armor
            return (worn and worn[placement] == t.id) and 1 or 0
        end,
        set = function(selection, n)
            local worn = selection.armor
            if not self.canSelectArmor then return false, "locked" end

            if n > 0 then
                if not worn then worn = { }; selection.armor = worn end
                worn[placement] = t.id
            elseif worn and worn[placement] == t.id then
                worn[placement] = nil
                if next(worn) == nil then selection.armor = nil end
            end
        end
    }
end

Resolver.weapon = function(self, t) 
    local slot = t.category
    if not WEAPON_SLOT[slot] then return nil, "unknown" end

    local data = self:GetItem(slot, t.id)
    if not data then return nil, "unknown" end

    return {
        data = data,
        max = 1,
        get = function(selection) 
            local weapon = selection[slot]
            return (weapon and weapon.id == t.id) and 1 or 0
        end,
        set = function(selection, n)
            local weapon = { id = t.id, ammo = { }, attach = { } }
            selection[slot] = n > 0 and weapon or nil
        end
    }
end

Resolver.ammo = function(self, t)
    local slot = t.category
    local weapon = self:GetSelection()[slot]
    if not weapon then return nil, "no_weapon" end

    local weaponData = self:GetItem(slot, weapon.id)
    local data = weaponData.ammoTypes[t.id]
    if not data then return nil, "unknown" end

    return {
        data = data[t.id],
        max = 10,
        get = function(selection) 
            local weapon = selection[slot]
            local ammo = weapon and weapon.ammo
            return (ammo and ammo.id == t.id) and (ammo.count or 0) or 0
        end,
        set = function(selection, n) 
            local weapon = selection[slot]
            if not weapon then return end

            local ammo = weapon.ammo
            if not ammo then 
                ammo = { }
                weapon.ammo = ammo 
            end

            if n > 0 then 
                if ammo.id ~= t.id then n = math.max(n, ammo.count or 0) end

                ammo.id = t.id
                ammo.count = math.min(n, 10)
            elseif ammo.id == t.id then 
                weapon.ammo = { }
            end
        end
    }
end

Resolver.attachment = function(self, t)
    local slot = t.category
    if not WEAPON_SLOT[slot] then return nil, "unknown" end

    local weapon = self:GetSelection()[slot]
    local data = self:GetItem(slot, weapon.id)
    if not data then return nil, "unknown" end

    return {
        data = data,
        max = 1,
        get = function(selection) 
            local weapon = selection[slot]
            local attach = weapon and weapon.attach
            return (attach and attach[t.attSlot] == t.id) and 1 or 0
        end,
        set = function(selection, n) 
            local weapon = selection[slot]
            if not weapon then return end

            local attach = weapon.attach
            if not attach then attach = { }; weapon.attach = attach end

            if n > 0 then
                attach[t.attSlot] = t.id            -- replaces whatever was in this slot
            elseif attach[t.attSlot] == t.id then
                attach[t.attSlot] = nil
            end
        end
    }
end

Resolver.item = function(self, t)
    local category = t.category
    if not ITEM_CATEGORIES[category] then return nil, "unknown" end

    local data = self:GetItem(category, t.id)
    if not data then return nil, "unknown" end

    return {
        data = data,
        max = data.max or 1,
        get = function(selection) 
            local bucket = selection[category]
            return (bucket and bucket[t.id]) or 0
        end,
        set = function(selection, n)
            local bucket = selection[category]

            if n > 0 then 
                if not bucket then bucket = { }; selection[category] = bucket end
                bucket[t.id] = n
            elseif bucket then 
                bucket[t.id] = nil
                if next(bucket) == nil then selection[category] = nil end
            end
        end
    }
end

---@param self ZUI.LoadoutMenu.Model
---@param target ResolveTarget
local function Resolve(self, target)
    local resolver = target and Resolver[target.kind]
    if not resolver then return nil, "unknown" end

    return resolver(self, target)
end

local function Plan(self, target, want)
    local node, reason = Resolve(self, target)
    if not node then return nil, reason end

    local current = node.get(self.selected)
    if want == current then return nil, "same" end

    local n = math.Clamp(want, 0, node.max)
    if n == current then return nil, (want > current) and "max" or "min" end

    local candidate = table.Copy(self.selected)
    local ok, reason = node.set(candidate, n)
    if isbool(ok) and not ok then return false, "locked" end

    local total = CostOf(self, candidate)
    if total > self:GetLimit() and total > self.total then return nil, "points" end

    return { selection = candidate, total = total }
end

function Model:SetCount(target, n)
    local plan, reason = Plan(self, target, n)
    if not plan then return false, reason end

    self.selected, self.total = plan.selection, plan.total

    Notify(self)

    return true
end

function Model:Adjust(target, delta)
    local node, reason = Resolve(self, target)
    if not node then return false, reason end

    local selection = self:GetSelection()
    return self:SetCount(target, node.get(selection) + delta)
end

function Model:GetCount(target)
    local node, reason = Resolve(self, target)
    if not node then return 0, 0 end

    local selection = self:GetSelection()
    return node.get(selection), node.max
end

function Model:ClearAppearance(notify)
    self.appearance = { }
    self.renderHelm = true
    self.renderBody = true

    if notify then Notify(self) end
end

function Model:ClearArmor(notify)
    local selection = self:GetSelection()
    selection["armor"] = nil

    UpdateTotal(self)
    if notify then Notify(self) end
end

function Model:ClearSlot(slot, notify)
    if not WEAPON_SLOT[slot] then return end

    local selection = self:GetSelection()
    selection[slot] = nil

    UpdateTotal(self)
    if notify then Notify(self) end
end

function Model:ClearItems(category, notify)
    if not ITEM_CATEGORIES[category] then return end

    local selection = self:GetSelection()
    selection[category] = nil

    UpdateTotal(self)
    if notify then Notify(self) end
end

function Model:ClearSelection(notify)
    self.appearance = { }
    self.selected = { }
    self.canSelectArmor = true
    self.renderHelm = true
    self.renderBody = true
    self.canRender = true

    UpdateTotal(self)
    if notify then Notify(self) end
end

---@param self ZUI.LoadoutMenu.Model
local function Validate(self, appearance, selection, extras)
    local remaining = self:GetRemaining()
    if remaining < 0 then return false, "points" end

    local model = appearance.model
    if not model then return false, "no_model" end

    for slot, _ in pairs(WEAPON_SLOT) do
        local weapon = selection[slot]
        if not weapon or table.IsEmpty(weapon) then continue end

        local ammo = weapon.ammo
        if not ammo or table.IsEmpty(ammo) then return false, "ammo" end
    end

    return true
end

function Model:GetOutput()
    local class = self:GetClass()
    local subclass = self:GetSubClass()
    local appearance = self:GetAppearance()
    local base = self:GetLoadout().base
    local selection = self:GetSelection()
    local extras = { renderHelm = self.renderHelm, renderBody = self.renderBody }
    local ok, reason = Validate(self, appearance, selection, extras)
    if not ok then return false, reason end

    local output = { }
    output.class = class
    output.subclass = subclass
    output.appearance = appearance
    selection.base = base
    output.selected = selection
    output.extras = extras

    self:WriteCurrent(output)

    return output
end

local function Write(output, dir, fileName) 
    local data = { appearance = output.appearance, selection = output.selected, extras = output.extras }
    data.selection.base = nil
    local content = util.TableToJSON(data, true)

    file.CreateDir(dir)
    file.Write(fileName, content)
end

function Model:WritePreset(name) 
    local classId = self:GetClass()
    local subClass = self:GetSubClass()
    local dir = string.format("%s/%s/%s", presetDir, classId, subClass)
    local fileName = string.format("%s/%s.json", dir, name)

    local output, reason = self:GetOutput()
    if not output then return reason end

    Write(output, dir, fileName)
end

function Model:WriteCurrent(output) 
    local classId = self:GetClass()
    local subClass = self:GetSubClass()
    local name = string.format("%s-%s", classId, subClass)
    local fileName = string.format("%s/%s.json", currentDir, name)

    Write(output, currentDir, fileName)
end

function Model:GetPresetNames()
    local classId = self:GetClass()
    local subClass = self:GetSubClass()
    local dir = string.format("%s/%s/%s", presetDir, classId, subClass)
    if not file.IsDir(dir, "DATA") then return { } end

    local name = string.format("%s/*.json", dir)
    local files = file.Find(name, "DATA")
    local names = { }
    for _, path in ipairs(files) do 
        local name = string.StripExtension(path)
        names[#names + 1] = name
    end

    return names
end

local function ReadInto(self, fileName) 
    local json = file.Read(fileName, "DATA")
    local data = util.JSONToTable(json)
    PrintTable(data, 0)

    local appearance = data.appearance
    local selection = data.selection
    local extras = data.extras

    self.appearance = appearance
    self.selected = selection
    self.extras = extras

    Notify(self)
    UpdateTotal(self)
end

function Model:ReadPreset(name)
    local classId = self:GetClass()
    local subClass = self:GetSubClass()
    local dir = string.format("%s/%s/%s", presetDir, classId, subClass)
    local fileName = string.format("%s/%s.json", dir, name)
    if not file.Exists(fileName, "DATA") then return false, "no_file" end

    ReadInto(self, fileName)
end

function Model:ReadCurrent()
    local classId = self:GetClass()
    local subClass = self:GetSubClass()
    local name = string.format("%s-%s", classId, subClass)
    local fileName = string.format("%s/%s.json", currentDir, name)
    if not file.Exists(fileName, "DATA") then return end

    ReadInto(self, fileName)
end