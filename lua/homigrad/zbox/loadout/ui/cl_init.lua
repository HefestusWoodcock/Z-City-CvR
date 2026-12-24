ZUI = ZUI or { }
---@class ZUI.LoadoutMenu
---@field Theme ZUI.LoadoutMenu.Theme
---@field Model ZUI.LoadoutMenu.Model
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

LoadoutMenu.frame = nil

function LoadoutMenu:Close()
    if IsValid(self.frame) then self.frame:Remove() end

    self.frame = nil
end

function LoadoutMenu:Open(loadouts, limit, classId)
    if self.frame then self:Close() end

    local model = self.Model:New(loadouts, limit)
    model:SetClass(classId)
    model:SetSubClass("default")

    local frame = vgui.Create("ZUI_LoadoutFrame")
    frame:SetModel(model)
    frame:MakePopup()
    self.frame = frame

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