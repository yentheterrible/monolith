local K = require(game:GetService("ReplicatedStorage").FilmKit)
local box, text = K.box, K.text
local ink, accent, muted = "F5F6F8", "FF954D", "B2B5BF"
local button = K.buttons(accent)
local laps = {
    { 28.42, 34.81, 24.95 },
    { 27.63, 34.5, 24.38 },
    { 27.84, 34.76, 24.49 },
    { 27.23, 33.68, 24.15 },
    { 27.04, 33.20, 24.06 },
    { 26.91, 33.51, 24.39 },
    { 26.72, 32.96, 23.84 },
    { 26.85, 33.32, 23.77 },
}
local times = {}
for i, v in laps do
    times[i] = math.round((v[1] + v[2] + v[3]) * 100) / 100
end
local best = math.min(table.unpack(times))
local function clock(t)
    return string.format("%d:%05.2f", math.floor(t / 60), t % 60)
end
return {
    controls = { Matte = "232327", Second = false, Detail = false, Isolate = false, Replay = false },
    story = function(props)
        local win, p = K.window(props, "Velocity", 760, 420, "Graphite", "17181C", accent, "24252A", "35363B", {
            Navigation = { Mode = "Horizontal", History = false },
            WindowControls = { Style = "Minimal" },
            Theme = {
                Group = Color3.fromHex("27292F"),
                Control = Color3.fromHex("393D44"),
                Input = Color3.fromHex("2E3036"),
                Hover = Color3.fromHex("484C54"),
                Pressed = Color3.fromHex("535860"),
                Inactive = Color3.fromHex("525760"),
                Selected = Color3.fromHex("4C3425"),
                SelectedText = Color3.fromHex("FFE5D0"),
                Popup = Color3.fromHex("292C32"),
                Border = Color3.fromHex("4D5159"),
                Separator = Color3.fromHex("42464E"),
                Muted = Color3.fromHex("C6C9D0"),
                Focus = Color3.fromHex(accent),
            },
        })
        local live = win:CreateTab({ Title = "Telemetry" })
        local history = win:CreateTab({ Title = "Lap times" })
        local settings = win:CreateTab({ Title = "Garage" })
        win.Title.Visible = false
        win.Nav.Position = UDim2.fromOffset(212, 7)
        win.Nav.Size = UDim2.fromOffset(427, 44)
        K.mark(p, "Velocity", 20, 12, 33)
        text(p, "Velocity", 62, 7, 118, 44, 24, ink, "Bold")
        K.light(win.Root, "24272E", "191B20", "121418", 104)
        local dash = K.page(win, p, live, 0, 0, 760, 420)
        text(dash, "North loop    /    Time trial    /    Lap 9", 23, 65, 420, 28, 16, muted, "Medium")
        local vehicle = text(dash, "Raven GT   •   RWD", 447, 65, 288, 28, 16, ink, "Medium", "Right")
        local instruments = box(dash, 16, 95, 728, 150, "212120", 10)
        K.light(instruments, "31343A", "24262C", "1C1D23")
        local speed = text(dash, "184", 20, 86, 198, 102, 100, ink, "Bold")
        text(dash, "km/h", 178, 141, 80, 33, 23, muted, "Medium")
        local gear = text(dash, "4", 315, 104, 75, 57, 49, accent, "Bold", "Center")
        text(dash, "GEAR", 315, 157, 75, 19, 13, muted, "Bold", "Center")
        local ticks = {}
        for i = 1, 40 do
            ticks[i] = box(dash, 30 + (i - 1) * 9, 194, 6, 19, "3D4046", 2)
            ticks[i].Rotation = 11
        end
        local rpm = text(dash, "", 25, 217, 220, 23, 14, muted, "Medium")
        text(dash, "8,000", 295, 217, 90, 23, 14, muted, "Medium", "Right")
        box(dash, 413, 106, 1, 121, "4B4946")
        local readouts = {}
        for i, title in { "Lap elapsed", "Session best", "Live delta" } do
            local y = 96 + (i - 1) * 46
            text(dash, title, 441, y, 132, 39, 17, muted, "Medium")
            readouts[i] =
                text(dash, "", 551, y, 183, 39, 29, if i == 3 then "80DFB5" else ink, "Bold", "Right", "BuilderMono")
        end
        local t = 0
        local function tickSpeed(dt)
            t += dt
            local v = 184 + math.min(t, 2.1) * 14
            local g = if v < 201 then 4 else 5
            local rev = math.round(v * (if g == 4 then 37 else 30) / 10) * 10
            speed.Text = tostring(math.round(v))
            gear.Text = tostring(g)
            rpm.Text = string.format("%d,%03d RPM", math.floor(rev / 1000), rev % 1000)
            for i, segment in ticks do
                segment.BackgroundColor3 = Color3.fromHex(
                    if i <= math.round(rev / 200) then (if i >= 36 then "FA6942" else accent) else "454341"
                )
            end
            readouts[1].Text = clock(61.32 + t)
            readouts[2].Text = clock(best)
            readouts[3].Text = string.format("−%.2f s", 0.19 + t * 0.045)
        end
        tickSpeed(0)
        if props.controls.Replay then
            win.Scope:Connect(game:GetService("RunService").Heartbeat, function(dt)
                if dash.Visible then
                    tickSpeed(dt)
                end
            end)
        end
        K.section(live, dash, 20, 254, 720):LineChart({
            Title = "Lap time  •  seconds",
            Default = times,
            Category = "Lap",
            Unit = "s",
            Highlight = "Minimum",
            Gridlines = true,
        })
        local analysis = K.page(win, p, history, 20, 72, 720, 333)
        text(analysis, "Completed laps", 4, 0, 193, 31, 21, ink, "Medium")
        text(analysis, "Δ vs. best (s)", 193, 0, 130, 31, 14, muted, "Medium", "Right")
        local rows = {}
        local info = box(analysis, 363, 0, 357, 328, "282726", 12)
        K.light(info, "35373E", "24272E", "202227")
        local function show(index)
            for i, row in rows do
                row.BackgroundTransparency = if i == index then 0 else 1
                row.LapMark.Visible = i == index
            end
            for _, child in info:GetChildren() do
                if child:IsA("GuiObject") then
                    child:Destroy()
                end
            end
            text(info, string.format("LAP  %02d", index), 18, 17, 115, 30, 16, accent, "Bold")
            text(info, clock(times[index]), 95, 13, 243, 41, 31, ink, "Bold", "Right", "BuilderMono")
            box(info, 18, 69, 320, 1, "42434B")
            text(info, "Sector", 18, 81, 104, 25, 14, muted)
            text(info, "Time", 125, 81, 90, 25, 14, muted, nil, "Right")
            text(info, "vs. best lap", 222, 81, 116, 25, 14, muted, nil, "Right")
            for j, value in laps[index] do
                local y = 113 + (j - 1) * 44
                local delta = value - laps[assert(table.find(times, best))][j]
                text(info, "S" .. j, 18, y, 80, 33, 18, ink, "Medium")
                text(info, string.format("%.2f s", value), 82, y, 133, 33, 17, ink, "Medium", "Right", "BuilderMono")
                text(
                    info,
                    string.format("%+.2f", delta),
                    222,
                    y,
                    116,
                    33,
                    17,
                    if delta <= 0 then "83DDB5" else accent,
                    "Medium",
                    "Right",
                    "BuilderMono"
                )
            end
            box(info, 18, 253, 320, 1, "42434B")
            text(info, "Total delta", 18, 268, 151, 42, 17, muted, "Medium")
            text(
                info,
                string.format("%+.2f s", times[index] - best),
                166,
                268,
                172,
                42,
                24,
                ink,
                "Bold",
                "Right",
                "BuilderMono"
            )
        end
        for i, v in times do
            local b = button(analysis, "Lap" .. i, 0, 38 + (i - 1) * 37, 338, 34, "493122", 7, function()
                show(i)
            end)
            rows[i] = b
            box(b, 0, 7, 3, 20, accent, 2, "LapMark")
            text(b, string.format("Lap %02d", i), 10, 0, 99, 34, 16, ink, "Medium")
            text(b, clock(v), 98, 0, 118, 34, 16, ink, "Medium", "Right", "BuilderMono")
            text(
                b,
                if v == best then "BEST" else string.format("+%.2f", v - best),
                224,
                0,
                99,
                34,
                15,
                if v == best then accent else muted,
                "Medium",
                "Right"
            )
        end
        show(if props.controls.Detail or props.controls.Isolate then 8 else 7)
        local garage = K.page(win, p, settings, 20, 78, 720, 324)
        local spec = box(garage, 0, 0, 252, 320, "262524", 11)
        K.light(spec, "3A393C", "2C2D33", "222329")
        text(spec, "NORTH LOOP", 17, 15, 215, 21, 13, accent, "Bold")
        local car = text(spec, "", 16, 46, 224, 44, 29, ink, "Bold")
        local drivetrain = text(spec, "", 18, 89, 218, 24, 15, muted, "Medium")
        box(spec, 18, 132, 216, 1, "554B43")
        local numbers = {}
        for i, key in { "Power", "Mass", "Weight split" } do
            local y = 145 + (i - 1) * 40
            text(spec, key, 18, y, 108, 32, 15, muted)
            numbers[i] = text(spec, "", 110, y, 123, 32, 16, ink, "Medium", "Right")
        end
        local telemetry = button(spec, "TelemetryLink", 16, 269, 220, 36, "473126", 7, function()
            win:SelectTab(live)
        end)
        text(telemetry, "Back to telemetry", 0, 0, 220, 36, 15, accent, "Medium", "Center")
        local specs = {
            ["Raven GT   •   RWD"] = { "Raven GT", "Rear-wheel drive", "412 kW", "1,420 kg", "48 / 52" },
            ["Atlas RS   •   AWD"] = { "Atlas RS", "All-wheel drive", "386 kW", "1,510 kg", "53 / 47" },
            ["Nova 2   •   FWD"] = { "Nova 2", "Front-wheel drive", "232 kW", "1,235 kg", "60 / 40" },
        }
        local function selectCar(value)
            local data = specs[value]
            vehicle.Text = value
            car.Text = data[1]
            drivetrain.Text = data[2]
            for i, label in numbers do
                label.Text = data[i + 2]
            end
        end
        selectCar(vehicle.Text)
        text(garage, "Vehicle setup", 274, 0, 420, 25, 18, ink, "Bold")
        local prefs = K.section(settings, garage, 272, 35, 448)
        prefs:Dropdown({
            Title = "Vehicle",
            Options = { "Raven GT   •   RWD", "Atlas RS   •   AWD", "Nova 2   •   FWD" },
            Default = "Raven GT   •   RWD",
            Callback = selectCar,
        })
        prefs:Dropdown({ Title = "Tire compound", Options = { "Soft", "Medium", "Hard" }, Default = "Medium" })
        text(garage, "Driving assists", 274, 128, 420, 25, 18, ink, "Bold")
        local assists = K.section(settings, garage, 272, 163, 448)
        assists:Slider({ Title = "Steering assist", Suffix = "%", Min = 0, Max = 100, Default = 25 })
        assists:Slider({ Title = "Brake bias", Suffix = "%", Min = 35, Max = 75, Default = 58 })
        assists:Toggle({ Title = "Automatic shifting", Default = true })
        assists:Toggle({ Title = "Traction control", Default = true })
        win:SelectTab(if props.controls.Detail then history elseif props.controls.Second then settings else live)
        K.isolate(props, win, info)
        return function()
            win:Destroy()
        end
    end,
}
