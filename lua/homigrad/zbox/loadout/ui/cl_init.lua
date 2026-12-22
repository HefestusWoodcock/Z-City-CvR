ZUI = ZUI or { }
---@class ZUI.LoadoutMenu
---@field Theme ZUI.LoadoutMenu.Theme
---@field Model ZUI.LoadoutMenu.Model
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

LoadoutMenu.frame = nil

local BASE = "ui/"
local FILES = { }

function LoadoutMenu:Load()
    for _, path in ipairs(FILES) do 
        AddCSLuaFile(BASE .. path)
    end
end

function LoadoutMenu:Close()
    if IsValid(self.frame) then 
        self.frame:Remove()
    end

    self.frame = nil
end

function LoadoutMenu:Open(loadout, limit, classId)
    if self.frame then self:Close() end

    local frame = vgui.Create("DFrame")
    frame:SetSize(ScrW() / 2, ScrH() / 2)
    frame:Center()
    frame:MakePopup()
    self.frame = frame
    --[[
    local model = self.Model:New(items, limit)
    model:SetClass(startClass)

    local frame = vgui.Create("ZC_LoadoutFrame")
    frame:SetModel(model)
    frame:MakePopup()
    self.frame = frame
    ]]

    return frame
end

--- Testing section.

local testItems = {
    {
        id = "test_item",
        name = "Test Item",
        cost = 10
    }
}
local testLimit = 20

concommand.Add("test_selector", function()
   LoadoutMenu:Open(testItems, testLimit, "default") 
end)

concommand.Add("test_selector_reload", function() 
    LoadoutMenu:Close()
    LoadoutMenu:Load()
    LoadoutMenu:Open(testItems, testLimit, "default")
end)

LoadoutMenu:Load()