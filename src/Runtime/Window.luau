local Components = require(script.Parent.Parent.Components)
local Icons = require(script.Parent.Parent.Icons)
local Geometry = require(script.Parent.Geometry)
local Navigation = require(script.Parent.Navigation)
local Layout = require(script.Parent.Layout)
local Material = require(script.Parent.Material)
local Controls = require(script.Parent.Controls)
local Notifications = require(script.Parent.Notifications)
local Launcher = require(script.Parent.Launcher)
local Motion = require(script.Parent.Motion)
local Chrome = require(script.Parent.WindowControls)
local Mobile = require(script.Parent.Mobile)
local Appearance = require(script.Parent.Appearance)
local Branding = require(script.Parent.Branding)
local Wallpaper = require(script.Parent.Wallpaper)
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
local Input = game:GetService("UserInputService")
local C = UI.Color
local HISTORY_LIMIT = 128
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
    Section[name] = function(section, options)
        local props = table.clone(options)
        props.AppearanceFamily = name
        props.ItemAppearance =
            Appearance.Combine(section.Style, options.Appearance and Appearance.Style(options.Appearance))
        if props.ItemAppearance then
            assert(Theme.Validate(props.ItemAppearance.Colors))
        end
        return constructor(section, props)
    end
end

function Window.new(parent, options)
    options = options or {}
    local appearance = Appearance.new(options.Appearance)
    assert(Theme.Validate(appearance.Settings.Colors))
    local colors = options.Theme
    if options.ThemePreset then
        colors = assert(Theme.Resolve(options.ThemePreset, colors))
    end
    if colors ~= nil then
        assert(Theme.Validate(colors))
    end
    local overrides = table.clone(appearance.Settings.Colors)
    for role, color in pairs(colors or {}) do
        overrides[role] = color
    end
    if not options.ThemePreset and overrides.Accent and not overrides.Selected then
        overrides.Selected = Theme.Selection(nil, overrides.Accent, overrides.Sidebar)
    end
    colors = overrides
    local theme = Theme.new(colors, C.Accent)
    local localization = Localization.new(options.Localization)
    local material = Material.new(options.Material, theme.Colors)
    local launcherSettings = Launcher.Validate(options.Launcher, options.MobileLauncher)
    local motionSettings = Motion.Validate(options.Motion)
    local chromeSettings = Chrome.Validate(options.WindowControls, options.TrafficLights)
    local nav = options.Navigation or {}
    assert(type(nav) == "table", "Navigation must be a table")
    local navigationMode = nav.Mode or "Auto"
    assert(
        table.find({ "Auto", "Horizontal", "Compact", "Sidebar", "Custom", "None" }, navigationMode),
        "Invalid navigation mode"
    )
    assert(navigationMode ~= "Custom" or type(nav.Render) == "function", "Custom navigation requires Render")
    assert(nav.History == nil or type(nav.History) == "boolean", "Invalid navigation History")
    local maxContentWidth = if options.MaxContentWidth == nil then 664 else options.MaxContentWidth
    assert(
        type(maxContentWidth) == "number" and maxContentWidth >= 320 and maxContentWidth <= 1920,
        "MaxContentWidth must be 320–1920"
    )
    local railWidth = nav.SidebarWidth or appearance.Settings.Geometry.SidebarWidth or RAIL
    assert(type(railWidth) == "number" and railWidth >= 148 and railWidth <= 300, "Invalid sidebar width")
    assert(options.Title == nil or options.Title == false or type(options.Title) == "string", "Invalid window title")
    assert(
        options.Subtitle == nil or options.Subtitle == false or type(options.Subtitle) == "string",
        "Invalid window subtitle"
    )
    local title = if options.Title == nil then "Monolith" else options.Title or ""
    local tagline = if options.Subtitle == nil then "Local interface" else options.Subtitle or ""
    local brandSettings = Branding.Validate(options.Branding)
    if not options.Branding then
        brandSettings.Icon, brandSettings.IconColor = options.Logo, options.LogoColor
    end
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
            Name = if title == "" then "Window" else title,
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
    local contentSurface = UI.Frame(root, 0, 56, 0, 0)
    contentSurface.Name = "ContentSurface"
    local titleSurface = UI.Frame(root, 0, 1, 0, 54)
    titleSurface.Name = "TitlebarSurface"
    local scale = UI.New("UIScale", root, {})
    local overlay = UI.Frame(surface, 0, 0, 0, 0)
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.ZIndex = 10
    local rail = UI.Frame(root, 8, 8, RAIL, HEIGHT - 16, Color3.new(1, 1, 1), 16)
    rail.Name = "WindowSidebar"
    rail.Size = UDim2.new(0, RAIL, 1, -16)
    rail.Visible = navigationMode ~= "None" and navigationMode ~= "Horizontal" and navigationMode ~= "Custom"
    Material.apply(rail, "Sidebar", material)
    local railTransparency = rail.BackgroundTransparency
    local window = setmetatable({
        Scope = scope,
        Root = root,
        Overlay = overlay,
        FocusGroup = group,
        FocusLayer = if owner == parent then surface else owner,
        FocusBase = options.DisplayOrder or 20,
        Visible = true,
        VisibilityKey = launcherSettings.Key,
        Surface = surface,
        Material = material,
        Appearance = appearance,
        Theme = theme,
        ThemePreset = options.ThemePreset,
        SelectionOverride = options.Theme and options.Theme.Selected ~= nil
            or appearance.Settings.Colors.Selected ~= nil,
        Localization = localization,
        ReduceMotionOverride = options.ReducedMotion == true,
        ReducedMotion = options.ReducedMotion == true or motionSettings.ReducedMotion or Motion.SystemReduced(),
        Motion = Motion.new(scope, motionSettings),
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
        HideRail = not rail.Visible,
        ContentX = CONTENT_X,
    }, Window)
    window.Motion.Reduced = window.ReducedMotion
    local motionSignalOk, motionSignal = pcall(GuiService.GetPropertyChangedSignal, GuiService, "ReducedMotionEnabled")
    if motionSignalOk then
        scope:Connect(motionSignal, function()
            window:SetReducedMotion(window.ReduceMotionOverride)
        end)
    end
    local geometry
    local refreshResizeGrip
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

    local function chrome(host, symbol, x, y, action)
        local button = UI.Button(scope, host, "", action, 30, 30)
        button.Name = symbol
        button.Position = UDim2.fromOffset(x, y)
        drawSymbol(button, symbol, C.Muted)
        return button
    end
    local chromeScope, chromeLayout = Chrome.Build(window, root, rail, chromeSettings)

    local mark = UI.Frame(rail, 13, 62, 38, 38, Color3.fromHex("27323F"), 9)
    mark.Name = "MonolithMark"
    local stone = Branding.Stone(mark, 38)
    window.Brand = { Parent = mark, Size = 28, Stone = stone }
    local identity = UI.Label(rail, title, 61, 60, RAIL - 73, 26, 20)
    identity.FontFace = UI.Medium
    identity.TextTruncate = Enum.TextTruncate.AtEnd
    local subtitle = UI.Label(rail, tagline, 61, 86, RAIL - 73, 16, 14, C.Muted)
    subtitle.TextTruncate = Enum.TextTruncate.AtEnd
    window.Brand.Title, window.Brand.Subtitle = identity, subtitle
    window.Brand.DefaultTitle, window.Brand.DefaultSubtitle = identity.Text, subtitle.Text
    local logoOk, logoReason = window:_applyBranding(brandSettings)
    if not logoOk then
        brandSettings.Icon, brandSettings.IconColor = nil, nil
        window:_applyBranding(brandSettings)
        warn("[Monolith] Logo: " .. tostring(logoReason))
    end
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
    local navLayout = UI.New("UIListLayout", window.Nav, {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    local search
    local customNav
    if navigationMode == "Custom" then
        customNav = UI.Frame(root, 12, 57, 0, 44)
        customNav.Name = "CustomNavigation"
        customNav.Size = UDim2.new(1, -24, 0, 44)
    end
    window.Navigation = Navigation.new(window, nav)
    if options.SidebarSearch then
        search = UI.Entry(rail, "", 9, 114, railWidth - 18, 28)
        search.Name = "SidebarSearch"
        UI.BindFocus(scope, window, search, 0.5)
        search.PlaceholderText = "Search settings"
        search.TextXAlignment = Enum.TextXAlignment.Left
        search.TextSize = 14
        UI.New("UIPadding", search, { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 5) })
        local holder = UI.Frame(search, -23, 0, 20, 28)
        local lens = window.Icons:CreateInterface(holder, "lucide:search", C.Muted, 15)
        local function tintLens(palette)
            UI.TintIcon(lens, palette.MutedIcon or palette.Muted or C.Muted)
        end
        window.Theme:BindColors(scope, { MutedIcon = true, Muted = true }, tintLens)
        tintLens(window.Theme.Colors)
        scope:Connect(search:GetPropertyChangedSignal("Text"), function()
            window:SetSidebarSearch(search.Text)
        end)
        window.Nav.Position = UDim2.fromOffset(9, 148)
        window.Nav.Size = UDim2.new(1, -18, 1, -161)
    end
    local history = UI.Frame(root, WIDTH - 82, 15, 62, 28, C.Surface, 14)
    history.Position = UDim2.new(1, -82, 0, 15)
    history.Visible = if nav.History == nil then navigationMode ~= "None" else nav.History
    local function paintHistory()
        history.BackgroundColor3 = theme:Color("Control", C.Surface)
    end
    theme:BindColors(scope, { Control = true }, paintHistory)
    paintHistory()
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
    window.Title.FontFace = UI.Bold
    window.Title.TextTruncate = Enum.TextTruncate.AtEnd
    local rule = UI.Frame(root, CONTENT_X, 57, WIDTH - CONTENT_X - 19, 1, C.Rule)
    local function paintWindow(palette)
        rule.BackgroundColor3 = palette.Separator or C.Rule
        historyDivider.BackgroundColor3 = palette.Separator or C.Edge
        for _, button in ipairs({ window.Back, window.Forward }) do
            UI.TintIcon(
                button.Symbol,
                palette.MutedIcon or palette.Muted or C.Muted,
                if button.Interactable then 0 else 0.34
            )
        end
        if search then
            search.BackgroundColor3 = palette.Input or C.Control
            search.TextColor3 = palette.Text or C.Text
            search.PlaceholderColor3 = palette.Placeholder or C.Muted
        end
        window.Title.TextColor3 = palette.Text or C.Text
        identity.TextColor3 = palette.Text or C.Text
        subtitle.TextColor3 = palette.Secondary or palette.Muted or C.Muted
        for target, role in pairs({ [contentSurface] = "Content", [titleSurface] = "Titlebar" }) do
            target.BackgroundColor3 = palette[role] or C.Window
            target.BackgroundTransparency = if palette[role] then 0 else 1
        end
    end
    theme:BindColors(scope, {
        Text = true,
        Secondary = true,
        Muted = true,
        Content = true,
        Titlebar = true,
        Separator = true,
        Input = true,
        Placeholder = true,
        MutedIcon = true,
    }, paintWindow)
    paintWindow(theme.Colors)
    rule.Size = UDim2.new(1, -CONTENT_X - 19, 0, 1)
    rule.BackgroundTransparency = 0.68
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
            local button = UI.Button(scope, actions, action.Title, function()
                local ok, reason = pcall(action.Callback, window)
                if not ok then
                    warn("[Monolith] Titlebar action: " .. tostring(reason))
                end
            end, 30, 30)
            button.Name = action.Title
            button.Position = UDim2.fromOffset((index - 1) * 34, 0)
            button.TextTruncate = Enum.TextTruncate.AtEnd
            local icon = if action.Icon then window.Icons:CreateInterface(button, action.Icon, C.Text) else nil
            if icon then
                button.TextTransparency = 1
            end
            local function paintAction()
                button.TextColor3 = theme:Color("Text", C.Text)
                UI.TintIcon(icon, theme:Color("Icon", button.TextColor3))
            end
            theme:BindColors(scope, { Text = true, Icon = true }, paintAction)
            paintAction()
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
    local function layout(compact, landscape)
        -- On short touch screens an unbranded rail adds no information.
        -- Put tabs in the title row and leave branded and searchable rails intact.
        local inline = landscape
            and not search
            and not window.BrandSettings.Enabled
            and window.BrandSettings.Title == false
            and window.BrandSettings.Subtitle == false
            and not (window.wallpaperStyle and window.wallpaperStyle.Sidebar)
        local horizontal = navigationMode == "Horizontal" or inline
        window.Title.Visible = not inline
        history.Visible = nav.History == true or (nav.History == nil and not inline and navigationMode ~= "None")
        local flat = horizontal or customNav ~= nil
        local hideNavigation = navigationMode == "None"
            or (
                navigationMode == "Auto"
                and not compact
                and not search
                and window.Navigation.NarrowWidth == 178
                and not nav.SidebarWidth
                and not appearance.Settings.Geometry.SidebarWidth
                and not window.BrandSettings.Enabled
                and window.BrandSettings.Title == false
                and window.BrandSettings.Subtitle == false
                and not (window.wallpaperStyle and window.wallpaperStyle.Sidebar)
            )
        local drawer = compact and not flat and not landscape and not hideNavigation
        local navTop, navGap = if search then 148 else 122, 4
        local condensed, tabsOnly = false, false
        if landscape then
            local _, compactHeader, top, gap, onlyTabs =
                window.Navigation:LandscapeMetrics(root.Size.Y.Offset, search ~= nil)
            condensed, navTop, navGap, tabsOnly = compactHeader, top, gap, onlyTabs
        end
        window.SidebarTabsOnly = tabsOnly
        local changedNavigation = window.HorizontalNavigation ~= horizontal
            or window.LandscapeSidebar ~= landscape
            or window.CondensedSidebar ~= condensed
        window.CondensedSidebar = condensed
        window.Compact = compact
        window.HorizontalNavigation = horizontal
        window.LandscapeSidebar = landscape
        mark.Visible = window.BrandSettings.Enabled and not condensed
        identity.Visible = window.BrandSettings.Title ~= false and not condensed
        subtitle.Visible = window.BrandSettings.Subtitle ~= false and not condensed
        subtitle.TextSize = if landscape then 12 else 14
        subtitle.TextWrapped = landscape == true
        subtitle.Size = UDim2.new(subtitle.Size.X.Scale, subtitle.Size.X.Offset, 0, if landscape then 26 else 16)
        local sidebarWidth = if landscape
            then math.min(railWidth, math.clamp(math.round(root.Size.X.Offset * 0.26), 132, 204))
            elseif
                navigationMode == "Auto"
                and window.Navigation.NarrowWidth
                and not search
                and not nav.SidebarWidth
                and not appearance.Settings.Geometry.SidebarWidth
                and #identity.Text <= 10
                and #subtitle.Text <= 16
                and window.BrandSettings.Size <= 38
            then window.Navigation.NarrowWidth
            else railWidth
        window.UseDrawer = drawer
        window.HideRail = flat or hideNavigation
        local content = if drawer or flat or hideNavigation then 12 else sidebarWidth + (if landscape then 18 else 25)
        -- Reserve one strip for the full resize target. In portrait,
        -- spending height instead of width keeps the label column usable.
        local gripSpace = if geometry
                and geometry.TouchMode
                and geometry:CanResize()
            then math.ceil(44 / scale.Scale) + 4
            else nil
        local portrait = geometry and geometry.TouchMode == "Portrait"
        local right = if gripSpace and not portrait then gripSpace else 13
        window.PageBottom = if gripSpace and portrait then gripSpace else 11
        local surplus = math.max(0, root.Size.X.Offset - content - right - maxContentWidth)
        content += math.floor(surplus / 2)
        window.PageRight = right + math.ceil(surplus / 2)
        window.ContentX = content
        contentSurface.Position = UDim2.fromOffset(content, 57)
        contentSurface.Size = UDim2.new(1, -content - 8, 1, -65)
        titleSurface.Position = UDim2.fromOffset(content, 2)
        titleSurface.Size = UDim2.new(1, -content - 8, 0, 53)
        local historyWidth = if history.Visible then (if compact then 100 else 82) else 4
        local leftChrome, rightChrome, railChromeBottom =
            chromeLayout(compact or flat or hideNavigation, historyWidth + actionsWidth, landscape and not inline)
        local searchTop = if tabsOnly then 9 elseif condensed then 49 else 114
        if
            not (
                window.BrandSettings.Enabled
                or window.BrandSettings.Title ~= false
                or window.BrandSettings.Subtitle ~= false
            )
        then
            searchTop = railChromeBottom
            navTop = railChromeBottom + (if search then 34 else 0)
        end
        local titleX = (if drawer then 62 else content + 14) + leftChrome
        window.Title.TextSize = appearance.Settings.Typography.HeadingSize or (if drawer or landscape then 21 else 26)
        local splitTitle = drawer and root.Size.X.Offset - titleX - historyWidth - 9 - actionsWidth - rightChrome < 112
        local headerExtra = if splitTitle then 27 else 0
        window.DrawerTop = 54 + headerExtra
        window.Title.Position = if splitTitle
            then UDim2.fromOffset(content + 12, 45)
            else UDim2.fromOffset(titleX, if compact then 8 else 10)
        window.Title.Size = if splitTitle
            then UDim2.new(1, -content - 24, 0, 39)
            else UDim2.new(1, -titleX - historyWidth - 9 - actionsWidth - rightChrome, 0, 39)
        drawerScrim.Position = UDim2.fromOffset(8, window.DrawerTop)
        drawerScrim.Size = UDim2.new(1, -16, 1, -window.DrawerTop - 8)
        history.Size = if compact then UDim2.fromOffset(88, 40) else UDim2.fromOffset(62, 28)
        history.Position = if compact then UDim2.new(1, -100, 0, 8) else UDim2.new(1, -82, 0, 15)
        historyDivider.Position = if compact then UDim2.fromOffset(43, 10) else UDim2.fromOffset(30, 7)
        window.Back.Size = if compact then UDim2.fromOffset(44, 40) else UDim2.fromOffset(30, 30)
        window.Forward.Size = window.Back.Size
        window.Back.Position = UDim2.fromOffset(0, if compact then 0 else -1)
        window.Forward.Position = UDim2.fromOffset(if compact then 44 else 32, if compact then 0 else -1)
        if titlebarActions then
            titlebarActions.Position = UDim2.new(1, -historyWidth - 8 - actionsWidth, 0, 13)
        end
        drag.Position = UDim2.fromOffset(titleX, 0)
        drag.Size = UDim2.new(1, -titleX - historyWidth - 10 - actionsWidth - rightChrome, 0, 56)
        rule.Position = UDim2.fromOffset(content, 56 + headerExtra)
        rule.Size = UDim2.new(1, -content - 13, 0, 1)
        navToggle.Visible = drawer
        window:_setDrawer(window.DrawerOpen == true and drawer)
        window.Motion:Cancel(rail)
        rail.ZIndex = if drawer then 4 else 1
        rail.BackgroundTransparency = if drawer then 0 else railTransparency
        rail.Position = UDim2.fromOffset(8, if drawer then window.DrawerTop else 8)
        rail.Size = UDim2.new(0, sidebarWidth, 1, if drawer then -window.DrawerTop - 8 else -16)
        local navBar = window.Nav
        navBar.Name = if horizontal then "HorizontalNavigation" else "SidebarNavigation"
        navBar.Parent = if horizontal then root else rail
        if inline then
            drag.Position = UDim2.new(1, -62 - rightChrome - historyWidth - actionsWidth, 0, 0)
            drag.Size = UDim2.fromOffset(50, 54)
        end
        navBar.Position = if inline
            then UDim2.fromOffset(12 + leftChrome, 7)
            elseif horizontal then UDim2.fromOffset(12, 62)
            else UDim2.fromOffset(9, navTop)
        navBar.Size = if inline
            then UDim2.new(1, -74 - leftChrome - rightChrome - historyWidth - actionsWidth, 0, 45)
            elseif horizontal then UDim2.new(1, if search then -152 else -24, 0, 43)
            else UDim2.new(1, -18, 1, -navTop - (if landscape then 8 else 13))
        navLayout.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
        navLayout.Padding = UDim.new(0, navGap)
        navBar.ScrollBarThickness = 2
        navBar.ScrollBarImageTransparency = if landscape then 0.5 else 0.65
        navBar.ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
        navBar.AutomaticCanvasSize = if horizontal then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
        navBar.CanvasPosition = if changedNavigation then Vector2.zero else navBar.CanvasPosition
        if search then
            search.Parent = if horizontal then root else rail
            search.Position = if horizontal then UDim2.new(1, -136, 0, 64) else UDim2.fromOffset(9, searchTop)
            search.Size = if horizontal then UDim2.fromOffset(123, 36) else UDim2.new(1, -18, 0, 28)
        end
        local top = if inline then 60 elseif flat then 112 elseif landscape then 58 else 67 + headerExtra
        window.PageTop = top
        for _, tab in ipairs(window.Tabs) do
            window.Motion:Cancel(tab.Page)
            tab.Page.Position = UDim2.fromOffset(content, top)
            tab.Page.Size = window:_pageSize()
        end
        window:_fitFocusedInput()
        if refreshResizeGrip then
            refreshResizeGrip()
        end
        if changedNavigation then
            window.Navigation:Refresh()
        end
    end
    window.Relayout = layout
    appearance:Bind(scope, function()
        local appearanceSettings = appearance.Settings
        local dimensions = appearanceSettings.Geometry
        railWidth = nav.SidebarWidth or dimensions.SidebarWidth or RAIL
        UI.Round(root, dimensions.Radius or 22)
        if window.Wallpaper and window.Wallpaper.Parent == root then
            UI.Round(window.Wallpaper, dimensions.Radius or 22)
        end
        window.Title.FontFace = Appearance.Font(appearanceSettings.Typography, UI.Bold)
        identity.FontFace = Appearance.Font(appearanceSettings.Typography, UI.Medium)
        subtitle.FontFace = Appearance.Font(appearanceSettings.Typography, UI.Font)
        if geometry then
            geometry.InterfaceScale = dimensions.Scale
            geometry:Layout()
        end
    end)
    window.ReplaceChrome = function(nextSettings)
        chromeScope:Destroy()
        chromeScope, chromeLayout = Chrome.Build(window, root, rail, nextSettings)
        layout(window.Compact == true, window.LandscapeSidebar == true)
    end
    initialGeometry.InterfaceScale = appearance.Settings.Geometry.Scale
    initialGeometry.LandscapeMinimum = function()
        local height = window.Navigation:LandscapeMetrics(0, search ~= nil)
        return height
    end
    initialGeometry.CompactFor = function(viewport)
        local touch = Mobile.IsTouch()
        local landscape = navigationMode == "Auto"
            and touch
            and viewport.X > viewport.Y
            and viewport.X >= 520
            and (viewport.X < 1024 or viewport.Y < 560)
        local compact = landscape
            or navigationMode == "Compact"
            or (navigationMode ~= "Sidebar" and (viewport.X < 640 or (touch and viewport.Y < 560)))
        return compact, landscape, touch
    end
    -- Only geometry updates replace the frame position. Building tabs or
    -- changing chrome must not interrupt opening or hiding the window.
    geometry = Geometry.new(scope, root, surface, scale, initialGeometry, function(compact, landscape)
        if not window.Closing then
            window.Motion:Cancel("WindowFrame")
            root.Visible = window.Visible
        end
        layout(compact, landscape)
    end)
    window.Geometry = geometry
    local screen = if owner:IsA("ScreenGui") then owner else owner:FindFirstAncestorWhichIsA("ScreenGui")
    local function fitTouchSurface()
        if owner == parent and screen then
            Mobile.FitTouchSurface(surface, owner, screen)
        end
    end
    if owner == parent and screen then
        scope:Connect(owner:GetPropertyChangedSignal("AbsoluteSize"), fitTouchSurface)
        scope:Connect(owner:GetPropertyChangedSignal("AbsolutePosition"), fitTouchSurface)
        if screen ~= owner then
            scope:Connect(screen:GetPropertyChangedSignal("AbsoluteSize"), fitTouchSurface)
            scope:Connect(screen:GetPropertyChangedSignal("AbsolutePosition"), fitTouchSurface)
        end
        scope:Connect(screen:GetPropertyChangedSignal("ScreenInsets"), fitTouchSurface)
        local ok, signal = pcall(GuiService.GetPropertyChangedSignal, GuiService, "TopbarInset")
        if ok then
            scope:Connect(signal, fitTouchSurface)
        end
        fitTouchSurface()
    end
    geometry:Layout()
    scope:Connect(window.Nav:GetPropertyChangedSignal("AbsoluteWindowSize"), function()
        if window.LandscapeSidebar then
            window.Navigation:Reveal(window.Active)
        end
    end)
    for _, property in ipairs({ "TouchEnabled", "KeyboardEnabled", "PreferredInput" }) do
        local ok, signal = pcall(Input.GetPropertyChangedSignal, Input, property)
        if ok then
            scope:Connect(signal, function()
                fitTouchSurface()
                geometry:Layout()
            end)
        end
    end
    for _, property in ipairs({ "OnScreenKeyboardVisible", "OnScreenKeyboardPosition", "OnScreenKeyboardSize" }) do
        local ok, signal = pcall(Input.GetPropertyChangedSignal, Input, property)
        if ok then
            scope:Connect(signal, function()
                window:_fitFocusedInput()
            end)
        end
    end
    scope:Connect(Input.TextBoxFocusReleased, function()
        window:_fitFocusedInput(true)
    end)
    scope:Connect(Input.TextBoxFocused, function()
        window:_fitFocusedInput()
    end)
    if customNav then
        local built, reason = pcall(nav.Render, customNav, window, scope)
        if not built then
            window:Destroy()
            error(reason, 0)
        end
    end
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
    resize.ZIndex = 5
    local grip = drawSymbol(resize, "Resize", C.Muted, 16)
    local handle = UI.Frame(resize, 0, 0, 17, 4, theme:Color("Muted", C.Muted), 2)
    theme:BindColors(scope, { Muted = true }, function(currentPalette)
        handle.BackgroundColor3 = currentPalette.Muted or C.Muted
    end)
    handle.Name = "TouchResizeHandle"
    handle.AnchorPoint = Vector2.new(0.5, 0.5)
    handle.Position = UDim2.fromScale(0.5, 0.5)
    handle.Rotation = -45
    local gripHovered, resizing = false, false
    refreshResizeGrip = function()
        local touch = geometry.TouchMode ~= nil
        local size = if touch then math.ceil(44 / scale.Scale) else 17
        resize.Size = UDim2.fromOffset(size, size)
        resize.Position = UDim2.new(1, -size, 1, -size)
        resize.Visible = geometry:CanResize()
        grip.Visible = not touch and (gripHovered or resizing)
        handle.Visible = touch
        handle.BackgroundTransparency = if resizing then 0 else 0.36
    end
    scope:Connect(resize.MouseEnter, function()
        gripHovered = true
        refreshResizeGrip()
    end)
    scope:Connect(resize.MouseLeave, function()
        gripHovered = false
        refreshResizeGrip()
    end)
    UI.PointerGesture(scope, resize, function()
        if not geometry:CanResize() or not geometry.Center then
            return nil
        end
        window:Focus()
        local from = Vector2.new(root.Size.X.Offset, root.Size.Y.Offset)
        local startScale = scale.Scale
        local topLeft = geometry.Center - from * startScale / 2
        local mode, viewport = geometry.TouchMode, surface.AbsoluteSize
        resizing = true
        refreshResizeGrip()
        local changed = false
        return function(delta)
            if geometry.TouchMode == mode and surface.AbsoluteSize == viewport then
                if mode and not changed and delta.Magnitude < 8 then
                    return
                end
                changed = geometry:Resize(from, topLeft, delta, startScale) or changed
            end
        end, function()
            resizing = false
            refreshResizeGrip()
            if changed then
                geometry:Commit()
            end
        end
    end)
    refreshResizeGrip()
    if #group > 1 then
        window:Focus()
    end
    window.Notifications = Notifications.new(window)
    window.Keybinds = Keybinds.new(window)
    if options.CommandPalette == true then
        window.CommandPalette = require(script.Parent.Palette).new(window)
    end
    window.Launcher = Launcher.new(window, surface, parent, launcherSettings)
    window.MobileLauncher = window.Launcher
    window.Launcher:Refresh()
    if window.Motion:Enabled("WindowOpen") then
        root.Position = geometry.FramePosition + UDim2.fromOffset(0, window.Motion.Settings.WindowOffset)
        window.Motion:Play(scope, "WindowOpen", root, { Position = geometry.FramePosition }, nil, "WindowFrame")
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
    self.ReduceMotionOverride = enabled
    self.ReducedMotion = enabled or self.Motion.Settings.ReducedMotion or Motion.SystemReduced()
    self.Motion.Reduced = self.ReducedMotion
    if self.ReducedMotion then
        self.Motion:FinishAll()
    end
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

function Window:SetMotion(options)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local ok, settings = pcall(Motion.Validate, options)
    if not ok then
        return false, tostring(settings)
    end
    self.Motion:FinishAll()
    self.Motion.Settings = settings
    return self:SetReducedMotion(self.ReduceMotionOverride)
end

function Window:SetAppearance(options)
    if self.Scope.closed or self.Destroying or type(options) ~= "table" then
        return false, "Expected appearance settings on a live window"
    end
    local ok, style, settings = pcall(function()
        return Appearance.Style(options), self.Appearance:Prepare(options)
    end)
    if not ok then
        return false, tostring(style)
    end
    local valid, reason = Theme.Validate(style.Colors)
    if not valid then
        return false, reason
    end
    for _, variant in pairs(settings.Components) do
        local accepted, detail = Theme.Validate(variant.Colors)
        if not accepted then
            return false, detail
        end
    end
    self.Appearance:Apply(settings)
    return self:SetTheme(style.Colors)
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

function Window:BindTheme(scope, paint)
    assert(
        not self.Scope.closed
            and type(scope) == "table"
            and type(scope.Give) == "function"
            and type(paint) == "function",
        "Expected a live window, content scope and callback"
    )
    local function refresh()
        paint(self:GetTheme())
    end
    self.Theme:BindColors(scope, nil, refresh)
    refresh()
end

function Window:GetTheme()
    local colors = Material.defaultColors()
    for role, color in pairs(self.Theme:Get()) do
        colors[role] = color
    end
    return colors
end

function Window:SetTheme(colors, reset)
    local preset = if reset == true then nil else self.ThemePreset
    local pinned = (reset ~= true and self.SelectionOverride) or (type(colors) == "table" and colors.Selected ~= nil)
    if
        not pinned
        and preset ~= "HighContrastDark"
        and type(colors) == "table"
        and typeof(colors.Accent) == "Color3"
        and (colors.Sidebar == nil or typeof(colors.Sidebar) == "Color3")
    then
        local base = self.wallpaperStyle and self.wallpaperStyle.Base or self.Theme.Colors
        colors = table.clone(colors)
        colors.Selected =
            Theme.Selection(preset, colors.Accent, colors.Sidebar or (if reset then nil else base.Sidebar))
    end
    local ok, reason = self:_applyTheme(colors, reset, preset)
    if ok then
        self.SelectionOverride = pinned
    end
    return ok, reason
end

function Window:_applyTheme(colors, reset, preset)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local style = self.wallpaperStyle
    if style and style.Base then
        local valid, reason = Theme.Validate(colors)
        if not valid then
            return false, reason
        end
        -- Preserve the user's latest unmodified palette for removal or replacement.
        if reset == true then
            style.Base = {}
        end
        for role, color in pairs(colors) do
            style.Base[role] = color
        end
        colors = Wallpaper.palette(self.Wallpaper, style, preset)
        reset = true
    end
    local ok, changed = self.Theme:Update(colors, reset == true)
    if not ok then
        return false, changed
    end
    if self.ThemePreset ~= preset then
        self.ThemePreset = preset
        changed.Border = true
    end
    if style and not style.Base then
        Wallpaper.contrast(self.Wallpaper, style, self.Theme.Colors, self.ThemePreset)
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
    local ok, message = self:_applyTheme(colors, true, name)
    if ok then
        self.SelectionOverride = (overrides and overrides.Selected ~= nil) or self.Theme.Custom[name] ~= nil
    end
    return ok, message
end

function Window:ResetTheme()
    return self:SetTheme({}, true)
end

local wallpaperScales = { Crop = Enum.ScaleType.Crop, Fit = Enum.ScaleType.Fit, Stretch = Enum.ScaleType.Stretch }

function Window:SetBackgroundPosition(position, zoom)
    local style = self.wallpaperStyle
    if self.Scope.closed or self.Destroying or not style or style.Scale ~= Enum.ScaleType.Crop then
        return false, "Expected a live cropped wallpaper"
    end
    if zoom == nil then
        zoom = style.Zoom
    end
    if not Wallpaper.validPosition(position, zoom) then
        return false, "Expected a normalized position and zoom from 1 to 8"
    end
    style.Position, style.Zoom = position, zoom
    Wallpaper.crop(self.Wallpaper, style)
    Wallpaper.contrast(self.Wallpaper, style, self.Theme.Colors, self.ThemePreset)
    return true
end

function Window:SetBackground(options)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    if options == false then
        self.wallpaperRequest = nil
        if self.Wallpaper then
            local base = self.wallpaperStyle.Base
            self.Wallpaper:Destroy()
            self.Wallpaper, self.wallpaperStyle = nil, nil
            if self.LandscapeSidebar or self.Navigation.NarrowWidth then
                self.Relayout(self.Compact, self.LandscapeSidebar)
            end
            if base then
                return self:_applyTheme(base, true, self.ThemePreset)
            end
        end
        return true
    end
    if type(options) ~= "table" then
        return false, "Expected background options or false"
    end
    local alpha = if options.Transparency == nil then 0.65 else options.Transparency
    local dim = if options.Dim == nil then 0 else options.Dim
    local scale = wallpaperScales[if options.ScaleType == nil then "Crop" else options.ScaleType]
    local position = if options.Position == nil then Vector2.new(0.5, 0.5) else options.Position
    local zoom = if options.Zoom == nil then 1 else options.Zoom
    local size = options.ImageSize
    if
        not scale
        or not Wallpaper.validPosition(position, zoom)
        or (scale ~= Enum.ScaleType.Crop and (options.Position ~= nil or options.Zoom ~= nil))
        or (options.Host ~= nil and type(options.Host) ~= "table")
        or (options.Blur ~= nil and type(options.Blur) ~= "boolean")
        or (options.AutoColors ~= nil and type(options.AutoColors) ~= "boolean")
        or (size ~= nil and not Wallpaper.validSize(size))
        or type(alpha) ~= "number"
        or not (alpha >= 0 and alpha <= 1)
        or type(dim) ~= "number"
        or not (dim >= 0 and dim <= 1)
        or (options.Target ~= nil and options.Target ~= "Window" and options.Target ~= "Sidebar")
    then
        return false, "Invalid wallpaper settings"
    end
    -- Host HTTP and file operations can yield while another update replaces this one.
    local request = {}
    self.wallpaperRequest = request
    local ok, image, reason, dimensions = pcall(Wallpaper.resolve, options)
    local sampled, exposure, grid
    if
        ok
        and type(image) == "string"
        and image:match("%S")
        and self.wallpaperRequest == request
        and not self.Scope.closed
    then
        sampled, exposure, grid = Wallpaper.sample(image, options.Host)
        local blur = options.Host and options.Host.BlurImage
        if options.Blur and type(blur) == "function" and self.wallpaperRequest == request and not self.Scope.closed then
            local blurred, uri = pcall(blur, image)
            if blurred and type(uri) == "string" and uri:match("%S") then
                image = uri
            end
        end
    end
    if self.Scope.closed or self.Destroying or self.wallpaperRequest ~= request then
        return false, "Wallpaper request canceled"
    end
    self.wallpaperRequest = nil
    if not ok then
        return false, "Could not resolve wallpaper"
    end
    if type(image) ~= "string" or not image:match("%S") then
        return false, reason or "Expected an image URI"
    end
    local parent = if options.Target == "Sidebar" then self.Rail else self.Root
    local layer = self.Wallpaper
        or UI.New("ImageLabel", nil, {
            Name = "Wallpaper",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Active = false,
            ZIndex = 0,
        })
    local base = self.wallpaperStyle and self.wallpaperStyle.Base
    local style = {
        Position = position,
        Zoom = zoom,
        Scale = scale,
        Size = size or dimensions,
        ExplicitSize = size ~= nil,
        Alpha = alpha,
        Dim = dim,
        Sample = if options.AutoColors then sampled else nil,
        Grid = grid,
        Exposure = exposure,
        Sidebar = parent == self.Rail,
        Base = if options.AutoColors then base or self.Theme:Get() else nil,
    }
    if not self.Wallpaper then
        local function refreshCrop()
            if self.Wallpaper == layer then
                Wallpaper.crop(layer, self.wallpaperStyle)
                Wallpaper.contrast(layer, self.wallpaperStyle, self.Theme.Colors, self.ThemePreset)
            end
        end
        -- Both signals belong to the label and disconnect when it is destroyed.
        layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshCrop)
        layer:GetPropertyChangedSignal("IsLoaded"):Connect(refreshCrop)
    end
    self.wallpaperStyle = style
    layer.Image = image
    if self.LandscapeSidebar or self.Navigation.NarrowWidth then
        self.Relayout(self.Compact, self.LandscapeSidebar)
    end
    UI.Round(layer, parent:FindFirstChildOfClass("UICorner").CornerRadius.Offset)
    layer.Parent = parent
    self.Wallpaper = layer
    Wallpaper.crop(layer, style)
    Wallpaper.contrast(layer, style, self.Theme.Colors, self.ThemePreset)
    if style.Base then
        return self:SetTheme({})
    elseif base then
        return self:_applyTheme(base, true, self.ThemePreset)
    end
    return true
end

function Window:SetLogo(identifier, color)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local settings = table.clone(self.BrandSettings)
    if identifier == false then
        settings.Enabled = false
    else
        settings.Icon, settings.IconColor = identifier, color
    end
    return self:_applyBranding(settings)
end

function Window:SetBranding(options)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local ok, settings = pcall(Branding.Validate, options)
    if not ok then
        return false, tostring(settings)
    end
    return self:_applyBranding(settings)
end

function Window:_applyBranding(settings)
    local brand = self.Brand
    if settings.Title == "" or (settings.Title == nil and brand.DefaultTitle == "") then
        settings.Title = false
    end
    if settings.Subtitle == "" or (settings.Subtitle == nil and brand.DefaultSubtitle == "") then
        settings.Subtitle = false
    end
    local previousSize = brand.Size
    brand.Size = settings.IconSize
    local ok, reason = Branding.Set(self, brand, if settings.Enabled then settings.Icon else nil, settings.IconColor)
    if not ok then
        brand.Size = previousSize
        return false, reason
    end
    local hadBranding = self.BrandSettings
        and (self.BrandSettings.Enabled or self.BrandSettings.Title ~= false or self.BrandSettings.Subtitle ~= false)
    self.BrandSettings = settings
    brand.Parent.Visible = settings.Enabled and not self.CondensedSidebar
    brand.Parent.Size = UDim2.fromOffset(settings.Size, settings.Size)
    brand.Parent.BackgroundColor3 = settings.BackgroundColor
    brand.Parent.BackgroundTransparency = settings.BackgroundTransparency
    brand.Stone.Size = UDim2.fromOffset(math.floor(settings.IconSize * 0.84), settings.IconSize)
    brand.Stone.AnchorPoint = Vector2.new(0.5, 0.5)
    brand.Stone.Position = UDim2.fromScale(0.5, 0.5)
    local offset = if settings.Enabled then 23 + settings.Size else 14
    brand.Title.Visible = settings.Title ~= false and not self.CondensedSidebar
    brand.Subtitle.Visible = settings.Subtitle ~= false and not self.CondensedSidebar
    brand.Title.Text = if settings.Title == false then "" else settings.Title or brand.DefaultTitle
    brand.Subtitle.Text = if settings.Subtitle == false then "" else settings.Subtitle or brand.DefaultSubtitle
    brand.Title.Position = UDim2.fromOffset(offset, if settings.Subtitle == false then 68 else 60)
    brand.Subtitle.Position = UDim2.fromOffset(offset, if settings.Title == false then 73 else 86)
    brand.Title.Size = UDim2.new(1, -offset - 12, 0, 26)
    brand.Subtitle.Size = UDim2.new(1, -offset - 12, 0, if self.LandscapeSidebar then 26 else 16)
    self.LogoIdentifier = if settings.Enabled then settings.Icon else nil
    self.LogoColor = settings.IconColor
    if self.MobileLauncher then
        self.MobileLauncher:RefreshLogo()
    end
    local hasBranding = settings.Enabled or settings.Title ~= false or settings.Subtitle ~= false
    if self.Relayout and (hadBranding ~= hasBranding or self.Navigation.NarrowWidth) then
        self.Relayout(self.Compact == true, self.LandscapeSidebar == true)
    end
    return true
end

function Window:SetWindowControls(options)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local ok, settings = pcall(Chrome.Validate, options)
    if not ok then
        return false, tostring(settings)
    end
    self.ReplaceChrome(settings)
    return true
end

function Window:SetMobileLauncherMode(mode)
    return self.MobileLauncher:SetMode(mode)
end

function Window:SetLauncher(options)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    local ok, config = pcall(Launcher.Validate, options)
    if not ok then
        return false, tostring(config)
    end
    for _, icon in ipairs({ config.Topbar.Icon, config.Floating.Icon or "Monolith" }) do
        if icon ~= "Monolith" then
            local descriptor, reason = self.Icons:Resolve(icon)
            if not descriptor then
                return false, reason
            end
        end
    end
    self.VisibilityKey = config.Key
    self.Launcher:Apply(config)
    return true
end

function Window:SetLauncherVisible(visible)
    if self.Scope.closed or type(visible) ~= "boolean" then
        return false, "Expected a boolean on a live window"
    end
    if not visible and not self:IsVisible() and not Launcher.ShortcutAvailable(self.VisibilityKey) then
        return false, "Restore the window before disabling its last launcher"
    end
    self.Launcher.Enabled = visible
    self.Launcher:Refresh()
    return true
end

function Window:SetVisibilityKeybind(key)
    if self.Scope.closed or self.Destroying then
        return false, "Window is destroyed"
    end
    if key == false or key == nil then
        if not self:IsVisible() and not self.Launcher:CanRestore() then
            return false, "Restore the window before disabling its last shortcut"
        end
        self.VisibilityKey = nil
        return true
    end
    local chord = Keybinds.Normalize(key)
    if not chord then
        return false, "Invalid visibility shortcut"
    end
    self.VisibilityKey = chord
    return true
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
            self.Closing = true
            self:_closeModal()
            self:_closePopup()
            self.Overlay.Visible = false
            self.Root.Interactable = false
            self.Motion:Play(
                self.Scope,
                "Window",
                self.Root,
                { Position = self.Root.Position + UDim2.fromOffset(0, self.Motion.Settings.WindowOffset) },
                function()
                    self:Destroy()
                end,
                "WindowFrame"
            )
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
    if self.Keybinds then
        self.Keybinds:Promote()
    end
    return true
end

function Window:IsFocused()
    local group = self.FocusGroup
    for index = #group, 1, -1 do
        local window = group[index]
        if not window.Scope.closed and window:IsVisible() then
            return window == self
        end
    end
    return false
end

function Window:AcquireModal(close)
    if type(close) ~= "function" or not self:Focus() or self.Modal or not self:IsVisible() then
        return nil, "A modal is already active or the window is unavailable"
    end
    self:_closePopup()
    if self.Scope.closed or self.Destroying then
        return nil, "Window is destroyed"
    end
    self.Modal = close
    self.Notifications:_layout()
    if self.Keybinds then
        self.Keybinds:Cancel()
    end
    if self.Scope.closed or self.Destroying or self.Modal ~= close then
        return nil, "Window is unavailable"
    end
    return function()
        if self.Modal == close then
            self.Modal = nil
            self.Notifications:_advance()
        end
    end
end

function Window:_closeModal()
    local close = self.Modal
    self.Modal = nil
    if close then
        local ok, reason = pcall(close)
        self.Notifications:_advance()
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
    local previousSize, previousPosition = self.Root.Size, self.Root.Position
    local data = self:GetGeometry()
    if data.Maximized == maximized then
        return true
    end
    data.Maximized = maximized
    local accepted, reason = self:SetGeometry(data)
    if accepted and self:IsVisible() and not self.Compact and self.Motion:Enabled("Window") then
        local size, position = self.Root.Size, self.Root.Position
        self.Root.Size, self.Root.Position = previousSize, previousPosition
        self.Motion:Play(self.Scope, "Window", self.Root, { Position = position, Size = size }, nil, "WindowFrame")
    end
    return accepted, reason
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
    self.Notifications:_layout()
    if previous and previous ~= close then
        previous()
    end
    return self.Popup == close
end

function Window:UntrackPopup(close)
    if self.Popup == close then
        self.Popup = nil
        self.Notifications:_advance()
    end
end

function Window:_closePopup()
    local close = self.Popup
    self.Popup = nil
    if close then
        close()
        self.Notifications:_advance()
    end
end

function Window:IsVisible()
    return self.Visible and not self.Closing and not self.Scope.closed
end

function Window:SetVisible(visible)
    if self.Scope.closed or self.Destroying or self.Closing or type(visible) ~= "boolean" then
        return false
    end
    if
        not visible
        and not Launcher.ShortcutAvailable(self.VisibilityKey)
        and self.Launcher
        and not self.Launcher:CanRestore()
    then
        return false, "Enable a launcher or a keyboard shortcut before minimizing"
    end
    if self.Visible == visible then
        return true
    end
    if visible then
        if not self:Focus() or self.Scope.closed then
            return false
        end
    else
        -- Keep IsVisible false while close callbacks can try to acquire another modal.
        self.Closing = true
        if self.Keybinds then
            self.Keybinds:Cancel()
        end
        self:_setDrawer(false)
        self:_closeModal()
        self:_closePopup()
        self.Closing = false
        if self.Scope.closed or self.Destroying then
            return false
        end
    end
    local root = self.Root
    local position = self.Geometry.FramePosition
    self.Visible = visible
    self.Motion:Cancel("WindowFrame")
    root.Size = self.Geometry.FrameSize
    root.Interactable = visible
    self.Overlay.Visible = visible
    if visible then
        local transition = if root.Visible then "Window" else "WindowOpen"
        if not root.Visible and self.Motion:Enabled(transition) then
            root.Position = position + UDim2.fromOffset(0, self.Motion.Settings.WindowOffset)
        end
        root.Visible = true
        self.Motion:Play(self.Scope, transition, root, { Position = position }, nil, "WindowFrame")
    else
        self.Motion:Play(
            self.Scope,
            "Window",
            root,
            { Position = position + UDim2.fromOffset(0, self.Motion.Settings.WindowOffset) },
            function()
                root.Visible = false
                root.Position = position
            end,
            "WindowFrame"
        )
    end
    if self.Launcher then
        self.Launcher:Refresh()
    end
    return true
end

function Window.PageVisible(section, allowUnfocused)
    if
        not section.Tab.Page.Visible
        or section.Window.Modal
        or not section.Window:IsVisible()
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
    assert(tab and tab.Window == self and tab.Page, "Expected a tab in this window")
    if self.Scope.closed or self.Active == tab or not self.Navigation:Available(tab) or self.Modal then
        return false
    end
    for i = #self.History, self.Cursor + 1, -1 do
        self.History[i] = nil
    end
    -- History is also available programmatically when the title buttons are hidden.
    if #self.History >= HISTORY_LIMIT then
        table.remove(self.History, 1)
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

function Window:_pageSize()
    return UDim2.new(1, -self.ContentX - (self.PageRight or 13), 1, -(self.PageTop or 67) - (self.PageBottom or 11))
end

function Window:_fitFocusedInput(reset)
    local active = self.Active
    if not active or self.Scope.closed then
        return
    end
    local page = active.Page
    local normal = self:_pageSize()
    local focused = not reset and Input:GetFocusedTextBox()
    if
        not focused
        or not focused:IsDescendantOf(page)
        or not Input.OnScreenKeyboardVisible
        or Input.OnScreenKeyboardSize.Y <= 0
    then
        if self.KeyboardPage then
            self.KeyboardPage.Size = normal
            self.KeyboardPage = nil
        end
        return
    end
    local keyboard = Input.OnScreenKeyboardPosition.Y
    local inset = GuiService:GetGuiInset()
    local pageY = page.AbsolutePosition.Y + inset.Y
    local rootBottom = self.Root.AbsolutePosition.Y + self.Root.AbsoluteSize.Y + inset.Y
    local scale = self.Geometry and self.Geometry.Scale.Scale or 1
    if keyboard <= pageY or scale <= 0 then
        return
    end
    self.KeyboardPage = page
    local covered = math.max(0, rootBottom - keyboard + 8)
    local usable = math.max(40, keyboard - pageY - 8)
    local height = math.min(covered, math.max(0, rootBottom - pageY - usable)) / scale
    page.Size = normal - UDim2.fromOffset(0, height)
    local bottom = focused.AbsolutePosition.Y + focused.AbsoluteSize.Y + inset.Y + 8
    if bottom > keyboard then
        local maximum = math.max(0, page.AbsoluteCanvasSize.Y - page.AbsoluteWindowSize.Y)
        page.CanvasPosition =
            Vector2.new(page.CanvasPosition.X, math.min(maximum, page.CanvasPosition.Y + (bottom - keyboard) / scale))
    end
end

function Window:_setDrawer(open)
    local previous = self.DrawerOpen
    self.DrawerOpen = self.UseDrawer == true and open
    self.Rail.Visible = not self.HideRail and (not self.UseDrawer or self.DrawerOpen)
    self.DrawerScrim.Visible = self.DrawerOpen
    if self.DrawerOpen and not previous then
        self.Motion:Enter(
            self.Scope,
            "Navigation",
            self.Rail,
            UDim2.fromOffset(-self.Motion.Settings.NavigationOffset, 0)
        )
    elseif previous and not self.DrawerOpen then
        self.Motion:Cancel(self.Rail)
        self.Rail.Position = UDim2.fromOffset(8, if self.UseDrawer then self.DrawerTop or 54 else 8)
    end
end

function Window:_show(tab)
    if self.Keybinds then
        self.Keybinds:Cancel()
    end
    self:_closePopup()
    if self.Scope.closed then
        return
    end
    local previous = self.Active
    self:_fitFocusedInput(true)
    self.Active = tab
    if self.Notifications then
        self.Notifications.Reposition()
    end
    for _, entry in ipairs(self.Tabs) do
        entry.Page.Visible = entry == tab
        entry.Paint()
    end
    local position = UDim2.fromOffset(self.ContentX, self.PageTop or 67)
    if previous and previous ~= tab then
        self.Motion:Cancel(previous.Page)
        previous.Page.Position = position
    end
    if tab and previous and previous ~= tab then
        tab.Page.Position = position
        self.Motion:Enter(tab.Scope, "Navigation", tab.Page, UDim2.fromOffset(0, self.Motion.Settings.NavigationOffset))
    end
    self.Title.Text = if tab then tab.Title else ""
    if self.LandscapeSidebar then
        self.Navigation:Reveal(tab)
    end
    if self.Compact and tab then
        self:_setDrawer(false)
    end
    for button, enabled in pairs({
        [self.Back] = self:_historyIndex(-1) ~= nil,
        [self.Forward] = self:_historyIndex(1) ~= nil,
    }) do
        button.Interactable = enabled
        UI.TintIcon(
            button.Symbol,
            self.Theme:Color("MutedIcon", self.Theme:Color("Muted", C.Muted)),
            if enabled then 0 else 0.58
        )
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

function Window:CreateGroup(options)
    return self.Navigation:CreateGroup(nil, options)
end

function Window:SetSidebarSearch(query)
    assert(type(query) == "string", "Search query must be a string")
    self.Navigation.Query = query:lower():match("^%s*(.-)%s*$")
    self.Navigation:Refresh()
end

function Window:_createTab(options, parent)
    self.Navigation:Validate(parent, options)
    local tab = setmetatable({ Window = self, Title = options.Title, order = 0, Scope = Scope.new() }, Tab)
    local button = UI.ButtonBase(self.Nav, "", RAIL - 18, 43)
    UI.Round(button, 8)
    tab.Scope:Connect(button.Activated, function()
        if not self:SelectTab(tab) and self.Compact and self.Active == tab then
            self:_setDrawer(false)
        end
    end)
    button.Name = options.Title
    button.BackgroundTransparency = 1
    button.Size = UDim2.new(1, 0, 0, 43)
    local indexMark = UI.Frame(button, 0, 0, 3, 18, C.Accent, 1)
    indexMark.Name = "SelectionIndex"
    indexMark.AnchorPoint = Vector2.new(0.5, 0.5)
    local label = UI.Label(button, options.Title, 13, 1, RAIL - 66, 42, 18)
    label.TextTruncate = Enum.TextTruncate.AtEnd
    local tile, icon
    local function setIcon(identifier)
        if identifier == nil or identifier == false or self.Navigation.IconLayout == "None" then
            if tile then
                tile:Destroy()
                tile, icon = nil, nil
            end
            tab.HasIcon = false
            return true
        end
        if type(identifier) ~= "number" and type(identifier) ~= "string" then
            return false, "Expected an icon identifier or image asset ID"
        end
        local nextTile = UI.Frame(button, 10, 0, 24, 24, Color3.fromHex("313C4A"), 6)
        nextTile.Name = "NavigationIcon"
        local nextIcon = self.Icons:CreateInterface(nextTile, identifier, C.Muted, 16, true)
        if not nextIcon then
            nextTile:Destroy()
            return false, "Unknown navigation icon"
        end
        if tile then
            tile:Destroy()
        end
        tile, icon, tab.HasIcon = nextTile, nextIcon, true
        return true
    end
    setIcon(options.Icon)
    tab.ReplaceIcon = setIcon
    tab.UpdateIndent = function(indent, reserve)
        label.TextSize = if self.CondensedSidebar then 15 elseif self.LandscapeSidebar then 16 else 18
        local x = indent + (if tile or reserve then 41 else 13)
        label.Position = UDim2.fromOffset(x, 1)
        label.Size = UDim2.new(1, -x - 8, 1, -2)
        if tile then
            tile.AnchorPoint = Vector2.new(0, 0.5)
            tile.Position = UDim2.new(0, indent + 10, 0.5, 0)
        end
    end
    local hovered, pressed, focused = false, false, false
    local wasSelected
    local function paint()
        local selected = self.Active == tab
        local transition = if selected ~= wasSelected then "Navigation" elseif pressed then "Press" else "Hover"
        wasSelected = selected
        local theme = self.Theme
        local highlight = hovered or focused or pressed
        indexMark.Visible = selected or focused
        indexMark.BackgroundColor3 = if focused then theme:Color("Focus", theme.Colors.Accent) else theme.Colors.Accent
        indexMark.Size = if self.HorizontalNavigation then UDim2.fromOffset(24, 3) else UDim2.fromOffset(3, 18)
        indexMark.Position = if self.HorizontalNavigation then UDim2.new(0.5, 0, 1, -2) else UDim2.new(0, 3, 0.5, 0)
        local color = if pressed
            then theme:Color("Pressed", C.Hover)
            elseif selected then theme:Color("Selected", C.Hover)
            elseif highlight then theme:Color("Hover", C.Hover)
            else theme:Color("Control", C.Control)
        self.Motion:Play(tab.Scope, transition, button, {
            BackgroundColor3 = color,
            BackgroundTransparency = if selected
                then (if highlight then 0.02 else 0.16)
                elseif highlight then 0.48
                else 1,
        })
        local text = theme:Color("Text", C.Text)
        label.TextColor3 = if selected
            then theme:Color("SelectedText", text)
            elseif highlight then text
            else theme:Color("Muted", C.Muted)
        label.FontFace = if selected then UI.Bold else UI.Font
        label.TextTransparency = if button.Interactable then 0 else 0.42
        if tile then
            tile.BackgroundTransparency = 1
            local ink = if selected then theme.Colors.Accent else theme:Color("Icon", C.Muted)
            UI.TintIcon(icon, ink, label.TextTransparency)
        end
    end
    tab.Paint = paint
    self.Theme:BindColors(tab.Scope, nil, paint)
    tab.Scope:Connect(button.MouseEnter, function()
        hovered = true
        paint()
    end)
    tab.Scope:Connect(button.MouseLeave, function()
        hovered, pressed = false, false
        paint()
    end)
    tab.Scope:Connect(button.SelectionGained, function()
        focused = true
        paint()
    end)
    tab.Scope:Connect(button.SelectionLost, function()
        focused, pressed = false, false
        paint()
    end)
    UI.BindPress(tab.Scope, button, function(down)
        if pressed ~= down then
            pressed = down
            paint()
        end
    end)
    paint()
    button.LayoutOrder = #self.Tabs
    tab.Button = button
    tab.Page = UI.New("ScrollingFrame", self.Root, {
        Name = options.Title,
        Position = UDim2.fromOffset(self.ContentX, self.PageTop or 67),
        Size = self:_pageSize(),
        Visible = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = C.Muted,
        ScrollBarImageTransparency = 0.5,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    })
    UI.BindScrollIndicator(tab.Scope, tab.Page, self)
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

function Tab:SetIcon(identifier)
    if self.Scope.closed then
        return false, "Tab is destroyed"
    end
    local ok, reason = self.ReplaceIcon(identifier)
    if ok then
        self.Window.Navigation:Refresh()
    end
    return ok, reason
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
    props.Title = options.Title or "Section"
    props.Header = if options.Header == nil then options.Title ~= nil else options.Header
    props.LayoutOrder = order
    local style = Appearance.Combine(
        options.ParentSection and options.ParentSection.Style,
        options.Appearance and Appearance.Style(options.Appearance)
    )
    local expand
    local scope = Scope.new()
    if options.Collapsible and props.Header then
        props.Actions = table.clone(props.Actions or {})
        local button = UI.Button(scope, nil, "", function()
            expand()
        end, 28, 28)
        expand = button
        table.insert(props.Actions, button)
    end
    local composition = Components.Section(parent, props, tab.Window.Material)
    local theme = tab.Window.Theme
    local localSurface
    local function paintHeader()
        local current = tab.Window.Appearance:Get("Section", style)
        local colors = tab.Window.Appearance:Overrides("Section", style).Colors
        if not props.Theme and localSurface ~= colors.Section then
            localSurface = colors.Section
            Material.apply(composition.Body, "Section", tab.Window.Material, localSurface)
        end
        if composition.Label then
            composition.Label.SetTextColors(colors.Text or theme.Colors.Text, colors.Muted or theme.Colors.Muted)
            composition.Label.SetIconColor(colors.Icon or theme.Colors.Icon)
            composition.Label.SetTypography(current.Typography)
        end
        if current.Geometry.Radius then
            UI.Round(composition.Body, current.Geometry.Radius)
        end
    end
    tab.Window.Appearance:Bind(scope, paintHeader)
    theme:BindColors(scope, { Text = true, Muted = true, Icon = true }, paintHeader)
    local section = setmetatable({
        Window = tab.Window,
        Tab = tab,
        Scope = scope,
        Root = composition.Root,
        Body = composition.Body,
        Style = style,
        Actions = composition.Actions,
        order = 0,
    }, Section)
    section.ParentSection = options.ParentSection
    tab.Window.Sections[composition.Root] = section
    if expand then
        local button = expand
        local icon = tab.Window.Icons:CreateInterface(button, "lucide:chevron-down", C.Muted)
        section.CollapseIcon = icon
        local function paintCollapse(colors)
            UI.TintIcon(icon, colors.MutedIcon or colors.Muted or C.Muted)
            UI.StyleButton(
                button,
                colors.Control or C.Control,
                colors.Hover or C.Hover,
                colors.Pressed or C.Edge,
                tab.Window.Motion
            )
        end
        theme:BindColors(
            scope,
            { MutedIcon = true, Muted = true, Control = true, Hover = true, Pressed = true },
            paintCollapse
        )
        paintCollapse(theme.Colors)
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

function Tab:Content(render)
    assert(not self.Scope.closed and type(render) == "function", "Expected a live tab and a render function")
    self.order += 1
    local scope = Scope.new()
    self.Scope:Own(scope)
    local container = UI.Frame(self.Page, 0, 0, 0, 0)
    container.Name = "CustomContent"
    container.LayoutOrder = self.order
    container.Size = UDim2.fromScale(1, 0)
    container.AutomaticSize = Enum.AutomaticSize.Y
    scope:Give(function()
        container:Destroy()
    end)
    local ok, cleanup = pcall(render, container, scope)
    if not ok then
        scope:Destroy()
        error(cleanup, 0)
    end
    if type(cleanup) == "function" then
        scope:Give(cleanup)
    end
    return container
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
    local props = table.clone(options)
    props.ParentSection = self
    local root = Components.Container(self.Body)
    -- Nested sections paint their own themed surface. Keep only the wrapper padding.
    root.BackgroundTransparency = 1
    root.LayoutOrder = order
    local ok, section = pcall(addSection, self.Scope, root, self.Tab, props, 0)
    if not ok then
        root:Destroy()
        error(section, 0)
    end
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
    local previous = self.Collapsed
    self.Collapsed = collapsed
    self.Body.Visible = not collapsed
    if self.CollapseIcon then
        local rotation = if collapsed then -90 else 0
        if previous == nil then
            self.CollapseIcon.Rotation = rotation
        else
            self.Window.Motion:Play(self.Scope, "Navigation", self.CollapseIcon, { Rotation = rotation })
        end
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
        Style = self.Style,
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

local function themedRow(section, options, create)
    local props = table.clone(options)
    props.Icons = section.Window.Icons
    props.LayoutOrder = section:NextOrder()
    local row = create(section.Body, props)
    if not props.Theme then
        local theme = section.Window.Theme
        local scope = Scope.new()
        section.Scope:Own(scope)
        scope:Connect(row.Root.Destroying, function()
            scope:Destroy()
        end)
        local base = row.Root.BackgroundColor3
        if row.Value then
            UI.Finish(row.Root, section.Window, true)
        end
        local function paint()
            local colors = section.Style and section.Style.Colors
            local function color(role, fallback)
                return (colors and colors[role]) or theme:Color(role, fallback)
            end
            local text, muted = color("Text", C.Text), color("Muted", C.Muted)
            row.Label.SetTextColors(text, muted)
            row.Label.SetIconColor(color("Icon", muted))
            UI.TintIcon(row.Disclosure, color("MutedIcon", muted))
            if row.Value then
                row.Value.TextColor3 = text
            end
            if row.Divider then
                row.Divider.BackgroundColor3 = color("Separator", C.Rule)
            end
            row.Root.BackgroundColor3 = color(if row.Value then "Control" else "Group", base)
        end
        theme:BindColors(
            scope,
            { Text = true, Muted = true, Icon = true, MutedIcon = true, Control = true, Group = true, Separator = true },
            paint
        )
        paint()
    end
    return row
end

function Section:Row(options)
    return themedRow(self, options, Components.Row)
end

function Section:NavigationRow(options)
    return themedRow(self, options, Components.NavigationRow)
end

function Section:Statistic(options)
    return themedRow(self, options, Components.Statistic)
end

function Section:Container(render)
    local order = self:NextOrder()
    local container = Components.Container(self.Body, render)
    container.LayoutOrder = order
    -- A renderer which supplies its own fill owns that choice across theme changes.
    local base = Components.Tokens.Raised
    if container.BackgroundColor3 == base and container.Parent then
        local theme, scope = self.Window.Theme, Scope.new()
        self.Scope:Own(scope)
        scope:Connect(container.Destroying, function()
            scope:Destroy()
        end)
        local applied = base
        local function paint()
            if container.BackgroundColor3 ~= applied then
                scope:Destroy()
                return
            end
            container.BackgroundColor3 = (self.Style and self.Style.Colors.Control) or theme:Color("Control", base)
            applied = container.BackgroundColor3
        end
        theme:BindColors(scope, { Control = true }, paint)
        paint()
    end
    return container
end

function Section:Destroy()
    self.Scope:Destroy()
end

return Window
