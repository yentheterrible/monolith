-- A local mastering desk. The waveform and meter readings are fictional.
-- No audio assets, streaming or per-frame timers are involved.
local M = require(game:GetService("ReplicatedStorage").Monolith)
local colors = Color3.fromHex
local mono = Font.new("rbxasset://fonts/families/BuilderMono.json", Enum.FontWeight.Medium)
local sans = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)
local title = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

local function block(parent, x, y, w, h, color)
    local frame = Instance.new("Frame")
    frame.BorderSizePixel = 0
    frame.BackgroundTransparency = if color then 0 else 1
    frame.BackgroundColor3 = color or Color3.new()
    frame.Position = UDim2.new(x, 0, 0, y)
    frame.Size = UDim2.new(w, 0, 0, h)
    frame.Parent = parent
    return frame
end

local function caption(parent, text, y, h, size, font, color, right)
    local label = Instance.new("TextLabel")
    label.Text = text
    label.FontFace = font
    label.TextSize = size
    label.TextColor3 = color
    label.TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
    label.BackgroundTransparency = 1
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Position = UDim2.fromOffset(0, y)
    label.Size = UDim2.new(0.5, 0, 0, h)
    if right then
        label.Position = UDim2.new(0.5, 0, 0, y)
    end
    label.Parent = parent
    return label
end

local function mount(props)
    local accent = colors(if props.controls.Neutral then "E4E7EB" else "88D7EF")
    local muted = colors("99A9BB")
    local ink = colors("F1F5FA")
    local bounds = props.target.AbsoluteSize
    -- Leave room for the complete monitor strip when its controls stack.
    local portrait = bounds.Y > bounds.X and game:GetService("UserInputService").TouchEnabled
    local window = M.CreateWindow(props.target, {
        Title = "Signal desk",
        ThemePreset = "OLED",
        Theme = { Accent = accent },
        Size = Vector2.new(894, if portrait then 640 else 524),
        MaxContentWidth = 960,
        Navigation = { Mode = "None", History = false },
        Appearance = { Density = "Compact", Geometry = { Padding = 10, Gap = 7 } },
        Motion = { WindowOpen = false },
    })
    local tab = window:CreateTab({ Title = "Signal desk" })
    local envelope, meters = {}, {}
    local future = if props.controls.Neutral then colors("54565C") else colors("465664")
    local quiet = colors("2B333D")
    local hot = if props.controls.Neutral then ink else colors("F3C984")
    local cursor, timecode, peak
    local seconds, trim, mode, dim, mutedOutput = 74, 2, "Stereo", false, false
    -- Cache the three channels once. Seeking and changing gain reuse both
    -- the samples and the existing bars without a background animation.
    local samples = { Stereo = {}, Left = {}, Right = {} }
    local bins = 176
    local stride = if portrait then 2 else 1
    local columnsOnScreen = bins / stride
    local graphHeight = if portrait and bounds.Y < 700 then 66 else 104
    for index = 1, bins do
        local x = index / bins
        local l = math.abs(math.sin(x * 64) * 0.38 + math.cos(x * 193) * 0.27)
        local r = math.abs(math.sin(x * 81) * 0.34 + math.cos(x * 158) * 0.29)
        local shape = math.min(1, x * 20, (1 - x) * 14)
            * math.clamp(1.1 + 0.34 * math.cos(18 * x) - 0.55 * math.cos(33 * x), 0.16, 1.12)
        samples.Left[index] = (0.23 + l) * shape
        samples.Right[index] = (0.23 + r) * shape
        samples.Stereo[index] = (samples.Left[index] + samples.Right[index]) * 0.5
    end
    local lastMode, lastSeconds
    local function repaint()
        local gain = if mutedOutput then -60 else trim - (if dim then 12 else 0)
        local t = seconds / 180
        local values = samples[mode]
        local position = math.clamp(math.floor(t * bins), 1, bins)
        local level = math.max(values[position], values[position + 1] or 0)
        if lastSeconds ~= seconds then
            cursor.Position = UDim2.new(t, 0, 0, 2)
            timecode.Text = string.format("%02d:%02d.000", math.floor(seconds / 60), seconds % 60)
            for index, bar in ipairs(envelope) do
                bar.BackgroundColor3 = if index / columnsOnScreen <= t then accent else future
            end
            lastSeconds = seconds
        end
        if lastMode ~= mode then
            for index, bar in ipairs(envelope) do
                bar.Size = UDim2.new(
                    0.68 / columnsOnScreen,
                    0,
                    0,
                    math.max(3, math.round((graphHeight - 20) * values[index * stride]))
                )
            end
            lastMode = mode
        end
        if not peak then
            return
        end
        local db = math.clamp(gain - 12 + 13 * level, -60, 0)
        peak.Text = if mutedOutput then "Muted" else string.format("%.1f dB", db)
        for i, line in ipairs(meters) do
            local measured = db - (if mode == "Stereo" and i == 2 then 2.4 else 0)
            for j, cell in ipairs(line) do
                local active = measured > -36 + 36 * (j - 1) / #line
                cell.BackgroundColor3 = if not active then quiet elseif j > #line * 0.82 then hot else accent
            end
        end
    end
    tab:Content(function(host, scope)
        host.AutomaticSize = Enum.AutomaticSize.None
        local extent = graphHeight + 92
        host.Size = UDim2.new(1, 0, 0, extent)
        local panel = block(host, 0, 0, 1, extent)
        panel.Position = UDim2.fromOffset(14, 0)
        panel.Size = UDim2.new(1, -28, 0, extent)
        local track = caption(panel, "Glass Meridian", 0, 36, 28, title, ink)
        local meta = caption(panel, "MIX 04    /    48 kHz    /    24 BIT", 36, 18, 13, mono, muted)
        timecode = caption(panel, "", 0, 36, 26, mono, ink, true)
        caption(panel, "03:00.000", 36, 18, 13, mono, muted, true)
        local graph = Instance.new("TextButton")
        graph.Name = "Seek"
        graph.BackgroundTransparency = 1
        graph.Text = ""
        graph.AutoButtonColor = false
        graph.Position = UDim2.fromOffset(0, 62)
        graph.Size = UDim2.new(1, 0, 0, graphHeight)
        graph.Parent = panel
        block(graph, 0, graphHeight / 2, 1, 1, colors("2A333C"))
        for i = 1, columnsOnScreen do
            local bar = block(graph, (i - 0.5) / columnsOnScreen, graphHeight / 2, 0, 1, accent)
            bar.AnchorPoint = Vector2.new(0.5, 0.5)
            envelope[i] = bar
        end
        cursor = block(graph, 0, 2, 0, graphHeight - 4, ink)
        cursor.Size = UDim2.fromOffset(2, graphHeight - 4)
        local flag = block(cursor, 0, 0, 0, 5, ink)
        flag.Size = UDim2.fromOffset(10, 5)
        flag.Position = UDim2.fromOffset(-4, 0)
        local stamps = {}
        for i = 0, 36 do
            local tick = block(panel, i / 36, extent - 28, 0, 1, colors("49515C"))
            tick.Size = UDim2.fromOffset(1, if i % 6 == 0 then 7 else 3)
            if i % 6 == 0 then
                local label = caption(
                    panel,
                    string.format("%02d:%02d", math.floor(i / 12), i * 5 % 60),
                    extent - 18,
                    16,
                    12,
                    mono,
                    muted
                )
                label.Size = UDim2.fromOffset(44, 16)
                label.AnchorPoint = Vector2.new(if i == 0 then 0 elseif i == 36 then 1 else 0.5, 0)
                label.TextXAlignment = if i == 0
                    then Enum.TextXAlignment.Left
                    elseif i == 36 then Enum.TextXAlignment.Right
                    else Enum.TextXAlignment.Center
                label.Position = UDim2.new(i / 36, 0, 0, extent - 18)
                stamps[i] = label
            end
        end
        local function fit()
            local narrow = panel.AbsoluteSize.X < 460
            track.TextSize = if narrow then 17 else 28
            timecode.TextSize = if narrow then 16 else 26
            meta.Text = if narrow then "MIX 04" else "MIX 04    /    48 kHz    /    24 BIT"
            for i, label in pairs(stamps) do
                label.Visible = not narrow or i % 12 == 0
            end
        end
        fit()
        scope:Connect(panel:GetPropertyChangedSignal("AbsoluteSize"), fit)
        scope:Connect(graph.Activated, function(input)
            if
                input.UserInputType == Enum.UserInputType.Touch
                or input.UserInputType == Enum.UserInputType.MouseButton1
            then
                seconds = math.clamp(
                    math.round((input.Position.X - graph.AbsolutePosition.X) / math.max(1, graph.AbsoluteSize.X) * 180),
                    0,
                    180
                )
            else
                seconds = (seconds + 5) % 181
            end
            repaint()
        end)
    end)
    local strip = tab:Section({ Header = false, Dividers = false })
    local columns = strip:Group({ ColumnWeights = { 55, 45 }, MinColumnWidth = 324, Gap = 0 })
    local monitor = columns:Section({ Title = "Monitor" })
    monitor:SegmentedControl({
        Title = "Source",
        Options = { "Stereo", "Left", "Right" },
        Width = 213,
        Default = mode,
        Callback = function(value)
            mode = value
            repaint()
        end,
    })
    monitor:Slider({
        Title = "Trim (dB)",
        Min = -12,
        Max = 12,
        Default = trim,
        Callback = function(value)
            trim = value
            repaint()
        end,
    })
    monitor:Toggle({
        Title = "Dim by 12 dB",
        Default = false,
        Callback = function(value)
            dim = value
            repaint()
        end,
    })
    local output = columns:Section({ Title = "Output" })
    output:Container(function(holder)
        holder.BackgroundTransparency = 1
        local depth = if window.Geometry.TouchMode then 90 else 68
        local area = block(holder, 0, 0, 1, depth)
        caption(area, "Peak level", 0, 18, 15, sans, muted)
        peak = caption(area, "", 0, 18, 15, mono, ink, true)
        for i = 1, 2 do
            local y = i * math.floor((depth - 18) / 2) + 2
            caption(area, if i == 1 then "L" else "R", y, 14, 12, mono, muted)
            local line = block(area, 0, y + 2, 1, 10)
            line.Position = UDim2.fromOffset(18, y + 2)
            line.Size = UDim2.new(1, -18, 0, 10)
            meters[i] = {}
            for j = 1, 32 do
                meters[i][j] = block(line, (j - 1) / 32, 0, 0.84 / 32, 10, accent)
            end
        end
    end)
    output:Toggle({
        Title = "Mute output",
        Default = false,
        Callback = function(value)
            mutedOutput = value
            repaint()
        end,
    })
    repaint()
    return function()
        window:Destroy()
    end
end
return { controls = { Neutral = false }, story = mount }
