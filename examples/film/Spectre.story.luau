local K = require(game:GetService("ReplicatedStorage").FilmKit)
local box, text, button = K.box, K.text, K.button
local blue, white, muted = "76B8FF", "F1F5FD", "9CA6B7"
return {
    controls = { Matte = "24272C", Detail = false, Replay = false },
    story = function(props)
        local win, p, tab = K.window(props, "Spectre", 820, 490, "OLED", "000000", blue, "111315", "23262B")
        local function icon(parent, id, x, y, col)
            return K.icon(win, parent, id, x, y, 16, col or muted)
        end
        box(p, 1, 1, 176, 488, "0B0D10", 14)
        box(p, 163, 1, 14, 488, "0B0D10")
        box(p, 177, 1, 1, 488, "22252B")
        K.mark(p, "Spectre", 17, 19, 30)
        text(p, "Spectre", 55, 14, 110, 27, 22, white, "Bold")
        text(p, "v2.4.1", 56, 38, 90, 14, 11, muted, "Regular", nil, "BuilderMono")
        local search = K.search(p, 13, 72, 150, 32, "Find settings", "191C21", white, muted)
        icon(p, "search", 23, 80)
        local status = text(p, "Changes saved", 39, 448, 130, 21, 13, muted, "Medium")
        icon(p, "check-check", 17, 451, blue)
        local pages, nav = {}, {}
        local function selectPage(i)
            for n, f in pages do
                f.Visible = n == i
                nav[n].BackgroundTransparency = if n == i then 0 else 1
            end
        end
        for i, data in
            {
                { "Display", "monitor", 150 },
                { "Crosshair", "crosshair", 187 },
                { "Interface", "panels-top-left", 224 },
                { "Mouse", "mouse", 303 },
                { "Keybinds", "keyboard", 340 },
                { "Accessibility", "accessibility", 377 },
            }
        do
            local b = button(p, "Nav" .. i, 12, data[3], 152, 34, "182A40", 7, function()
                selectPage(i)
            end)
            nav[i] = b
            icon(b, data[2], 11, 9, if i == 2 then blue else muted)
            text(b, data[1], 37, 0, 114, 34, 14, if i == 2 then blue else "D5DAE4", "Medium")
            local page = box(p, 194, 0, 608, 490, nil, nil, data[1])
            pages[i] = page
            if i ~= 2 then
                text(page, data[1], 0, 14, 315, 40, 22, white, "Bold")
                local s = K.section(tab, page, 0, 70, 608)
                if i == 5 then
                    s:Keybind({ Title = "Toggle HUD", Default = Enum.KeyCode.H })
                    s:Keybind({ Title = "Show scoreboard", Default = Enum.KeyCode.Tab })
                else
                    for n, label in
                        ({
                            { "Show frame time", "Show latency", "High contrast" },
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
        for _, t in { { "VISUALS", 119 }, { "CONTROLS", 272 } } do
            text(p, t[1], 22, t[2], 143, 24, 11, "8591A3", "Bold")
        end
        search:GetPropertyChangedSignal("Text"):Connect(function()
            for i, page in pages do
                nav[i].Visible = page.Name:lower():find(search.Text:lower(), 1, true) ~= nil
            end
        end)
        selectPage(2)
        local main = pages[2]
        text(main, "Crosshair", 3, 11, 250, 40, 22, white, "Bold")
        text(main, "Ranked   /   Profile 01", 300, 13, 304, 36, 13, muted, "Medium", "Right")
        box(main, 3, 57, 602, 1, "24272B")
        local function group(y, title, ico)
            icon(main, ico, 5, y + 3, blue)
            text(main, title, 29, y, 210, 22, 15, white, "Bold")
            return K.section(tab, main, 3, y + 32, 242)
        end
        local hud = group(78, "HUD visibility", "eye")
        hud:Toggle({
            Title = "Show crosshair",
            Default = true,
            Callback = function(v)
                main.Preview.Visible = v
            end,
        })
        hud:Toggle({ Title = "Hit indicator", Default = true })
        hud:Toggle({ Title = "Damage numbers", Default = false })
        local input = group(236, "Input", "mouse-pointer-2")
        input:Keybind({ Title = "Focus", Default = Enum.KeyCode.F })
        input:Toggle({ Title = "Hold to focus", Default = true })
        local assist = group(360, "Accessibility", "contrast")
        assist:Toggle({ Title = "High contrast", Default = false })
        assist:Toggle({ Title = "Reduce motion", Default = true })
        local preview = box(main, 263, 77, 342, 142, "161A20", 10, "Preview")
        K.stroke(preview, "282D35")
        for i = 1, 9 do
            box(preview, 11 + i * 32, 9, 1, 124, "1E232B")
        end
        for i = 1, 3 do
            box(preview, 10, 7 + i * 32, 322, 1, "1E232B")
        end
        text(preview, "PREVIEW", 14, 7, 100, 22, 11, muted, "Bold")
        text(preview, "2×", 291, 7, 37, 22, 13, muted, "Medium", "Right")
        local cross = box(preview, 171, 71, 0, 0, nil, nil, "Reticle")
        local arms = {}
        for i = 1, 4 do
            arms[i] = box(cross, 0, 0, 2, 2, blue, 1)
        end
        local dot = box(cross, -2, -2, 4, 4, blue, 2)
        local chosen = "76B8FF"
        local sliders = {}
        local interactive = false
        local function paint()
            if #sliders < 3 then
                return
            end
            local t, g, s = sliders[1]:GetValue(), sliders[2]:GetValue() * 2, sliders[3]:GetValue() * 2
            for i, arm in arms do
                local k = if i % 2 == 1 then g else -g - s
                local size = if i < 3 then UDim2.fromOffset(s, 2 * t) else UDim2.fromOffset(2 * t, s)
                local pos = if i < 3 then UDim2.fromOffset(k, -t) else UDim2.fromOffset(-t, k)
                local nextProps = { Position = pos, Size = size, BackgroundColor3 = Color3.fromHex(chosen) }
                if interactive then
                    win.Motion:Play(win.Scope, "Toggle", arm, nextProps)
                else
                    for key, value in nextProps do
                        arm[key] = value
                    end
                end
            end
            dot.BackgroundColor3 = Color3.fromHex(chosen)
            status.Text = "Changes saved"
        end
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
        local preset = {}
        local function setPreset(i)
            local settings = ({ { 2, 4, 11 }, { 3, 8, 16 }, { 1, 2, 5 } })[i]
            for j, b in preset do
                b.BackgroundTransparency = if j == i then 0 else 1
            end
            for j, v in settings do
                sliders[j]:SetValue(v)
            end
            dot.Visible = i ~= 3
            paint()
        end
        local strip = box(main, 263, 230, 342, 29, "111317", 7)
        for i, v in { "Classic", "Open", "Micro" } do
            local b = button(strip, "Preset" .. i, 2 + (i - 1) * 113, 2, 112, 25, "2B3848", 6, function()
                setPreset(i)
            end)
            text(b, v, 0, 0, 112, 25, 13, white, "Medium", "Center")
            preset[i] = b
        end
        setPreset(1)
        text(main, "Quick colors", 267, 437, 130, 30, 14, muted, "Medium")
        for i, hex in { blue, "5EE6C8", "D2F568", "FFD580", "FF7C86", "CA97FF", "F4F6FF" } do
            button(main, "Hue" .. i, 414 + (i - 1) * 28, 443, 18, 18, hex, 9, function()
                picker:SetValue(Color3.fromHex(hex))
            end)
        end
        if props.controls.Detail then
            setPreset(2)
            picker:SetValue(Color3.fromHex("5EE6C8"))
            picker:Open()
        end
        interactive = true
        return function()
            win:Destroy()
        end
    end,
}
