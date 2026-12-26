-- cl_model_viewer.lua
ZUI = ZUI or { }
ZUI.LoadoutMenu = ZUI.LoadoutMenu or { }
local LoadoutMenu = ZUI.LoadoutMenu

---@class ZUI_LoadoutViewer : DModelPanel
---@field modelPath string?
---@field yaw number
---@field dragging boolean
local VIEWER = { }
local Theme = LoadoutMenu.Theme

local FOV          = 40
local FRAME_MARGIN = 1.15
local SENSITIVITY  = 0.4
local MAX_STEP     = 0.1
local IDLE         = "idle_all_01"

function VIEWER:Init()
    self.modelPath  = nil
    self.yaw = 0
    self.dragging = false
    self.lastMouseX = 0
    self.lastAnim = nil

    self:SetFOV(FOV)
    self:SetCursor("sizewe")
end

function VIEWER:ClearModel()
    local ent = self:GetEntity()
    if IsValid(ent) then ent:Remove() end

    self.Entity = nil          -- the stock Paint and Think check this field
    self.modelPath = nil       -- so SetPreview accepts the same path again later
    self.lastAnim = nil
end

---@param model ZUI.LoadoutMenu.Model
function VIEWER:Refresh(model)
    local appearance = model:GetAppearance()
    if not appearance then return end

    local path = appearance.model
    if not path then 
        self:ClearModel()
    elseif path ~= self.modelPath then 
        self.modelPath = path
        self:SetModel(path)
    end

    local ent = self:GetEntity()
    if not IsValid(ent) then return end

    local seq = ent:LookupSequence(IDLE)
    if seq >= 0 then ent:ResetSequence(seq) end

    local skin = appearance.skin
    if skin ~= ent:GetSkin() then 
        ent:SetSkin(skin)
    end

    local bodyGroups = appearance.bodygroups or { }
    for id, val in ipairs(bodyGroups) do 
        if not val then continue end

        ent:SetBodygroup(id, val)
    end
    
    self.lastAnim = nil
    self:FrameCamera()
end

function VIEWER:FrameCamera()
    local ent = self:GetEntity()
    if not IsValid(ent) then return end

    local mins, maxs = ent:GetRenderBounds()
    local height = maxs.z - mins.z
    if height <= 0 then return end

    local midZ = (mins.z + maxs.z) * 0.5
    local dist = (height * 0.5) / math.tan(math.rad(FOV * 0.5)) * FRAME_MARGIN

    self:SetLookAt(Vector(0, 0, midZ))
    self:SetCamPos(Vector(dist, 0, midZ))
end

-- drag to rotate
function VIEWER:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end

    self.dragging = true
    self.lastMouseX = gui.MouseX()
    self:MouseCapture(true)
end

function VIEWER:OnMouseReleased(code)
    if code == MOUSE_LEFT then self:StopDrag() end
end

function VIEWER:StopDrag()
    if not self.dragging then return end

    self.dragging = false
    self:MouseCapture(false)
end

function VIEWER:Think()
    if not self.dragging then return end

    if not input.IsMouseDown(MOUSE_LEFT) then
        self:StopDrag()
        return
    end

    local x = gui.MouseX()
    self.yaw = math.NormalizeAngle(self.yaw + (x - self.lastMouseX) * SENSITIVITY)
    self.lastMouseX = x
end

function VIEWER:LayoutEntity(ent)
    local now = RealTime()
    ent:FrameAdvance(math.min(now - (self.lastAnim or now), MAX_STEP))
    self.lastAnim = now

    ent:SetAngles(Angle(0, self.yaw, 0))
end

function VIEWER:Paint(w, h)
    Theme:DrawBox(w, h, "bgFrame")
    local t = Theme:Stroke("border")
    Theme:DrawBorder(w, h, 1, "border")

    self.BaseClass.Paint(self, w, h)
end

function VIEWER:OnRemove()
    self:StopDrag()
end

vgui.Register("ZUI_LoadoutViewer", VIEWER, "DModelPanel")