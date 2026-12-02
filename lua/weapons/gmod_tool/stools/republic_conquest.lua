---Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=2764500087

TOOL.Category = "Stoneman"
TOOL.Name = "Conquest"

if CLIENT then
	language.Add( "tool.republic_conquest.name", "Conquest" )
	language.Add( "tool.republic_conquest.desc", "Creates objectives for players to do!" )
	language.Add( "tool.republic_conquest.0", "Left Click: Creates a configured objecitve. Right Click: Tie to entity. Reload: Remove from entity." )
end

local ConVarsDefault = TOOL:BuildConVarList()

local iconList = {
    { name = "Blank", icon = "republic_conquest/border.png" },
    { name = "Capture", icon = "republic_conquest/capture.png" },
    { name = "Command Post", icon = "republic_conquest/command_post.png" },
    { name = "Destroy", icon = "republic_conquest/destroy.png" },
    { name = "Defend", icon = "republic_conquest/hold.png" },
}

---@param panel ControlPanel
local function ConquestBuildCPanel(panel)
	panel:SetName("Conquest")
	panel:Help("Put down control points for players to conquer!")

	panel:ToolPresets("republic_conquest", ConVarsDefault)

	panel:NumSlider("Radius:", "republic_conquest_radius", 1, 100000, 0)
	panel:ControlHelp("Radius of a circle control point.")
	
	panel:NumSlider("Time:", "republic_conquest_time", 1, 100000, 0)
	panel:ControlHelp("How long does it take to capture the control point?")

	panel:NumSlider("Expectation:", "republic_conquest_expectation", 1, 1000, 0)
	panel:ControlHelp("How many players does it take to reach full capture rate?")

	panel:TextEntry("Model:", "republic_conquest_model")
	panel:CheckBox("Show prop?", "republic_conquest_model_active")

	panel:CheckBox("Use proximity HUD?", "republic_conquest_useproximity")
	panel:ControlHelp("Show on player's HUD if the player is close?")
	panel:NumSlider("HUD Display Distance", "republic_conquest_proximity", 1, 100000, 0)

	panel:CheckBox("Show Circle?", "republic_conquest_circle")
	panel:ControlHelp("Show the circle of the control point?")

	panel:CheckBox("Apply to self?", "republic_conquest_selfapply")
	panel:ControlHelp("Changes `Right Click` to apply to self.")

	local cBox = panel:ComboBox("Owner:", "republic_conquest_owner_team")
	cBox.OnSelect = function(_, _, _, id)
		RunConsoleCommand("republic_conquest_owner_team", id)
	end
	for _, data in ipairs(RepublicConquest.Teams) do 
		cBox:AddChoice(data.Name, data.ID)
	end
	cBox:ChooseOptionID(1)
	panel:ControlHelp("Which team should own the control point?")

	--panel:CheckBox("Use NPC Teams?", "republic_conquest_npc_team")
	--panel:ControlHelp("Use NPC Teams? (Friendly NPCs are on the player's team?)")

	local matSelect = panel:MatSelect("republic_conquest_icon", nil, true, 0.25, 0.25)
	for _, data in pairs(iconList) do 
		matSelect:AddMaterial(data.name, data.icon)
	end
end

function TOOL.BuildCPanel(panel)
	ConquestBuildCPanel(panel)
end

TOOL.ClientConVar[ "radius" ] = "100"
TOOL.ClientConVar[ "time" ] = "500"
TOOL.ClientConVar[ "icon" ] = "blank"
TOOL.ClientConVar[ "circle" ] = "1"
TOOL.ClientConVar[ "model_active" ] = "1"
TOOL.ClientConVar[ "expectation" ] = "1"
TOOL.ClientConVar[ "model" ] = "models/props_c17/oildrum001.mdl"
TOOL.ClientConVar[ "selfapply" ] = "0"
TOOL.ClientConVar[ "useproximity" ] = "0"
TOOL.ClientConVar[ "proximity" ] = "500"
TOOL.ClientConVar[ "owner_team" ] = "1"
--TOOL.ClientConVar[ "npc_team" ] = "1"

function TOOL:LeftClick(tr)
	if not IsFirstTimePredicted() then return end
	self:SetupConquest(tr.HitPos)
end

// Tie to an entity.
function TOOL:RightClick(tr)
	if not IsFirstTimePredicted() or CLIENT then return end
	if self:GetClientInfo("selfapply") == "1" then
		self:SetupConquest(tr.HitPos, self:GetOwner()) 
	else
		if not IsValid(tr.Entity) then return end
		self:SetupConquest(tr.HitPos, tr.Entity)
	end
end

function TOOL:Reload(tr)
	if not IsFirstTimePredicted() or CLIENT then return end
	if self:GetClientInfo("selfapply") == "1" then
		self:RemoveConquest(self:GetOwner())
	else
		if not IsValid(tr.Entity) then return end
		self:RemoveConquest(tr.Entity)
	end
end

function TOOL:SetupConquest(pos, entityToTie)
	if CLIENT then return end
	local data = {
		radius = self:GetClientInfo("radius"),
		owner = self:GetOwner(),
		time = self:GetClientInfo("time"),
		icon = self:GetClientInfo("icon"),
		expectation = self:GetClientInfo("expectation"),
		model = self:GetClientInfo("model"),
		circle = self:GetClientInfo("circle"),
		model_active = self:GetClientInfo("model_active"),
		useproximity = self:GetClientInfo("useproximity"),
		proximity = self:GetClientInfo("proximity"),
		owner_team = self:GetClientInfo("owner_team"),
		--npc_team = self:GetClientInfo("npc_team")
	}

	RepublicConquest:AddPoint(pos, data, entityToTie)
end

function TOOL:RemoveConquest(ent)
	if CLIENT then return end
	if not IsValid(ent) then return end
	RepublicConquest:RemovePoint(ent)
end

if CLIENT then
	hook.Add( "PostDrawTranslucentRenderables", "RepublicConquest_PreviewToolgunner", function()
        if not IsValid(LocalPlayer():GetActiveWeapon()) then return end
        if LocalPlayer():GetActiveWeapon():GetClass() != "gmod_tool" then return end
        if LocalPlayer():GetWeapon("gmod_tool"):GetMode() == nil then return end
        if LocalPlayer():GetWeapon("gmod_tool"):GetMode() != "republic_conquest" then return end

        local tool = LocalPlayer():GetTool()
        local pos = LocalPlayer():GetEyeTrace().HitPos
		local radius = GetConVar("republic_conquest_radius"):GetInt()
		render.SetColorMaterial()
		render.DrawSphere( pos, radius, 30, 30, Color( 0, 175, 175, 100 ) )

		local proximity = GetConVar("republic_conquest_proximity"):GetInt()
		render.DrawWireframeSphere( pos, proximity, 30, 30, Color( 0, 175, 175, 100 ) )
	end )
end