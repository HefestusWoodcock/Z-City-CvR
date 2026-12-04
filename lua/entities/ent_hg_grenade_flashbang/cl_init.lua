include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

local function is_looking_at(ply, targetVec)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    local view = render.GetViewSetup(true)
    local diff = (view.origin - targetVec):GetNormalized()
    return view.angles:Forward():Dot(diff)
end

net.Receive("flashbang",function()
	   if not lply:Alive() then return end
		local pos = net.ReadVector()

		local distance = lply:GetShootPos():DistToSqr(pos) / (1536 ^ 2)
		local time = Lerp((1 - distance) ^ 3, 15, 90)

		local IsLookingFlash = is_looking_at(lply, pos)
		local viewsetup = render.GetViewSetup(true)
		
		if IsLookingFlash < -0.5 then
			hg.AddFlash(viewsetup.origin, IsLookingFlash, pos, time, 10000)
		else
			hg.AddFlash(viewsetup.origin, -IsLookingFlash, pos, time * 2, 5000)
		end
end)