local function NicePrint(str)
    return str:sub(1, 1):upper() .. str:sub(2)
end

string.NicePrint = NicePrint

local NPC = FindMetaTable("NPC")
---Returns the base disposition an NPC has toward an ent.
---@param ent Entity
---@return number D_ENUM
---@return number prio
function NPC:GetBaseDisposition(ent)
    ---@type NPC
    local probe = ents.Create(self:GetClass())
    if not IsValid(probe) then return end
    probe.IsRelationProbe = true
    probe:SetPos(Vector(0, 0, -10000))
    probe:Spawn()
    probe:SetNoDraw(true)
    probe:SetNotSolid(true)

    local disp, prio = probe:Disposition(ent)
    probe:Remove()

    return disp, prio
end

if SERVER then 
    concommand.Add("test_voice", function()
       if not eightbit then return end
       local tbl = eightbit.GetPresets()
       for k, v in pairs(tbl) do 
            print(k, " | ", v)
            for i, j in pairs(v) do 
                print(i, " | ", j)
            end
       end 
    end)
end