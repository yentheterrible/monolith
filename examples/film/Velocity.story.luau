local K = require(game:GetService("ReplicatedStorage").FilmKit)
local box, text, button = K.box, K.text, K.button
local ink, accent, muted = "F5F6F8", "FF954D", "B2B5BF"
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
    controls = { Matte = "232327", Detail = false, Isolate = false, Replay = false },
    story = function(props)
        local win, p = K.window(props, "Velocity", 760, 420, "Graphite", "17181C", accent, "24252A", "35363B", {
            Navigation = { Mode = "Horizontal", History = false },
            WindowControls = { Style = "Minimal" },
        })
        local live = win:CreateTab({ Title = "Telemetry" })
        local history = win:CreateTab({ Title = "Lap times" })
        local settings = win:CreateTab({ Title = "Garage" })
        win.Title.Visible = false
        win.Nav.Position = UDim2.fromOffset(187, 7)
        win.Nav.Size = UDim2.fromOffset(427, 44)
        K.mark(p, "Velocity", 20, 12, 33)
        text(p, "Velocity", 62, 7, 118, 44, 24, ink, "Bold")
        local dash = K.page(win, p, live, 0, 0, 760, 420)
        text(dash, "North loop    /    Time trial    /    Lap 9", 23, 65, 420, 28, 16, muted, "Medium")
        local vehicle = text(dash, "Raven GT   •   RWD", 447, 65, 288, 28, 16, ink, "Medium", "Right")
        local speed = text(dash, "184", 20, 86, 198, 102, 100, ink, "Bold")
        text(dash, "km/h", 178, 141, 80, 33, 23, muted, "Medium")
        local gear = text(dash, "4", 315, 104, 75, 57, 49, accent, "Bold", "Center")
        text(dash, "GEAR", 315, 157, 75, 19, 13, muted, "Bold", "Center")
        local ticks = {}
        for i = 1, 40 do
            ticks[i] = box(dash, 27 + (i - 1) * 9, 194, 6, 19, "3D4046", 2)
            ticks[i].Rotation = 11
        end
        local rpm = text(dash, "", 25, 217, 220, 23, 14, muted, "Medium")
        text(dash, "8,000", 295, 217, 90, 23, 14, muted, "Medium", "Right")
        box(dash, 413, 106, 1, 121, "3E3F47")
        local readouts = {}
        for i, title in { "Current lap", "Session best", "Live delta" } do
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
                    if i <= math.round(rev / 200) then (if i >= 36 then "FA6942" else accent) else "393B41"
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
        text(analysis, "Completed laps", 4, 0, 290, 31, 21, ink, "Medium")
        local rows = {}
        local info = box(analysis, 363, 0, 357, 328, "26272D", 12)
        local function show(index)
            for i, row in rows do
                row.BackgroundTransparency = if i == index then 0 else 1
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
        local prefs = K.section(settings, garage, 0, 0, 720)
        prefs:Dropdown({
            Title = "Vehicle",
            Options = { "Raven GT   •   RWD", "Atlas RS   •   AWD", "Nova 2   •   FWD" },
            Default = "Raven GT   •   RWD",
            Callback = function(value)
                vehicle.Text = value
            end,
        })
        prefs:Slider({ Title = "Steering assist", Min = 0, Max = 100, Default = 25 })
        prefs:Toggle({ Title = "Automatic shifting", Default = true })
        prefs:Toggle({ Title = "Traction control", Default = true })
        win:SelectTab(if props.controls.Detail then history else live)
        K.isolate(props, win, info)
        return function()
            win:Destroy()
        end
    end,
}
