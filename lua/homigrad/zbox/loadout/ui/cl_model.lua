ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI.LoadoutMenu.Model
local Model = { }
Model.__index = Model
LoadoutMenu.Model = Model

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
local WEAPON_SLOT = { primary = true, secondary = true }
local ITEM_CATEGORIES = { armor = true, utility = true, items = true }
local ATTACHMENT_SLOTS = { sight = true, barrel = true, underbarrel = true }

function Model:New(loadouts, limit)
    local new = setmetatable({ }, self)

    new.loadouts = loadouts

    new.items = { }
    new.selected = { }

    new.total = 0
    new.limit = limit

    new.selectedClass = nil
    new.selectedSubClass = nil

    new.OnChanged = nil

    return new
end

function Model:GetLoadout()
    local subClass = self:GetSubClass()
    local loadout = self.loadouts[subClass]

    return loadout
end

---@overload fun(): table
---@overload fun(category: string): table
function Model:GetItems(category)
    local items = self.items

    if category then 
        items = items[category]
    end

    return items
end

function Model:GetItem(category, id)
    local items = self:GetItems(category)
    if not items then return end

    local item = items[id]

    return item
end

---@param self ZUI.LoadoutMenu.Model
local function PopulateItems(self)
    local loadout = self:GetLoadout()

    local items = { }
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
end

function Model:GetSelection()
    local selected = self.selected

    return selected
end

function Model:GetLimit() 
    local limit = self.limit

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

---@param self ZUI.LoadoutMenu.Model
local function Notify(self) 
    if self.OnChanged then self.OnChanged(self) end
end

function Model:GetClass()
    local classId = self.selectedClass
    local class = registry:GetPlayerClass(classId)

    return classId, class
end

function Model:SetClass(classId)
    local class = registry:GetPlayerClass(classId)
    if not class then return end

    self.selectedClass = classId
end

function Model:GetSubClasses()
    local class = select(2, self:GetClass())
    local subClasses = class.subClasses

    return table.GetKeys(subClasses)
end

function Model:GetSubClass()
    local subClass = self.selectedSubClass

    return subClass
end

function Model:SetSubClass(subClass)
    local class = select(2, self:GetClass())
    if not class.subClasses[subClass] then return end

    self.selectedSubClass = subClass
    PopulateItems(self)
    self:ClearSelection(true)
end

---@param self ZUI.LoadoutMenu.Model
local function GetWeaponTotal(self, slot)
    local total = 0

    local weapon, weaponData = self:GetWeapon(slot)
    if not weapon then return total end
    local cost = weaponData.cost
    total = total + cost

    local ammo, ammoTypes = self:GetAmmo(slot)
    local ammoData = ammoTypes[ammo.id]
    if not ammo or not ammo.id then return total end
    local cost = ammoData.cost * ammo.count
    total = total + cost

    local attach, attachments = self:GetAttachments(slot)
    for attSlot, _ in pairs(ATTACHMENT_SLOTS) do 
        local att = attach[attSlot]
        if not att then continue end
        local attList = attachments[attSlot]
        local attData = attList[att]
        local cost = attData.cost
        total = total + cost
    end

    return total
end

---@param self ZUI.LoadoutMenu.Model
local function GetUtilityTotal(self, category)
    local total = 0

    local selection = self:GetSelection()
    selection = selection[category]
    if not selection then return total end

    for id, count in pairs(selection) do 
        local itemData = self:GetItem(category, id)
        local cost = itemData.cost * count
        total = total + cost
    end

    return total
end

local function CalculateTotal(self)
    self.total = 0

    for slot, _ in pairs(WEAPON_SLOT) do
        local total = GetWeaponTotal(self, slot)

        self.total = self.total + total
    end

    for category, _ in pairs(ITEM_CATEGORIES) do 
        local total = GetUtilityTotal(self, category)
        
        self.total = self.total + total
    end
end

function Model:GetWeapon(slot)
    if not WEAPON_SLOT[slot] then return end

    local selection = self:GetSelection()
    local weapon = selection[slot]
    if not weapon or not weapon.id then return end

    local weaponData = self:GetItem(slot, weapon.id)

    return weapon, weaponData
end

function Model:SelectWeapon(slot, id)
    if not WEAPON_SLOT[slot] then return end

    local selection = self:GetSelection()
    local weapon = selection[slot]
    local isSelected = weapon and weapon.id == id
    if isSelected then return end

    local weaponData = self:GetItem(slot, id)
    if not weaponData then return end

    selection[slot] = { id = id, ammo = { }, attach = { } }

    CalculateTotal(self)
    Notify(self)
end

function Model:GetAmmo(slot)
    local weapon, weaponData = self:GetWeapon(slot)
    if not weapon then return end

    local ammo = weapon.ammo
    local ammoTypes = weaponData.ammoTypes

    return ammo, ammoTypes
end

function Model:SelectAmmo(slot, id)
    local ammo, ammoTypes = self:GetAmmo(slot)
    if not ammo then return end

    local isSelected = ammo.id == id
    if isSelected then return end

    local ammoData = ammoTypes[id]
    if not ammoData then return end

    ammo.id = id
    ammo.count = 0

    CalculateTotal(self)
    Notify(self)
end

function Model:SetAmmoCount(slot, count) 
    local ammo, ammoTypes = self:GetAmmo(slot)
    if not ammo or not ammo.id then return end

    local isSameCount = ammo.count == count
    if isSameCount then return end

    ammo.count = count

    CalculateTotal(self)
    Notify(self)
end

function Model:GetAttachments(slot)
    local weapon, weaponData = self:GetWeapon(slot)
    if not weapon then return end

    local attach = weapon.attach
    local attachments = weaponData.attachments

    return attach, attachments
end

function Model:SelectAttachment(slot, attSlot, id) 
    local attach = self:GetAttachments(slot)
    if not attach then return end

    local att = attach[attSlot]
    local isSelected = att and att.id == id
    if isSelected then return end

    attach[attSlot] = id

    CalculateTotal(self)
    Notify(self)
end

function Model:SetItemCount(category, id, count) 
    if not ITEM_CATEGORIES[category] then return end

    local itemData = self:GetItem(category, id)
    if not itemData then return end

    local max = itemData.max or 1
    if count > max then return end

    local selection = self:GetSelection()
    if not selection[category] then selection[category] = { } end
    selection = selection[category]

    selection[id] = count

    CalculateTotal(self)
    Notify(self)
end

function Model:ClearSlot(slot, notify)
    if not WEAPON_SLOT[slot] then return end

    local selection = self:GetSelection()
    selection[slot] = nil

    CalculateTotal(self)
    if notify then Notify(self) end
end

function Model:ClearItems(category, notify)
    if not ITEM_CATEGORIES[category] then return end

    local selection = self:GetSelection()
    selection[category] = nil

    CalculateTotal(self)
    if notify then Notify(self) end
end

function Model:ClearSelection(notify)
    for slot, _ in pairs(WEAPON_SLOT) do
        self:ClearSlot(slot)
    end

    for category, _ in pairs(ITEM_CATEGORIES) do 
        self:ClearItems(category)
    end

    if notify then Notify(self) end
end

local test_loadouts = {
    default = {
        primary = { 
            test = {
                cost = 2,
                ammoTypes = {
                    [1] = { cost = 1 },
                    [3] = { cost = 2 }
                },
                attachments = {
                    sight = {
                        test_att = { cost = 2 }
                    },
                    barrel = {
                        test_att = { cost = 1 },
                        test_att2 = { cost = 2 }
                    }
                }
            },
            test2 = {
                cost = 3,
                ammoTypes = {
                    [1] = { cost = 1 },
                    [3] = { cost = 2 }
                },
                attachments = {
                    barrel = {
                        test_att = { cost = 1 },
                        test_att2 = { cost = 2 }
                    }
                }
            }
        },
        secondary = {
            test = {
                cost = 2,
                ammoTypes = {
                    [2] = { cost = 1 }
                }
            }
        },
        utility = {
            test = { 
                max = 2,
                cost = 1
            }
        },
        items = {
            test = { 
                cost = 3    
            },
            test2 = {
                cost = 2
            }
        },
        armor = {
            test = { name = "test_armor_name" }
        }
    },
    shotgunner = {
        primary = { 
            test = { name = "test_primary_name_shotgunner" }
        },
        secondary = {
            test = { name = "test_secondary_name_shotgunner" }
        },
        utility = {
            test = { name = "test_utility_name_shotgunner" }
        },
        items = {
            test = { name = "test_item_name_shotgunner" }
        },
        armor = {
            test = { name = "test_armor_name_shotgunner" }
        }
    }
}

concommand.Add("test_selector_model_structure", function() 
    local model = Model:New(test_loadouts, 20)

    PrintTable(model, 0)
end)

concommand.Add("test_selector_model_item", function() 
    local model = Model:New(test_loadouts, 20)
    model:SetClass("combine")
    model:SetSubClass("default")
    model.OnChanged = function(self) 
        print("Total: ", self:GetTotal())
        print("Remaining: ", self:GetRemaining())
    end

    print("Selecting weapon.")
    model:SelectWeapon("primary", "test")

    print("Selecting primary ammo")
    model:SelectAmmo("primary", 1)

    print("Set primary ammo count")
    model:SetAmmoCount("primary", 3)

    print("Selecting primary attachment")
    model:SelectAttachment("primary", "sight", "test_att")
    model:SelectAttachment("primary", "barrel", "test_att")

    print("Switching primary ammo")
    model:SelectAmmo("primary", 3)

    print("Switching primary attachment")
    model:SelectAttachment("primary", "barrel", "test_att2")

    print("Selecting secondary")
    model:SelectWeapon("secondary", "test")

    print("Selecting secondary ammo wrong id")
    model:SelectAmmo("secondary", 1)

    print("Selecting secondary ammo")
    model:SelectAmmo("secondary", 2)

    print("Set secondary ammo count")
    model:SetAmmoCount("secondary", 1)

    print("Switch primary")
    model:SelectWeapon("primary", "test2")

    print("Clearing secondary")
    model:ClearSlot("secondary")

    print("Selecting utility 1")
    model:SetItemCount("utility", "test", 1)

    print("Changing amount to 2")
    model:SetItemCount("utility", "test", 2)

    print("Reverting amount to 1")
    model:SetItemCount("utility", "test", 1)

    print("Selecting item 1")
    model:SetItemCount("items", "test", 1)

    print("Selecting item 2")
    model:SetItemCount("items", "test2", 1)

    print("Selecting utility 1 overflow")
    model:SetItemCount("utility", "test", 3)

    print("Selecting item 1 overflow")
    model:SetItemCount("items", "test", 2)

    print("Clearing items")
    model:ClearItems("items", true)

    print("Clearing selection")
    model:ClearSelection(false)
end)

concommand.Add("test_selector_model", function()
    local model = Model:New(test_loadouts, 20)

    print(model:GetClass())
    print(model:GetSubClass())
    model:SetClass("combine")
    model:SetSubClass("default")
    print(model:GetClass())
    print(model:GetSubClass())
    
    PrintTable(model:GetSubClasses(), 0)
    PrintTable(model.loadouts, 0)
    PrintTable(model:GetLoadout(), 0)
    PrintTable(model:GetItems(), 0)

    model:SetSubClass("shotgunner")
    PrintTable(model:GetLoadout(), 0)
    PrintTable(model:GetItems(), 0)

    model:SetSubClass("nothing")
    PrintTable(model:GetLoadout(), 0)
    PrintTable(model:GetItems(), 0)

    print("Limit: ", model:GetLimit())
    print("Total: ", model:GetTotal())
    print("Remaining: ", model:GetRemaining())

    model.total = 7
    print("Change total to 7.")

    print("Limit: ", model:GetLimit())
    print("Total: ", model:GetTotal())
    print("Remaining: ", model:GetRemaining())

    PrintTable(model:GetSelection(), 0)
end)