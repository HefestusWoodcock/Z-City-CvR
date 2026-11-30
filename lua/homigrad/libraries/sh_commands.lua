local COMMANDS = {}

COMMANDS["/w"] = {
    func = function(msg, ply) 
        if CLIENT then 
            return "whispers, \"" .. msg .. "\"", Color(140, 140, 200)
        else 
            ply.chatMode = "WHISPER"
            return false
        end
    end,
    noPrint = false
}
COMMANDS["/whisper"] = COMMANDS["/w"]

COMMANDS["/y"] = {
    func = function(msg, ply)
        if CLIENT then 
            return "yells, \"" .. msg .. "\"", Color(255, 140, 0) 
        else 
            ply.chatMode = "YELL"
            return false
        end
    end,
    noPrint = false
} 
COMMANDS["/yell"] = COMMANDS["/y"]

COMMANDS["/me"] = {
    func = function(msg, ply)
        if CLIENT then 
            return "** " .. ply:GetPlayerName() .. " " .. msg, Color(0, 180, 0) 
        else 
            return false
        end
    end,
    noPrint = true
} 

COMMANDS["/it"] = {
    func = function(msg, ply)
        if CLIENT then 
            return "*** " .. msg, Color(255, 255, 100) 
        else 
            return false
        end
    end,
    noPrint = true
} 

---@param text string
---@return { func: function, noPrint: boolean } cmd
---@return string? txt
local function ParseCommand(text)
    local prefix = text:sub(1, 1)
    if not prefix == "/" then return end

    local split = string.Split(text, " ")
    local cmd = COMMANDS[ string.lower(split[1]) ]
    if cmd == nil then return false end

    local txt = table.concat(split, " ", 2)

    return cmd, txt
end

if CLIENT then 

    hook.Add("HG_OnPlayerCommand", "ParseCommandClient", function(ply, textWrapper, text)
        local txt = textWrapper[1]
        local cmd, txt = ParseCommand(txt)
        if not cmd then return false end

        textWrapper[1], textWrapper[2] = cmd.func(txt, ply)
        if cmd.noPrint then 
            chat.AddText( textWrapper[2], textWrapper[1] )
            return true
        end
        return cmd.noPrint
    end)

else 

    hook.Add("HG_PlayerCommand", "ParseCommandServer", function(ply, textWrapper, text)
        local cmd, txt = ParseCommand(text)
        if not cmd then return false end

        return cmd.func(txt, ply)
    end)

end

hg.commands = COMMANDS