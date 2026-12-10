local Applications = {}

local function caption(parent, name, content, y, size, color, weight)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Text = content
    label.Size = UDim2.new(1, 0, 0, size + 7)
    label.Position = UDim2.fromOffset(0, y)
    label.BackgroundTransparency = 1
    label.TextColor3 = color
    label.TextSize = size
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Font = weight or Enum.Font.BuilderSans
    label.Parent = parent
    return label
end

local function eventSummary(tab, window, detail)
    local title, state
    tab:Content(function(host, scope)
        host.Name = "BroadcastSummary"
        host.Size = UDim2.new(1, 0, 0, 82)
        host.AutomaticSize = Enum.AutomaticSize.None
        local inset = Instance.new("UIPadding")
        inset.PaddingLeft = UDim.new(0, 14)
        inset.PaddingRight = UDim.new(0, 14)
        inset.Parent = host
        local colors = window:GetTheme()
        state = caption(host, "BroadcastStatus", "Standby", 0, 14, colors.Accent, Enum.Font.BuilderSansMedium)
        title = caption(
            host,
            "BroadcastName",
            "Friday night broadcast",
            20,
            33,
            colors.Text or Color3.fromHex("F3F5FA"),
            Enum.Font.BuilderSansMedium
        )
        local details = caption(host, "BroadcastDetails", detail, 62, 15, colors.Muted or Color3.fromHex("BBC2CE"))
        window:BindTheme(scope, function(theme)
            title.TextColor3 = theme.Text or Color3.fromHex("F3F5FA")
            details.TextColor3 = theme.Muted or Color3.fromHex("BBC2CE")
            if state.Text == "Standby" then
                state.TextColor3 = theme.Accent
            end
        end)
    end)
    return function(name, status, color)
        title.Text = name
        state.Text, state.TextColor3 = status, color
    end
end

function Applications.Relay(Monolith, parent, options)
    options = options or {}
    local window = Monolith.CreateWindow(parent, {
        Title = "Relay",
        Subtitle = "Broadcast control",
        Size = Vector2.new(1010, 670),
        ThemePreset = "Midnight",
        Theme = {
            Accent = Color3.fromHex("92BBF4"),
            Window = Color3.fromHex("151922"),
            Sidebar = Color3.fromHex("222A38"),
            Group = Color3.fromHex("202631"),
            Input = Color3.fromHex("303949"),
        },
        Branding = {
            Icon = "lucide:radio",
            IconColor = Color3.fromHex("B3D6FF"),
            BackgroundColor = Color3.fromHex("2B4763"),
        },
        CloseBehavior = "Hide",
        Navigation = { GroupSpacing = 8, SidebarWidth = 233 },
        Launcher = { Topbar = { Icon = "lucide:radio", IconColor = Color3.fromHex("B3D6FF") } },
        Appearance = { Density = "Compact", Geometry = { Radius = 17 }, Typography = { HeadingSize = 23 } },
    })

    local main = window:CreateGroup({ Title = "Production", Spacing = 0 })
    local overview = main:CreateTab({ Title = "Overview", Icon = "lucide:house" })
    local controls = main:CreateTab({ Title = "Audio mixer", Icon = "lucide:sliders-horizontal" })
    local cues = main:CreateTab({ Title = "Cue sheet", Icon = "lucide:list" })
    local appearance = window:CreateGroup({ Title = "Appearance", Divider = true })
    local themes = appearance:CreateTab({ Title = "Themes", Icon = "lucide:palette" })
    local icons = appearance:CreateTab({ Title = "Icon library", Icon = "lucide:layers" })
    local layout = appearance:CreateTab({ Title = "Window layout", Icon = "lucide:layout-grid" })
    local preferences = window:CreateGroup({ Title = "Preferences", Divider = true })
    local keybinds = preferences:CreateTab({ Title = "Keybinds", Icon = "lucide:keyboard" })
    local profiles = preferences:CreateTab({ Title = "Profiles", Icon = "lucide:folder-open" })
    local settings = preferences:CreateTab({ Title = "Settings", Icon = "lucide:settings" })
    local title = "Friday night broadcast"
    local status = eventSummary(overview, window, "Studio A  ·  Doors 18:30  ·  On air 19:00")
    local readiness =
        overview:Section({ Title = "Preflight", Description = "Confirm the room before sending the opening cue." })
    local sound = readiness:Toggle({ Id = "sound", Title = "Audio confirmed", Default = true })
    local cue = readiness:Toggle({ Id = "cue", Title = "Cue sheet reviewed", Default = true })
    local cameras = readiness:Checkbox({ Id = "camera", Title = "Camera check", Default = false })
    local signal =
        overview:Section({ Title = "Signal check", Description = "Rehearsal levels from the last six checks." })
    signal:LineChart({ Title = "Programme audio", Default = { 38, 47, 43, 51, 56, 49 } })

    local function runCheck()
        if sound:GetValue() and cue:GetValue() and cameras:GetValue() then
            status(title, "Ready for air", Color3.fromHex("83D2AF"))
            window:Notify({
                Title = "Preflight passed",
                Description = "All three checks are complete.",
                Kind = "Success",
                Icon = "lucide:check",
                Duration = 4,
            })
        else
            window:Dialog({
                Title = "Preflight incomplete",
                Description = "Confirm audio, the cue sheet, and the camera check before going on air.",
                Icon = "lucide:bell",
                Actions = { { Id = "review", Title = "Review checks" } },
            })
        end
    end
    readiness:Button({
        Title = "Check readiness",
        Text = "Run check",
        ButtonIcon = "lucide:check",
        Variant = "Primary",
        Callback = runCheck,
    })

    local mix =
        controls:Section({ Title = "Programme bus", Description = "Adjust the rehearsal mix before opening the feed." })
    mix:Slider({ Id = "main-level", Title = "Programme level", Min = 0, Max = 100, Default = 68 })
    mix:RangeSlider({ Id = "band", Title = "Monitor band", Min = 0, Max = 100, Default = { Min = 22, Max = 82 } })
    mix:SegmentedControl({ Id = "source", Title = "Input source", Options = { "Studio", "Remote" }, Default = "Studio" })
    mix:Toggle({ Id = "listen", Title = "Monitor in headphones", Default = true })

    cues:Section({ Title = "Running order", Description = "Studio A · rehearsal cue sheet" }):DataTable({
        Title = "Cues",
        Columns = { { Id = "time", Title = "Time" }, { Id = "event", Title = "Cue" }, { Id = "team", Title = "Owner" } },
        Rows = {
            { time = "18:45", event = "Sound check", team = "Audio" },
            { time = "18:55", event = "Camera standby", team = "Video" },
            { time = "19:00", event = "Opening ident", team = "Director" },
            { time = "19:02", event = "Host introduction", team = "Floor" },
        },
    })

    themes:Section({ Title = "Monitoring appearance" }):Dropdown({
        Id = "palette",
        Title = "Preset",
        Options = { "Midnight", "Graphite", "Light", "OLED" },
        Default = "Midnight",
        Callback = function(value)
            window:UseTheme(value)
        end,
    })
    local library = icons:Section({ Title = "Production symbols", Description = "Choose an outline for the launcher." })
    library:Dropdown({
        Title = "Launcher icon",
        Options = { "Radio", "Activity", "Layers" },
        Callback = function(value)
            window:SetLauncher({ Topbar = { Icon = "lucide:" .. value:lower() } })
        end,
    })
    local geometry = layout:Section({ Title = "Window placement" })
    geometry:Toggle({
        Title = "Maximized",
        Default = false,
        Callback = function(value)
            window:SetMaximized(value)
        end,
    })
    geometry:Toggle({
        Title = "Reduce motion",
        Default = false,
        Callback = function(value)
            window:SetReducedMotion(value)
        end,
    })
    keybinds:Section({ Title = "Production shortcuts" }):Keybind({
        Title = "Run preflight",
        Id = "check-key",
        Default = "Ctrl + Return",
        OnPressed = runCheck,
    })
    local saved =
        profiles:Section({ Title = "Rehearsal profile", Description = "Save the mix and checks for this session." })
    saved:Button({
        Title = "Save current settings",
        Text = "Save",
        ButtonIcon = "lucide:clipboard",
        Callback = function()
            if window.Profiles:Save("Studio-A", "Friday broadcast rehearsal") then
                window:Notify({
                    Title = "Profile saved",
                    Description = "Studio A rehearsal settings",
                    Kind = "Success",
                    Icon = "lucide:check",
                })
            end
        end,
    })
    saved:Button({
        Title = "Restore saved settings",
        Text = "Load",
        Callback = function()
            local ok = window.Profiles:Load("Studio-A")
            window:Notify({
                Title = if ok then "Profile restored" else "Save a profile first",
                Kind = if ok then "Success" else "Warning",
            })
        end,
    })
    settings:Section({ Title = "Session details" }):Input({
        Title = "Programme name",
        Default = title,
        Callback = function(value)
            title = value ~= "" and value or "Friday night broadcast"
            status(title, "Standby", window:GetTheme().Accent)
        end,
    })

    local pages = { Overview = overview, Mixer = controls, Cues = cues, Profiles = profiles, Themes = themes }
    if pages[options.Page] then
        window:SelectTab(pages[options.Page])
    end
    if options.Overlay == "Dialog" then
        runCheck()
    elseif options.Overlay == "Notification" then
        window:Notify({
            Title = "Sound check logged",
            Description = "Studio A · programme bus",
            Icon = "lucide:check",
            Kind = "Success",
            Duration = 0,
        })
    end
    return window
end

function Applications.Northline(Monolith, parent)
    local window = Monolith.CreateWindow(parent, {
        Title = "Northline",
        Subtitle = "Trail dispatch",
        ThemePreset = "Light",
        Theme = {
            Accent = Color3.fromHex("316354"),
            Window = Color3.fromHex("F0F1E9"),
            Sidebar = Color3.fromHex("DDE6DC"),
            Group = Color3.fromHex("FAFBF5"),
            Text = Color3.fromHex("212D25"),
            Muted = Color3.fromHex("495C52"),
            AccentSurface = Color3.fromHex("BDD6C8"),
            Hover = Color3.fromHex("D4E3D8"),
        },
        Size = Vector2.new(930, 630),
        Branding = {
            Icon = "lucide:compass",
            IconColor = Color3.fromHex("214A3C"),
            BackgroundColor = Color3.fromHex("B9D3C5"),
        },
        Navigation = { SidebarWidth = 186, IconLayout = "None" },
        WindowControls = { Style = "Minimal", Alignment = "Right" },
        Appearance = { Geometry = { Radius = 13 }, Density = "Comfortable" },
    })
    local routes = window:CreateTab({ Title = "Routes" })
    local dispatch = window:CreateTab({ Title = "Dispatch" })
    local archive = window:CreateTab({ Title = "Preferences" })
    routes:Content(function(host)
        host.Size = UDim2.new(1, 0, 0, 64)
        host.AutomaticSize = Enum.AutomaticSize.None
        local colors = window:GetTheme()
        caption(host, "PatrolDate", "Saturday, north district", 0, 27, colors.Text, Enum.Font.BuilderSansMedium)
        caption(host, "PatrolDetails", "Three crews assigned · radio check at 07:15", 39, 15, colors.Muted)
    end)
    local board = routes:Section({
        Title = "Morning assignments",
        Description = "Meet at the east trailhead before entering the ridge.",
    })
    board:DataTable({
        Title = "Route roster",
        Columns = {
            { Id = "name", Title = "Route" },
            { Id = "distance", Title = "Distance" },
            { Id = "crew", Title = "Crew" },
        },
        Rows = {
            { name = "Cedar loop", distance = "4.2 km", crew = "Mara + Eli" },
            { name = "Granite ridge", distance = "6.8 km", crew = "Noor + Ben" },
            { name = "Lower crossing", distance = "2.4 km", crew = "June + Rafael" },
        },
    })
    local checklist = routes:Section({ Header = false, Dividers = false, Appearance = { Density = "Compact" } })
    checklist:Toggle({ Title = "Include weather briefing", Id = "weather", Default = true })
    checklist:Button({
        Title = "Send the printed route list",
        Text = "Open dispatch",
        Callback = function()
            window:SelectTab(dispatch)
        end,
    })
    local details = dispatch:Section({
        Title = "Next dispatch",
        Description = "Set the route and radio channel used by the crew lead.",
    })
    details:Dropdown({ Title = "Route", Options = { "Cedar loop", "Granite ridge", "Lower crossing" } })
    details:Dropdown({ Title = "Radio channel", Options = { "Channel 4", "Channel 7", "Channel 9" } })
    details:Input({ Title = "Departure note", Default = "Meet at the east trailhead." })
    details:Button({
        Title = "Confirm dispatch",
        Text = "Mark ready",
        Variant = "Primary",
        Callback = function()
            window:Notify({
                Title = "Dispatch ready",
                Description = "Crew lead checklist recorded.",
                Kind = "Success",
                Icon = "lucide:check",
            })
        end,
    })
    archive:Section({ Title = "Text and motion" }):Toggle({
        Title = "Reduce motion",
        Default = false,
        Callback = function(value)
            window:SetReducedMotion(value)
        end,
    })
    return window
end

function Applications.Notes(Monolith, parent)
    local window = Monolith.CreateWindow(parent, {
        Title = "Quick note",
        Branding = { Enabled = false, Title = false, Subtitle = false },
        Navigation = { Mode = "None", IconLayout = "None" },
        Launcher = { Mobile = { Enabled = false } },
        WindowControls = { Style = "None" },
        ThemePreset = "OLED",
        Size = Vector2.new(680, 380),
        Material = { Lighting = false, Borders = true, Opacity = 1 },
    })
    window:CreateTab({ Title = "Quick note" }):Content(function(host, scope)
        host.Size = UDim2.new(1, 0, 0, 170)
        host.AutomaticSize = Enum.AutomaticSize.None
        local colors = window:GetTheme()
        local status =
            caption(host, "Status", "Draft · 34 characters", 145, 14, colors.Muted or Color3.fromHex("B4B6BC"))
        local entry = Instance.new("TextBox")
        entry.Name = "Draft"
        entry.Size = UDim2.new(1, 0, 0, 130)
        entry.Text = "Bring the spare key to rehearsal."
        entry.ClearTextOnFocus = false
        entry.MultiLine = true
        entry.TextWrapped = true
        entry.TextSize = 21
        entry.Font = Enum.Font.BuilderSans
        entry.TextColor3 = colors.Text or Color3.fromHex("F0F0F0")
        entry.BackgroundColor3 = Color3.fromHex("202124")
        entry.TextXAlignment = Enum.TextXAlignment.Left
        entry.TextYAlignment = Enum.TextYAlignment.Top
        local margin = Instance.new("UIPadding")
        margin.PaddingTop = UDim.new(0, 12)
        margin.PaddingLeft = UDim.new(0, 12)
        margin.PaddingRight = UDim.new(0, 12)
        margin.Parent = entry
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 9)
        corner.Parent = entry
        entry.Parent = host
        local function update()
            status.Text = string.format("Draft · %d characters", utf8.len(entry.Text) or #entry.Text)
        end
        scope:Connect(entry:GetPropertyChangedSignal("Text"), update)
        update()
    end)
    return window
end

return Applications
