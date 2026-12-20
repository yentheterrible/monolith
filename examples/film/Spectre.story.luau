local K = require(game:GetService("ReplicatedStorage").FilmKit)
local box, text = K.box, K.text
local blue, white, muted = "76B8FF", "F1F5FD", "9CA6B7"
local button = K.buttons(blue)
return {
    controls = { Matte = "24272C", Second = false, Detail = false, Isolate = false, Replay = false },
    story = function(props)
        local win, p = K.window(props, "Spectre", 820, 490, "OLED", "000000", blue, "0D0E11", "21242A", {
            Navigation = { Mode = "Sidebar", SidebarWidth = 168, GroupSpacing = 5 },
            Branding = { Title = "Spectre", Subtitle = "v2.4.1", BackgroundColor = Color3.fromHex("162434") },
            SidebarSearch = true,
            Theme = {
                Sidebar = Color3.fromHex("111111"),
                Group = Color3.fromHex("141619"),
                Inactive = Color3.fromHex("484B50"),
                Border = Color3.fromHex("45484C"),
                Separator = Color3.fromHex("32353A"),
                Selected = Color3.fromHex("1B3045"),
                Hover = Color3.fromHex("303336"),
                Pressed = Color3.fromHex("3C4147"),
                Input = Color3.fromHex("202226"),
                Control = Color3.fromHex("23262A"),
            },
        })
        K.light(win.Root, "14202E", "000000", "000000", 120)
        K.light(win.Rail, "222222", "121212", "090909")
        local function icon(parent, id, x, y, col)
            return K.icon(win, parent, id, x, y, 16, col or muted)
        end
        local status = text(p, "Ranked profile   /   Saved", 478, 10, 216, 39, 14, muted, "Medium", "Right")
        icon(p, "check-check", 704, 21, blue)
        local displayContrast, hudContrast
        local tabs, pages = {}, {}
        local category = win:CreateGroup({ Title = "Visuals", Spacing = 0 })
        for i, data in
            {
                { "Display", "sun" },
                { "Crosshair", "radio" },
                { "Interface", "layout-grid" },
                { "Mouse", "sliders-horizontal" },
                { "Keybinds", "keyboard" },
                { "Accessibility", "activity" },
            }
        do
            if i == 4 then
                category = win:CreateGroup({ Title = "Controls", Spacing = 0 })
            end
            local tab = category:CreateTab({ Title = data[1], Icon = "lucide:" .. data[2] })
            tabs[i] = tab
            local page = K.page(win, p, tab, 194, 0, 608, 490)
            pages[i] = page
            if i ~= 2 then
                local s = K.section(tab, page, 0, 70, 608)
                if i == 1 then
                    local diagnostics = box(page, 0, 70, 608, 102, "172331", 10)
                    K.light(diagnostics, "223347", "151E29", "10141A")
                    local values = {}
                    for idx, metric in
                        { { "Frame rate", "144 fps" }, { "Frame time", "6.94 ms" }, { "Latency", "28 ms" } }
                    do
                        local x = 18 + (idx - 1) * 198
                        text(diagnostics, metric[1], x, 13, 170, 27, 15, muted, "Medium")
                        values[idx] = text(diagnostics, metric[2], x, 40, 172, 50, 32, white, "Bold")
                    end
                    s.Root.Position = UDim2.fromOffset(0, 218)
                    text(page, "Performance overlay", 2, 185, 340, 27, 17, white, "Medium")
                    for idx, label in { "Show frame rate", "Show frame time", "Show latency" } do
                        s:Toggle({
                            Title = label,
                            Default = true,
                            Callback = function(on)
                                values[idx].TextTransparency = if on then 0 else 0.6
                            end,
                        })
                    end
                    text(page, "Readability", 2, 354, 230, 26, 17, white, "Medium")
                    local readability = K.section(tab, page, 0, 389, 608)
                    displayContrast = readability:Toggle({
                        Title = "High contrast",
                        Default = false,
                        Callback = function(value)
                            if hudContrast then
                                hudContrast:SetValue(value, true)
                            end
                        end,
                    })
                    readability:Dropdown({
                        Title = "Overlay position",
                        Options = { "Upper right", "Upper left", "Lower right" },
                        Default = "Upper right",
                    })
                elseif i == 5 then
                    s:Keybind({ Title = "Toggle HUD", Default = Enum.KeyCode.H })
                    s:Keybind({ Title = "Show scoreboard", Default = Enum.KeyCode.Tab })
                else
                    for n, label in
                        ({
                            {},
                            {},
                            { "Compact feed", "Team colors", "Show objectives" },
                            { "Invert Y axis", "Smooth scrolling", "Lock cursor" },
                            {},
                            { "Larger labels", "Mono audio", "Reduce camera motion" },
                        })[i]
                    do
                        s:Toggle({ Title = label, Default = n == 2 })
                    end
                end
            end
        end
        local main, tab = pages[2], tabs[2]
        win:SelectTab(tab)
        local function group(y, title, ico)
            icon(main, ico, 5, y + 3, blue)
            text(main, title, 29, y, 210, 22, 17, white, "Medium")
            return K.section(tab, main, 3, y + 32, 242)
        end
        -- Numeric setup readout, deliberately kept free of target or actor artwork.
        local summary = box(main, 263, 77, 342, 142, "161A20", 10, "Configuration")
        K.light(summary, "213040", "131A23", "101319")
        K.stroke(summary, "28323D")
        local mode = text(summary, "Classic", 16, 10, 180, 30, 21, white, "Bold")
        local visible = text(summary, "Enabled", 202, 12, 122, 26, 14, blue, "Medium", "Right")
        box(summary, 16, 51, 310, 1, "35404A")
        local readings = {}
        for i, name in { "Thickness", "Spacing", "Size" } do
            local x = 17 + (i - 1) * 108
            text(summary, name, x, 64, 96, 20, 14, muted, "Medium")
            readings[i] = text(summary, "", x, 84, 96, 44, 27, white, "Bold")
        end
        local chosen = blue
        local rings = {}
        local preset = {}
        local configurations = { { 2, 4, 11 }, { 3, 8, 16 }, { 1, 2, 5 } }
        local titles = { "Classic", "Open", "Micro" }
        local sliders = {}
        local basePreset = 1
        local function paint()
            for i, slider in sliders do
                readings[i].Text = slider:GetValue() .. " px"
            end
            for hex, ring in rings do
                ring.Enabled = string.upper(chosen) == string.upper(hex)
            end
            visible.TextColor3 = Color3.fromHex(chosen):Lerp(Color3.new(1, 1, 1), 0.56)
            mode.Text = "Custom · " .. titles[basePreset]
            for i, b in preset do
                local matches = true
                for j, value in configurations[i] do
                    if sliders[j]:GetValue() ~= value then
                        matches = false
                        break
                    end
                end
                if matches then
                    mode.Text = titles[i]
                end
                b.BackgroundTransparency = if matches then 0 else 1
                b.Caption.TextColor3 = Color3.fromHex(if matches then "101923" else "C2CAD6")
            end
            status.Text = "Ranked profile   /   Saved"
        end
        local hud = group(78, "HUD visibility", "eye")
        hud:Toggle({
            Title = "Show crosshair",
            Default = true,
            Callback = function(v)
                visible.Text = if v then "Enabled" else "Hidden"
            end,
        })
        hud:Toggle({ Title = "Hit indicator", Default = true })
        hud:Toggle({ Title = "Damage numbers", Default = false })
        local input = group(236, "Input", "mouse-pointer-2")
        input:Keybind({ Title = "Focus key", Default = Enum.KeyCode.F })
        input:Toggle({ Title = "Hold to focus", Default = true })
        local assist = group(360, "Accessibility", "contrast")
        hudContrast = assist:Toggle({
            Title = "High contrast",
            Default = false,
            Callback = function(value)
                displayContrast:SetValue(value, true)
            end,
        })
        assist:Toggle({ Title = "Reduce motion", Default = true })
        local s = K.section(tab, main, 263, 267, 342)
        local picker = s:ColorPicker({
            Title = "Reticle color",
            Default = Color3.fromHex(blue),
            Callback = function(v)
                chosen = v.Color:ToHex()
                paint()
            end,
        })
        for i, row in { { "Thickness", 2, 6 }, { "Spacing", 4, 12 }, { "Size", 11, 20 } } do
            sliders[i] = s:Slider({ Title = row[1], Min = 1, Max = row[3], Default = row[2], Callback = paint })
        end
        local function setPreset(i)
            basePreset = i
            for j, v in configurations[i] do
                sliders[j]:SetValue(v)
            end

            paint()
        end
        local strip = box(main, 263, 230, 342, 29, "111317", 7)
        for i, v in titles do
            local b = button(strip, "Preset" .. i, 2 + (i - 1) * 113, 2, 112, 25, blue, 6, function()
                setPreset(i)
            end)
            text(b, v, 0, 0, 112, 25, 13, white, "Medium", "Center")
            win:AttachTooltip(b, "Restore " .. v .. " settings")
            preset[i] = b
        end
        setPreset(1)
        text(main, "Quick colors", 267, 437, 130, 30, 14, muted, "Medium")
        for i, hex in { blue, "5EE6C8", "D2F568", "FFD580", "FF7C86", "CA97FF", "F4F6FF" } do
            local quick = button(main, "Hue" .. i, 414 + (i - 1) * 28, 443, 18, 18, hex, 9, function()
                picker:SetValue(Color3.fromHex(hex))
            end)
            local rim = box(quick, -3, -3, 24, 24, "000000", 12)
            rim.BackgroundTransparency = 1
            local ring = Instance.new("UIStroke")
            ring.Color = Color3.fromHex(white)
            ring.Thickness = 1.5
            ring.Enabled = hex == blue
            ring.Parent = rim
            rings[hex] = ring
        end
        if props.controls.Detail then
            setPreset(2)
            picker:SetValue(Color3.fromHex("5EE6C8"))
            picker:Open()
        end
        if props.controls.Second then
            win:SelectTab(tabs[1])
        end
        K.isolate(props, win, summary)
        return function()
            win:Destroy()
        end
    end,
}
