local Applications = {}
local players = game:GetService("Players")

local function preferences(page, window, title)
    local section = page:Section({ Title = title, Header = title ~= nil })
    local motion = section:Toggle({
        Id = "reduced-motion",
        Title = "Reduce motion",
        Default = false,
        Callback = function(enabled)
            window:SetReducedMotion(enabled)
        end,
    })
    local fieldOfView = section:Slider({
        Id = "field-of-view",
        Title = "Field of view",
        Min = 55,
        Max = 100,
        Default = 70,
        Suffix = "°",
        Callback = function(value)
            local camera = workspace.CurrentCamera
            if camera then
                camera.FieldOfView = value
            end
        end,
    })
    return section, motion, fieldOfView
end

local function themePicker(section, window, preset)
    section:Dropdown({
        Id = "theme",
        Title = "Theme",
        Options = { "Graphite", "Midnight", "Slate", "Light", "OLED", "HighContrastDark" },
        Default = preset,
        Labels = { HighContrastDark = "High Contrast Dark" },
        Callback = function(value)
            window:UseTheme(value)
        end,
    })
end

local function configurations(page, window)
    local section = page:Section({ Title = "Local presets", Description = "Presets last for this session." })
    local name = section:Input({ Title = "Preset name", Default = "Default", MaxLength = 32 })
    local function result(ok, message)
        window:Notify({
            Title = if ok then message else "Check the preset name",
            Kind = if ok then "Success" else "Warning",
        })
    end
    section:Button({
        Title = "Save current settings",
        Text = "Save",
        Variant = "Primary",
        Callback = function()
            result(window.Profiles:Save(name:GetValue()), "Preset saved")
        end,
    })
    section:Button({
        Title = "Restore a preset",
        Text = "Load",
        Callback = function()
            result(window.Profiles:Load(name:GetValue()), "Preset loaded")
        end,
    })
    section:Button({
        Title = "Remove a preset",
        Text = "Delete",
        Variant = "Destructive",
        Callback = function()
            window:Dialog({
                Title = "Delete preset?",
                Description = "The saved settings for this preset will be removed.",
                Actions = {
                    {
                        Id = "delete",
                        Variant = "Destructive",
                        Title = "Delete",
                        Callback = function()
                            result(window.Profiles:Delete(name:GetValue()), "Preset deleted")
                        end,
                    },
                    { Id = "cancel", Title = "Cancel" },
                },
            })
        end,
    })
end

local function windowSettings(page, window)
    local chrome = page:Section({ Title = "Window" })
    chrome:Toggle({
        Title = "Maximize window",
        Callback = function(enabled)
            window:SetMaximized(enabled)
        end,
    })
    chrome:Dropdown({
        Title = "Window controls",
        Options = { "TrafficLights", "Minimal", "Windows" },
        Default = "TrafficLights",
        Labels = { TrafficLights = "Traffic Lights" },
        Callback = function(style)
            window:SetWindowControls({ Style = style })
        end,
    })
    local interface = page:Section({ Title = "Interface" })
    interface:Dropdown({
        Title = "Row spacing",
        Options = { "Compact", "Comfortable" },
        Default = "Comfortable",
        Callback = function(density)
            window:SetAppearance({ Density = density })
        end,
    })
    interface:Toggle({
        Title = "Larger labels",
        Callback = function(enabled)
            window:SetAppearance({ Typography = { Size = if enabled then 19 else 16 } })
        end,
    })
    interface:Slider({
        Title = "Panel corners",
        Min = 8,
        Max = 22,
        Default = 18,
        Callback = function(radius)
            window:SetAppearance({ Geometry = { Radius = radius } })
        end,
    })
    interface:Button({
        Title = "Hide window",
        Text = "Hide",
        Callback = function()
            window:Minimize()
        end,
    })
end

local function sessionHeading(tab, window, player)
    tab:Content(function(host, scope)
        host.Name = "SessionHeading"
        host.AutomaticSize = Enum.AutomaticSize.None
        host.Size = UDim2.new(1, 0, 0, 59)
        local title = Instance.new("TextLabel")
        title.Name = "SessionTitle"
        title.Text = "Game settings"
        title.Font = Enum.Font.BuilderSansBold
        title.TextSize = 31
        title.Position = UDim2.fromOffset(12, 1)
        title.Size = UDim2.new(1, -24, 0, 38)
        title.BackgroundTransparency = 1
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTruncate = Enum.TextTruncate.AtEnd
        title.Parent = host
        local summary = Instance.new("TextLabel")
        summary.Name = "LocalPlayerSummary"
        summary.Text = if player then string.format("%s  ·  @%s", player.DisplayName, player.Name) else "Local preview"
        summary.Font = Enum.Font.BuilderSans
        summary.TextSize = 15
        summary.Position = UDim2.fromOffset(13, 37)
        summary.Size = UDim2.new(1, -26, 0, 22)
        summary.BackgroundTransparency = 1
        summary.TextXAlignment = Enum.TextXAlignment.Left
        summary.TextTruncate = Enum.TextTruncate.AtEnd
        summary.Parent = host
        window:BindTheme(scope, function(colors)
            title.TextColor3 = colors.Text or Color3.fromHex("F2F3F6")
            summary.TextColor3 = colors.Muted or Color3.fromHex("B0B7C4")
        end)
    end)
end

function Applications.Hub(Monolith, parent, options)
    local window = Monolith.CreateWindow(parent, {
        Title = "Monolith Hub",
        Size = options.Size or Vector2.new(930, 614),
        ThemePreset = "Graphite",
        Theme = { Accent = Color3.fromHex("9AACFF") },
        Navigation = { SidebarWidth = 209, GroupSpacing = 8 },
        Branding = { Title = "Monolith", Subtitle = "Game settings" },
        Appearance = { Density = "Compact" },
    })
    local gameGroup = window:CreateGroup({ Title = "Game", Spacing = 0 })
    local main = gameGroup:CreateTab({ Title = "Overview", Icon = "lucide:house" })
    local visuals = gameGroup:CreateTab({ Title = "Visuals", Icon = "lucide:sun" })
    local roster = gameGroup:CreateTab({ Title = "Players", Icon = "lucide:list" })
    local utilities = gameGroup:CreateTab({ Title = "Utilities", Icon = "lucide:sliders-horizontal" })
    local settingsGroup = window:CreateGroup({ Title = "Preferences", Divider = true })
    local themes = settingsGroup:CreateTab({ Title = "Themes", Icon = "lucide:palette" })
    local accessibility = settingsGroup:CreateTab({ Title = "Accessibility", Icon = "lucide:activity" })
    local presets = settingsGroup:CreateTab({ Title = "Presets", Icon = "lucide:folder-open" })
    local settings = settingsGroup:CreateTab({ Title = "Settings", Icon = "lucide:settings" })

    local player = players.LocalPlayer
    sessionHeading(main, window, player)
    local overview = main:Section({ Title = "Session" })
    overview:Button({
        Title = "Players in server",
        Description = string.format("%d of %d connected", #players:GetPlayers(), players.MaxPlayers),
        Text = "View",
        Callback = function()
            window:SelectTab(roster)
        end,
    })
    preferences(main, window, "Display")
    local interface = main:Section({ Title = "Your setup" })
    interface:NavigationRow({
        Title = "Interface colors",
        Description = "Accent and theme",
        OnActivated = function()
            window:SelectTab(visuals)
        end,
    })
    interface:NavigationRow({
        Title = "Presets",
        Description = "Save or restore settings",
        OnActivated = function()
            window:SelectTab(presets)
        end,
    })
    local display = visuals:Section({ Title = "HUD accent" })
    local accent = display:ColorPicker({
        Id = "accent",
        Title = "Interface accent",
        Default = Color3.fromHex("9AACFF"),
        Callback = function(value)
            window:SetTheme({ Accent = value.Color })
        end,
    })
    display:Button({
        Title = "Default accent",
        Text = "Reset",
        Callback = function()
            accent:SetValue(Color3.fromHex("9AACFF"))
        end,
    })
    local rows = {}
    for _, member in ipairs(players:GetPlayers()) do
        table.insert(rows, { name = member.DisplayName, username = "@" .. member.Name })
    end
    roster:Section({ Title = "Server roster" }):DataTable({
        Title = "Players",
        Columns = { { Id = "name", Title = "Display name" }, { Id = "username", Title = "Username" } },
        Rows = rows,
    })

    local function connectionDetails()
        window:Dialog({
            Title = "Server details",
            Description = string.format("%d / %d players", #players:GetPlayers(), players.MaxPlayers),
            Icon = "lucide:list",
            Actions = { { Id = "done", Title = "Done" } },
        })
    end
    local tools = utilities:Section({ Title = "Session tools" })
    tools:Button({ Title = "Server details", Text = "View", Callback = connectionDetails })
    tools:Keybind({ Title = "Open server details", Default = "Ctrl + I", OnPressed = connectionDetails })
    themePicker(themes:Section({ Title = "Appearance" }), window, "Graphite")
    configurations(presets, window)
    presets:Section({ Title = "Current session" }):NavigationRow({
        Title = "Display preferences",
        Description = "Adjust motion and field of view before saving.",
        OnActivated = function()
            window:SelectTab(main)
        end,
    })
    windowSettings(settings, window)
    accessibility:Section({ Title = "Accessibility" }):Toggle({
        Title = "High contrast",
        Callback = function(enabled)
            window:UseTheme(if enabled then "HighContrastDark" else "Graphite")
        end,
    })

    local pages = {
        Main = main,
        Visuals = visuals,
        Players = roster,
        Utilities = utilities,
        Themes = themes,
        Accessibility = accessibility,
        Configurations = presets,
        Settings = settings,
    }
    if pages[options.Page] then
        window:SelectTab(pages[options.Page])
    end
    if options.Overlay == "Dialog" then
        connectionDetails()
    elseif options.Overlay == "Color" then
        window:SelectTab(visuals)
        accent:Open()
    elseif options.Overlay == "Notification" then
        window:Notify({ Title = "Display settings updated", Kind = "Success", Icon = "lucide:check", Duration = 0 })
    end
    return window
end

function Applications.Compact(Monolith, parent)
    local window = Monolith.CreateWindow(parent, {
        Title = "Compact Hub",
        Size = Vector2.new(560, 300),
        MinSize = Vector2.new(560, 300),
        ThemePreset = "Light",
        Theme = { Accent = Color3.fromHex("326653") },
        Branding = { Enabled = false, Title = false, Subtitle = false },
        Navigation = { Mode = "Horizontal", IconLayout = "None", History = false },
        WindowControls = { Style = "Minimal", Maximize = { Enabled = false } },
        Appearance = { Density = "Compact", Geometry = { Radius = 13 } },
    })
    local main = window:CreateTab({ Title = "Overview" })
    local settings = window:CreateTab({ Title = "Settings" })
    local display, motion, fieldOfView = preferences(main, window)
    display:Button({
        Title = "Display defaults",
        Text = "Reset",
        Callback = function()
            motion:SetValue(false)
            fieldOfView:SetValue(70)
        end,
    })
    themePicker(settings:Section({ Header = false }), window, "Light")
    return window
end

function Applications.Minimal(Monolith, parent)
    local window = Monolith.CreateWindow(parent, {
        Title = "Minimal Window",
        Size = Vector2.new(560, 300),
        MinSize = Vector2.new(560, 300),
        ThemePreset = "OLED",
        Branding = { Enabled = false, Title = false, Subtitle = false },
        Navigation = { Mode = "None" },
        Launcher = { Mobile = { Enabled = false } },
        WindowControls = { Style = "None" },
    })
    window:CreateTab({ Title = "Minimal Window" }):Content(function(host, scope)
        host.AutomaticSize = Enum.AutomaticSize.None
        host.Size = UDim2.new(1, 0, 0, 105)
        local button = Instance.new("TextButton")
        button.Name = "ShowHints"
        button.Size = UDim2.new(1, 0, 0, 44)
        button.Text = "Hints: On"
        button.TextSize = 17
        button.Font = Enum.Font.BuilderSans
        button.AutoButtonColor = true
        button.Parent = host
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = button
        local hint = Instance.new("TextLabel")
        hint.Text = "Press K to hide or reopen this window."
        hint.TextSize = 15
        hint.Font = Enum.Font.BuilderSans
        hint.BackgroundTransparency = 1
        hint.Position = UDim2.fromOffset(0, 54)
        hint.Size = UDim2.new(1, 0, 0, 24)
        hint.Parent = host
        local enabled = true
        scope:Connect(button.Activated, function()
            enabled = not enabled
            button.Text = if enabled then "Hints: On" else "Hints: Off"
            hint.Visible = enabled
        end)
        window:BindTheme(scope, function(colors)
            button.TextColor3 = colors.Text or Color3.fromHex("F0F0F0")
            button.BackgroundColor3 = colors.Control or Color3.fromHex("202124")
            hint.TextColor3 = colors.Muted or Color3.fromHex("AEB0B7")
        end)
    end)
    return window
end

function Applications.Mobile(Monolith, parent, options)
    local window = Monolith.CreateWindow(parent, {
        Title = "Mobile Hub",
        Size = Vector2.new(650, 395),
        ThemePreset = "Midnight",
        Theme = { Accent = Color3.fromHex("80D6C4") },
        Branding = { Icon = "lucide:compass", Subtitle = false, BackgroundColor = Color3.fromHex("21413E") },
        Launcher = { Topbar = { Icon = "lucide:compass" } },
        CloseBehavior = "Hide",
        Navigation = { History = false, SidebarWidth = 172, IconLayout = "None" },
        Appearance = { Density = "Comfortable" },
    })
    local main = window:CreateTab({ Title = "Overview" })
    local themes = window:CreateTab({ Title = "Themes" })
    local settings = window:CreateTab({ Title = "Settings" })
    local display = preferences(main, window, "Display")
    display:Dropdown({
        Title = "Camera",
        Options = { "Classic", "First person" },
        Default = "Classic",
        Callback = function(mode)
            local player = players.LocalPlayer
            if player then
                player.CameraMode = if mode == "Classic"
                    then Enum.CameraMode.Classic
                    else Enum.CameraMode.LockFirstPerson
            end
        end,
    })
    themePicker(themes:Section({ Header = false }), window, "Midnight")
    windowSettings(settings, window)
    local appearance = settings:Section({ Title = "Interface color" })
    local tint = appearance:ColorPicker({
        Title = "Accent color",
        Callback = function(value)
            window:SetTheme({ Accent = value.Color })
        end,
    })
    if options.Page == "Settings" or options.Overlay == "Color" then
        window:SelectTab(settings)
    end
    if options.Overlay == "Color" then
        tint:Open()
    elseif options.Overlay == "Dialog" then
        window:Dialog({
            Title = "Restore display settings?",
            Description = "Your saved presets will remain available.",
            Actions = { { Id = "cancel", Title = "Cancel" }, { Id = "ok", Title = "Restore" } },
        })
    end
    return window
end

function Applications.Components(Monolith, parent, options)
    local window = Monolith.CreateWindow(parent, {
        Title = "Component Showcase",
        Size = options.Size or Vector2.new(860, 636),
        ThemePreset = "Graphite",
        Branding = { Title = "Monolith", Subtitle = "Components" },
        Navigation = { SidebarWidth = 186, History = false },
        Appearance = { Density = "Compact" },
    })
    local controls = window:CreateTab({ Title = "Controls", Icon = "lucide:sliders-horizontal" })
    local inputs = window:CreateTab({ Title = "Inputs", Icon = "lucide:keyboard" })
    local choices = window:CreateTab({ Title = "Selection", Icon = "lucide:list" })
    local data = window:CreateTab({ Title = "Data", Icon = "lucide:layers" })
    local media = window:CreateTab({ Title = "Media", Icon = "lucide:box" })
    local states = window:CreateTab({ Title = "Feedback", Icon = "lucide:bell" })
    local layout = window:CreateTab({ Title = "Layout", Icon = "lucide:layout-grid" })
    local audio = controls:Section({ Title = "Audio and display" })
    audio:Toggle({ Id = "music", Title = "Music", Default = true })
    audio:Checkbox({ Id = "shake", Title = "Screen shake", Default = false })
    audio:TriStateCheckbox({ Id = "voice", Title = "Party voice", Default = "mixed" })
    audio:Slider({ Id = "volume", Title = "Music volume", Min = 0, Max = 100, Default = 60, Suffix = "%" })
    audio:RangeSlider({ Id = "zoom", Title = "Zoom limits", Min = 0, Max = 60, Default = { Min = 12, Max = 40 } })
    local actions = controls:Section({ Title = "Actions" })
    actions:Button({
        Title = "Save current settings",
        Text = "Save",
        Variant = "Primary",
        Callback = function()
            if window.Profiles:Save("Session") then
                window:Notify({ Title = "Session saved", Kind = "Success" })
            end
        end,
    })
    actions:Button({
        Title = "Restore saved settings",
        Text = "Load",
        Callback = function()
            local ok = window.Profiles:Load("Session")
            window:Notify({ Title = if ok then "Session loaded" else "Save a session first" })
        end,
    })
    actions:Button({
        Title = "Remove saved settings",
        Text = "Delete",
        Variant = "Destructive",
        Callback = function()
            local ok = window.Profiles:Delete("Session")
            window:Notify({ Title = if ok then "Session removed" else "No saved session" })
        end,
    })
    actions:IconButton({
        Title = "Refresh players",
        ButtonIcon = "lucide:refresh-cw",
        Callback = function()
            window:Notify({ Title = "Player list refreshed" })
        end,
    })
    actions:Button({ Title = "Party invite", Text = "Invite", Disabled = true })

    local keys =
        inputs:Section({ Title = "Squad loadout", Description = "Choose a kit and leave a note for your party." })
    keys:TextInput({ Title = "Loadout name", Default = "Scout", MaxLength = 24 })
    keys:MultilineInput({ Title = "Party message", Default = "Meet at the west gate.\nI’ll bring the climbing gear." })
    keys:SearchField({ Title = "Search inventory", Placeholder = "Item name" })
    local match = inputs:Section({ Title = "Match settings" })
    match:NumberInput({ Title = "Look sensitivity", Min = 0, Max = 10, Default = 4 })
    match:Stepper({ Title = "Rounds", Min = 1, Max = 15, Default = 5 })
    match:Keybind({
        Title = "Open loadout",
        Default = "L",
        OnPressed = function()
            window:Notify({ Title = "Loadout shortcut" })
        end,
    })
    local picker =
        choices:Section({ Title = "Matchmaking", Description = "Choose a server and set who can join your party." })
    local region =
        picker:Dropdown({ Title = "Region", Options = { "Auto", "Americas", "Europe", "Asia" }, Default = "Europe" })
    picker:SearchableDropdown({ Title = "Map", Options = { "Crossroads", "Harbor", "Ruins", "Summit" } })
    picker:MultiSelect({ Title = "Game modes", Options = { "Solo", "Duo", "Squad" }, Default = { "Solo", "Duo" } })
    picker:SegmentedControl({ Title = "Camera", Options = { "Classic", "Follow" } })
    picker:RadioGroup({ Title = "Party access", Options = { "Friends", "Invite only" } })
    local color = choices:Section({ Title = "Player colors" })
    local crosshair = color:ColorPicker({
        Title = "Crosshair",
        Default = Color3.fromHex("A8BDFF"),
        Presets = { "#A8BDFF", "#80D6C4" },
    })
    color:GradientEditor({ Title = "Nameplate" })

    local inventory = data:Section({ Title = "Inventory" })
    local overview = inventory:Group({ Columns = 2, MinColumnWidth = 240 })
    local list = overview:Section({ Header = false })
    list:ListBox({ Title = "Loadouts", Options = { "Scout", "Builder", "Medic" } })
    overview
        :Section({ Header = false })
        :TreeView({
            Title = "Equipment",
            Nodes = {
                {
                    Id = "gear",
                    Title = "Gear",
                    Children = { { Id = "boots", Title = "Trail boots" }, { Id = "vest", Title = "Shield vest" } },
                },
            },
        })
        :SetExpanded("gear", true)
    inventory:DataTable({
        Title = "Items",
        Columns = { { Id = "name", Title = "Item" }, { Id = "count", Title = "Count" } },
        Rows = {
            { name = "Health pack", count = 3 },
            { name = "Shield", count = 2 },
            { name = "Climbing rope", count = 1 },
            { name = "Trail marker", count = 6 },
        },
    })
    local stats = data:Section({ Title = "Match stats" })
    stats:LineChart({ Title = "Ping", Default = { 22, 25, 33, 28, 27, 29 } })
    stats:BarChart({ Title = "Rounds won", Default = { 1, 2, 1, 3 } })

    local assets = media:Section({ Title = "Item preview" })
    local part = Instance.new("Part")
    part.Size = Vector3.new(2, 2, 2)
    part.Color = Color3.fromHex("7BA9DE")
    assets:Viewport({ Title = "Supply crate", Description = "Drag to orbit.", Object = part })
    part:Destroy()
    assets:Image({ Title = "Item icon", Image = "rbxassetid://70631241282259" })
    assets:ImageGallery({
        Title = "Item images",
        Images = { "rbxassetid://70631241282259", "rbxassetid://90196769916139" },
    })
    local scripting = media:Section({ Title = "Debug" })
    scripting:CodeViewer({
        Title = "Loadout config",
        Default = 'return { slot = "Scout", count = 3 }',
        Language = "luau",
        LineNumbers = true,
    })
    scripting:Console({ Title = "Game log", Height = 80 }):Append("Info", "Spawned at checkpoint")

    local feedback = states:Section({ Title = "Match status" })
    feedback:Badge({ Title = "Server", Default = "Connected" })
    feedback:Progress({ Title = "Map download", Default = 0.64 })
    feedback:Spinner({ Title = "Finding match" })
    feedback:EmptyState({ Title = "Party", Text = "No invites yet" })
    feedback:ErrorState({ Title = "Save failed", Text = "Check your connection and retry" })
    feedback:Button({
        Title = "Leave match",
        Text = "Leave",
        Callback = function()
            window:Dialog({ Title = "Leave match?", Actions = { { Id = "stay", Title = "Stay" } } })
        end,
    })

    local content = layout:Section({ Title = "Content", Collapsible = true })
    content:Heading({ Title = "Controls" })
    content:Label({ Title = "Bound to this window" })
    content:Paragraph({ Title = "Settings apply to the local player." })
    content:RichText({ Title = "<b>Tip</b>  Press L to open the loadout." })
    content:Row({ Title = "Rows support text and icons", Icon = "lucide:list" })
    content:NavigationRow({
        Title = "View inputs",
        OnActivated = function()
            window:SelectTab(inputs)
        end,
    })
    content:Statistic({ Title = "Slots", Value = "3" })
    local group =
        layout:Section({ Header = false }):Group({ Title = "Grouped content", Columns = 2, MinColumnWidth = 175 })
    group:Section({ Title = "Desktop" }):Toggle({ Title = "Mouse hints", Default = true })
    local box = group:Section({ Title = "Input" }):TabBox({ Title = "Devices" })
    box:CreateTab({ Title = "Touch" }):Toggle({ Title = "Touch hints", Default = true })
    box:CreateTab({ Title = "Gamepad" }):Toggle({ Title = "Button prompts", Default = true })
    local pages = {
        Controls = controls,
        Inputs = inputs,
        Selection = choices,
        Data = data,
        Media = media,
        Feedback = states,
        Layout = layout,
    }
    if pages[options.Page] then
        window:SelectTab(pages[options.Page])
    end
    if options.Overlay == "Region" then
        region.Open()
    elseif options.Overlay == "Color" then
        crosshair:Open()
    end
    return window
end

return Applications
