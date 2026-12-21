if true then return end
---@diagnostic disable

---@type PLAYER_CLASS_REGISTRY
local registry = hg.registry:GetInstance("player_class")
---@type CLASS_LOADOUTS
local CLASS_LOADOUTS = registry:GetPlayerClassModule("class_loadout")
local DERMA = hg.derma

-- Layout metrics. These used to be fixed when the file loaded, so a different
-- resolution (or a changed one) left them stale. They are now recomputed every
-- time the menu opens (RefreshMetrics) and when the screen size changes.
local sizeX, sizeY, gap
local menuFrame

---Scales a pixel value designed for 1080p to the current screen height.
---Height-based on purpose: width-based scaling (ScreenScale) blows up on ultrawide screens.
---@param n number
---@return number
local function S(n)
    return math.max(math.Round(n * ScrH() / 1080), 1)
end

local function RefreshMetrics()
    sizeY = ScrH() * 0.75
    -- Cap the width at 16:9 so ultrawide monitors don't get a stretched menu
    sizeX = math.min(ScrW() * 0.75, sizeY * 16 / 9)
    gap = S(8)
end
RefreshMetrics()

local colors = {}
colors.mainBG = Color(25,25,30,220)
colors.secondary = Color(25,25,35,195)
colors.mainText = Color(120,35,35)
colors.secondaryText = Color(145, 145, 145, 125)
colors.highlightText = Color(145, 145, 145, 225)
colors.selectionBG = Color(155,0,0,240)
colors.presetBG = Color(35,35,45,220)
colors.border = Color(155,0,0,240)
colors.presetHover = Color(50,50,65,150)
colors.scrollbarBG = Color(20,20,30,200)
colors.scrollbarGrip = Color(70,70,90,255)
colors.scrollbarGripHover = Color(100,100,130,255)
colors.scrollbarBorder = Color(100,100,120,200)
colors.previewBorder = Color(255,200,50,255)

local elements = {  }

local ALERT = {
    bg     = Color(20, 8, 10, 245),
    dim    = Color(90, 0, 0),
    bright = Color(255, 40, 40),
    text   = Color(235, 235, 235),
}
local ALERT_FLASH_TIME = 3   -- seconds of flashing, then it stays solid
local ALERT_LIFETIME   = 10  -- auto-close after this many seconds
local alertFrame

---Shows a flashing error pop-up in the centre of the screen.
---Only one is shown at a time; a new call replaces the old one.
---@param message string
---@param title? string Defaults to "LOADOUT ERROR".
local function ShowLoadoutAlert(message, title)
    if IsValid(alertFrame) then alertFrame:Remove() end
    title = title or "LOADOUT ERROR"
    surface.PlaySound("buttons/button10.wav")

    local w = math.max(sizeX * 0.35, S(420))
    local h = math.max(sizeY * 0.24, S(200))
    local headerH = S(40)

    local frame = vgui.Create("DFrame")
    alertFrame = frame
    frame:SetSize(w, h)
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:SetDraggable(false)
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.15, 0)

    local born = CurTime()
    local baseX, baseY = frame:GetPos()
    local flashCol = Color(255, 40, 40)

    -- 0..1, pulsing while flashing, solid afterwards
    local function Flash()
        local age = CurTime() - born
        if age >= ALERT_FLASH_TIME then return 1 end
        return math.abs(math.sin(age * 9))
    end

    -- Child panel used only for its per-frame Think (shake + auto-close),
    -- so DFrame's own Think is left alone.
    local anim = vgui.Create("Panel", frame)
    anim:SetSize(0, 0)
    anim.Think = function()
        local age = CurTime() - born
        if age < 0.35 then
            frame:SetPos(baseX + math.sin(age * 70) * 8 * (1 - age / 0.35), baseY)
        elseif age < 0.4 then
            frame:SetPos(baseX, baseY)
        end
        if age > ALERT_LIFETIME then frame:Remove() end
    end

    frame.Paint = function(self, pw, ph)
        local f = Flash()
        flashCol.r = Lerp(f, ALERT.dim.r, ALERT.bright.r)
        flashCol.g = Lerp(f, ALERT.dim.g, ALERT.bright.g)
        flashCol.b = Lerp(f, ALERT.dim.b, ALERT.bright.b)

        surface.SetDrawColor(ALERT.bg)
        surface.DrawRect(0, 0, pw, ph)

        -- header strip
        surface.SetDrawColor(flashCol)
        surface.DrawRect(0, 0, pw, headerH)
        draw.SimpleText("! " .. title, "HomigradFontLarge", S(14), headerH / 2,
            ALERT.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        -- flashing border
        surface.SetDrawColor(flashCol)
        surface.DrawOutlinedRect(0, 0, pw, ph, 2)
    end

    local button = vgui.Create("DButton", frame)
    button:SetText("OK")
    button:SetFont("HomigradFontMedium")
    button:SetTextColor(ALERT.text)
    button:Dock(BOTTOM)
    button:DockMargin(S(12), 0, S(12), S(12))
    button:SetTall(S(34))
    button.Paint = function(self, bw, bh)
        surface.SetDrawColor(self:IsHovered() and ALERT.bright or ALERT.dim)
        surface.DrawRect(0, 0, bw, bh)
    end
    button.DoClick = function() frame:Remove() end

    local label = vgui.Create("DLabel", frame)
    label:SetFont("HomigradFontMedium")
    label:SetTextColor(ALERT.text)
    label:SetText(message)
    label:SetWrap(true)
    label:SetContentAlignment(7)
    label:Dock(FILL)
    label:DockMargin(S(14), headerH + S(12), S(14), S(8))

    frame.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE or key == KEY_ENTER then self:Remove() end
    end

    return frame
end

---@param data table
local function ApplyPresetData(data) 
    if not data then return end

    local tagLine = data.tagLine
    local tagLines = elements.tagline
    if tagLine and tagLines then 
        DERMA.SelectComboByData(tagLines, tagLine)
    end

    local appearance = data.appearance
    local appearances = elements.appearance
    if appearance and appearances then 
        if DERMA.SelectComboByData(appearances.model, appearance.model) then 
            if appearances.skin and appearances.skin:IsEnabled() and appearance.skin then 
                appearances.skin:SetValue(appearance.skin)
            end
            if appearances.bodygroups and appearance.bodygroups then 
                for i, value in ipairs(appearance.bodygroups) do 
                    local slider = appearances.bodygroups[i]
                    if slider and slider:IsEnabled() then 
                        slider:SetValue(value)
                    end
                end
            end
        end
    end

    local armor = data.armor
    local armors = elements.armor
    if armor and armors then 
        for placement, class in pairs(armor) do 
            local armorCBox = armors[placement]
            if armorCBox then DERMA.SelectComboByData(armorCBox, class) end
        end
        if elements.armorRender and data.renderArmor ~= nil then 
            elements.armorRender:SetChecked(data.renderArmor)
        end
    end

    local loadout = data.loadout or {}
    for _, title in ipairs({"primary", "secondary"}) do 
        local saved = loadout[title]
        local group = elements[title]

        if saved and saved.weapon and group and group.weapon then
            DERMA.SelectComboByData(group.weapon, saved.weapon)
            group = elements[title]
            if saved.ammoType and group.ammoType then 
                DERMA.SelectComboByData(group.ammoType, saved.ammoType)
            end
            if saved.ammo and group.ammo then 
                group.ammo:SetValue(saved.ammo)
            end
            if saved.attachments and group.attachments then 
                for placement, class in pairs(saved.attachments) do 
                    local cBox = group.attachments[placement]
                    if cBox then 
                        DERMA.SelectComboByData(cBox, class)
                    end
                end
            end
        end
    end

    if loadout.utility and elements.utility then 
        for _, numWang in ipairs(elements.utility) do 
            local saved = numWang.itemClass and loadout.utility[numWang.itemClass]
            if saved then numWang:SetValue(saved) end
        end
    end

    if loadout.items and elements.items then 
        for _, checkBox in ipairs(elements.items) do 
            local saved = checkBox.itemClass and loadout.items[checkBox.itemClass]
            if saved ~= nil then checkBox:SetChecked(saved) end
        end
    end
end

---@return table data
local function ParseInput() 
    local data = {}

    if elements.tagline then 
        local taglineCBox = elements.tagline
        local name, tag = taglineCBox:GetSelected()
        data.tagLine = tag or nil
    end

    local appearance = {}
    local viewer = elements.viewer
    local ent = viewer:GetEntity()
    appearance.model = ent:GetModel()
    appearance.skin = ent:GetSkin()
    appearance.bodygroups = {}
    for i = 1, ent:GetNumBodyGroups() - 1 do 
        table.insert(
            appearance.bodygroups, 
            i, 
            ent:GetBodygroup(i))
    end
    appearance.mats = viewer.mats
    ---@type { r: number, g: number, b: number }
    local color = viewer.playerColor
    color = Color(color.r, color.g, color.b):ToVector()
    appearance.color = color
    data.appearance = appearance

    local armor = {}
    for placement, armorCBox in pairs(elements.armor) do 
        local name, class = armorCBox:GetSelected()
        if not class then continue end
        armor[placement] = class
    end
    data.armor = armor

    local renderCheck = elements.armorRender
    data.renderArmor = renderCheck:GetChecked()
    
    local loadout = {}
    local base = {}
    if elements.base 
        and not table.IsEmpty(elements.base) then 
        base = elements.base
    end
    loadout.base = base

    local primary = {}
    ---@type DComboBox
    local weapon = elements.primary.weapon
    if weapon then 
        local name, class = weapon:GetSelected()
        if class then 
            primary.weapon = class
            ---@type DComboBox
            local ammoType = elements.primary.ammoType
            ---@type DNumberWang
            local ammoNum = elements.primary.ammo

            local name, id = ammoType:GetSelected()
            if not id then return false end -- Hacky bug fix.
            local ammo = ammoNum:GetValue()
            primary.ammoType = id
            primary.ammo = ammo

            local attachments = {}
            if elements.primary.attachments then 
                for placement, attachmentCBox in pairs(elements.primary.attachments) do 
                    if not (attachmentCBox and attachmentCBox.GetSelected) then continue end
                    local name, class = attachmentCBox:GetSelected()
                    if not class then continue end
                    attachments[placement] = class
                end
            end
            primary.attachments = attachments
        end
    end
    loadout.primary = primary

    local secondary = {}
    ---@type DComboBox
    local weapon = elements.secondary.weapon
    if weapon then 
        local name, class = weapon:GetSelected()
        if class then 
            secondary.weapon = class
            ---@type DComboBox
            local ammoType = elements.secondary.ammoType
            ---@type DNumberWang
            local ammoNum = elements.secondary.ammo

            local name, id = ammoType:GetSelected()
            if not id then return false end -- Hacky bug fix.
            local ammo = ammoNum:GetValue()
            secondary.ammoType = id
            secondary.ammo = ammo

            local attachments = {}
            if elements.secondary.attachments then 
                for placement, attachmentCBox in pairs(elements.secondary.attachments) do 
                    local name, class = attachmentCBox:GetSelected()
                    if not class then continue end
                    attachments[placement] = class
                end
            end
            secondary.attachments = attachments
        end
    end
    loadout.secondary = secondary

    local utility = {}
    for _, utilityNum in ipairs(elements.utility) do 
        local class = utilityNum.itemClass
        local count = utilityNum:GetValue()
        utility[class] = count
    end
    loadout.utility = utility

    local items = {}
    for _, itemCheck in ipairs(elements.items) do 
        local class = itemCheck.itemClass
        if not class then continue end
        local bVal = itemCheck:GetChecked()
        items[class] = bVal
    end
    loadout.items = items

    data.loadout = loadout

    return data
end

local function DrawClassCBox(parent)
    local colors = { 
        bg = colors.mainBG, 
        highlightBg = colors.selectionBG, 
        textColor = colors.mainText, 
        highlightText = colors.highlightText,
        border = colors.border }
    
    local class = lply:GetPlayerClass()
    local classLabel 
        = DERMA.CreateStyledLabel(
            parent, 
            class.name, 
            "HomigradFontMedium", 
            colors)
    classLabel:SetContentAlignment(5)

    local subClassCBox 
        = DERMA.CreateStyledCBox(
            parent, 
            "Select Sub Class", 
            "HomigradFontMedium", 
            colors)
    subClassCBox:SetEnabled(false)

    local subClasses = class.subClasses
    subClassCBox:Clear()
    subClassCBox:SetValue("Select Sub-Class")

    subClassCBox:SetEnabled(true)
    for subClass, _ in pairs(subClasses) do 
        local enabled = CLASS_LOADOUTS:GetEnabledFor(class.id, subClass)
        if not enabled then continue end

        subClassCBox:AddChoice(
            string.NiceName(subClass), subClass)
    end

    elements.class = classLabel
    elements.subClass = subClassCBox

    DERMA.ChildrenFitWidth(parent, gap / 2)
end

local function DrawViewer(parent) 
    local viewer = vgui.Create("DModelPanel", parent)
    viewer:Dock(FILL)
    
    viewer.LayoutEntity = function(self, entity) return end

    elements.viewer = viewer

    return viewer
end

local function DrawTaglineCBox(parent)
    local colors = { 
        bg = colors.mainBG, 
        highlightBg = colors.selectionBG, 
        textColor = colors.mainText, 
        highlightText = colors.highlightText,
        border = colors.border }

    local subClassCBox = elements.subClass
    DERMA.HookPanelMethod(subClassCBox, "OnSelect", function(self, index, value, data)
        local class = lply:GetPlayerClass()
        local subClass = data

        elements.tagline = nil
        parent:Clear()
        
        local moduleId = class:HasModule("class_tagline")
        ---@type CLASS_TAGLINE
        local module = registry:GetPlayerClassModule(moduleId)
        if module then 
            local tagLineCBox = DERMA.CreateStyledCBox(
                parent, 
                "Select your Tagline", 
                "HomigradFontMedium", 
                colors)
            
            local tags = module:GetTags(class, subClass)
            for _, tag in ipairs(tags) do 
                tagLineCBox:AddChoice(string.NiceName(tag), tag)
            end

            elements.tagline = tagLineCBox
        end
    end)

    DERMA.ChildrenFitWidth(parent, gap / 2)
end

---@param parent Panel
local function CreateLeftContainer(parent) 

    local leftContainer = vgui.Create("DPanel", parent)
    leftContainer:Dock(LEFT)
    leftContainer:DockMargin(0, 0, gap, 0)
    leftContainer:SetWide(parent:GetWide() * 0.4)
    function leftContainer:Paint(w, h) return end

    ---Top left container contains the buttons which switch the class.
    local topLeftContainer = vgui.Create("DPanel", leftContainer)
    topLeftContainer:Dock(TOP)
    topLeftContainer:DockMargin(0, gap / 4 - 1, 0, gap / 2)
    topLeftContainer:SetSize(1, parent:GetTall() * 0.075)
    function topLeftContainer:Paint(w, h) return end

    DrawClassCBox(topLeftContainer)

    DrawViewer(leftContainer)

    local bottomLeftContainer = vgui.Create("DPanel", leftContainer)
    bottomLeftContainer:Dock(BOTTOM)
    bottomLeftContainer:DockMargin(0, gap / 2, 0, gap / 4 - 1)
    bottomLeftContainer:SetTall(parent:GetTall() * 0.075)
    function bottomLeftContainer:Paint(w, h) return end

    DrawTaglineCBox(bottomLeftContainer)
end

local function DrawPointsLabel(parent, prefix, initialTotal, initialLimit)
    local colors = { bg = colors.mainBG, textColor = colors.mainText, border = colors.border }

    local label 
        = DERMA.CreateStyledLabel(
            parent,
            prefix,
            "HomigradFontBig",
            colors)
    label:SetContentAlignment(5)

    local classCBox = elements.class
    local subClassCBox = elements.subClass
    DERMA.HookPanelMethod(subClassCBox, "OnSelect", function(self, index, value, data)
        local classID = lply.PlayerClassName
        local subClass = data

        label:SetLimit(CLASS_LOADOUTS:GetPointsFor(classID, subClass))
    end)

    label.prefix = prefix or "Points"
    label.total = initialTotal or 0
    label.limit = initialLimit or 0

    local function UpdateText(self)
        self:SetText(string.format("%s: %d/%d", self.prefix, self.total, self.limit))
    end

    label.IsOverLimit = function(self) 
        return self.total > self.limit
    end

    label.SetTotal = function(self, val)
        self.total = val
        UpdateText(self)
    end

    label.SetLimit = function(self, val)
        self.limit = val
        UpdateText(self)
    end

    ---@type table<string, function>
    label.updateFuncs = {}
    label.RecalculatePoints = function(self)
        local total = 0
        for _, func in pairs(self.updateFuncs) do
            total = total + (func() or 0)
        end

        self:SetTotal(total)
    end

    UpdateText(label)

    elements.limit = label
end

---@param parent? Panel
local function DrawAppearancePanel(parent) 
    local colors = { 
            bg = colors.mainBG, 
            highlightBg = colors.selectionBG, 
            textColor = colors.mainText, 
            highlightText = colors.highlightText,
            border = colors.border,
            scrollbarBorder = colors.scrollbarBorder,
            scrollbarGripHover = colors.scrollbarGripHover,
            scrollbarGrip = colors.scrollbarGrip,
            scrollbarBG = colors.scrollbarBG
        }

    --// Shitte boiler-plate that needs to be cleaned out.
    local scroll = vgui.Create("DScrollPanel", parent)
    scroll.Paint = function(self, w, h) end -- leave the scroll panel itself unstyled

    local vbar = scroll.VBar
    vbar.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, colors.scrollbarBG)
    end

    vbar.btnUp.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, colors.scrollbarBG)
    end
    vbar.btnDown.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, colors.scrollbarBG)
    end

    vbar.btnGrip.Paint = function(self, w, h)
        local col = self:IsHovered() and colors.scrollbarGripHover or colors.scrollbarGrip
        draw.RoundedBox(0, 0, 0, w, h, col)
        surface.SetDrawColor(colors.scrollbarBorder)
    end
    --//

    local appearancePanel 
        = DERMA.CreateStyledPanel(
            scroll, 
            "HomigradFontMedium", 
            colors, 
            gap)
    appearancePanel:Dock(TOP)

    local classCBox = elements.class
    local subClassCBox = elements.subClass
    local viewer = elements.viewer
    local limit = elements.limit
    limit.updateFuncs.armor = nil
    DERMA.HookPanelMethod(subClassCBox, "OnSelect", function(self, index, value, data)
        elements.appearance = {}
        elements.appearance.bodygroups = {}
        elements.armor = {}
        elements.armorRender = nil

        local class = lply:GetPlayerClass()
        local subClass = data
        
        appearancePanel:Clear()
        local moduleId = class:HasModule("class_appearance")
        ---@type CLASS_APPEARANCE
        local module = registry:GetPlayerClassModule(moduleId) 
        if module then
            local appearances = module:GetAppearances(class, subClass)
            viewer:SetModel("")
            viewer.playerColor = appearances.color

            appearancePanel.AddOption.Label("Models")
            local modelPanel = appearancePanel.AddOption.Panel()

            local modelCombo = modelPanel.AddOption.ComboBox("Model")
            elements.appearance.model = modelCombo

            modelCombo:SetValue("Select your Model")

            local models = appearances.models
            for modelPath, modelData in pairs(models) do 
                modelCombo:AddChoice(modelData.name, modelPath)
            end

            modelCombo.OnSelect = function(self, index, value, data)
                local modelPath = data

                DERMA.ClearExceptIndex({[1] = true}, modelPanel)

                viewer:SetModel(modelPath)
                local model = viewer:GetEntity()
                model:SetAngles(Angle(0, 45, 0))

                local modelData = models[modelPath]
                local skinSlider 
                    = modelPanel.AddOption.Slider("Skin", 0, model:SkinCount() - 1)
                elements.appearance.skin = skinSlider

                skinSlider.OnValueChanged = function(self, value)
                    model:SetSkin(value)
                end
                if modelData.skin then 
                    skinSlider:SetValue(modelData.skin)
                    skinSlider:SetEnabled(false)
                end

                for i = 1, model:GetNumBodyGroups() - 1 do
                    local bodygroupName = model:GetBodygroupName(i)
                    local bodygroupCount = model:GetBodygroupCount(i) - 1
                    
                    local slider 
                        = modelPanel.AddOption.Slider(bodygroupName, 0, bodygroupCount)
                    elements.appearance.bodygroups[i] = slider

                    slider.OnValueChanged = function(self, value)
                        model:SetBodygroup(i, value)
                    end
                    if modelData.bodygroups and modelData.bodygroups[i] then
                        ---@type number
                        local value = modelData.bodygroups[i]
                        slider:SetValue(value)
                        slider:SetEnabled(false)
                    end
                end

                viewer.mats = nil
                if modelData.mats then 
                    for subMaterial, material in pairs(modelData.mats) do 
                        local subMatID = model:GetSubMaterialIdByName(subMaterial)
                        model:SetSubMaterial(subMatID, material)
                    end
                    viewer.mats = modelData.mats
                end
                

                modelPanel:InvalidateLayout(true)
                modelPanel:SizeToChildren(false, true)
                appearancePanel:InvalidateLayout(true)
                appearancePanel:SizeToChildren(false, true)
            end
        end

        local moduleId = class:HasModule("class_loadout")
        local config = class:GetConfig("loadouts", subClass) 
        if moduleId and config.armor then
            local armor = config.armor
            local options = config.armorOptions

            appearancePanel.AddOption.Label("Armor")
            local armorPanel = appearancePanel.AddOption.Panel()
            
            for placement, armors in pairs(armor) do 
                local armorCBox 
                    = armorPanel.AddOption.ComboBox(
                        string.NiceName(placement))

                armorCBox:SetValue("Select your Armor")
                for class, data in pairs(armors) do 
                    armorCBox:AddChoice(data.name, class, !options.selectable)
                end
                armorCBox:SetEnabled(false)

                if options.selectable then 
                    armorCBox:AddChoice("None")
                    armorCBox:SetEnabled(true)
                end

                armorCBox.OnSelect = function(self, index, value, data) limit:RecalculatePoints() end

                elements.armor[placement] = armorCBox
            end

            limit.updateFuncs.armor = function()
                local totalCost = 0

                for placement, armorCBox in pairs(elements.armor) do 
                    local name, class = armorCBox:GetSelected()
                    local selArmor = armor[placement][class]
                    if not selArmor then continue end
                    totalCost = totalCost + selArmor.points or 0
                end

                return totalCost
            end

            limit:RecalculatePoints()

            local renderCheck = armorPanel.AddOption.CheckBox("Render Armor")
            renderCheck:SetValue(true)
            if not options.render then
                renderCheck:SetValue(false)
                renderCheck:SetEnabled(false)
            end
            
            elements.armorRender = renderCheck

            armorPanel:InvalidateLayout(true)
            armorPanel:SizeToChildren(false, true)
            appearancePanel:InvalidateLayout(true)
            appearancePanel:SizeToChildren(false, true)
        end
    end)

    return scroll
end

---@alias item { name: string, points: number }

---@param panel DPanel
---@param cBox DComboBox
---@param config { weapon: { name: string, points: number, ammoTypes: table<string, item>, attachments?: table<string, table<string, item>> } }
---@param title string
---@return DComboBox cBox
local function DrawWeaponComboBox(panel, cBox, config, title)
    local limit = elements.limit
    elements[title].weapon = cBox

    cBox:SetSortItems(false)

    for class, data in pairs(config) do 
        cBox:AddChoice(data.name, class)
    end
    cBox:AddChoice("None")

    cBox.OnSelect = function(self, index, value, data)
        DERMA.ClearExceptIndex({ [1] = true }, panel)
        elements[title].ammoType = nil
        elements[title].ammo = nil
        elements[title].attachments = nil

        if value == "None" or data == "None" then 
            limit:RecalculatePoints()
            panel:InvalidateLayout(true)
            panel:SizeToChildren(false, true)
            panel:GetParent():InvalidateLayout(true)
            return 
        end

        local ammoTypes = config[data].ammoTypes
        local ammoTypesCBox = panel.AddOption.ComboBox("Ammo Type")
        for id, data in pairs(ammoTypes) do 
            ammoTypesCBox:AddChoice(data.name, id)
        end
        ammoTypesCBox.OnSelect = function(self, index, value, data) limit:RecalculatePoints() end

        local ammoNum = panel.AddOption.Number("Total Clips", 0, 10)
        ammoNum.OnValueChanged = function(self, value) limit:RecalculatePoints() end

        if table.Count(ammoTypes) <= 1 then
            ammoTypesCBox:ChooseOptionID(1)
            ammoTypesCBox:SetEnabled(false)
        end

        local attachments = config[data].attachments
        if attachments then 
            elements[title].attachments = {}
            for placement, atts in pairs(attachments) do
                local attachmentCBox 
                    = panel.AddOption.ComboBox(string.NiceName(placement))
                attachmentCBox:SetValue("Select a " .. placement) 
                for class, data in pairs(atts) do 
                    attachmentCBox:AddChoice(data.name, class)
                end
                attachmentCBox:AddChoice("None")
                attachmentCBox.OnSelect = function(self, index, value, data) limit:RecalculatePoints() end

                elements[title].attachments[placement] = attachmentCBox
            end
        end

        elements[title].ammoType = ammoTypesCBox
        elements[title].ammo = ammoNum

        limit.updateFuncs[title] = function()
            local totalCost = 0
            local data

            local cBox = elements[title].weapon
            local name, class = cBox:GetSelected()
            if class and config[class] then 
                data = config[class]
                totalCost = totalCost + data.points or 0
            else return totalCost end

            local ammoTypesCBox = elements[title].ammoType
            if ammoTypesCBox then 
                local name, id = ammoTypesCBox:GetSelected()
                local ammoNum =  elements[title].ammo
                local ammo = ammoNum and ammoNum:GetValue() or 0
                if wep and id then 
                    local ammoData = data.ammoTypes[id]
                    totalCost = totalCost + ammo * ammoData.points
                end
            end

            local attachments = elements[title].attachments
            if attachments and data.attachments then 
                for placement, attachmentCBox in pairs(attachments) do 
                    if not attachmentCBox then continue end
                    local name, class = attachmentCBox:GetSelected()
                    if not class then continue end
                    local attachmentData = data.attachments[placement][class]
                    if not attachmentData then continue end
                    totalCost = totalCost + attachmentData.points or 0
                end
            end

            return totalCost
        end

        limit:RecalculatePoints()

        panel:InvalidateLayout(true)
        panel:SizeToChildren(false, true)
        panel:GetParent():InvalidateLayout(true)
    end
end

local function DrawWeaponsPanel(parent) 
    local colors = { bg = colors.mainBG, highlightBg = colors.selectionBG, textColor = colors.mainText, highlightText = colors.highlightText, border = colors.border }

    local weaponsPanel 
        = DERMA.CreateStyledPanel(
            parent, 
            "HomigradFontMedium", 
            colors, 
            gap)

    local classCBox = elements.class
    local subClassCBox = elements.subClass
    local _viewer = elements.viewer
    local limit = elements.limit
    DERMA.HookPanelMethod(subClassCBox, "OnSelect", function(self, index, value, data)
        local class = lply:GetPlayerClass()
        local subClass = data

        elements.base = {}
        elements.primary = {}
        elements.secondary = {}
        elements.utility = {}
        weaponsPanel:Clear()

        local moduleId = class:HasModule("class_loadout")
        local config = moduleId and class:GetConfig("loadouts", subClass).loadout
        if config and config.base then 
            elements.base = config.base
        end
        local primary = config and config.primary or nil
        weaponsPanel.AddOption.Label("Weapons")
        if loadout and primary then
            local primaryPanel = weaponsPanel.AddOption.Panel()
            local primaryCBox = primaryPanel.AddOption.ComboBox("Primary")
            
            DrawWeaponComboBox(primaryPanel, primaryCBox, primary, "primary")

            primaryPanel:InvalidateLayout(true)
            primaryPanel:SizeToChildren(false, true)
            weaponsPanel:InvalidateLayout(true)
        end
        
        local secondary = config and config.secondary or nil
        if loadout and secondary then
            local secondaryPanel = weaponsPanel.AddOption.Panel()
            local secondaryCBox = secondaryPanel.AddOption.ComboBox("Secondary")
            
            DrawWeaponComboBox(secondaryPanel, secondaryCBox, secondary, "secondary")

            secondaryPanel:InvalidateLayout(true)
            secondaryPanel:SizeToChildren(false, true)
            weaponsPanel:InvalidateLayout(true)
        end
        
        weaponsPanel.AddOption.Label("Utility")
        local utility = config and config.utility or nil
        if loadout and utility then 
            local utilityPanel = weaponsPanel.AddOption.Panel()
            for itemClass, data in pairs(utility) do
                local utilNum = utilityPanel.AddOption.Number(data.name, 0, data.max)
                utilNum.itemClass = itemClass
                utilNum.OnValueChanged = function(self, value) limit:RecalculatePoints() end

                table.insert(elements.utility, utilNum)
            end

            limit.updateFuncs.utility = function()
                local totalCost = 0

                for _, utilityNum in ipairs(elements.utility) do 
                    local itemClass = utilityNum.itemClass
                    if not itemClass or not utility[itemClass] then continue end
                    local count = utilityNum:GetValue()
                    local data = utility[itemClass]
                    totalCost = totalCost + data.points * count
                end

                return totalCost
            end

            utilityPanel:InvalidateLayout(true)
            utilityPanel:SizeToChildren(false, true)
            weaponsPanel:InvalidateLayout(true)
        end

    end)

    return weaponsPanel
end

local function DrawItemsPanel(parent) 
    local colors = { 
        bg = colors.mainBG, 
        highlightBg = colors.selectionBG, 
        textColor = colors.mainText,
        highlightText = colors.highlightText,
        border = colors.border }

    local itemsPanel 
        = DERMA.CreateStyledPanel(
            parent, 
            "HomigradFontMedium", 
            colors, 
            gap)

    elements.items = {}

    local classCBox = elements.class
    local subClassCBox = elements.subClass
    local _viewer = elements.viewer
    local limit = elements.limit
    DERMA.HookPanelMethod(subClassCBox, "OnSelect", function(self, index, value, data)
        local class = lply:GetPlayerClass()
        local subClass = data

        itemsPanel:Clear()

        local moduleId = class:HasModule("class_loadout")
        local config = moduleId and class:GetConfig("loadouts", subClass).loadout
        local items = config and config.items or nil

        itemsPanel.AddOption.Label("Items")
        if loadout and items then 
            for itemClass, data in pairs(items) do 
                local itemCheck 
                    = itemsPanel.AddOption.CheckBox(data.name)
                itemCheck.itemClass = itemClass
                itemCheck.OnChange = function(self, bVal) limit:RecalculatePoints() end

                table.insert(elements.items, itemCheck)
            end

            limit.updateFuncs.items = function()
                local totalCost = 0

                for _, itemCheck in ipairs(elements.items) do 
                    local itemClass = itemCheck.itemClass
                    if not itemClass or not items[itemClass] then continue end
                    local bVal = itemCheck:GetChecked()
                    if not bVal then continue end
                    local data = items[itemClass]
                    totalCost = totalCost + (bVal and data.points) or 0
                end

                return totalCost
            end

            limit:RecalculatePoints()
        end
        --[[
        itemPanel:InvalidateLayout(true)
        itemPanel:SizeToChildren(false, true)
        weaponSheet:InvalidateLayout(true)]]
    end)

    return itemsPanel
end

local function DrawPresetMenu(parent) 
    local colors = { 
        bg = colors.mainBG, 
        highlightBg = colors.selectionBG, 
        textColor = colors.mainText,
        highlightText = colors.highlightText,
        border = colors.border }

    local subClassCBox = elements.subClass

    local loadButton 
        = DERMA.CreateStyledButton(
            parent, 
            "Select Preset", 
            "HomigradFontMedium", 
            colors)

    loadButton.DoClick = function(self) 
        local frame = vgui.Create("ZFrame")
        frame:SetSize(sizeX / 2, sizeY / 3)
        frame:Center()
        frame:SetTitle("Preset List")
        frame:SetVisible(true)
        frame:SetDraggable(true)
        frame:ShowCloseButton(true)
        frame:MakePopup()

        local panel = vgui.Create("DPanel", frame)
        panel:Dock(FILL)
        panel.Paint = function(self, w, h) end

        local label = 
            DERMA.CreateStyledLabel(
                panel, 
                "Preset List", 
                "HomigradFontLarge", 
                colors)
        label:SetContentAlignment(5)

        local classID = lply.PlayerClassName
        local subClassName, subClass = subClassCBox:GetSelected()
        local presets = CLASS_LOADOUTS.GetPresetList(classID, subClass)
        local presetCBox 
            = DERMA.CreateStyledCBox(
                panel, 
                "Select a Preset", 
                "HomigradFontLarge", 
                colors)
        DERMA.PopulateComboBox(presetCBox, presets)


        local loadPanel = vgui.Create("DPanel", panel)
        loadPanel.Paint = function(self, w, h) end
        local loadButton 
            = DERMA.CreateStyledButton(
                loadPanel, 
                "Load Preset", 
                "HomigradFontLarge", 
                colors)
        local deleteButton 
            = DERMA.CreateStyledButton(
                loadPanel, 
                "Delete Preset", 
                "HomigradFontLarge", 
                colors)

        loadButton.DoClick = function(self)
            local name = presetCBox:GetSelected()
            if not name then return end

            local data = CLASS_LOADOUTS.ReadPreset(classID, subClass, name)
            ApplyPresetData(data)
            CLASS_LOADOUTS.SetLastPreset(classID, subClass, data)
            frame:Close()
        end

        deleteButton.DoClick = function(self)
            local name = presetCBox:GetSelected()
            if not name then return end

            CLASS_LOADOUTS.DeletePreset(classID, subClass, name)
            presetCBox:Clear()
            presetCBox:SetValue("Select a Preset")
            DERMA.PopulateComboBox(presetCBox, CLASS_LOADOUTS.GetPresetList(classID, subClass))
        end
        
        DERMA.ChildrenFitWidth(loadPanel, gap)
        DERMA.ChildrenFitHeight(panel, gap / 2)
    end

    loadButton:SetEnabled(false)
    
    return loadButton
end

---@param parent Panel
local function CreateRightContainer(parent)
    local colors = { bg = colors.mainBG, 
                      highlightBg = colors.selectionBG, 
                      textColor = colors.mainText, 
                      highlightText = colors.presetBG,
                      border = colors.border }
    
    local rightContainer = vgui.Create("DPanel", parent)
    rightContainer:Dock(FILL)
    function rightContainer:Paint(w, h) end

    DrawPointsLabel(rightContainer, "Acquisition Points", 0, 0)
    local pointsLabel = elements.limit
    pointsLabel:Dock(TOP)
    pointsLabel:DockMargin(0, 0, 0, gap / 2)
    pointsLabel:SetSize(1, parent:GetTall() * 0.075)

    local pSheet 
        = DERMA.CreateStyledPSheet(rightContainer, "HomigradFontSmall", colors, gap)
    pSheet:Dock(FILL)


    local appearancePanel = DrawAppearancePanel(nil)
    pSheet:AddSheet("Appearance", appearancePanel)
    local weaponsPanel = DrawWeaponsPanel(nil)
    pSheet:AddSheet("Weapons and Utility", weaponsPanel)
    local itemsPanel = DrawItemsPanel(nil)
    pSheet:AddSheet("Items", itemsPanel)

    local bottomRightContainer = vgui.Create("DPanel", rightContainer)
    bottomRightContainer:Dock(BOTTOM)
    bottomRightContainer:DockMargin(0, gap, 0, 0)
    bottomRightContainer:SetTall(parent:GetTall() * 0.075)
    function bottomRightContainer:Paint(w, h) return end

    local setButton 
        = DERMA.CreateStyledButton(
            bottomRightContainer, 
            "Set Loadout", 
            "HomigradFontMedium", 
            colors)
    elements.set = setButton

    local saveContainer = vgui.Create("DPanel", bottomRightContainer)
        function saveContainer:Paint(w, h) return end

        local presetEntry = vgui.Create("DTextEntry",saveContainer)
        presetEntry:SetFont("HomigradFont")
        presetEntry:Dock(FILL)
        presetEntry:DockMargin(S(4), 0, 0, 0)
        presetEntry:SetContentAlignment(5)
        presetEntry.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, colors.bg)

            self:DrawTextEntryText(colors.textColor, colors.highlightBg, colors.textColor)

            self.DrawBorder = true
            if self.DrawBorder then
                surface.SetDrawColor(colors.border)
                surface.DrawOutlinedRect(0, 0, w, h, 1.5)
            end
        end

        local saveButton
            = DERMA.CreateStyledButton(
                bottomRightContainer, 
                "Save Preset", 
                "HomigradFontMedium", 
                colors)
        elements.save = saveButton
        saveButton:Dock(LEFT)
        saveButton:SizeToContentsX(gap)

        saveButton.DoClick = function(self) 
            local name = presetEntry:GetValue()
            if name == "" then return end

            local classID = lply.PlayerClassName
            local subClassName, subClass = elements.subClass:GetSelected()
            if not classID or not subClass then return end

            local data = ParseInput()
            if not data then return end

            CLASS_LOADOUTS.WritePreset(classID, subClass, name, data)
            CLASS_LOADOUTS.SetLastPreset(classID, subClass, data)
        end

    local selectPresetButton = DrawPresetMenu(bottomRightContainer)
    DERMA.HookPanelMethod(elements.subClass, "OnSelect", function(self, index, value, data)
        selectPresetButton:SetEnabled(true)
    end)

    DERMA.ChildrenFitWidth(bottomRightContainer, gap / 2)
end

local function DrawMenu()
    if IsValid(menuFrame) then menuFrame:Remove() end
    RefreshMetrics()

    local frame = vgui.Create("ZFrame")
    menuFrame = frame
    frame:SetSize(sizeX, sizeY)
    frame:Center()
    frame:SetTitle("Class Selector")
    frame:SetVisible(true)
    frame:SetDraggable(true)
    frame:ShowCloseButton(true)
    frame:MakePopup()

    CreateLeftContainer(frame)
    CreateRightContainer(frame)
    
    local suppressAutoLoad = false
    DERMA.HookPanelMethod(elements.subClass, "OnSelect", function(self, index, value, data)
        if suppressAutoLoad then return end

        local classId = lply:GetPlayerClass().id
        local subClass = data
        local data = CLASS_LOADOUTS.GetLastPreset(classId, subClass)
        if not data then return end

        suppressAutoLoad = true
        ApplyPresetData(data)
        suppressAutoLoad = false
    end)

    local setButton = elements.set
    setButton.DoClick = function(self)
        local classCBox = elements.class
        local subClassCBox = elements.subClass
        local viewer = elements.viewer
        local limit = elements.limit
            
        local class = lply:GetPlayerClass()
        if not class then 
            frame:Close()
            lply:ChatPrint("You do not have a class set.")
            return 
        end
        local subClass = select(2, subClassCBox:GetSelected())
        if not class.subClasses[subClass] then 
            ShowLoadoutAlert("You have not selected a subclass.", "Loadout Selection Error")
            return 
        end

        if limit:IsOverLimit() then 
            ShowLoadoutAlert("You have gone over the point limit.", "Loadout Selection Error")
            return 
        end
        if not viewer:GetEntity() then 
            ShowLoadoutAlert("You have not selected a model.", "Loadout Selection Error")
            return 
        end
        
        local data = ParseInput()
        if not data then 
            ShowLoadoutAlert("Loadout data couldn't be parsed.", "Loadout Selection Error")
            return 
        end
        CLASS_LOADOUTS.SetLastPreset(class.id, subClass, data)

        netstream.Start(
            "SetLoadout",
            class.id,
            subClass,
            data)
        frame:Close()
    end
end

-- The menu is laid out once from the current resolution, so close it if the
-- screen size changes while it is open. Reopening rebuilds it at the new size.
hook.Add("OnScreenSizeChanged", "LoadoutMenuResize", function()
    RefreshMetrics()
    if IsValid(menuFrame) then menuFrame:Remove() end
    if IsValid(alertFrame) then alertFrame:Remove() end
end)

CLASS_LOADOUTS.DrawMenu = DrawMenu