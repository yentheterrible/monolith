-- Each four-page workspace is independent. Local state only.
local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage.Monolith)
local C = Color3.fromHex
local function silk(win, accent, variant)
    -- An abstract two-tone wallpaper. Monolith handles crop, contrast and materials.
    local size = Vector2.new(480, 300)
    local image = assert(game:GetService("AssetService"):CreateEditableImage({ Size = size }))
    local pixels = buffer.create(480 * 300 * 4)
    local tint = C(variant)
    for j = 0, 299 do
        for i = 0, 479 do
            local x, y = i / 480, j / 300
            local d = y - 0.69 + 0.60 * x + 0.19 * math.sin(6 * x + 1.9 * y + accent.G * 4)
            local a = math.exp(-math.abs(d) * 7)
            local b = math.exp(-math.abs(d - 0.15) * 9)
            local k = (j * 480 + i) * 4
            local color = Color3.new(0.04, 0.032, 0.09):Lerp(tint, 0.24 + x * 0.3):Lerp(accent, a):Lerp(tint, b)
            buffer.writeu8(pixels, k, color.R * 255)
            buffer.writeu8(pixels, k + 1, color.G * 255)
            buffer.writeu8(pixels, k + 2, color.B * 255)
            buffer.writeu8(pixels, k + 3, 255)
        end
    end
    image:WritePixelsBuffer(Vector2.zero, size, pixels)
    assert(win:SetBackground({ Image = "rbxasset://textures/whiteSquare.png", ImageSize = size, Transparency = 0.04 }))
    win.Wallpaper.ImageContent = Content.fromObject(image)
    win.Scope:Give(function()
        image:Destroy()
    end)
end
local function section(t, title, desc)
    return t:Section({ Title = title, Description = desc, Header = title ~= nil })
end
local function split(t, title, a, b, min)
    local g = section(t, title):Group({ Columns = 2, Gap = 14, MinColumnWidth = min or 205 })
    return section(g, a), section(g, b)
end
local function stat(s, title, v)
    return s:Statistic({ Title = title, Value = tostring(v) })
end
local function toggle(s, title, v, fn, id)
    return s:Toggle({ Title = title, Default = v, Callback = fn, Id = id })
end
local function slider(s, title, max, v, suffix, fn, id)
    return s:Slider({ Title = title, Min = 0, Max = max, Default = v, Suffix = suffix, Callback = fn, Id = id })
end
local function range(s, title, max, a, b)
    return s:RangeSlider({ Title = title, Min = 0, Max = max, Default = { Min = a, Max = b } })
end
local function segment(s, title, opts, fn)
    return s:SegmentedControl({
        Title = title,
        Options = opts,
        Default = opts[1],
        Width = math.min(#opts * 87, 306),
        Callback = fn,
    })
end
local function drop(s, title, opts, fn)
    return s:Dropdown({ Title = title, Options = opts, Default = opts[1], Callback = fn })
end
local function search(s, title, opts, fn)
    return s:SearchableDropdown({ Title = title, Options = opts, Default = opts[1], Callback = fn })
end
local function multi(s, title, opts, selected)
    return s:MultiSelect({ Title = title, Options = opts, Default = selected or { opts[1], opts[2] } })
end
local function key(s, title, v)
    return s:Keybind({ Title = title, Default = v })
end
local function action(s, title, text, fn, kind)
    return s:Button({ Title = title, Text = text, Variant = kind or "Primary", Callback = fn })
end
local function progress(s, title, v)
    return s:Progress({ Title = title, Default = v })
end
local function badge(s, title, val)
    return s:Badge({ Title = title, Default = val })
end
local function list(s, title, opts, fn)
    return s:ListBox({ Title = title, Options = opts, Callback = fn })
end
local function tree(s, title, groups)
    local nodes = {}
    for i, g in groups do
        local children = {}
        for j = 2, #g do
            table.insert(children, { Id = i .. "-" .. j, Title = g[j] })
        end
        table.insert(nodes, { Title = g[1], Id = tostring(i), Children = children })
    end
    local h = s:TreeView({ Title = title, Nodes = nodes })
    for i = 1, #groups do
        h:SetExpanded(tostring(i), true)
    end
    return h
end
local function data(s, title, cols, entries, n)
    local columns, rows = {}, {}
    for i, k in cols do
        table.insert(columns, { Title = k, Id = tostring(i), Weight = if i == 1 then 1.45 else 1 })
    end
    for _, row in entries do
        local r = {}
        for i, v in row do
            r[tostring(i)] = v
        end
        table.insert(rows, r)
    end
    return s:DataTable({ Title = title, Columns = columns, Rows = rows, VisibleRows = n or #entries })
end
local function chart(s, kind, title, values, unit, cat, mode)
    local props = {
        Title = title,
        Default = values,
        Unit = unit,
        Category = cat,
        Highlight = mode or "Maximum",
        Gridlines = true,
    }
    if kind == "line" then
        return s:LineChart(props)
    end
    return s:BarChart(props)
end
local function gradient(s, title, colors)
    local stops = {}
    for i, color in colors do
        table.insert(stops, { Position = math.round((i - 1) / (#colors - 1) * 100) / 100, Color = "#" .. color })
    end
    return s:GradientEditor({ Title = title, Default = { Rotation = 0, Stops = stops } })
end
local function box(s, names)
    local b = s:TabBox({})
    local panes = {}
    for _, name in names do
        table.insert(panes, b:CreateTab({ Title = name, Header = false, TabWidth = 118 }))
    end
    return table.unpack(panes)
end
local function log(s, title, lines, height)
    local h = s:Console({ Title = title, Height = height or 128 })
    for _, line in lines do
        h:Append(line[1], line[2])
    end
    return h
end
local function mount(props)
    local o = props.controls
    local id = tonumber(o.Pick) or 1
    local accent = C(o.Accent)
    local wide = o.Nav == "Horizontal"
    local colors = { Accent = accent }
    if o.Theme == "OLED" then
        colors.Window = C("08090B")
        colors.Sidebar = C("11141A")
        colors.Group = C("17191F")
        colors.Border = C("707987")
    end
    if o.Theme ~= "Light" and o.Theme ~= "HighContrastDark" then
        colors.Selected = C("15161B"):Lerp(accent, 0.24)
        colors.Icon = C("E6ECF9"):Lerp(accent, 0.3)
        if o.Theme ~= "OLED" then
            colors.Sidebar = C(if o.Theme == "Midnight" then "121628" else "191C22"):Lerp(accent, 0.09)
        end
    end
    local target = if o.Mobile then game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") else props.target
    local w = Monolith.CreateWindow(target, {
        Title = "Monolith",
        Subtitle = o.Family,
        ThemePreset = o.Theme,
        Theme = colors,
        CommandPalette = true,
        Size = Vector2.new(o.Width, o.Height),
        Responsive = o.Mobile,
        Motion = { WindowOpen = false },
        WindowControls = { Style = o.Chrome },
        SidebarSearch = o.Find,
        Navigation = {
            Mode = o.Nav,
            History = o.History,
            SidebarWidth = o.Rail,
            GroupSpacing = 6,
            IconLayout = if wide then "None" else "Aligned",
        },
        Appearance = { Density = "Compact" },
        Material = if o.Silk ~= "" then { GroupOpacity = 0.73, SidebarOpacity = 0.68 } else {},
        Localization = {
            Language = "en",
            Dictionaries = {
                en = { ready = "Ready for the next round" },
                es = { ready = "Todo listo para la próxima ronda" },
                fr = { ready = "Prêt pour la manche suivante" },
            },
        },
    })
    if o.Silk ~= "" then
        silk(w, accent, o.Silk)
    end
    local function notice(title, description)
        w:Notify({ Title = title, Kind = "Success", Description = description })
    end
    local function save(s, title, text, message)
        return action(s, title, text, function()
            notice(message)
        end)
    end
    local function reveal(i, h)
        if id == i and o.Open then
            h:Open()
        end
    end
    local tabs = {}
    local function go(i)
        return function()
            w:SelectTab(tabs[i])
        end
    end
    local function link(s, title, i, icon)
        s:NavigationRow({ Title = title, Icon = "lucide:" .. icon, OnActivated = go(i) })
    end
    local pages = {}
    local function page(i, title, icon, fn)
        pages[i] = { title, icon, fn }
    end
    -- PAGES
    page(1, "Camera", "compass", function(t)
        local s = section(t, "Free camera")
        toggle(s, "Stabilize", true)
        segment(s, "Tracking", { "Free", "Orbit", "Rail" })
        slider(s, "Field of view", 120, 72, "°")
        if o.Mobile then
            slider(s, "Damping", 100, 42, "%")
            return
        end
        range(s, "Zoom limits", 120, 18, 92)
        local a = section(t, "Motion")
        slider(a, "Damping", 100, 42, "%")
        key(a, "Lock horizon", "H")
        link(a, "Edit the camera path", 3, "activity")
    end)
    page(2, "Color grade", "palette", function(t)
        local s = section(t, "Afterglow", "Dusk preset   /   Exterior")
        local tint = s:ColorPicker({
            Title = "Highlights",
            Default = C("FFB48C"),
            Presets = { "#FFB48C", "#C4A3FF", "#79E3E0", "#FFC0CF", "#EDEBE3", "#A1BCFB" },
        })
        s:ColorPicker({ Title = "Shadows", Default = C("524D9A") })
        gradient(s, "Tone map", { "27234E", "955C9D", "F5927B", "FFE8AE" })
        slider(s, "Intensity", 100, 78, "%")
        local s2 = section(t, "Output")
        segment(s2, "Blend", { "Soft", "Film", "Vivid" })
        save(s2, "Store grade", "Save", "Afterglow saved")
        reveal(2, tint)
    end)
    page(3, "Keyframes", "activity", function(t)
        local a, b = split(t, nil, "Rail 01", "Focus pull", 306)
        data(
            a,
            "Camera path",
            { "Marker", "Time", "FOV" },
            { { "Platform", "0:00", 72 }, { "Bridge", "0:04", 60 }, { "Lift", "0:06", 44 }, { "Skyline", "0:10", 84 } }
        )
        chart(b, "line", "Lens angle", { 72, 68, 65, 62, 60, 52, 44, 51, 66, 79, 84 }, "°", "Second")
        drop(b, "Easing", { "Sine", "Cubic", "Linear" })
        slider(b, "Playhead", 10, 4, "s")
        toggle(b, "Loop", true)
    end)
    page(4, "Lenses", "layers", function(t)
        local a, b = split(t, "Lens library", "Focal length", "Lens notes")
        local tag = badge(b, "Glass", "24 mm")
        b:Paragraph({ Title = "Keep the horizon level for long tracking shots." })
        b:RadioGroup({ Title = "Mount", Options = { "Handheld", "Tripod", "Dolly" } })
        b:Checkbox({ Title = "Lock exposure", Default = true })
        list(a, "Prime kit", { "24 mm", "35 mm", "50 mm", "85 mm", "105 mm" }, function(v)
            tag:SetValue(v)
        end)
        local c = section(t)
        link(c, "Adjust framing", 1, "compass")
        link(c, "Grade this shot", 2, "palette")
    end)
    page(5, "Mixer", "sliders-horizontal", function(t)
        local s = section(t, "Monitor mix")
        local a, b, c = box(s, { "Game", "Voice", "Music" })
        slider(a, "Ambience", 100, 68, "%")
        slider(a, "Effects", 100, 86, "%")
        slider(a, "Footsteps", 100, 54, "%")
        if o.Mobile then
            slider(b, "Proximity", 100, 52, "%")
            slider(b, "Party", 100, 84, "%")
            toggle(b, "Noise gate", true)
            slider(c, "Lobby", 100, 28, "%")
            slider(c, "In game", 100, 42, "%")
            toggle(c, "Duck under voice", true)
            return
        end
        toggle(a, "Limit peaks", true)
        slider(b, "Proximity", 100, 52, "%")
        slider(b, "Party", 100, 84, "%")
        key(b, "Push to talk", "V")
        toggle(b, "Noise gate", true)
        slider(c, "Lobby", 100, 28, "%")
        slider(c, "In game", 100, 42, "%")
        toggle(c, "Duck under voice", true)
        drop(c, "Output", { "Headphones", "Speakers" })
        local g = section(t, "Master")
        segment(g, "Mix profile", { "Studio", "Night", "Wide" })
        slider(g, "Volume", 100, 74, "%")
    end)
    page(6, "Tempo", "radio", function(t)
        local a = section(t, "Beat grid")
        local tempo = a:NumberInput({ Title = "Tempo · BPM", Min = 40, Max = 220, Default = 128 })
        segment(a, "Meter", { "4/4", "3/4", "6/8" })
        a:Stepper({ Title = "Count-in bars", Min = 0, Max = 8, Default = 2 })
        local s = section(t)
        chart(s, "bar", "Eight-step accents", { 96, 22, 66, 32, 92, 34, 68, 28 }, "%", "Step")
        action(s, "Half tempo", "÷ 2", function()
            tempo:SetValue(math.max(40, tempo:GetValue() / 2))
        end)
    end)
    page(7, "Dynamics", "activity", function(t)
        local a, b = split(t, nil, "Input level", "Compressor", 290)
        chart(
            a,
            "line",
            "Signal · last 12 s",
            { -22, -17, -26, -12, -8, -5, -23, -32, -16, -18, -9, -14 },
            "dB",
            "Sample"
        )
        progress(a, "Peak headroom", 0.21)
        slider(b, "Threshold", 48, 18, " dB")
        range(b, "Gate", 64, 14, 36)
        drop(b, "Ratio", { "4:1", "2:1", "8:1" })
        toggle(b, "Auto gain", true)
    end)
    page(8, "Queue", "list", function(t)
        local s = section(t, "Now playing")
        badge(s, "02   /   Blue Meridian", "03:12")
        progress(s, "01:48", 0.5625)
        local a = section(t, "Stage cues")
        local h = list(a, "Next up", {
            "Glass elevator     ·     2:46",
            "Sublevel     ·     4:08",
            "Northbound     ·     3:20",
            "Final lap     ·     1:49",
            "After hours     ·     2:57",
        })
        a:IconButton({
            Title = "Play selection",
            ButtonIcon = "lucide:radio",
            Callback = function()
                notice(h:GetValue())
            end,
        })
    end)

    page(9, "Results", "list", function(t)
        local s = section(t, "Harbor circuit", "Time trial    /    Race 03    /    Final classification")
        data(s, "Grid", { "Driver", "Best lap", "Gap", "Points" }, {
            { "Sora", "1:11.406", "Leader", 25 },
            { "Sol", "1:11.821", "+0.415", 18 },
            { "Kai", "1:12.562", "+1.156", 15 },
            { "Rei", "1:12.840", "+1.434", 12 },
            { "Lumi", "1:13.008", "+1.602", 10 },
            { "Marin", "1:13.243", "+1.837", 8 },
        })
        link(section(t), "Compare laps", 10, "activity")
    end)
    page(10, "Lap trace", "activity", function(t)
        local s = section(t, "Sora   /   Eight laps")
        chart(s, "line", "Lap time", { 74.1, 73.6, 74.3, 72.9, 73.1, 71.8, 72.6, 71.406 }, "s", "Lap", "Minimum")
        if o.Mobile then
            return
        end
        chart(s, "bar", "Top speed", { 128, 138, 135, 139, 132, 142, 140, 145 }, "km/h", "Lap")
    end)
    page(11, "Pit plan", "sliders-horizontal", function(t)
        local a, b = split(t, "Endurance   /   24 laps", "Tyre choice", "Fuel strategy", 244)
        a:RadioGroup({ Title = "Compound", Options = { "Medium", "Soft", "Hard", "Wet" } })
        progress(a, "Wear", 0.38)
        stat(a, "Estimated life", "9 laps")
        b:Stepper({ Title = "Fuel · L", Min = 10, Max = 80, Default = 48 })
        range(b, "Pit window", 24, 9, 13)
        b:Checkbox({ Title = "Top up at stop", Default = true })
        stat(b, "Reserve", "6 L")
        save(section(t), "Next stop    /    Lap 11", "Confirm", "Pit plan saved")
    end)
    page(12, "Race log", "clipboard", function(t)
        local s = section(t, "Race control")
        local console
        segment(s, "Show", { "All", "Warning", "Info" }, function(v)
            console:SetFilter("", if v == "All" then nil else v)
        end)
        console = log(s, "Harbor   /   Sector feed", {
            { "Info", "14:00.00    Green flag" },
            { "Info", "14:01.14    Sora leads by 0.62 s" },
            { "Warning", "14:03.11    Yellow flag at turn 4" },
            { "Info", "14:03.42    Track clear" },
            { "Warning", "14:05.06    Pit window closes in 2 laps" },
            { "Info", "14:06.15    Best sector 2 · 22.34 s" },
        }, 150)
        local c = section(t, "Alerts")
        multi(c, "Radio calls", { "Flags", "Pit stops", "Best lap", "Timing" })
        key(c, "Mark moment", "M")
    end)
    page(13, "Squad", "layers", function(t)
        local a, b = split(t, nil, "Party of four", "Ready check", 220)
        tree(a, "Split teams", {
            { "North", "Mina   ·   Lead", "Tao   ·   Support" },
            { "South", "Jae   ·   Scout", "Pip   ·   Builder" },
        })
        progress(b, "Ready", 0.75)
        b:TriStateCheckbox({ Title = "Party voice", Default = "mixed" })
        b:Checkbox({ Title = "Share route", Default = true })
        drop(b, "My role", { "Scout", "Lead", "Support", "Builder" })
        save(b, "Last slot", "Remind", "Ready check sent")
        link(section(t), "Choose the next arena", 15, "compass")
    end)
    page(14, "Match", "compass", function(t)
        if o.Mobile then
            local s = section(t, "Team queue")
            search(s, "Arena", { "Sky gardens", "The viaduct", "Rooftops" })
            segment(s, "Party size", { "Duo", "Trio", "Squad" })
            save(s, "Three seats available", "Queue", "Looking for a room")
            return
        end
        local s = section(t, "Find a room")
        local map = search(
            s,
            "Arena",
            { "Old harbor", "Observatory", "Sky gardens", "The viaduct", "Rooftops", "Docks", "Greenhouse" }
        )
        multi(s, "Modes", { "Relay", "Doubles", "Knockout", "Sprint" })
        segment(s, "Party size", { "Duo", "Trio", "Squad" })
        local g = section(t, "Connection")
        range(g, "Ping · ms", 250, 10, 95)
        toggle(g, "Allow backfill", false)
        save(g, "Four seats available", "Queue", "Looking for a room")
        reveal(14, map)
    end)
    page(15, "Map vote", "layout-grid", function(t)
        local s = section(t, "Final ballot", "12 votes cast    /    3 arenas")
        chart(s, "bar", "Votes by arena", { 3, 7, 2 }, "", "Arena")
        local g = section(t)
        g:RadioGroup({
            Title = "Your pick",
            Options = { "01   Old harbor", "02   Sky gardens", "03   Docks" },
            Default = "02   Sky gardens",
        })
        progress(g, "Time remaining", 0.28)
    end)
    page(16, "Invite", "bell", function(t)
        local s = section(t, "Private party")
        s:Input({ Title = "Join code", Default = "TIDE-42" })
        s:MultilineInput({
            Title = "Party message",
            Default = "Meet by the lower lift.\nBring a glider for the last gap.",
        })
        s:RadioGroup({ Title = "Who can join", Options = { "Invite only", "Friends" } })
        local g = section(t)
        g:EmptyState({ Title = "Invitations", Text = "No pending invites" })
        save(g, "Share with recent players", "Invite", "Invite copied to the lobby")
    end)
    page(17, "Blueprints", "box", function(t)
        if o.Mobile then
            local a, b = split(t, nil, "Glider frame", "Materials")
            progress(a, "Assembly", 0.79)
            action(a, "Missing cord", "Find", go(18))
            b:Checkbox({ Title = "Bamboo", Default = true })
            b:Checkbox({ Title = "Canvas", Default = true })
            b:Checkbox({ Title = "Silk cord", Default = false })
            return
        end
        local a, b = split(t, nil, "Recipe book", "Glider frame")
        list(a, "Workbench", { "Glider frame", "Signal kite", "Trail marker", "Rope bridge", "Wind sock" })
        stat(b, "Bamboo", "12 / 12")
        stat(b, "Canvas", "4 / 4")
        stat(b, "Silk cord", "3 / 6")
        progress(b, "Assembly", 0.79)
        action(b, "Missing cord", "Find", go(18))
        local s = section(t)
        s:RichText({ Title = "<b>Tip</b>   Recycle a signal kite to recover three cords." })
    end)
    page(18, "Storage", "folder-open", function(t)
        local s = section(t, "Camp storage")
        tree(
            s,
            "Supply crates",
            { { "Textiles", "Canvas    × 4", "Silk cord    × 3" }, { "Timber", "Bamboo    × 12", "Ash    × 8" } }
        )
        local b = section(t, "Quick transfer")
        b:Stepper({ Title = "Bundle size", Min = 1, Max = 12, Default = 3 })
        segment(b, "Destination", { "Pack", "Bench", "Vault" })
    end)
    page(19, "Exchange", "refresh-cw", function(t)
        local a, b = split(t, "Trade with Mina", "Your offer", "Their offer")
        for _, v in { { "Canvas", "2 rolls" }, { "Bamboo", "4 poles" }, { "Coins", "36" } } do
            stat(a, v[1], v[2])
        end
        for _, v in { { "Silk cord", "3 coils" }, { "Ash", "2 planks" }, { "Coins", "12" } } do
            stat(b, v[1], v[2])
        end
        local function confirm()
            w:Dialog({
                Title = "Confirm trade?",
                Description = "Your offer will be sent to Mina for approval.",
                Actions = {
                    { Id = "back", Title = "Review" },
                    {
                        Id = "send",
                        Title = "Send offer",
                        Variant = "Primary",
                        Callback = function()
                            notice("Offer sent", "Waiting for Mina")
                        end,
                    },
                },
            })
        end
        local s = section(t)
        s:Checkbox({ Title = "I checked both offers", Default = true })
        action(s, "Ready to exchange", "Review", confirm)
        if id == 19 and o.Open then
            confirm()
        end
    end)
    page(20, "Market", "activity", function(t)
        local a, b = split(t, nil, "Order book", "Silk cord", 280)
        data(
            a,
            "Sell orders",
            { "Seller", "Qty", "Coins" },
            { { "Mina", 3, 36 }, { "Lumi", 4, 52 }, { "Sora", 6, 84 }, { "Marin", 8, 120 }, { "Rei", 10, 160 } }
        )
        chart(b, "line", "Unit price", { 18, 17, 15, 16, 13, 14, 12 }, "c", "Day", "Minimum")
        b:NumberInput({ Title = "Quantity", Min = 1, Max = 10, Default = 3 })
        save(b, "Offer · 36 coins", "Buy", "Order reserved")
    end)

    page(21, "Waypoints", "compass", function(t)
        local a, b = split(t, "Traverse   /   North ridge", "Route", "Waypoint details")
        local tag = badge(b, "Selected", "East lift")
        list(a, "Ascent", { "East lift", "Pine line", "Blue tarn", "Overlook", "Weather station" }, function(v)
            tag:SetValue(v)
        end)
        b:ColorPicker({ Title = "Pin", Default = C("9AEACE") })
        drop(b, "Marker", { "Flag", "Ring", "Diamond" })
        b:Checkbox({ Title = "Show elevation", Default = true })
        key(b, "Pin location", "P")
        progress(section(t), "Trail   /   3.2 of 8 km", 0.4)
    end)
    page(22, "Tides", "activity", function(t)
        if o.Mobile then
            local s = section(t, "Moon bay    /    Fishing window")
            range(s, "Depth · m", 36, 6, 18)
            drop(s, "Bait", { "River shrimp", "Sand eel", "Worm" })
            return
        end
        local a = section(t, "Moon bay    /    Thursday")
        chart(a, "line", "Tide height", { 1.1, 1.5, 2.1, 2.8, 3.4, 3.6, 3.1, 2.2, 1.6, 1.2, 1.4, 2.0 }, "m", "Hour")
        local b, c = split(t, nil, "Fishing window", "Bite alert")
        range(b, "Depth · m", 36, 6, 18)
        drop(b, "Bait", { "River shrimp", "Sand eel", "Worm" })
        toggle(c, "Play chime", true)
        slider(c, "Strength", 100, 72, "%")
    end)
    page(23, "Journal", "clipboard", function(t)
        local a, b, c = box(section(t, "Field notes"), { "Active", "Finished", "Daily" })
        a:Heading({ Title = "A signal in the fog" })
        a:Paragraph({ Title = "Relight the beacons from the south pier to the lighthouse." })
        a:Checkbox({ Title = "Collect two lenses", Default = true })
        a:Checkbox({ Title = "Repair the south beacon", Default = true })
        a:Checkbox({ Title = "Climb the old tower", Default = false })
        progress(a, "Beacon chain", 0.67)
        b:Row({ Title = "A path through the reeds", Icon = "lucide:check" })
        c:Row({ Title = "Visit the pier", Icon = "lucide:compass" })
        link(section(t), "Open route", 21, "compass")
    end)
    page(24, "Camp", "house", function(t)
        local a = section(t, "Shelter 04    /    West bank")
        badge(a, "Campfire", "Burning")
        progress(a, "Fuel   ·   38 min left", 0.62)
        local h = multi(a, "Watch alerts", { "Low fuel", "Rain", "High tide", "Nightfall", "Visitors" })
        a:TriStateCheckbox({ Title = "Share supplies", Default = "mixed" })
        local b = section(t, "Rest")
        segment(b, "Wake at", { "Dawn", "Noon", "Dusk" })
        save(b, "Keep watch until sunrise", "Set alarm", "Alarm set for dawn")
        reveal(24, h)
    end)
    page(25, "Nameplate", "palette", function(t)
        local s = section(t, "Team colors")
        s:Input({ Title = "Display name", Default = "Mira" })
        s:ColorPicker({ Title = "Lettering", Default = C("FFF4DC") })
        gradient(s, "Ribbon", { "7431BC", "E45494", "FFAA75", "FFE8AE" })
        local a, b = split(t, nil, "Details", "Visibility")
        drop(a, "Typeface", { "Builder Sans", "Gotham", "Code" })
        a:Stepper({ Title = "Size", Min = 12, Max = 30, Default = 18 })
        b:Checkbox({ Title = "Show clan", Default = true })
        b:Checkbox({ Title = "Show level", Default = false })
        b:Checkbox({ Title = "Show title", Default = true })
    end)
    page(26, "Trails", "layers", function(t)
        local s = section(t, "Skate trail")
        local trail = gradient(s, "Color stops", { "8C6CFF", "447AFF", "45CEFF", "69FBDC", "F6FFBB" })
        gradient(s, "Landing burst", { "F97884", "FCBE78", "FFDDA1" })
        slider(s, "Lifetime", 120, 35, " f")
        if o.Mobile then
            toggle(s, "Fade at rest", true)
            return
        end
        slider(s, "Width", 20, 7, " px")
        local a = section(t, "Behavior")
        segment(a, "Falloff", { "Linear", "Soft", "Sharp" })
        toggle(a, "Fade at rest", true)
        reveal(26, trail)
    end)
    page(27, "Shortcuts", "keyboard", function(t)
        local a, b = split(t, nil, "Movement", "Interface", 250)
        key(a, "Dash", "Q")
        key(a, "Sprint", "F")
        key(a, "Roll", "R")
        key(a, "Glide", "G")
        key(b, "Inventory", "B")
        key(b, "Quests", "J")
        key(b, "Camera", "C")
        key(b, "Menu", "M")
        local g = section(t)
        g:SearchField({ Title = "Find shortcut", Placeholder = "Action or key" })
        link(g, "Save a preset", 28, "folder-open")
    end)
    page(28, "Profiles", "folder-open", function(t)
        local g = section(t, "Active profile")
        local volume = slider(g, "Volume", 100, 68, "%", nil, "profile-volume")
        local hud = toggle(g, "Hide interface", false, nil, "profile-hud")
        assert(w.Profiles:Save("Arcade"))
        volume:SetValue(12)
        hud:SetValue(true)
        assert(w.Profiles:Save("Cinema"))
        assert(w.Profiles:Load("Arcade"))
        local function load(name)
            assert(w.Profiles:Load(name))
            notice(name .. " applied", "Volume and interface restored")
        end
        local a = section(t, "Local presets")
        local btn
        local function menu()
            w:OpenContextMenu(btn.Root:FindFirstChildWhichIsA("TextButton", true), {
                Actions = {
                    {
                        Title = "Load Cinema",
                        Callback = function()
                            load("Cinema")
                        end,
                    },
                    {
                        Title = "Load Arcade",
                        Callback = function()
                            load("Arcade")
                        end,
                    },
                    {
                        Title = "Overwrite Arcade",
                        Callback = function()
                            w.Profiles:Save("Arcade")
                            notice("Arcade saved")
                        end,
                    },
                },
            })
        end
        btn = action(a, "Manage presets", "Actions", menu)
        action(a, "Arcade    /    Full HUD", "Load", function()
            load("Arcade")
        end, "Default")
        action(a, "Cinema    /    Quiet", "Load", function()
            load("Cinema")
        end, "Default")
        link(section(t), "Edit shortcuts", 27, "keyboard")
        if id == 28 and o.Open then
            menu()
        end
    end)
    page(29, "Console", "clipboard", function(t)
        local s = section(t, "Client output")
        local console
        s:SearchField({
            Title = "Filter events",
            Placeholder = "Message",
            Callback = function(v)
                console:SetFilter(v)
            end,
        })
        console = log(s, "Playtest   /   Round 08", {
            { "Info", "[00.00]   Mounting interface" },
            { "Info", "[00.03]   Loaded profile: Arcade" },
            { "Debug", "[00.08]   Binding 8 shortcuts" },
            { "Warning", "[00.15]   Voice input unavailable" },
            { "Info", "[00.20]   Using local audio" },
            { "Debug", "[00.32]   Connected to round 08" },
            { "Info", "[00.38]   Ready" },
        }, 166)
        local g = section(t)
        g:ErrorState({ Title = "Voice chat paused", Text = "Select a microphone to resume." })
        g:IconButton({
            Title = "Clear console",
            ButtonIcon = "lucide:refresh-cw",
            Callback = function()
                console:Clear()
            end,
        })
    end)
    page(30, "Source", "keyboard", function(t)
        local a = section(t, "Interface recipe")
        a:CodeViewer({
            Title = "Camera.client.luau",
            Height = 226,
            Default = [=[local window = Monolith.CreateWindow(parent, {
    Title = "Monolith",
    ThemePreset = "Midnight",
})
local tab = window:CreateTab({ Title = "Camera" })
local lens = tab:Section({ Title = "Lens" })
lens:Slider({
    Title = "Zoom", Min = 1, Max = 8, Default = 2,
})]=],
            Language = "luau",
            LineNumbers = true,
        })
        local g = section(t)
        badge(g, "Language", "Luau")
        link(g, "Browse modules", 31, "layers")
    end)
    page(31, "Explorer", "layers", function(t)
        local a, b = split(t, nil, "Package", "Inspector")
        tree(a, "Monolith", { { "Runtime", "Material", "Theme" }, { "Icons", "Masks", "Raster" } })
        b:CodeViewer({
            Title = "Material.luau",
            Default = "local profile = {\n    Angle = 112,\n    Highlight = 0.05,\n    Shade = 0.12,\n}",
            Language = "luau",
            Height = 118,
        })
        b:Label({ Title = "Foundation lighting" })
        progress(b, "Surface opacity", 0.87)
        link(section(t), "Open source example", 30, "keyboard")
    end)
    page(32, "Profiler", "activity", function(t)
        if o.Mobile then
            local a, b = split(t, nil, "Frame time", "Budget", 230)
            chart(a, "line", "Last 10 frames", { 13, 11, 12, 14, 12, 13, 16, 15, 14, 12 }, "ms", "Frame")
            stat(b, "Frame 10", "12 ms")
            progress(b, "16.7 ms", 0.72)
            return
        end
        local a, b = split(t, nil, "Timing sample", "Frame budget", 275)
        chart(a, "line", "Frame time", { 13, 11, 12, 14, 12, 13, 16, 15, 14, 12 }, "ms", "Frame")
        chart(a, "bar", "Last frame · phases", { 3, 2, 5, 2 }, "ms", "Phase")
        stat(b, "Frame 10", "12 ms")
        progress(b, "16.7 ms budget", 0.72)
        b:Row({ Title = "1   Input        3 ms" })
        b:Row({ Title = "2   Layout      2 ms" })
        b:Row({ Title = "3   Render     5 ms" })
        b:Row({ Title = "4   Other        2 ms" })
    end)

    page(33, "Appearance", "palette", function(t)
        local s = section(t, "Window material")
        local preset = s:Dropdown({
            Title = "Theme",
            Options = w:GetThemePresets(),
            Default = w.ThemePreset,
            Callback = function(v)
                w:UseTheme(v)
            end,
        })
        local tip = w:AttachTooltip(
            preset.Root:FindFirstChildWhichIsA("TextButton", true),
            "Applies to windows, menus and dialogs."
        )
        s:ColorPicker({
            Title = "Accent",
            Default = accent,
            Callback = function(v)
                w:SetTheme({ Accent = v.Color })
            end,
        })
        drop(s, "Window buttons", { "TrafficLights", "Minimal", "Windows" }, function(style)
            w:SetWindowControls({ Style = style })
        end)
        local g = section(t, "Spacing")
        segment(g, "Density", { "Compact", "Comfortable" }, function(v)
            w:SetAppearance({ Density = v })
        end)
        g:Slider({
            Title = "Corner radius",
            Min = 8,
            Max = 22,
            Default = 16,
            Callback = function(v)
                w:SetAppearance({ Geometry = { Radius = v } })
            end,
        })
        link(g, "Accessibility", 36, "settings")
        if id == 33 and o.Open then
            tip:Show()
        end
    end)
    page(34, "Language", "clipboard", function(t)
        local s = section(t, "Game language")
        local names = { English = "en", Spanish = "es", French = "fr" }
        local languages = if o.Mobile then { "Spanish", "English", "French" } else { "English", "Spanish", "French" }
        if id == 34 and o.Mobile then
            w:SetLanguage("es")
        end
        segment(s, "Locale", languages, function(v)
            w:SetLanguage(names[v])
        end)
        if o.Mobile then
            s:Label({ Title = "Ready for the next round", TitleKey = "ready" })
            s:Checkbox({ Title = "Show captions", Default = true })
            s:Checkbox({ Title = "Speaker names", Default = true })
            return
        end
        local a, b = split(t, nil, "Round prompt", "Subtitles")
        a:Label({ Title = "Ready for the next round", TitleKey = "ready" })
        a:Button({
            Title = "Round 08",
            Text = "OK",
            Callback = function()
                notice(w:Translate("ready", "Ready"))
            end,
        })
        b:Checkbox({ Title = "Show captions", Default = true })
        b:Checkbox({ Title = "Speaker names", Default = true })
        local g = section(t, "Caption style")
        drop(g, "Text size", { "Large", "Default", "Small" })
        g:ColorPicker({ Title = "Voice color", Default = C("B5EAFF") })
    end)
    page(35, "Alerts", "bell", function(t)
        local s = section(t, "Notification center")
        local a, b = box(s, { "Party", "System" })
        toggle(a, "Invitations", true)
        toggle(a, "New messages", true)
        toggle(a, "Friend activity", false)
        toggle(b, "Round results", true)
        toggle(b, "Daily reset", false)
        toggle(b, "Unlocks", true)
        local g = section(t, "Delivery")
        segment(g, "Priority", { "All", "Important", "Mute" })
        local function sample()
            notice("Mina invited you", "Sky gardens   ·   Relay   ·   3 of 4 players")
        end
        action(g, "Party invitation", "Preview", sample)
        if id == 35 and o.Open then
            sample()
        end
    end)
    page(36, "Access", "settings", function(t)
        local s = section(t, "Reading")
        toggle(s, "Larger type", false, function(v)
            w:SetAppearance({ Typography = { Size = if v then 18 else 16 } })
        end)
        toggle(s, "High contrast", o.Theme == "HighContrastDark", function(v)
            w:UseTheme(if v then "HighContrastDark" else "Graphite")
        end)
        local g = section(t, "Motion and feedback")
        toggle(g, "Reduce motion", false, function(v)
            w:SetReducedMotion(v)
        end)
        g:RadioGroup({ Title = "Audio cues", Options = { "Sound and text", "Text only", "Sound only" } })
        g:TriStateCheckbox({ Title = "Vibration", Default = "mixed" })
    end)
    page(37, "Servers", "radio", function(t)
        local a = section(t, "Public instances")
        data(a, "Select a region", { "Location", "Room", "Players", "Ping" }, {
            { "Osaka", "JP-02", "6 / 12", "24 ms" },
            { "Seoul", "KR-06", "8 / 12", "36 ms" },
            { "Singapore", "SG-01", "10 / 12", "64 ms" },
            { "Sydney", "AU-03", "7 / 12", "91 ms" },
        })
        local g = section(t)
        g:Spinner({ Title = "Checking additional regions" })
        link(g, "Quick commands", 38, "keyboard")
    end)
    page(38, "Commands", "keyboard", function(t)
        local s = section(t, "Quick actions")
        local function palette()
            w.CommandPalette:Open()
        end
        for i, info in
            {
                { "Browse servers", "Compare open rooms by region", 37 },
                { "Change symbol", "Select a new room icon", 39 },
                { "Inspect lighting", "Orbit the material samples", 40 },
            }
        do
            w.CommandPalette:Register({
                Title = info[1],
                Category = "Session",
                Description = info[2],
                Id = "room" .. i,
                Callback = go(info[3]),
            })
        end
        w.CommandPalette:Register({
            Title = "Copy invite",
            Category = "Party",
            Description = "Prepare a local party link",
            Id = "copyRoom",
            Callback = function()
                notice("Invite ready")
            end,
        })
        action(s, "Command palette", "Open", palette)
        s:Keybind({ Title = "Quick search", Default = "Ctrl + K", OnPressed = palette })
        if o.Mobile and id == 38 then
            badge(s, "Osaka   /   JP-02", "6 of 12")
            w.CommandPalette:Open()
            return
        end
        local g = section(t, "Current room")
        badge(g, "Osaka   /   JP-02", "6 of 12")
        progress(g, "Round 4 of 5", 0.8)
        link(g, "Change region", 37, "radio")
        link(g, "Room symbol", 39, "palette")
        if id == 38 and o.Open then
            palette()
        end
    end)
    page(39, "Symbols", "layout-grid", function(t)
        -- Feed the native image controls their actual catalog IDs. For offline shots,
        -- use the matching packaged Luau pixels in place of network texture delivery.
        local a, b = split(t, "Room badge", "Symbol library", "Current icon")
        local images, lookup = {}, {}
        for _, name in { "compass", "layers", "house", "radio", "box" } do
            local asset = assert(w.Icons:Resolve("lucide:" .. name)).Layers[1].Image
            lookup[asset] = name
            table.insert(images, asset)
        end
        w.Icons:Register("rooms", { default = images[2] })
        a:ImageGallery({ Title = "Lucide", Images = images })
        b:Image({ Title = "Layers", Image = assert(w.Icons:Resolve("rooms:default")).Layers[1].Image })
        local raster = require(storage.Monolith.Icons.Raster)
        for _, s in { a, b } do
            local label = assert(s.Body:FindFirstChildWhichIsA("ImageLabel", true))
            local function paint()
                local name = lookup[label.Image]
                if name then
                    local glyph = assert(raster(label, "lucide:" .. name, accent, 48))
                    label.ImageContent = glyph:FindFirstChildWhichIsA("ImageLabel").ImageContent
                    label.ImageColor3 = accent
                    glyph:Destroy()
                end
            end
            w.Scope:Connect(label:GetPropertyChangedSignal("Image"), paint)
            paint()
        end
        b:ColorPicker({ Title = "Tint", Default = accent })
        local c = section(t)
        c:Input({ Title = "Room name", Default = "Night ferry" })
        save(c, "Use selected badge", "Apply", "Badge updated")
    end)
    page(40, "Lighting", "sun", function(t)
        local s = section(t, "Light study   /   Material samples")
        local model = Instance.new("Model")
        local function setChips(hue)
            model:ClearAllChildren()
            for i = 1, 5 do
                local tile = Instance.new("Part")
                tile.Anchored = true
                tile.Material = Enum.Material.SmoothPlastic
                tile.Size = Vector3.new(0.94, 1.8, 0.4)
                tile.Position = Vector3.new((i - 3) * 0.96, 0, 0)
                tile.Color = if i < 3
                    then C("0D1325"):Lerp(hue, (i - 1) * 0.46 + 0.15)
                    else hue:Lerp(C("F7FAFF"), (i - 3) * 0.44)
                tile.Parent = model
            end
        end
        setChips(accent)
        local view = s:Viewport({ Title = "Five tones", Object = model, Height = 204 })
        w.Scope:Give(function()
            model:Destroy()
        end)
        local g = section(t)
        g:ColorPicker({
            Title = "Base color",
            Default = accent,
            Callback = function(v)
                setChips(v.Color)
                view:SetObject(model)
            end,
        })
        segment(g, "Palette", { "Ocean", "Citrus", "Lilac" }, function(v)
            setChips(C(({ Ocean = "4ACAC9", Citrus = "FF913A", Lilac = "B981E4" })[v]))
            view:SetObject(model)
        end)
    end)

    -- END PAGES
    local start = math.floor((id - 1) / 4) * 4 + 1
    local owner = w
    for i = start, start + 3 do
        local def = pages[i]
        if o.Category ~= "" and (i == start or i == start + 2) then
            owner = w:CreateCategory({ Title = if i == start then o.Category else o.Category2 })
        end
        local spec = {
            Title = if wide and i == start then "Monolith  /  " .. def[1] else def[1],
            Icon = "lucide:" .. def[2],
        }
        if i == 22 and id == 21 then
            tabs[i] = tabs[21]:CreateSubtab(spec)
        else
            tabs[i] = owner:CreateTab(spec)
        end
    end
    w:SelectTab(tabs[id])
    for i = start, start + 3 do
        if i ~= id then
            pages[i][3](tabs[i])
        end
    end
    pages[id][3](tabs[id])
    return function()
        w:Destroy()
    end
end
return {
    controls = {
        Pick = 1,
        Width = 820,
        Height = 540,
        Theme = "OLED",
        Family = "Camera",
        Accent = "8EC4FF",
        Silk = "",
        Nav = "Sidebar",
        Rail = 188,
        Chrome = "TrafficLights",
        Find = false,
        History = false,
        Open = false,
        Mobile = false,
        Category = "",
        Category2 = "",
    },
    story = mount,
}
