---Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=2764500087

include("shared.lua")

local function Draw3DCircle(pos, rad, clr, detail, thick)
    local AlphaMask = Color(0, 0, 0, 0)
	render.SetStencilEnable(true)
	render.SetStencilWriteMask( 0xFF )
	render.SetStencilTestMask( 0xFF )
	render.SetStencilReferenceValue( 0 )
	render.SetStencilCompareFunction( STENCIL_ALWAYS )
	render.SetStencilPassOperation( STENCIL_KEEP )
	render.SetStencilFailOperation( STENCIL_KEEP )
	render.SetStencilZFailOperation( STENCIL_KEEP )
	render.SetColorMaterial()
	render.ClearStencil()
	-- All
	render.SetStencilReferenceValue(7)
	render.SetStencilZFailOperation(STENCILOPERATION_REPLACE)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
	render.DrawSphere(pos, -rad, detail, detail, AlphaMask)
	-- Under
	render.SetStencilReferenceValue(7)
	render.SetStencilZFailOperation(STENCILOPERATION_DECR)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
	render.DrawSphere(pos, rad, detail, detail, AlphaMask)
	-- Inner
	render.SetStencilReferenceValue(7)
	render.SetStencilZFailOperation(STENCILOPERATION_INCR)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
	render.DrawSphere(pos, -math.max(rad - thick, 0), detail, detail, AlphaMask)
	render.SetStencilZFailOperation(STENCILOPERATION_DECR)
	-- Overall
	render.SetStencilReferenceValue(7)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
	render.DrawSphere(pos, math.max(rad - thick, 0), detail, detail, AlphaMask)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)

	cam.IgnoreZ(true)
	render.SetStencilReferenceValue(7)
	render.DrawSphere(pos, rad + thick, detail, detail, clr)
	render.DrawSphere(pos, -rad, detail, detail, clr)
	cam.IgnoreZ(false)
	render.SetStencilEnable(false)
end

function ENT:GeneratePoints()
    local points = {}
    local radius = self:GetPointRadius()
    local height = 360  -- Total height of the cylinder
    local numPoints = 12  -- Reduced from 16 for optimization
    local topBottomOffset = height / 2

    -- Create bottom circle
    for i = 0, numPoints do
        local angle = math.rad((i / numPoints) * 360)
        local x = math.cos(angle) * radius
        local y = math.sin(angle) * radius
        table.insert(points, Vector(x, y, -topBottomOffset))
    end

    -- Create top circle
    for i = 0, numPoints do
        local angle = math.rad((i / numPoints) * 360)
        local x = math.cos(angle) * radius
        local y = math.sin(angle) * radius
        table.insert(points, Vector(x, y, topBottomOffset))
    end

    return points
end

function ENT:DrawPointCache()
    if not self.PointCache then return end
    for i = 1, #self.PointCache do
        local nextPoint = self.PointCache[i + 1] or self.PointCache[1]
        render.DrawLine(self:GetPos() + self.PointCache[i], self:GetPos() + nextPoint, Color(255, 0, 0), false)
    end
end

function ENT:Draw()
    if self:GetPointCircle() then
        Draw3DCircle(self:GetPos(), self:GetPointRadius(), Color(0, 255, 0), 50, 10)
    end
    self:DrawModel()

    // Check if you have toolgun on
    if not IsValid(LocalPlayer():GetActiveWeapon()) then return end
    if LocalPlayer():GetActiveWeapon():GetClass() != "gmod_tool" then return end

    if table.IsEmpty(self.PointCache) then
        self.PointCache = self:GeneratePoints()
    end

    self:DrawPointCache()
end