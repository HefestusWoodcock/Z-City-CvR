---Credits to: https://steamcommunity.com/sharedfiles/filedetails/?id=2764500087

AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

util.AddNetworkString("RepublicConquest_ControlPointCaptured")

function ENT:ControlPointProgress()
    if not IsValid(self) then return end
    // Debouncing..
    if CurTime() - (self.LastProgressUpdate or 0) < 0.25 then return end
    self.LastProgressUpdate = CurTime()

    // Contesting
    self:SetContested(table.Count(self.TeamEntities) > 1)

    // If there are absolutely no teams inside the control point and there's progress, start decreasing it.
    if table.IsEmpty(self.TeamEntities) and self:GetProgress() > 0 then
        self:UpdateCaptureProgress(false)
    end

    /////// Capturing -- Add progress when a team is inside. ///////
    // If there's a team inside the control point, start increasing progress.
    if table.Count(self.TeamEntities) == 1 then
        // There's only one team inside the control point.
        local captureTeam = next(self.TeamEntities) -- Since this is the only team inside, next will return the only team key inside.
        
        // If there was already progress, we have to de-progress it to 0 first before we can start progressing again.
        if self:GetTeamProgressing() ~= captureTeam then
            // Deprogress!
            self:UpdateCaptureProgress(false)

            if self:GetProgress() <= 0 then
                // Change team.
                self:SetTeamProgressing(captureTeam)
            end
        else
            // If we already own the point, do nothing.
            if self:GetTeamOwner() ~= captureTeam then
                // Progress!
                self:SetTeamProgressing(captureTeam)
                self:UpdateCaptureProgress(true, captureTeam)

                if self:GetProgress() >= 1 then
                    self:CaptureControlPoint(captureTeam)
                end
            end
        end
    end
end

function ENT:UpdateCaptureProgress(capture, capturingTeam)
    if not IsValid(self) then return end

    local timeToCapture = self:GetTimeToCapture()
    local progress = self:GetProgress()
    local progressPerSecond = 0.25 / timeToCapture

    // Progress per second goes down if player expectation isn't matched.
    // If expectation is 10, and there's 1 player, we're at 10% of the rate.
    
    if capture then
        local playerExpectation = self:GetPlayerExpectation()
        local playerCount = self.TeamEntities[capturingTeam]
        local newProgressPerSecond = progressPerSecond * (playerCount / playerExpectation)
        // Cap the progress per second to 100% max rate.
        newProgressPerSecond = math.Clamp(newProgressPerSecond, 0, progressPerSecond)
        self:SetProgress(math.Clamp(progress + newProgressPerSecond, 0, 1))
    else
        self:SetProgress(math.Clamp(progress - progressPerSecond, 0, 1))
    end
end

function ENT:CaptureControlPoint(team)
    // Set the team owner to the team.
    self:SetTeamOwner(team)
    self:SetProgress(0)
    self:SetTeamProgressing(1)

    net.Start("RepublicConquest_ControlPointCaptured")
    net.Broadcast()
end

function ENT:Think()
    self:ControlPointProgress()
    self:NextThink(CurTime() + 0.25)
    return true
end