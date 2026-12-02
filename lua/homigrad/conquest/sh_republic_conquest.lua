---Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=2764500087

RepublicConquest = RepublicConquest or {}
RepublicConquest.Teams = RepublicConquest.Teams or {}
RepublicConquest.Point = RepublicConquest.Point or {}
RepublicConquest.SBTM = RepublicConquest.SBTM or false

function RepublicConquest:CreateTeam(name, color)
    local newTeam = {
        Name = name,
        Color = color,
        ID = #RepublicConquest.Teams + 1,
        Entities = {}
    }

    if not table.HasValue(RepublicConquest.Teams, newTeam) then
        table.insert(RepublicConquest.Teams, newTeam)
    end
end

function RepublicConquest:SetupPredefinedTeams()
    RepublicConquest:CreateTeam("default", Color(255, 255, 255, 0))
    RepublicConquest:CreateTeam("combine", Color(0, 220, 220))
    RepublicConquest:CreateTeam("rebel", Color(255, 150, 0))
end

function RepublicConquest:FetchPoints()
    for i, point in ipairs(ents.FindByClass("republic_control_point")) do
        RepublicConquest.Point[point] = i
    end
end

hook.Add("InitPostEntity", "RepublicConquest_Setup", function()
    RepublicConquest:SetupPredefinedTeams()

    if CLIENT then
        RepublicConquest:FetchPoints()
    end
end)