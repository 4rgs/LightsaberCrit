local addonName, LSaber = ...
LSaber = LSaber or {}
LSaber.AddonName = LSaber.AddonName or addonName or "LightsaberCrit"

local minimapButton = nil
local ldbObject = nil
local ldbIcon = nil
local optionsPanel = nil
local optionsControls = nil
local configFrame = nil
local configControls = nil

local function EnsureLDBMinimapIcon()
    if ldbIcon then
        return true
    end
    if not LibStub then
        return false
    end
    local LDB = LibStub("LibDataBroker-1.1", true)
    local LDBIcon = LibStub("LibDBIcon-1.0", true)
    if not LDB or not LDBIcon then
        return false
    end

    ldbIcon = LDBIcon
    ldbObject = LDB:NewDataObject(LSaber.AddonName, {
        type = "launcher",
        text = LSaber.AddonName,
        icon = "Interface\\Icons\\INV_Sword_04",
        OnClick = function(_, button)
            if button == "LeftButton" and LSaber.OpenConfig then
                LSaber.OpenConfig()
            end
        end,
        OnTooltipShow = function(tooltip)
            if not tooltip then return end
            tooltip:AddLine("LightsaberCrit")
            tooltip:AddLine("Click: open options", 1, 1, 1)
            tooltip:AddLine("Drag: move icon", 1, 1, 1)
        end,
    })

    LightsaberCritDB.minimap = LightsaberCritDB.minimap or {}
    if LightsaberCritDB.minimap.minimapPos == nil then
        local angle = tonumber(LightsaberCritDB.minimap.angle)
        if angle then
            LightsaberCritDB.minimap.minimapPos = angle
        end
    end
    LDBIcon:Register(LSaber.AddonName, ldbObject, LightsaberCritDB.minimap)
    return true
end

local function UpdateMinimapButtonPosition()
    if not minimapButton then return end
    local angle = tonumber(LightsaberCritDB.minimap.minimapPos)
        or tonumber(LightsaberCritDB.minimap.angle)
        or 220
    local width = Minimap:GetWidth()
    local radius = ((width and width > 0) and (width / 2) or 70) + 6
    local angleRad = math.rad(angle)
    local x = math.cos(angleRad) * radius
    local y = math.sin(angleRad) * radius
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function SetMinimapButtonVisible(visible)
    if ldbIcon then
        if visible then
            ldbIcon:Show(LSaber.AddonName)
        else
            ldbIcon:Hide(LSaber.AddonName)
        end
        return
    end
    if not minimapButton then return end
    if visible then
        minimapButton:Show()
    else
        minimapButton:Hide()
    end
end

local function ApplyMinimapButtonLayout()
    if not minimapButton then return end
    local iconSize = 14
    local borderSize = iconSize + 20
    if minimapButton.icon then
        minimapButton.icon:ClearAllPoints()
        minimapButton.icon:SetPoint("CENTER", minimapButton, "CENTER", 0, 0)
        minimapButton.icon:SetSize(iconSize, iconSize)
    end
    if minimapButton.background then
        minimapButton.background:ClearAllPoints()
        minimapButton.background:SetPoint("CENTER", minimapButton.icon or minimapButton, "CENTER", 0, 0)
        minimapButton.background:SetSize(iconSize + 4, iconSize + 4)
    end
    if minimapButton.border then
        minimapButton.border:ClearAllPoints()
        minimapButton.border:SetPoint("CENTER", minimapButton.icon or minimapButton, "CENTER", 0, 0)
        minimapButton.border:SetSize(borderSize, borderSize)
    end
    local highlight = minimapButton:GetHighlightTexture()
    if highlight then
        highlight:ClearAllPoints()
        highlight:SetPoint("CENTER", minimapButton.icon or minimapButton, "CENTER", 0, 0)
        highlight:SetSize(borderSize, borderSize)
        highlight:SetBlendMode("ADD")
    end
end

local function RefreshMinimapIcon()
    if ldbIcon and ldbIcon.Refresh then
        ldbIcon:Refresh(LSaber.AddonName, LightsaberCritDB.minimap)
    end
end

local function ForceShowMinimapButton()
    if not minimapButton or LightsaberCritDB.minimap.hide then return end
    minimapButton:SetParent(Minimap)
    minimapButton:SetFrameStrata("MEDIUM")
    minimapButton:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    minimapButton:SetAlpha(1)
    minimapButton:Show()
    ApplyMinimapButtonLayout()
    UpdateMinimapButtonPosition()
end

local function CreateMinimapButton()
    if minimapButton or ldbIcon then return minimapButton end
    if type(LightsaberCritDB) ~= "table" then
        LightsaberCritDB = {}
    end
    LightsaberCritDB.minimap = LightsaberCritDB.minimap or {}
    if LightsaberCritDB.minimap.hide == nil then
        LightsaberCritDB.minimap.hide = false
    end
    if LightsaberCritDB.minimap.angle == nil then
        LightsaberCritDB.minimap.angle = 220
    end
    if LightsaberCritDB.minimap.minimapPos == nil then
        LightsaberCritDB.minimap.minimapPos = LightsaberCritDB.minimap.angle
    end
    if EnsureLDBMinimapIcon() then
        SetMinimapButtonVisible(not LightsaberCritDB.minimap.hide)
        return nil
    end

    local button = CreateFrame("Button", "LightsaberCritMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("CENTER", button, "CENTER", 0, 0)
    background:SetSize(20, 20)
    button.background = background

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Sword_04")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER", button, "CENTER", 0, 0)
    icon:SetSize(14, 14)
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT", button, "TOPLEFT", -6, 6)
    border:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 6, -6)
    button.border = border

    local highlight = button:GetHighlightTexture()
    if highlight then
        highlight:SetBlendMode("ADD")
    end

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("LightsaberCrit")
        GameTooltip:AddLine("Click: open options", 1, 1, 1)
        GameTooltip:AddLine("Drag: move icon", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "LeftButton" and LSaber.OpenConfig then
            LSaber.OpenConfig()
        end
    end)

    button:SetScript("OnDragStart", function(self)
        self.isMoving = true
        self:SetScript("OnUpdate", function()
            local cursorX, cursorY = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cursorX = cursorX / scale
            cursorY = cursorY / scale
            local minimapX, minimapY = Minimap:GetCenter()
            local atan2 = LSaber.Atan2 or math.atan
            local angle = math.deg(atan2(cursorY - minimapY, cursorX - minimapX))
            if angle < 0 then angle = angle + 360 end
            LightsaberCritDB.minimap.angle = angle
            LightsaberCritDB.minimap.minimapPos = angle
            UpdateMinimapButtonPosition()
        end)
    end)

    button:SetScript("OnDragStop", function(self)
        self.isMoving = false
        self:SetScript("OnUpdate", nil)
    end)

    minimapButton = button
    ApplyMinimapButtonLayout()
    UpdateMinimapButtonPosition()
    SetMinimapButtonVisible(not LightsaberCritDB.minimap.hide)
    ForceShowMinimapButton()
    if LSaber.After then
        LSaber.After(0.5, ForceShowMinimapButton)
    end
    return minimapButton
end

local function CreateCheckbox(parent, label, tooltip)
    local check = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    if check.Text then
        check.Text:SetText(label)
    end
    if tooltip then
        check.tooltipText = tooltip
    end
    return check
end

local function CreateButton(parent, label, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 90, height or 22)
    button:SetText(label)
    return button
end

local function CreateSlider(parent, label, minValue, maxValue, step)
    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minValue, maxValue)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider:SetWidth(180)
    slider:SetHeight(16)
    slider.Text:SetText(label)
    slider.Low:SetText(string.format("%.2f", minValue))
    slider.High:SetText(string.format("%.2f", maxValue))
    slider:SetThumbTexture("Interface\\OptionsFrame\\UI-OptionsSlider-Thumb")
    local thumb = slider:GetThumbTexture()
    if thumb then
        thumb:SetSize(16, 16)
    end
    if not slider.barBackground then
        slider.barBackground = slider:CreateTexture(nil, "ARTWORK")
    end
    slider.barBackground:SetTexture("Interface\\OptionsFrame\\UI-OptionsSlider-Background")
    slider.barBackground:SetPoint("LEFT", slider, "LEFT", 6, 0)
    slider.barBackground:SetPoint("RIGHT", slider, "RIGHT", -6, 0)
    slider.barBackground:SetHeight(8)
    if not slider.barBorder then
        slider.barBorder = slider:CreateTexture(nil, "BORDER")
    end
    slider.barBorder:SetTexture("Interface\\OptionsFrame\\UI-OptionsSlider-Border")
    slider.barBorder:SetAllPoints(slider.barBackground)
    return slider
end

local function UpdateSoundVolumeSliderText(slider, value)
    if not slider or not slider.Text then return end
    slider.Text:SetText(string.format("Sound volume: %d%%", math.floor((value or 1) * 100 + 0.5)))
end

local function UpdateSoundDelaySliderText(slider, value)
    if not slider or not slider.Text then return end
    slider.Text:SetText(string.format("Sound delay: %.2f s", value or 0))
end

local SOUND_TEST_OPTIONS = {
    { value = "crit", label = "Crit" },
    { value = "proc", label = "Proc" },
    { value = "swing1", label = "Swing 1" },
    { value = "swing2", label = "Swing 2" },
}

local SOUND_CHANNEL_OPTIONS = {
    { value = "Master", label = "Master" },
    { value = "SFX", label = "SFX (Effects)" },
    { value = "Music", label = "Music" },
    { value = "Ambience", label = "Ambience" },
    { value = "Dialog", label = "Dialog" },
    { value = "Talking Head", label = "Talking Head" },
}

local COMBAT_SOUND_SCOPE_OPTIONS = {
    { value = "player", label = "Only my character" },
    { value = "nearby", label = "All nearby combat" },
    { value = "none", label = "Disabled" },
}

local PROFILE_MODE_OPTIONS = {
    { value = "global", label = "Global" },
    { value = "class", label = "Class" },
    { value = "spec", label = "Specialization" },
    { value = "role", label = "Role" },
    { value = "manual", label = "Manual" },
}

local function GetProfileModeLabel(value)
    for _, option in ipairs(PROFILE_MODE_OPTIONS) do
        if option.value == value then
            return option.label
        end
    end
    return PROFILE_MODE_OPTIONS[1].label
end

local function GetSoundOverride(kind)
    if not LightsaberCritDB or not LightsaberCritDB.soundOverrides then return nil end
    return LightsaberCritDB.soundOverrides[kind]
end

local function SetSoundOverride(kind, value)
    if not LightsaberCritDB then return end
    LightsaberCritDB.soundOverrides = LightsaberCritDB.soundOverrides or {}
    if value == nil or value == "" then
        LightsaberCritDB.soundOverrides[kind] = nil
    else
        LightsaberCritDB.soundOverrides[kind] = value
    end
end

local function GetLSMSoundList()
    if LSaber.GetLSMSoundList then
        return LSaber.GetLSMSoundList()
    end
    return nil
end

local function GetSoundTestLabel(value)
    for _, option in ipairs(SOUND_TEST_OPTIONS) do
        if option.value == value then
            return option.label
        end
    end
    return SOUND_TEST_OPTIONS[1].label
end

local function GetSoundChannelLabel(value)
    for _, option in ipairs(SOUND_CHANNEL_OPTIONS) do
        if option.value == value then
            return option.label
        end
    end
    return SOUND_CHANNEL_OPTIONS[1].label
end

local function GetCombatSoundScopeLabel(value)
    for _, option in ipairs(COMBAT_SOUND_SCOPE_OPTIONS) do
        if option.value == value then
            return option.label
        end
    end
    return COMBAT_SOUND_SCOPE_OPTIONS[1].label
end

local PopulateSoundListMenu
local UpdateSoundListDropdown

local function GetCurrentSoundLabel(kind)
    local override = GetSoundOverride(kind or (LightsaberCritDB and LightsaberCritDB.soundTest) or "crit")
    if override and override ~= "" then
        return override
    end
    return "Default (LightsaberCrit)"
end

local function SoundMatchesQuery(label, query)
    query = string.lower(query or "")
    if query == "" then
        return true
    end
    return string.find(string.lower(label or ""), query, 1, true) ~= nil
end

local function BuildSoundListEntries(query, kind)
    local entries = {}
    local seen = {}
    local selected = GetSoundOverride(kind) or ""

    local function add(label, value, disabled)
        if not seen[value] and SoundMatchesQuery(label, query) then
            entries[#entries + 1] = {
                label = label,
                value = value,
                disabled = disabled,
            }
            seen[value] = true
        end
    end

    add("Default (LightsaberCrit)", "")

    local list = GetLSMSoundList()
    if list then
        if selected ~= "" then
            local selectedFound = false
            for _, name in ipairs(list) do
                if name == selected then
                    selectedFound = true
                    break
                end
            end
            if not selectedFound then
                add(selected .. " (current)", selected)
            end
        end
        for _, name in ipairs(list) do
            add(name, name)
        end
    elseif selected ~= "" then
        add(selected .. " (current)", selected)
        add("LibSharedMedia not available", "__unavailable__", true)
    else
        add("LibSharedMedia not available", "__unavailable__", true)
    end

    if #entries == 0 then
        entries[1] = {
            label = "No matching sounds",
            value = "__empty__",
            disabled = true,
        }
    end
    return entries
end

local function EnsureSoundListMenu(dropdown)
    if dropdown.menu then return dropdown.menu end

    local backdropTemplate = BackdropTemplateMixin and "BackdropTemplate" or nil
    local menu = CreateFrame("Frame", nil, UIParent, backdropTemplate)
    menu:SetSize(320, 410)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:EnableMouse(true)
    if menu.SetClampedToScreen then
        menu:SetClampedToScreen(true)
    end
    if menu.SetBackdrop then
        menu:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        menu:SetBackdropColor(0, 0, 0, 0.96)
    end

    local title = menu:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("Choose sound")
    menu.title = title

    local currentText = menu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    currentText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 2, -2)
    currentText:SetText("Current: Default (LightsaberCrit)")
    menu.currentText = currentText

    local close = CreateFrame("Button", nil, menu, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function()
        menu:Hide()
    end)
    menu.close = close

    local search = CreateFrame("EditBox", nil, menu, "InputBoxTemplate")
    search:SetAutoFocus(false)
    search:SetSize(270, 22)
    search:SetPoint("TOPLEFT", 14, -52)
    search:SetTextInsets(6, 6, 0, 0)
    search:SetScript("OnTextChanged", function(self)
        if PopulateSoundListMenu then
            PopulateSoundListMenu(dropdown, self:GetText())
        end
    end)
    search:SetScript("OnEscapePressed", function()
        menu:Hide()
    end)
    menu.search = search

    local hint = menu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 2, -4)
    hint:SetText("Type to filter sounds. Click one to make it the current sound.")
    hint:SetTextColor(0.65, 0.65, 0.65)
    menu.hint = hint

    local previewButton = CreateButton(menu, "Preview", 86, 22)
    previewButton:SetPoint("BOTTOMLEFT", 12, 10)
    previewButton:SetScript("OnClick", function()
        local kind = LightsaberCritDB and LightsaberCritDB.soundTest or "crit"
        local selected = GetSoundOverride(kind)
        if LSaber.PreviewSoundFor then
            LSaber.PreviewSoundFor(kind, selected)
        end
    end)
    previewButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Play the current sound", 1, 1, 1)
        GameTooltip:Show()
    end)
    previewButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    menu.previewButton = previewButton

    local defaultButton = CreateButton(menu, "Use default", 100, 22)
    defaultButton:SetPoint("LEFT", previewButton, "RIGHT", 6, 0)
    defaultButton:SetScript("OnClick", function()
        local kind = LightsaberCritDB and LightsaberCritDB.soundTest or "crit"
        SetSoundOverride(kind, nil)
        UpdateSoundListDropdown(dropdown)
        PopulateSoundListMenu(dropdown, menu.search:GetText())
    end)
    defaultButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Restore the built-in sound", 1, 1, 1)
        GameTooltip:Show()
    end)
    defaultButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    menu.defaultButton = defaultButton

    local scrollFrame = CreateFrame("ScrollFrame", nil, menu, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 12, -96)
    scrollFrame:SetPoint("BOTTOMRIGHT", -30, 44)
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, (menu.contentHeight or 0) - self:GetHeight())
        local nextValue = self:GetVerticalScroll() - (delta * 22)
        self:SetVerticalScroll(math.max(0, math.min(max, nextValue)))
    end)

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(1, 1)
    scrollFrame:SetScrollChild(scrollChild)

    menu.scrollFrame = scrollFrame
    menu.scrollChild = scrollChild
    menu.rows = {}
    menu.maxVisible = 12

    local catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN")
    catcher:EnableMouse(true)
    catcher:Hide()
    catcher:SetScript("OnMouseDown", function()
        menu:Hide()
    end)
    menu.catcher = catcher

    menu:SetScript("OnHide", function()
        catcher:Hide()
        search:ClearFocus()
    end)

    dropdown.menu = menu
    return menu
end

PopulateSoundListMenu = function(dropdown, query)
    local menu = EnsureSoundListMenu(dropdown)
    local kind = LightsaberCritDB and LightsaberCritDB.soundTest or "crit"
    local entries = BuildSoundListEntries(query, kind)
    local rowHeight = 22
    local listWidth = menu.scrollFrame:GetWidth()
    if listWidth <= 0 then
        listWidth = 268
    end

    menu.contentHeight = #entries * rowHeight
    menu.scrollChild:SetSize(listWidth, math.max(menu.contentHeight, 1))
    menu.scrollFrame:SetVerticalScroll(0)

    local selected = GetSoundOverride(kind) or ""
    if menu.currentText then
        menu.currentText:SetText("Current: " .. GetCurrentSoundLabel(kind))
    end
    for index, entry in ipairs(entries) do
        local row = menu.rows[index]
        if not row then
            row = CreateFrame("Button", nil, menu.scrollChild)
            row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            row.text:SetPoint("LEFT", 8, 0)
            row.text:SetPoint("RIGHT", -8, 0)
            row.text:SetJustifyH("LEFT")
            menu.rows[index] = row
        end
        row:SetSize(listWidth, rowHeight)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -((index - 1) * rowHeight))
        row.text:SetText(entry.label)
        row.soundValue = entry.value

        if entry.disabled then
            row.text:SetTextColor(0.5, 0.5, 0.5)
            row:SetScript("OnClick", nil)
        else
            row.text:SetTextColor(entry.value == selected and 1 or 0.9, entry.value == selected and 0.82 or 0.9, entry.value == selected and 0 or 0.9)
            row:SetScript("OnClick", function(self)
                local selectedKind = LightsaberCritDB.soundTest or "crit"
                if self.soundValue == "" then
                    SetSoundOverride(selectedKind, nil)
                else
                    SetSoundOverride(selectedKind, self.soundValue)
                end
                -- The picked sound becomes the current one for this event.
                UpdateSoundListDropdown(dropdown)
                PopulateSoundListMenu(dropdown, menu.search:GetText())
                menu:Hide()
            end)
        end
        row:Show()
    end

    for index = #entries + 1, #menu.rows do
        menu.rows[index]:Hide()
    end
end

local function ToggleSoundListMenu(dropdown)
    local menu = EnsureSoundListMenu(dropdown)
    if menu:IsShown() then
        menu:Hide()
        return
    end
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", dropdown, "BOTTOMLEFT", 0, -4)
    menu.search:SetText("")
    PopulateSoundListMenu(dropdown, "")
    menu.catcher:Show()
    menu:Show()
    menu.search:SetFocus()
end

local function PlaySelectedSound()
    local value = LightsaberCritDB and LightsaberCritDB.soundTest or "crit"
    if value == "crit" then
        if LSaber.PlayCrit then LSaber.PlayCrit() end
    elseif value == "proc" then
        if LSaber.PlayProc then LSaber.PlayProc() end
    elseif value == "swing1" then
        if LSaber.PlaySwing1 then
            LSaber.PlaySwing1()
        elseif LSaber.PlaySwing then
            LSaber.PlaySwing(false)
        end
    elseif value == "swing2" then
        if LSaber.PlaySwing2 then
            LSaber.PlaySwing2()
        elseif LSaber.PlaySwing then
            LSaber.PlaySwing(true)
        end
    end
end

local function UpdateSoundDropdown(dropdown)
    if not dropdown or not LightsaberCritDB then return end
    local value = LightsaberCritDB.soundTest or "crit"
    if UIDropDownMenu_SetSelectedValue then
        UIDropDownMenu_SetSelectedValue(dropdown, value)
    end
    UIDropDownMenu_SetText(dropdown, GetSoundTestLabel(value))
end

local function UpdateProfileControls(controls)
    if not controls or not LightsaberCritDB then return end
    local mode = (LSaber.GetProfileMode and LSaber.GetProfileMode()) or (LightsaberCritDB.profileMode or "global")
    if UIDropDownMenu_SetSelectedValue then
        UIDropDownMenu_SetSelectedValue(controls.profileModeDropdown, mode)
    end
    UIDropDownMenu_SetText(controls.profileModeDropdown, GetProfileModeLabel(mode))
    if controls.profileManualEdit then
        controls.profileManualEdit:SetText((LSaber.GetManualProfileKey and LSaber.GetManualProfileKey()) or (LightsaberCritDB.manualProfileKey or "global"))
    end
    if controls.profileActiveText then
        controls.profileActiveText:SetText("Active profile: "..((LSaber.GetActiveProfileKey and LSaber.GetActiveProfileKey()) or (LightsaberCritDB.activeProfile or "global")))
    end
    local showManual = (mode == "manual")
    if controls.profileManualLabel then
        controls.profileManualLabel:SetShown(showManual)
    end
    if controls.profileManualEdit then
        controls.profileManualEdit:SetShown(showManual)
    end
    if controls.profileManualButton then
        controls.profileManualButton:SetShown(showManual)
    end
end

UpdateSoundListDropdown = function(dropdown)
    if not dropdown or not LightsaberCritDB then return end
    local kind = LightsaberCritDB.soundTest or "crit"
    local override = GetSoundOverride(kind)
    local label = override and override ~= "" and override or "Default (LightsaberCrit)"
    if dropdown.SetText then
        dropdown:SetText(label)
    elseif UIDropDownMenu_SetText then
        UIDropDownMenu_SetText(dropdown, label)
    end
    dropdown.soundValue = override or ""
end

local function UpdateSoundChannelDropdown(dropdown)
    if not dropdown or not LightsaberCritDB then return end
    local value = LightsaberCritDB.soundChannel or "Master"
    if UIDropDownMenu_SetSelectedValue then
        UIDropDownMenu_SetSelectedValue(dropdown, value)
    end
    UIDropDownMenu_SetText(dropdown, GetSoundChannelLabel(value))
end

local function UpdateCombatSoundScopeDropdown(dropdown)
    if not dropdown or not LightsaberCritDB then return end
    local value = LightsaberCritDB.combatSoundScope or "player"
    if UIDropDownMenu_SetSelectedValue then
        UIDropDownMenu_SetSelectedValue(dropdown, value)
    end
    UIDropDownMenu_SetText(dropdown, GetCombatSoundScopeLabel(value))
end

local function AddSoundTestControls(parent, anchor)
    if type(LightsaberCritDB) ~= "table" then
        LightsaberCritDB = {}
    end
    if LightsaberCritDB.soundTest == nil then
        LightsaberCritDB.soundTest = "crit"
    end
    if LightsaberCritDB.soundOverrides == nil then
        LightsaberCritDB.soundOverrides = {}
    end

    local typeDropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    local soundListDropdown = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    local channelDropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    local scopeDropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")

    local typeLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    typeLabel:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 16, -4)
    typeLabel:SetText("Test event:")
    typeDropdown:SetPoint("TOPLEFT", typeLabel, "BOTTOMLEFT", -16, -2)
    UIDropDownMenu_SetWidth(typeDropdown, 120)

    local soundLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    soundLabel:SetPoint("TOPLEFT", typeDropdown, "BOTTOMLEFT", 16, -2)
    soundLabel:SetText("Sound file:")
    soundListDropdown:SetSize(180, 22)
    soundListDropdown:SetPoint("TOPLEFT", soundLabel, "BOTTOMLEFT", -16, -2)
    soundListDropdown:SetText("Default (LightsaberCrit)")
    soundListDropdown:SetScript("OnClick", function()
        ToggleSoundListMenu(soundListDropdown)
    end)
    soundListDropdown:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Choose sound", 1, 1, 1)
        GameTooltip:AddLine("Search, preview, or restore the default.", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    soundListDropdown:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    soundListDropdown:SetScript("OnHide", function()
        if soundListDropdown.menu then
            soundListDropdown.menu:Hide()
        end
    end)

    local channelLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    channelLabel:SetPoint("TOPLEFT", soundListDropdown, "BOTTOMLEFT", 16, -2)
    channelLabel:SetText("Audio channel:")
    channelDropdown:SetPoint("TOPLEFT", channelLabel, "BOTTOMLEFT", -16, -2)
    UIDropDownMenu_SetWidth(channelDropdown, 180)

    local scopeLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    scopeLabel:SetPoint("TOPLEFT", channelDropdown, "BOTTOMLEFT", 16, -2)
    scopeLabel:SetText("Combat sounds:")
    scopeDropdown:SetPoint("TOPLEFT", scopeLabel, "BOTTOMLEFT", -16, -2)
    UIDropDownMenu_SetWidth(scopeDropdown, 180)
    scopeDropdown.tooltipText = "Choose whether automatic combat sounds use your character, events received from nearby combat, or are disabled."

    UIDropDownMenu_Initialize(typeDropdown, function(_, level)
        for _, option in ipairs(SOUND_TEST_OPTIONS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.label
            info.value = option.value
            info.func = function()
                LightsaberCritDB.soundTest = option.value
                UpdateSoundDropdown(typeDropdown)
                UpdateSoundListDropdown(soundListDropdown)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    UIDropDownMenu_Initialize(channelDropdown, function(_, level)
        for _, option in ipairs(SOUND_CHANNEL_OPTIONS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.label
            info.value = option.value
            info.func = function()
                LightsaberCritDB.soundChannel = option.value
                UpdateSoundChannelDropdown(channelDropdown)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    UIDropDownMenu_Initialize(scopeDropdown, function(_, level)
        for _, option in ipairs(COMBAT_SOUND_SCOPE_OPTIONS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.label
            info.value = option.value
            info.func = function()
                LightsaberCritDB.combatSoundScope = option.value
                UpdateCombatSoundScopeDropdown(scopeDropdown)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    UpdateSoundDropdown(typeDropdown)
    UpdateSoundListDropdown(soundListDropdown)
    UpdateSoundChannelDropdown(channelDropdown)
    UpdateCombatSoundScopeDropdown(scopeDropdown)

    local playButton = CreateButton(parent, "Play", 90, 22)
    playButton:SetPoint("TOPLEFT", typeDropdown, "TOPRIGHT", -6, 0)
    playButton:SetScript("OnClick", PlaySelectedSound)

    return {
        dropdown = typeDropdown,
        soundListDropdown = soundListDropdown,
        soundLabel = soundLabel,
        typeLabel = typeLabel,
        channelDropdown = channelDropdown,
        channelLabel = channelLabel,
        scopeDropdown = scopeDropdown,
        scopeLabel = scopeLabel,
        playButton = playButton,
    }
end

local function AddProfileControls(parent, anchor)
    local profileControls = nil
    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    title:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 16, -8)
    title:SetText("Profiles:")

    local modeDropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    modeDropdown:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    UIDropDownMenu_SetWidth(modeDropdown, 160)
    UIDropDownMenu_Initialize(modeDropdown, function(_, level)
        for _, option in ipairs(PROFILE_MODE_OPTIONS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.label
            info.value = option.value
            info.func = function()
                if LSaber.SetProfileMode then
                    LSaber.SetProfileMode(option.value)
                else
                    LightsaberCritDB.profileMode = option.value
                end
                UpdateProfileControls(profileControls)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    local manualLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    manualLabel:SetPoint("TOPLEFT", modeDropdown, "BOTTOMLEFT", 0, -4)
    manualLabel:SetText("Manual profile:")

    local manualEdit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    manualEdit:SetAutoFocus(false)
    manualEdit:SetSize(120, 20)
    manualEdit:SetPoint("LEFT", manualLabel, "RIGHT", 6, 0)
    manualEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if LSaber.SetManualProfileKey then
            LSaber.SetManualProfileKey(self:GetText())
        else
            LightsaberCritDB.manualProfileKey = self:GetText()
        end
        UpdateProfileControls(profileControls)
    end)
    manualEdit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    local manualButton = CreateButton(parent, "Use", 60, 20)
    manualButton:SetPoint("LEFT", manualEdit, "RIGHT", 6, 0)
    manualButton:SetScript("OnClick", function()
        if LSaber.SetManualProfileKey then
            LSaber.SetManualProfileKey(manualEdit:GetText())
        else
            LightsaberCritDB.manualProfileKey = manualEdit:GetText()
        end
        UpdateProfileControls(profileControls)
    end)

    local activeText = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    activeText:SetPoint("TOPLEFT", manualLabel, "BOTTOMLEFT", 0, -4)
    activeText:SetText("Active profile: "..((LSaber.GetActiveProfileKey and LSaber.GetActiveProfileKey()) or (LightsaberCritDB.activeProfile or "global")))

    local spacer = CreateFrame("Frame", nil, parent)
    spacer:SetSize(1, 1)
    spacer:SetPoint("TOPLEFT", activeText, "BOTTOMLEFT", 0, -6)

    profileControls = {
        profileModeDropdown = modeDropdown,
        profileManualLabel = manualLabel,
        profileManualEdit = manualEdit,
        profileManualButton = manualButton,
        profileActiveText = activeText,
    }
    UpdateProfileControls(profileControls)
    return profileControls, spacer
end

local function RefreshOptionsControls()
    if not LightsaberCritDB then return end
    if optionsControls then
        optionsControls.swing:SetChecked(LightsaberCritDB.swingEnabled)
        optionsControls.combatOnly:SetChecked(LightsaberCritDB.combatOnly)
        optionsControls.autoMute:SetChecked(LightsaberCritDB.autoMute)
        optionsControls.learn:SetChecked(LightsaberCritDB.learn)
        optionsControls.minimap:SetChecked(not LightsaberCritDB.minimap.hide)
        optionsControls.soundVolume:SetValue(LightsaberCritDB.soundVolume or 1.0)
        UpdateSoundVolumeSliderText(optionsControls.soundVolume, optionsControls.soundVolume:GetValue())
        optionsControls.soundDelay:SetValue(tonumber(LightsaberCritDB.soundDelay) or 0)
        UpdateSoundDelaySliderText(optionsControls.soundDelay, optionsControls.soundDelay:GetValue())
        UpdateSoundDropdown(optionsControls.soundDropdown)
        UpdateSoundListDropdown(optionsControls.soundListDropdown)
        UpdateSoundChannelDropdown(optionsControls.channelDropdown)
        UpdateCombatSoundScopeDropdown(optionsControls.scopeDropdown)
        UpdateProfileControls(optionsControls.profileControls)
    end
    if configControls then
        configControls.swing:SetChecked(LightsaberCritDB.swingEnabled)
        configControls.combatOnly:SetChecked(LightsaberCritDB.combatOnly)
        configControls.autoMute:SetChecked(LightsaberCritDB.autoMute)
        configControls.learn:SetChecked(LightsaberCritDB.learn)
        configControls.minimap:SetChecked(not LightsaberCritDB.minimap.hide)
        configControls.soundVolume:SetValue(LightsaberCritDB.soundVolume or 1.0)
        UpdateSoundVolumeSliderText(configControls.soundVolume, configControls.soundVolume:GetValue())
        configControls.soundDelay:SetValue(tonumber(LightsaberCritDB.soundDelay) or 0)
        UpdateSoundDelaySliderText(configControls.soundDelay, configControls.soundDelay:GetValue())
        UpdateSoundDropdown(configControls.soundDropdown)
        UpdateSoundListDropdown(configControls.soundListDropdown)
        UpdateSoundChannelDropdown(configControls.channelDropdown)
        UpdateCombatSoundScopeDropdown(configControls.scopeDropdown)
        UpdateProfileControls(configControls.profileControls)
    end
end

local function BuildOptionsControls(parent, anchor)
    local swingCheck = CreateCheckbox(parent, "Play swings", "Swing sounds on non-crit hits.")
    swingCheck:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
    swingCheck:SetScript("OnClick", function(self)
        LightsaberCritDB.swingEnabled = self:GetChecked() and true or false
        RefreshOptionsControls()
    end)

    local combatOnlyCheck = CreateCheckbox(parent, "Combat only", "Play sounds only while in combat.")
    combatOnlyCheck:SetPoint("TOPLEFT", swingCheck, "BOTTOMLEFT", 0, -8)
    combatOnlyCheck:SetScript("OnClick", function(self)
        LightsaberCritDB.combatOnly = self:GetChecked() and true or false
        RefreshOptionsControls()
    end)

    local autoMuteCheck = CreateCheckbox(parent, "Auto-mute melee SFX", "Temporarily mute default melee SFX around your swings.")
    autoMuteCheck:SetPoint("TOPLEFT", combatOnlyCheck, "BOTTOMLEFT", 0, -8)
    autoMuteCheck:SetScript("OnClick", function(self)
        LightsaberCritDB.autoMute = self:GetChecked() and true or false
        RefreshOptionsControls()
    end)

    local learnCheck = CreateCheckbox(parent, "Learn mode (chat message)", "Show a message when auto-mute triggers.")
    learnCheck:SetPoint("TOPLEFT", autoMuteCheck, "BOTTOMLEFT", 0, -8)
    learnCheck:SetScript("OnClick", function(self)
        LightsaberCritDB.learn = self:GetChecked() and true or false
        RefreshOptionsControls()
    end)

    local minimapCheck = CreateCheckbox(parent, "Show minimap icon", "Toggle the minimap button.")
    minimapCheck:SetPoint("TOPLEFT", learnCheck, "BOTTOMLEFT", 0, -12)
    minimapCheck:SetScript("OnClick", function(self)
        local show = self:GetChecked() and true or false
        LightsaberCritDB.minimap.hide = not show
        SetMinimapButtonVisible(show)
        RefreshMinimapIcon()
        RefreshOptionsControls()
    end)

    local volumeSlider = CreateSlider(parent, "Sound volume:", 0.10, 1.00, 0.05)
    volumeSlider:SetPoint("TOPLEFT", minimapCheck, "BOTTOMLEFT", 0, -16)
    volumeSlider:SetScript("OnValueChanged", function(self, value)
        local step = 0.05
        local rounded = math.floor((value / step) + 0.5) * step
        LightsaberCritDB.soundVolume = rounded
        UpdateSoundVolumeSliderText(self, rounded)
    end)

    local delaySlider = CreateSlider(parent, "Sound delay:", 0.00, 1.00, 0.05)
    delaySlider:SetPoint("TOPLEFT", volumeSlider, "BOTTOMLEFT", 0, -24)
    delaySlider:SetScript("OnValueChanged", function(self, value)
        local step = 0.05
        local rounded = math.floor((value / step) + 0.5) * step
        LightsaberCritDB.soundDelay = rounded
        UpdateSoundDelaySliderText(self, rounded)
    end)
    UpdateSoundDelaySliderText(delaySlider, LightsaberCritDB.soundDelay or 0)

    local soundControls = AddSoundTestControls(parent, delaySlider)
    local profileControls, profileAnchor = AddProfileControls(parent, soundControls.scopeDropdown or soundControls.channelDropdown or soundControls.soundListDropdown or soundControls.playButton)

    return {
        swing = swingCheck,
        combatOnly = combatOnlyCheck,
        autoMute = autoMuteCheck,
        learn = learnCheck,
        minimap = minimapCheck,
        soundVolume = volumeSlider,
        soundDelay = delaySlider,
        soundDropdown = soundControls.dropdown,
        soundListDropdown = soundControls.soundListDropdown,
        channelDropdown = soundControls.channelDropdown,
        scopeDropdown = soundControls.scopeDropdown,
        profileControls = profileControls,
    }, profileAnchor or soundControls.playButton or minimapCheck
end

local function RegisterOptionsPanel(panel)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, LSaber.AddonName)
        Settings.RegisterAddOnCategory(category)
        panel.category = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

local function EnsureOptionsPanel()
    if optionsPanel then return optionsPanel end
    optionsPanel = CreateFrame("Frame", "LightsaberCritOptionsPanel")
    optionsPanel.name = LSaber.AddonName

    local title = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("LightsaberCrit")

    local subtitle = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    subtitle:SetText("Sound and minimap settings.")

    local controls, bottomAnchor = BuildOptionsControls(optionsPanel, subtitle)
    optionsControls = controls

    local hint = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", bottomAnchor, "BOTTOMLEFT", 0, -6)
    hint:SetText("Drag the icon to move it.")

    optionsPanel:SetScript("OnShow", RefreshOptionsControls)
    RegisterOptionsPanel(optionsPanel)
    return optionsPanel
end

local function EnsureConfigFrame()
    if configFrame then return configFrame end

    configFrame = CreateFrame("Frame", "LightsaberCritConfigFrame", UIParent, "BasicFrameTemplateWithInset")
    configFrame:SetSize(320, 600)
    configFrame:SetPoint("CENTER")
    configFrame:SetMovable(true)
    configFrame:EnableMouse(true)
    configFrame:RegisterForDrag("LeftButton")
    configFrame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    configFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)

    if configFrame.TitleText then
        configFrame.TitleText:SetText("LightsaberCrit")
    else
        local title = configFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        title:SetPoint("TOPLEFT", configFrame, "TOPLEFT", 16, -8)
        title:SetText("LightsaberCrit")
    end

    local close = configFrame.CloseButton
    if not close then
        close = CreateFrame("Button", nil, configFrame, "UIPanelCloseButton")
        configFrame.CloseButton = close
    end
    close:ClearAllPoints()
    local inset = -4
    close:SetPoint("TOPRIGHT", configFrame, "TOPRIGHT", -inset, -inset)

    local subtitle = configFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", configFrame, "TOPLEFT", 16, -32)
    subtitle:SetText("Sound and minimap settings.")

    local controls, bottomAnchor = BuildOptionsControls(configFrame, subtitle)
    configControls = controls

    local hint = configFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", bottomAnchor, "BOTTOMLEFT", 0, -6)
    hint:SetText("Drag the icon to move it.")

    configFrame:SetScript("OnShow", RefreshOptionsControls)
    configFrame:Hide()

    if UISpecialFrames then
        UISpecialFrames[#UISpecialFrames + 1] = "LightsaberCritConfigFrame"
    end

    return configFrame
end

local function OpenConfig()
    local frame = EnsureConfigFrame()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
        frame:Raise()
    end
end

LSaber.CreateMinimapButton = CreateMinimapButton
LSaber.SetMinimapButtonVisible = SetMinimapButtonVisible
LSaber.ForceShowMinimapButton = ForceShowMinimapButton
LSaber.RefreshMinimapIcon = RefreshMinimapIcon
LSaber.RefreshOptionsControls = RefreshOptionsControls
LSaber.EnsureOptionsPanel = EnsureOptionsPanel
LSaber.OpenConfig = OpenConfig
