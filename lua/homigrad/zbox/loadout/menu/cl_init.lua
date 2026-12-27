ZUI = ZUI or { }
---@class ZUI.LoadoutMenu
---@field Theme ZUI.LoadoutMenu.Theme
---@field Model ZUI.LoadoutMenu.Model
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

LoadoutMenu.frame = nil

local function SendClientOutput(output) 
    netstream.Start("SetLoadoutFromClient", output) 
end

function LoadoutMenu:Close()
    if IsValid(self.frame) then self.frame:Remove() end

    self.frame = nil
end

function LoadoutMenu:Open(loadouts, limits, classId)
    if self.frame then self:Close() end

    local model = self.Model:New(loadouts, limits)
    model:SetClass(classId)
    local subClass = LocalPlayer().subClass or "default"
    model:SetSubClass(subClass)

    local frame = vgui.Create("ZUI_LoadoutFrame")
    frame:SetModel(model)
    frame.OnConfirm = function(_, output) 
        SendClientOutput(output)
    end
    frame:MakePopup()
    self.frame = frame

    return frame
end

netstream.Hook("OpenLoadoutMenu", function(loadouts, limits, classId)
    LoadoutMenu:Open(loadouts, limits, classId)
end)