local fontSize = CreateClientConVar("zchat_fontsize", 7, true, false, "Self explanatory", 3, 10)
local fontName = CreateClientConVar("zchat_font", "Bahnschrift", true, false, "Self explanatory, should be available to GMod")
local fontAA = CreateClientConVar("zchat_fontaa", 1, true, false, "Font anti-aliasing", 0, 1)
local fontWeight = CreateClientConVar("zchat_fontweight", 1000, true, false, "Font weight", 0, 1000)

---Draws the custom DERMA chat of Z-City, or re-draws it in case it already exists.
local function CreateChat()
	if (IsValid(hg.chat)) then
		hg.chat:Remove()
	end

	hg.chat = vgui.Create("zChatbox")
end

---Reloads all Z-Chat fonts, using the saved con-vars.
local function LoadFonts()
	local size = fontSize:GetFloat()
	local font = fontName:GetString()
	local fontAntiAliasing = fontAA:GetBool()
	local fontW = fontWeight:GetFloat()

	surface.CreateFont("zChatFont", {
		font = font,
		size = ScreenScale(size),
		extended = true,
		weight = fontW,
		antialias = fontAntiAliasing
	})

	surface.CreateFont("zChatFontSmall", {
		font = font,
		size = ScreenScale(4),
		extended = true,
		weight = fontW,
		antialias = fontAntiAliasing
	})

	surface.CreateFont("ZB_ProotOSChat", {
		font = "Ari-W9500",
		size = ScreenScale(size),
		extended = true,
		weight = fontW,
		antialias = fontAntiAliasing
	})

	surface.CreateFont("BerserkChatFont", {
		font = "Who asks Satan",
		size = ScreenScale(size + 3),
		extended = true,
		weight = 0,
		antialias = fontAntiAliasing
	})
end
LoadFonts()

cvars.AddChangeCallback("zchat_fontsize", function()
	LoadFonts()
	CreateChat()
end)

cvars.AddChangeCallback("zchat_font", function()
	LoadFonts()
	CreateChat()
end)

cvars.AddChangeCallback("zchat_fontaa", function()
	LoadFonts()
	CreateChat()
end)

cvars.AddChangeCallback("zchat_fontweight", function()
	LoadFonts()
	CreateChat()
end)

concommand.Add("zchat_reload", function()
	LoadFonts()
	CreateChat()
end)

hook.Add("InitPostEntity", "ZChat", function()
	CreateChat()
end)

hook.Add("HG_OnPlayerChat", "TextModificationBasedOnStuff", function(ply, text, bTeam, bDead, plyColor, plyName, bWhisper)
	local txt = text[1]
	
	local dist = ply:GetPos():Distance(lply:GetPos())
	local checkdist = bWhisper and 64 or 512
	if dist > checkdist then
		local cutdist = math.Clamp((dist - checkdist) / (checkdist), 0, 1)
		local cutamt = math.Round(cutdist * #txt)
		
		local iter = utf8.codes(txt)
		local len = 0
		local chars = {}
		local minus = utf8.codepoint("-", 1, 1)

		for i, code in iter do
			len = len + 1
			chars[len] = code--utf8.char(code)
		end

		for i, code in RandomPairs(chars) do
			if cutamt > 0 then
				cutamt = cutamt - 1

				code = minus
			end

			chars[i] = utf8.char(code)
		end

		txt = table.concat(chars)
	end

	text[1] = txt
end)

