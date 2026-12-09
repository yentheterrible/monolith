local Components = require(script.Parent.Parent.Components)
local Icons = require(script.Parent.Parent.Icons)
local Geometry = require(script.Parent.Geometry)
local Navigation = require(script.Parent.Navigation)
local Layout = require(script.Parent.Layout)
local Material = require(script.Parent.Material)
local Controls = require(script.Parent.Controls)
local Notifications = require(script.Parent.Notifications)
local Palette = require(script.Parent.Palette)
local Mobile = require(script.Parent.Mobile)
local Branding = require(script.Parent.Branding)
local Theme = require(script.Parent.Theme)
local Tooltip = require(script.Parent.Tooltip)
local ContextMenu = require(script.Parent.ContextMenu)
local Keybinds = require(script.Parent.Keybinds)
local Localization = require(script.Parent.Localization)
local Dialog = require(script.Parent.Dialog)
local Profiles = require(script.Parent.Profiles)
local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local drawSymbol = require(script.Parent.Symbols)
local GuiService = game:GetService("GuiService")
local C = UI.Color
local WIDTH, HEIGHT, RAIL = 826, 510, 231
local CONTENT_X = RAIL + 25
local focusGroups = setmetatable({}, { __mode = "k" })

local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab
local Section = {}
Section.__index = Section
for name, constructor in pairs(Controls) do
    Section[name] = constructor
end

function Window.new(parent, options)
    options = options or {}
    local colors = options.Theme
    if options.ThemePreset then
        colors = assert(Theme.Resolve(options.ThemePreset, colors))
    end
    local theme = Theme.new(colors, C.Accent)
    local localization = Localization.new(options.Localization)
    local material = Material.new(options.Material, theme.Colors)
    local mobileSettings = Mobile.Validate(options.MobileLauncher)
    local closeBehavior = options.CloseBehavior or (if options.OnClose then "Callback" else "Destroy")
    assert(
        closeBehavior == "Destroy" or closeBehavior == "Hide" or closeBehavior == "Callback",
        "Invalid CloseBehavior"
    )
    assert(options.OnClose == nil or type(options.OnClose) == "function", "OnClose must be a function")
    assert(closeBehavior ~= "Callback" or options.OnClose, "Callback close behavior requires OnClose")
    local initialGeometry = Geometry.resolve(options)
    local actionsOptions = options.TitlebarActions or {}
    assert(type(actionsOptions) == "table" and #actionsOptions <= 3, "TitlebarActions supports up to three actions")
    for _, action in ipairs(actionsOptions) do
        assert(
            type(action) == "table" and type(action.Title) == "string" and type(action.Callback) == "function",
            "Titlebar actions require Title and Callback"
        )
    end
    local values = {}
    local profiles = Profiles.new(values, options.Storage, options.ProfileNamespace, options.ProfileSettings)
    local scope = Scope.new()
    local group = focusGroups[parent] or {}
    focusGroups[parent] = group
    local owner = parent
    if parent:IsA("PlayerGui") then
        owner = UI.New("ScreenGui", parent, {
            Name = options.Title or "Monolith",
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = options.DisplayOrder or 20,
        })
        scope:Give(function()
            owner:Destroy()
        end)
    end
    local surface = UI.Frame(owner, 0, 0, 0, 0)
    surface.Size = UDim2.fromScale(1, 1)
    scope:Give(function()
        surface:Destroy()
    end)
    local root = UI.Frame(surface, 0, 0, WIDTH, HEIGHT, C.Window, 22)
    root.Name = "MonolithWindow"
    root.Position = UDim2.fromScale(0.5, 0.5)
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    Material.apply(root, "Window", material)
    local scale = UI.New("UIScale", root, {})
    local overlay = UI.Frame(surface, 0, 0, 0, 0)
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.ZIndex = 10
    local rail = UI.Frame(root, 8, 8, RAIL, HEIGHT - 16, Color3.new(1, 1, 1), 16)
    rail.Size = UDim2.new(0, RAIL, 1, -16)
    Material.apply(rail, "Sidebar", material)
    local railTransparency = rail.BackgroundTransparency
    local window = setmetatable({
        Scope = scope,
        Root = root,
        Overlay = overlay,
        FocusGroup = group,
        FocusLayer = if owner == parent then surface else owner,
        FocusBase = options.DisplayOrder or 20,
        Material = material,
        Theme = theme,
        Localization = localization,
        ReducedMotion = options.ReducedMotion == true,
        MotionBindings = {},
        CloseBehavior = closeBehavior,
        OnClose = options.OnClose,
        Icons = options.Icons or Icons.new(),
        Values = values,
        Profiles = profiles,
        RecentColors = {},
        Tabs = {},
        Sections = {},
        History = {},
        Cursor = 0,
        ContentX = CONTENT_X,
    }, Window)
    local geometry
    window.Rail = rail
    table.insert(group, 1, window)
    scope:Give(function()
        local index = table.find(group, window)
        if index then
            table.remove(group, index)
        end
        if #group == 0 then
            focusGroups[parent] = nil
        end
    end)
    scope:Connect(root.InputBegan, function(input)
        if
            input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            window:Focus()
        end
    end)

    local restore = UI.Button(
        scope,
        surface,
        options.RestoreText or ("Show " .. (options.Title or "Monolith")),
        function()
            window:RestoreWindow()
        end,
        options.RestoreWidth or 145
    )
    restore.Name = "RestoreWindow"
    restore.Position = options.RestorePosition or UDim2.fromOffset(12, 12)
    restore.Visible = false
    window.Restore = restore
    local function chrome(host, symbol, x, y, action)
        local button = UI.Button(scope, host, "", action, 30, 30)
        button.Name = symbol
        button.Position = UDim2.fromOffset(x, y)
        drawSymbol(button, symbol, C.Muted)
        return button
    end
    local trafficControls = {}
    local function traffic(symbol, x, color, action)
        local button = UI.Button(scope, rail, "", action, 21, 24)
        button.Name = symbol
        button.Position = UDim2.fromOffset(x, 11)
        button.BackgroundTransparency = 1
        local dot = UI.Frame(button, 4, 5, 14, 14, color, 7)
        local glyph = drawSymbol(dot, symbol, C.Window)
        UI.New("UIScale", glyph, { Scale = 0.58 })
        glyph.Visible = false
        table.insert(trafficControls, { Symbol = symbol, X = x, Button = button, Dot = dot, Glyph = glyph })
        scope:Connect(button.MouseEnter, function()
            if button.Interactable then
                dot.BackgroundColor3 = color:Lerp(C.Text, 0.22)
                glyph.Visible = true
            end
        end)
        scope:Connect(button.MouseLeave, function()
            dot.BackgroundColor3 = color
            glyph.Visible = window.Compact == true
        end)
    end
    if options.TrafficLights ~= false then
        traffic("Close", 11, Color3.fromHex("F66A64"), function()
            window:RequestClose()
        end)
        traffic("Minimize", 32, Color3.fromHex("EFC061"), function()
            window:Minimize()
        end)
        traffic("Maximize", 53, Color3.fromHex("65C981"), function()
            window:SetMaximized(not geometry.Maximized)
        end)
    end

    local mark = UI.Frame(rail, 13, 62, 38, 38, Color3.fromHex("27323F"), 9)
    mark.Name = "MonolithMark"
    local stone = UI.Frame(mark, 11, 6, 16, 26, Color3.new(1, 1, 1), 2)
    UI.Gradient(
        stone,
        ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHex("E0E9F4")),
            ColorSequenceKeypoint.new(0.62, Color3.fromHex("AABFD5")),
            ColorSequenceKeypoint.new(0.64, Color3.fromHex("738DA8")),
            ColorSequenceKeypoint.new(1, Color3.fromHex("526B85")),
        }),
        0
    )
    window.Brand = { Parent = mark, Size = 28, Stone = stone }
    local logoOk, logoReason = window:SetLogo(options.Logo, options.LogoColor)
    if not logoOk then
        warn("[Monolith] Logo: " .. tostring(logoReason))
    end
    local identity = UI.Label(rail, options.Title or "Monolith", 61, 60, RAIL - 73, 26, 20)
    identity.FontFace = UI.Medium
    identity.TextTruncate = Enum.TextTruncate.AtEnd
    local subtitle = UI.Label(rail, options.Subtitle or "Local interface", 61, 86, RAIL - 73, 16, 14, C.Muted)
    subtitle.TextTruncate = Enum.TextTruncate.AtEnd
    window.Nav = UI.New("ScrollingFrame", rail, {
        Position = UDim2.fromOffset(9, 122),
        Size = UDim2.new(1, -18, 1, -135),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarImageTransparency = 0.65,
    })
    UI.New("UIListLayout", window.Nav, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
    window.Navigation = Navigation.new(window)
    if options.SidebarSearch then
        local search = UI.Entry(rail, "", 9, 114, RAIL - 18, 28)
        search.Name = "SidebarSearch"
        search.PlaceholderText = "Search settings"
        scope:Connect(search:GetPropertyChangedSignal("Text"), function()
            window:SetSidebarSearch(search.Text)
        end)
        window.Nav.Position = UDim2.fromOffset(9, 148)
        window.Nav.Size = UDim2.new(1, -18, 1, -161)
    end
    local history = UI.Frame(root, WIDTH - 82, 15, 62, 28, C.Surface, 14)
    history.Position = UDim2.new(1, -82, 0, 15)
    local historyDivider = UI.Frame(history, 30, 7, 1, 14, C.Edge)
    historyDivider.BackgroundTransparency = 0.68
    window.Back = chrome(history, "Back", 0, -1, function()
        window:MoveHistory(-1)
    end)
    window.Forward = chrome(history, "Forward", 32, -1, function()
        window:MoveHistory(1)
    end)
    for _, button in ipairs({ window.Back, window.Forward }) do
        button.BackgroundTransparency = 1
        UI.Round(button, 14)
        scope:Connect(button.MouseEnter, function()
            button.BackgroundTransparency = if button.Interactable then 0.38 else 1
        end)
        scope:Connect(button.MouseLeave, function()
            button.BackgroundTransparency = 1
        end)
    end
    window.Title = UI.Label(root, "", CONTENT_X + 14, 10, WIDTH - CONTENT_X - 115, 39, 24)
    window.Title.Size = UDim2.new(1, -CONTENT_X - 115, 0, 39)
    window.Title.FontFace = UI.Medium
    window.Title.TextTruncate = Enum.TextTruncate.AtEnd
    local rule = UI.Frame(root, CONTENT_X, 57, WIDTH - CONTENT_X - 19, 1, C.Rule)
    rule.Size = UDim2.new(1, -CONTENT_X - 19, 0, 1)
    rule.BackgroundTransparency = 0.62
    local drag = UI.Frame(root, CONTENT_X, 0, 0, 56)
    drag.Name = "WindowDragArea"
    drag.Size = UDim2.new(1, -CONTENT_X - 90, 0, 56)
    local actionsWidth = #actionsOptions * 34
    local titlebarActions
    if actionsWidth > 0 then
        local actions = UI.Frame(root, 0, 13, actionsWidth, 32)
        titlebarActions = actions
        actions.Position = UDim2.new(1, -92 - actionsWidth, 0, 13)
        for index, action in ipairs(actionsOptions) do
            local button = UI.Button(scope, actions, action.Icon and "" or action.Title, function()
                local ok, reason = pcall(action.Callback, window)
                if not ok then
                    warn("[Monolith] Titlebar action: " .. tostring(reason))
                end
            end, 30, 30)
            button.Name = action.Title
            button.Position = UDim2.fromOffset((index - 1) * 34, 0)
            if action.Icon then
                window.Icons:CreateInterface(button, action.Icon, C.Text)
            end
        end
    end
    local drawerScrim = UI.New("TextButton", root, {
        Name = "NavigationScrim",
        Text = "",
        Position = UDim2.fromOffset(8, 54),
        Size = UDim2.new(1, -16, 1, -62),
        BackgroundColor3 = Color3.new(),
        BackgroundTransparency = 0.45,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Selectable = false,
        Visible = false,
        ZIndex = 3,
    })
    UI.Round(drawerScrim, 14)
    window.DrawerScrim = drawerScrim
    scope:Connect(drawerScrim.Activated, function()
        window:_setDrawer(false)
    end)
    local navToggle = UI.Button(scope, root, "", function()
        window:_setDrawer(not window.DrawerOpen)
    end, 44, 44)
    navToggle.Name = "ToggleNavigation"
    navToggle.Position = UDim2.fromOffset(9, 6)
    drawSymbol(navToggle, "Menu", C.Text)
    navToggle.Visible = false
    navToggle.ZIndex = 4
    window.NavToggle = navToggle
    local function layout(compact)
        window.Compact = compact
        for index, entry in ipairs(trafficControls) do
            entry.Button.Size = if compact then UDim2.fromOffset(42, 42) else UDim2.fromOffset(21, 24)
            entry.Button.Position = if compact
                then UDim2.fromOffset(8 + (index - 1) * 46, 8)
                else UDim2.fromOffset(entry.X, 11)
            entry.Dot.Position = if compact then UDim2.fromOffset(14, 14) else UDim2.fromOffset(4, 5)
            local enabled = not compact or entry.Symbol ~= "Maximize"
            entry.Button.Interactable = enabled
            entry.Button.Selectable = enabled
            entry.Dot.BackgroundTransparency = if enabled then 0 else 0.48
            entry.Glyph.Visible = compact
        end
        local content = if compact then 12 else CONTENT_X
        window.ContentX = content
        local titleX = if compact then 62 else content + 14
        window.Title.Position = UDim2.fromOffset(titleX, 10)
        window.Title.Size = UDim2.new(1, -titleX - (if compact then 113 else 101) - actionsWidth, 0, 39)
        history.Size = if compact then UDim2.fromOffset(88, 44) else UDim2.fromOffset(62, 28)
        history.Position = if compact then UDim2.new(1, -100, 0, 6) else UDim2.new(1, -82, 0, 15)
        historyDivider.Position = if compact then UDim2.fromOffset(43, 12) else UDim2.fromOffset(30, 7)
        window.Back.Size = if compact then UDim2.fromOffset(44, 44) else UDim2.fromOffset(30, 30)
        window.Forward.Size = window.Back.Size
        window.Back.Position = UDim2.fromOffset(0, if compact then 0 else -1)
        window.Forward.Position = UDim2.fromOffset(if compact then 44 else 32, if compact then 0 else -1)
        if titlebarActions then
            titlebarActions.Position = UDim2.new(1, -(if compact then 108 else 92) - actionsWidth, 0, 13)
        end
        drag.Position = UDim2.fromOffset(if compact then 52 else content, 0)
        drag.Size = UDim2.new(1, -(if compact then 52 else content) - 90 - actionsWidth, 0, 56)
        rule.Position = UDim2.fromOffset(content, 57)
        rule.Size = UDim2.new(1, -content - 19, 0, 1)
        navToggle.Visible = compact
        window:_setDrawer(window.DrawerOpen == true and compact)
        rail.ZIndex = if compact then 4 else 1
        rail.BackgroundTransparency = if compact then math.min(0.06, railTransparency) else railTransparency
        rail.Position = UDim2.fromOffset(8, if compact then 54 else 8)
        rail.Size = UDim2.new(0, RAIL, 1, if compact then -62 else -16)
        for _, tab in ipairs(window.Tabs) do
            tab.Page.Position = UDim2.fromOffset(content, 67)
            tab.Page.Size = UDim2.new(1, -content - 13, 1, -78)
        end
    end
    geometry = Geometry.new(scope, root, surface, scale, initialGeometry, layout)
    window.Geometry = geometry
    UI.PointerGesture(scope, drag, function()
        window:Focus()
        if geometry.Maximized or geometry.Compact or not geometry.Center then
            return nil
        end
        local from = geometry.Center
        local latest = Vector2.zero
        return function(delta)
            latest = delta
            geometry:Move(from, delta, false)
        end, function()
            if latest.Magnitude > 0 then
                geometry:Move(from, latest, true)
                geometry:Commit()
            end
        end
    end)
    local resize = UI.Frame(root, 0, 0, 17, 17)
    resize.Name = "WindowResizeGrip"
    resize.Position = UDim2.new(1, -17, 1, -17)
    local grip = drawSymbol(resize, "Resize", C.Muted)
    grip.Visible = false
    scope:Connect(resize.MouseEnter, function()
        grip.Visible = not geometry.Maximized and not geometry.Compact
    end)
    scope:Connect(resize.MouseLeave, function()
        grip.Visible = false
    end)
    UI.PointerGesture(scope, resize, function()
        window:Focus()
        if geometry.Maximized or geometry.Compact or not geometry.Center or scale.Scale < 1 then
            return nil
        end
        local from, center = geometry.Size, geometry.Center
        local changed = false
        return function(delta)
            geometry:Resize(from, center, delta)
            changed = true
        end, function()
            if changed then
                geometry:Commit()
            end
        end
    end)
    if #group > 1 then
        window:Focus()
    end
    window.Notifications = Notifications.new(window)
    window.Keybinds = Keybinds.new(window)
    window.CommandPalette = Palette.new(window)
    window.MobileLauncher = Mobile.new(window, surface, mobileSettings)
    window.MobileLauncher:Refresh()
    local launcherButton = window.MobileLauncher.Button
    for _, property in ipairs({ "AbsolutePosition", "AbsoluteSize", "Visible" }) do
        scope:Connect(launcherButton:GetPropertyChangedSignal(property), function()
            window.Notifications:_layout()
        end)
    end
    return window
end

function Window:BindMotion(scope, paint)
    local token = {}
    self.MotionBindings[token] = paint
    scope:Give(function()
        self.MotionBindings[token] = nil
    end)
end

function Window:SetReducedMotion(enabled)
    if self.Scope.closed or self.Destroying or type(enabled) ~= "boolean" then
        return false
    end
    self.ReducedMotion = enabled
    for token, paint in pairs(table.clone(self.MotionBindings)) do
        if self.MotionBindings[token] == paint then
            local ok, reason = pcall(paint)
            if not ok then
                warn("[Monolith] Motion update: " .. tostring(reason))
            end
        end
    end
    return true
end

function Window:Translate(key, fallback, parameters)
    return self.Localization:Translate(key, fallback, parameters)
end

function Window:SetLanguage(language)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    return self.Localization:SetLanguage(language)
end

function Window:GetTheme()
    local colors = Material.defaultColors()
    for role, color in pairs(self.Theme:Get()) do
        colors[role] = color
    end
    return colors
end

function Window:SetTheme(colors, reset)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local ok, changed = self.Theme:Update(colors, reset == true)
    if not ok then
        return false, changed
    end
    Material.refresh(self.Material, changed)
    if self.Compact and changed.Sidebar then
        self.Rail.BackgroundTransparency = math.min(0.06, self.Rail.BackgroundTransparency)
    end
    self.Theme:Refresh(changed)
    return true
end

function Window:GetThemePresets()
    return Theme.Presets(self.Theme.Custom)
end

function Window:RegisterTheme(name, colors)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    return self.Theme:Register(name, colors)
end

function Window:ExportTheme()
    return Theme.Export(self:GetTheme())
end

function Window:ImportTheme(json)
    local colors, reason = Theme.Import(json)
    if not colors then
        return false, reason
    end
    return self:SetTheme(colors, true)
end

function Window:UseTheme(name, overrides)
    local colors, reason = Theme.Resolve(name, overrides, self.Theme.Custom)
    if not colors then
        return false, reason
    end
    return self:SetTheme(colors, true)
end

function Window:ResetTheme()
    return self:SetTheme({}, true)
end

function Window:SetLogo(identifier, color)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local ok, reason = Branding.Set(self, self.Brand, identifier, color)
    if not ok then
        return false, reason
    end
    self.LogoIdentifier = identifier
    self.LogoColor = color
    if self.MobileLauncher then
        self.MobileLauncher:RefreshLogo()
    end
    return true
end

function Window:SetMobileLauncherMode(mode)
    return self.MobileLauncher:SetMode(mode)
end

function Window:RequestClose()
    if self.Scope.closed or self.Destroying or self.Closing then
        return false
    end
    self.Closing = true
    local accepted = true
    if self.OnClose then
        local ok, result = pcall(self.OnClose, self)
        if not ok then
            warn("[Monolith] Close action: " .. tostring(result))
        end
        accepted = ok and result ~= false
    end
    self.Closing = false
    if not accepted then
        return false
    end
    if not self.Scope.closed and not self.Destroying then
        if self.CloseBehavior == "Destroy" then
            self:Destroy()
        elseif self.CloseBehavior == "Hide" then
            return self:Minimize()
        end
    end
    return true
end

function Window:Minimize()
    return self:SetVisible(false)
end

function Window:RestoreWindow()
    return self:SetVisible(true)
end

function Window:Dialog(options)
    if self.Tooltip then
        self.Tooltip()
    end
    return Dialog.Open(self, options)
end

function Window:AttachTooltip(anchor, options)
    return Tooltip.Attach(self, anchor, options)
end

function Window:OpenContextMenu(anchor, options)
    return ContextMenu.Open(self, anchor, options)
end

function Window:Notify(options)
    return self.Notifications:Push(options)
end

function Window:Focus()
    if self.Scope.closed or self.Destroying then
        return false
    end
    local group = self.FocusGroup
    local index = table.find(group, self)
    if index ~= #group and index then
        local previous = group[#group]
        if previous.Modal then
            return false
        end
        table.remove(group, index)
        table.insert(group, self)
        if previous.Tooltip then
            previous.Tooltip()
        end
        previous:_closePopup()
        if previous.Keybinds then
            previous.Keybinds:Cancel()
        end
    end
    if self.Scope.closed or self.Destroying then
        return false
    end
    if #group > 1 then
        local base = 20
        for _, window in ipairs(group) do
            base = math.max(base, window.FocusBase)
        end
        for position, window in ipairs(group) do
            if window.FocusLayer:IsA("ScreenGui") then
                window.FocusLayer.DisplayOrder = base + position
            else
                window.FocusLayer.ZIndex = base + position
            end
        end
    end
    return true
end

function Window:IsFocused()
    local group = self.FocusGroup
    for index = #group, 1, -1 do
        local window = group[index]
        if not window.Scope.closed and window.Root.Visible then
            return window == self
        end
    end
    return false
end

function Window:AcquireModal(close)
    if type(close) ~= "function" or not self:Focus() or self.Modal or not self.Root.Visible then
        return nil, "A modal is already active or the window is unavailable"
    end
    self:_closePopup()
    if self.Scope.closed or self.Destroying then
        return nil, "Window is destroyed"
    end
    self.Modal = close
    if self.Keybinds then
        self.Keybinds:Cancel()
    end
    if self.Scope.closed or self.Destroying or self.Modal ~= close then
        return nil, "Window is unavailable"
    end
    return function()
        if self.Modal == close then
            self.Modal = nil
        end
    end
end

function Window:_closeModal()
    local close = self.Modal
    self.Modal = nil
    if close then
        local ok, reason = pcall(close)
        if not ok then
            warn("[Monolith] Modal cleanup: " .. tostring(reason))
        end
    end
end

function Window:GetGeometry()
    return self.Geometry:Get()
end

function Window:SetGeometry(data)
    if self.Scope.closed then
        return false, "Window is destroyed"
    end
    return self.Geometry:Set(data)
end

function Window:SetMaximized(maximized)
    if self.Scope.closed or self.Destroying or type(maximized) ~= "boolean" then
        return false, "Expected a boolean on a live window"
    end
    local data = self:GetGeometry()
    data.Maximized = maximized
    return self:SetGeometry(data)
end

function Window:TrackPopup(close)
    if not self:Focus() or self.Modal then
        close()
        return false
    end
    if self.Tooltip then
        self.Tooltip()
    end
    local previous = self.Popup
    self.Popup = close
    if previous and previous ~= close then
        previous()
    end
    return self.Popup == close
end

function Window:UntrackPopup(close)
    if self.Popup == close then
        self.Popup = nil
    end
end

function Window:_closePopup()
    local close = self.Popup
    self.Popup = nil
    if close then
        close()
    end
end

function Window:SetVisible(visible)
    if self.Scope.closed or self.Destroying or type(visible) ~= "boolean" then
        return false
    end
    if visible then
        if not self:Focus() or self.Scope.closed then
            return false
        end
    else
        if self.Keybinds then
            self.Keybinds:Cancel()
        end
        self:_setDrawer(false)
        self:_closeModal()
        self:_closePopup()
        if self.Scope.closed or self.Destroying then
            return false
        end
    end
    self.Root.Visible = visible
    self.Overlay.Visible = visible
    if self.MobileLauncher then
        self.MobileLauncher:Refresh()
    else
        self.Restore.Visible = not visible
    end
    return true
end

function Window.PageVisible(section, allowUnfocused)
    if
        not section.Tab.Page.Visible
        or section.Window.Modal
        or not section.Window.Root.Visible
        or (not allowUnfocused and not section.Window:IsFocused())
    then
        return false
    end
    while section do
        if not section.Root.Visible or section.Collapsed then
            return false
        end
        section = section.ParentSection
    end
    return true
end

function Window:SelectTab(tab)
    assert(tab and tab.Window == self, "Tab belongs to a different window")
    if self.Scope.closed or self.Active == tab or not self.Navigation:Available(tab) or self.Modal then
        return false
    end
    for i = #self.History, self.Cursor + 1, -1 do
        self.History[i] = nil
    end
    table.insert(self.History, tab)
    self.Cursor = #self.History
    self:_show(tab)
    return self.Active == tab
end

function Window:MoveHistory(step)
    local nextCursor = self:_historyIndex(step)
    if nextCursor and not self.Modal then
        self.Cursor = nextCursor
        self:_show(self.History[nextCursor])
    end
end

function Window:_historyIndex(step)
    if type(step) ~= "number" or step == 0 or step % 1 ~= 0 then
        return nil
    end
    local index = self.Cursor + step
    local direction = if step < 0 then -1 else 1
    while self.History[index] do
        if self.History[index] ~= self.Active and self.Navigation:Available(self.History[index]) then
            return index
        end
        index += direction
    end
    return nil
end

function Window:_setDrawer(open)
    self.DrawerOpen = self.Compact == true and open
    self.Rail.Visible = not self.Compact or self.DrawerOpen
    self.DrawerScrim.Visible = self.DrawerOpen
end

function Window:_show(tab)
    if self.Keybinds then
        self.Keybinds:Cancel()
    end
    self:_closePopup()
    if self.Scope.closed then
        return
    end
    self.Active = tab
    for _, entry in ipairs(self.Tabs) do
        entry.Page.Visible = entry == tab
        entry.Paint()
    end
    self.Title.Text = if tab then tab.Title else ""
    if self.Compact and tab then
        self:_setDrawer(false)
    end
    for button, enabled in pairs({
        [self.Back] = self:_historyIndex(-1) ~= nil,
        [self.Forward] = self:_historyIndex(1) ~= nil,
    }) do
        button.Interactable = enabled
        for _, stroke in ipairs(button.Symbol:GetChildren()) do
            stroke.BackgroundTransparency = if enabled then 0 else 0.5
        end
    end
    if tab and GuiService.SelectedObject == tab.Button then
        for _, item in ipairs(tab.Page:GetDescendants()) do
            if item:IsA("GuiButton") and item.Selectable and item.Interactable and item.Visible then
                GuiService.SelectedObject = item
                break
            end
        end
    end
end

function Window:CreateTab(options)
    return self:_createTab(options, nil)
end

function Window:CreateCategory(options)
    assert(not self.Scope.closed, "Window is destroyed")
    return self.Navigation:CreateCategory(nil, options)
end

function Window:SetSidebarSearch(query)
    assert(type(query) == "string", "Search query must be a string")
    self.Navigation.Query = query:lower():match("^%s*(.-)%s*$")
    self.Navigation:Refresh()
end

function Window:_createTab(options, parent)
    self.Navigation:Validate(parent, options)
    local tab = setmetatable({ Window = self, Title = options.Title, order = 0, Scope = Scope.new() }, Tab)
    local button = UI.Button(tab.Scope, self.Nav, "", function()
        if not self:SelectTab(tab) and self.Compact and self.Active == tab then
            self:_setDrawer(false)
        end
    end, RAIL - 18, 43)
    button.Name = options.Title
    button.Size = UDim2.new(1, 0, 0, 43)
    local label = UI.Label(button, options.Title, if options.Icon then 45 else 13, 1, RAIL - 66, 42, 18)
    label.TextTruncate = Enum.TextTruncate.AtEnd
    local tile
    if options.Icon then
        tile = UI.Frame(button, 10, 9, 25, 25, Color3.fromHex("313C4A"), 6)
        if not self.Icons:CreateInterface(tile, options.Icon, Color3.fromHex("C9DFF6")) then
            tile:Destroy()
            tile = nil
            label.Position = UDim2.fromOffset(13, 1)
        end
    end
    tab.UpdateIndent = function(indent)
        label.Position = UDim2.fromOffset(indent + (if tile then 45 else 13), 1)
        label.Size = UDim2.new(1, -48 - indent, 0, 42)
        if tile then
            tile.Position = UDim2.fromOffset(indent + 10, 9)
        end
    end
    local hovered = false
    local function paint()
        local selected = self.Active == tab
        button.BackgroundColor3 = if selected then C.Hover else C.Control
        button.BackgroundTransparency = if selected then (if hovered then 0.12 else 0.36) elseif hovered then 0.48 else 1
        label.TextColor3 = if selected then Color3.fromHex("FBFCFF") elseif hovered then C.Text else C.Muted
        label.FontFace = if selected then UI.Medium else UI.Font
        label.TextTransparency = if button.Interactable then 0 else 0.42
    end
    tab.Paint = paint
    tab.Scope:Connect(button.MouseEnter, function()
        hovered = true
        paint()
    end)
    tab.Scope:Connect(button.MouseLeave, function()
        hovered = false
        paint()
    end)
    paint()
    button.LayoutOrder = #self.Tabs
    tab.Button = button
    tab.Page = UI.New("ScrollingFrame", self.Root, {
        Name = options.Title,
        Position = UDim2.fromOffset(self.ContentX, 67),
        Size = UDim2.new(1, -self.ContentX - 13, 1, -78),
        Visible = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 1,
        ScrollBarImageColor3 = C.Muted,
        ScrollBarImageTransparency = 0.88,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    })
    UI.New(
        "UIPadding",
        tab.Page,
        { PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 14) }
    )
    UI.New("UIListLayout", tab.Page, { Padding = UDim.new(0, 23), SortOrder = Enum.SortOrder.LayoutOrder })
    table.insert(self.Tabs, tab)
    tab.Scope:Give(function()
        button:Destroy()
        tab.Page:Destroy()
        local index = table.find(self.Tabs, tab)
        if index then
            table.remove(self.Tabs, index)
        end
        for historyIndex = #self.History, 1, -1 do
            if self.History[historyIndex] == tab then
                table.remove(self.History, historyIndex)
                if self.Cursor >= historyIndex then
                    self.Cursor -= 1
                end
            end
        end
    end)
    local owner = if parent then parent.Scope else self.Scope
    owner:Own(tab.Scope)
    self.Navigation:Add(tab, parent, options)
    if options.TitleKey then
        local function translate()
            local title = self:Translate(options.TitleKey, options.Title, options.TranslationParams)
            tab.Title = title
            label.Text = title
            button.Name = title
            tab.Page.Name = title
            if self.Active == tab then
                self.Title.Text = title
            end
            self.Navigation:Refresh()
        end
        self.Localization:Bind(tab.Scope, translate)
        translate()
    end
    return tab
end

function Tab:CreateSubtab(options)
    return self.Window:_createTab(options, self)
end

function Tab:SetOrder(order)
    assert(type(order) == "number" and math.abs(order) < math.huge, "Invalid navigation order")
    self.Order = order
    self.Window.Navigation:Refresh()
end

function Tab:SetPinned(pinned)
    assert(type(pinned) == "boolean", "Expected pinned state")
    self.Pinned = pinned
    self.Window.Navigation:Refresh()
end

function Tab:SetVisible(visible)
    assert(type(visible) == "boolean", "Expected visible state")
    self.Hidden = not visible
    self.Window.Navigation:Refresh()
end

function Tab:SetDisabled(disabled)
    assert(type(disabled) == "boolean", "Expected disabled state")
    self.Disabled = disabled
    self.Window.Navigation:Refresh()
end

function Tab:Destroy()
    self.Scope:Destroy()
end

function Window:GetComponent(id)
    return self.Values[id]
end

function Window:RevealComponent(id)
    local component = self:GetComponent(id)
    if not component or not component.Root or component.Scope.closed then
        return false, "Component is unavailable"
    end
    if not self:Focus() or self.Modal then
        return false, "Window is blocked by a modal"
    end
    self:SetVisible(true)
    self:_closePopup()
    local ancestor = component.Root.Parent
    local section = component.Section
    while not section and ancestor do
        section = self.Sections[ancestor]
        ancestor = ancestor.Parent
    end
    if not section or not self.Navigation:Available(section.Tab) then
        return false, "Component page is hidden or disabled"
    end
    local hierarchy = {}
    local current = section
    while current do
        table.insert(hierarchy, current)
        if not current.Box and not current.Root.Visible then
            return false, "Component section is hidden"
        end
        current = current.ParentSection
    end
    self:SelectTab(section.Tab)
    for index = #hierarchy, 1, -1 do
        local entry = hierarchy[index]
        if entry.Box then
            entry.Box:SelectTab(entry)
        end
        entry:SetCollapsed(false)
    end
    local page = section.Tab.Page
    task.defer(function()
        if not self.Scope.closed and not component.Scope.closed and page.Visible then
            local y = component.Root.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y
            local limit = math.max(0, page.AbsoluteCanvasSize.Y - page.AbsoluteWindowSize.Y)
            page.CanvasPosition = Vector2.new(0, math.clamp(y - 8, 0, limit))
            for _, child in ipairs(component.Root:GetDescendants()) do
                if child:IsA("GuiObject") and child.Selectable and child.Interactable and child.Visible then
                    GuiService.SelectedObject = child
                    break
                end
            end
        end
    end)
    return true
end

function Window:Destroy()
    if self.Scope.closed or self.Destroying then
        return
    end
    self.Destroying = true
    self:_closeModal()
    self:_closePopup()
    if self.Brand and self.Brand.Icon then
        self.Brand.Icon:Destroy()
        self.Brand.Icon = nil
    end
    self.Scope:Destroy()
    if self.Material.Targets then
        table.clear(self.Material.Targets)
    end
    self.Profiles:Destroy()
    table.clear(self.Tabs)
    table.clear(self.History)
    table.clear(self.Values)
    table.clear(self.Sections)
end

local function addSection(owner, parent, tab, options, order)
    local props = table.clone(options)
    props.Icons = tab.Window.Icons
    props.LayoutOrder = order
    local expand
    local scope = Scope.new()
    if options.Collapsible then
        props.Actions = table.clone(props.Actions or {})
        local button = UI.Button(scope, nil, "", function()
            expand()
        end, 28, 28)
        expand = button
        table.insert(props.Actions, button)
    end
    local composition = Components.Section(parent, props, tab.Window.Material)
    local theme = tab.Window.Theme
    local function paintHeader(colors)
        composition.Label.SetTextColors(colors.Text, colors.Muted)
    end
    theme:BindColors(scope, { Text = true, Muted = true }, paintHeader)
    paintHeader(theme.Colors)
    local section = setmetatable({
        Window = tab.Window,
        Tab = tab,
        Scope = scope,
        Root = composition.Root,
        Body = composition.Body,
        Actions = composition.Actions,
        order = 0,
    }, Section)
    section.ParentSection = options.ParentSection
    tab.Window.Sections[composition.Root] = section
    if expand then
        local button = expand
        local icon = tab.Window.Icons:CreateInterface(button, "lucide:chevron-down", C.Muted)
        section.CollapseIcon = icon
        expand = function()
            section:SetCollapsed(not section.Collapsed)
        end
        section:SetCollapsed(options.Collapsed == true)
    end
    section.Scope:Give(function()
        tab.Window.Sections[composition.Root] = nil
        section.Root:Destroy()
    end)
    owner:Own(section.Scope)
    if options.TitleKey or options.DescriptionKey then
        local header = composition.Root:FindFirstChild("Header")
        local title = header and header:FindFirstChild("Title", true)
        local description = header and header:FindFirstChild("Description", true)
        local function translate()
            if title then
                title.Text = tab.Window:Translate(options.TitleKey, options.Title, options.TranslationParams)
            end
            if description then
                description.Text =
                    tab.Window:Translate(options.DescriptionKey, options.Description, options.TranslationParams)
            end
        end
        tab.Window.Localization:Bind(scope, translate)
        translate()
    end
    return section
end

function Tab:Section(options)
    self.order += 1
    return addSection(self.Scope, self.Page, self, options, self.order)
end

function Section:NextOrder()
    assert(not self.Scope.closed, "Section is destroyed")
    self.order += 1
    return self.order
end

function Section:Own(cleanup)
    self.Scope:Give(cleanup)
end

function Section:Section(options)
    local order = self:NextOrder()
    local root = Components.Container(self.Body)
    root.LayoutOrder = order
    local props = table.clone(options)
    props.ParentSection = self
    local section = addSection(self.Scope, root, self.Tab, props, 0)
    section.Scope:Give(function()
        root:Destroy()
    end)
    return section
end

function Section:SetCollapsed(collapsed)
    assert(type(collapsed) == "boolean", "Expected collapsed state")
    if self.Scope.closed then
        return false
    end
    self.Collapsed = collapsed
    self.Body.Visible = not collapsed
    if self.CollapseIcon then
        self.CollapseIcon.Rotation = if collapsed then -90 else 0
    end
    if collapsed then
        self.Window:_closePopup()
    end
    return true
end

function Section:SetVisible(visible)
    assert(type(visible) == "boolean", "Expected visible state")
    if self.Scope.closed then
        return false
    end
    self.Root.Visible = visible
    if not visible then
        self.Window:_closePopup()
    end
    return true
end

function Section:DependsOn(value, predicate)
    assert(
        type(value.GetValue) == "function" and type(value.OnChanged) == "function",
        "Dependency requires a value handle"
    )
    local condition = predicate or function(current)
        return current == true
    end
    local function update(current)
        if not self.Scope.closed then
            self:SetVisible(condition(current) == true)
        end
    end
    update(value:GetValue())
    local stop = value:OnChanged(update)
    self.Scope:Give(stop)
    return stop
end

function Section:Group(options)
    local scope = Scope.new()
    local group = Layout.Group(self.Body, scope, options or {}, self:NextOrder())
    self.Scope:Own(scope)
    local result = setmetatable({
        Scope = scope,
        Root = group,
        Body = group,
        Window = self.Window,
        Tab = self.Tab,
        ParentSection = self,
        order = 0,
    }, Section)
    self.Window.Sections[group] = result
    scope:Give(function()
        self.Window.Sections[group] = nil
    end)
    return result
end

function Section:TabBox(options)
    return Layout.TabBox(self, options or {}, function(owner, parent, tab, props, order)
        local nested = table.clone(props)
        nested.ParentSection = self
        return addSection(owner, parent, tab, nested, order)
    end)
end

function Section:Row(options)
    local props = table.clone(options)
    props.Icons = self.Window.Icons
    props.LayoutOrder = self:NextOrder()
    return Components.Row(self.Body, props)
end

function Section:NavigationRow(options)
    local props = table.clone(options)
    props.Icons = self.Window.Icons
    props.LayoutOrder = self:NextOrder()
    return Components.NavigationRow(self.Body, props)
end

function Section:Statistic(options)
    local props = table.clone(options)
    props.Icons = self.Window.Icons
    props.LayoutOrder = self:NextOrder()
    return Components.Statistic(self.Body, props)
end

function Section:Container(render)
    local order = self:NextOrder()
    local container = Components.Container(self.Body, render)
    container.LayoutOrder = order
    return container
end

function Section:Destroy()
    self.Scope:Destroy()
end

return Window
