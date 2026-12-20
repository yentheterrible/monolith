local UI = require(script.Parent.UI)
local drawSymbol = require(script.Parent.Symbols)
local Editor = {}
local C = UI.Color
local white, black = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local palette = { "72B4F1", "A99BEB", "78CDB3", "E3B882", "EF98AA", "E9EBF1" }

function Editor.Normalize(value)
    if typeof(value) == "Color3" then
        value = { Color = value, Transparency = 0 }
    end
    if type(value) ~= "table" or typeof(value.Color) ~= "Color3" then
        return nil
    end
    local opacity = value.Transparency
    if opacity == nil then
        opacity = 0
    end
    if type(opacity) ~= "number" or not (opacity >= 0 and opacity <= 1) then
        return nil
    end
    return table.freeze({ Color = value.Color, Transparency = opacity })
end

function Editor.Equal(a, b)
    return math.abs(a.Color.R - b.Color.R) < 0.00001
        and math.abs(a.Color.G - b.Color.G) < 0.00001
        and math.abs(a.Color.B - b.Color.B) < 0.00001
        and a.Transparency == b.Transparency
end

local function checker(root, width, height, cell)
    local colors = { Color3.new(0.68, 0.68, 0.68), Color3.new(0.36, 0.36, 0.36) }
    local stripWidth = cell * 8
    for y = 0, height - 1, cell do
        for x = 0, width - 1, stripWidth do
            local span = math.min(stripWidth, width - x)
            local strip = UI.Frame(root, x, y, span, math.min(cell, height - y), white)
            strip.Name = "CheckerStrip"
            local phase = (y / cell) % 2
            local stops = { ColorSequenceKeypoint.new(0, colors[phase + 1]) }
            -- Limit each strip to eight cells to fit the native ColorSequence keypoint budget.
            for offset = cell, span - 1, cell do
                table.insert(stops, ColorSequenceKeypoint.new((offset - 0.01) / span, colors[phase + 1]))
                phase = 1 - phase
                table.insert(stops, ColorSequenceKeypoint.new(offset / span, colors[phase + 1]))
            end
            table.insert(stops, ColorSequenceKeypoint.new(1, colors[phase + 1]))
            UI.Gradient(strip, ColorSequence.new(stops))
        end
    end
end

local function ring(parent, size)
    local marker = UI.Frame(parent, 0, 0, size, size, nil, size / 2)
    marker.AnchorPoint = Vector2.new(0.5, 0.5)
    local outline = UI.Frame(marker, -1, -1, size + 2, size + 2, nil, (size + 2) / 2)
    UI.New("UIStroke", outline, { Color = black, Thickness = 1.5, Transparency = 0.22 })
    UI.New("UIStroke", marker, { Color = white, Thickness = 2 })
    return marker
end

function Editor.Open(host, anchor, current, options, recent, finish)
    local h, s, v = current.Color:ToHSV()
    local transparency = current.Transparency
    local closed = false
    local panel, scope
    local viewport = host.AbsoluteSize
    if viewport.X <= 0 and workspace.CurrentCamera then
        viewport = workspace.CurrentCamera.ViewportSize
    end
    local wide = viewport.X >= 600 and viewport.Y < 550 and viewport.X > viewport.Y
    -- Below the desktop panel width, stack channel labels above their
    -- values instead of shrinking all six numeric targets with UIScale.
    local narrow = wide or (viewport.X > 0 and viewport.X < 398)
    local panelWidth = if wide then math.clamp(viewport.X - 32, 568, 750) elseif narrow then 304 else 382
    local panelHeight = if wide then 308 elseif narrow then 550 else 538
    local side = if narrow then 12 else 16
    local width = if wide then panelWidth - 372 elseif narrow then 280 else 350
    local function draft()
        return Editor.Normalize({ Color = Color3.fromHSV(h, s, v), Transparency = transparency })
    end
    local function close(save)
        if closed then
            return
        end
        closed = true
        scope:Destroy()
        finish(if save then draft() else nil)
    end
    panel, scope = UI.Popup(host, anchor, panelWidth, panelHeight, function()
        close(false)
    end, options.Material, "Dialog", options.Motion, options.Window.Root)
    panel.Name = "ColorEditor"
    local title = UI.Label(panel, options.Title, 14, 9, math.min(270, width), 26, 19)
    title.FontFace = UI.Bold
    title.TextTruncate = Enum.TextTruncate.AtEnd
    local x = UI.Button(scope, panel, "", function()
        close(false)
    end, 44, 44)
    x.Name = "Close color editor"
    x.Position = UDim2.fromOffset(panelWidth - 50, 0)
    x.BackgroundTransparency = 1
    local closeIcon = drawSymbol(x, "Close", C.Muted, 18)

    local areaHeight = if wide then 128 elseif narrow then 90 else 123
    local area = UI.Frame(panel, side, 45, width, areaHeight, Color3.fromHSV(h, 1, 1), 7)
    area.Name = "SaturationAndBrightness"
    UI.Gradient(
        UI.Frame(area, 0, 0, width, areaHeight, white, 7),
        ColorSequence.new(white),
        0,
        NumberSequence.new(0, 1)
    )
    UI.Gradient(
        UI.Frame(area, 0, 0, width, areaHeight, black, 7),
        ColorSequence.new(black),
        90,
        NumberSequence.new(1, 0)
    )
    local svCursor = ring(area, 13)

    local function slider(y)
        local target = UI.Frame(panel, side, y, width, if narrow then 44 else 32)
        local bar = UI.Frame(target, 0, if narrow then 24 else 11, width, 10, white, 5)
        local caption = UI.Label(panel, "", side, if narrow then y else y - 9, 190, 16, 13, C.Muted)
        return target, bar, caption
    end
    local hueTarget, hue, hueLabel = slider(if wide then 178 elseif narrow then 136 else 181)
    hueLabel.Text = "Hue"
    local stops = {}
    for index = 0, 6 do
        table.insert(stops, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 1, 1)))
    end
    UI.Gradient(hue, ColorSequence.new(stops))
    local hueCursor = ring(hue, 15)
    local alphaTarget, alpha, alphaLabel = slider(if wide then 222 elseif narrow then 180 else 216)
    checker(alpha, width, 10, 5)
    UI.New("UIStroke", alpha, { Color = C.Edge, Transparency = 0.35 })
    local tint = UI.Frame(alpha, 0, 0, width, 10, current.Color)
    UI.Gradient(tint, ColorSequence.new(white), 0, NumberSequence.new(0, 1))
    local alphaCursor = ring(alpha, 15)
    local fields = if wide then UI.Frame(panel, panelWidth - 350, -218, 304, 526) else panel
    local colorY = if narrow then 240 else 266
    local colorHeight = if narrow then 44 else 28
    local toolWidth = if narrow then 44 else 32
    local function preview(left, caption)
        local cellWidth = if narrow then 49 else 78
        UI.Label(fields, caption, left, colorY - 20, cellWidth, 17, if narrow then 12 else 13, C.Muted)
        local tile = UI.Frame(fields, left, colorY, cellWidth, colorHeight, white)
        checker(tile, cellWidth, colorHeight, 7)
        return UI.Frame(tile, 0, 0, cellWidth, colorHeight, current.Color, 4)
    end
    local prior = preview(side, "Previous")
    prior.BackgroundTransparency = current.Transparency
    local active = preview(if narrow then 65 else 103, "Current")
    local hexX = if narrow then 118 else 200
    UI.Label(fields, "Hex · RGB only", hexX, colorY - 20, 162, 17, 13, C.Muted)
    local hex = UI.Entry(fields, "", hexX, colorY, if narrow then 78 else 90, colorHeight)
    local status = UI.Label(
        if wide then panel else fields,
        "",
        side,
        if wide then 275 else colorY + colorHeight + 4,
        width,
        17,
        13,
        C.Muted
    )
    status.TextTruncate = Enum.TextTruncate.AtEnd
    local rgb, hsv = {}, {}
    local swatches = {}
    local presetY = if wide then 368 elseif narrow then 388 else 390
    local recentY = if wide then 431 elseif narrow then 452 else 445
    local presets = UI.Label(fields, "Presets", side, presetY - 17, 78, 16, 13, C.Muted)
    local selectedPreset = UI.Label(fields, "", 100, presetY - 17, if narrow then 192 else 215, 16, 13, C.Muted)
    selectedPreset.TextXAlignment = Enum.TextXAlignment.Right
    presets.FontFace = UI.Medium
    if narrow then
        -- Keep a visible group break without shrinking the 44 px input targets.
        local divider = UI.Frame(fields, 151, if wide then 309 else 329, 1, 30, C.Muted)
        divider.BackgroundTransparency = 0.46
    else
        UI.Label(fields, "RGB", 16, 317, 45, 18, 13, C.Muted).FontFace = UI.Medium
        UI.Label(fields, "HSV", 196, 317, 45, 18, 13, C.Muted).FontFace = UI.Medium
    end
    for i, name in ipairs({ "R", "G", "B", "H", "S", "V" }) do
        local column = (i - 1) % 3
        local left = (if i <= 3 then (if narrow then 9 else side) else (if narrow then 159 else 196))
            + column * (if narrow then 46 else 58)
        local input
        if narrow then
            UI.Label(fields, name, left, if wide then 284 else 304, 44, 18, 13, C.Muted).TextXAlignment =
                Enum.TextXAlignment.Center
            input = UI.Entry(fields, "", left, if wide then 302 else 322, 44, 44)
        else
            UI.Label(fields, name, left, 337, 12, 34, 14, C.Muted)
            input = UI.Entry(fields, "", left + 14, 337, 41, 34)
        end
        input.Name = name
        input.FontFace = UI.Numerals
        input.TextSize = 14
        table.insert(if i <= 3 then rgb else hsv, input)
    end
    local function paint(live)
        local value = draft()
        local color = value.Color
        area.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.fromScale(h, 0.5)
        alphaCursor.Position = UDim2.fromScale(transparency, 0.5)
        alphaLabel.Text = "Transparency: " .. math.round(transparency * 100) .. "%"
        tint.BackgroundColor3 = color
        active.BackgroundColor3 = color
        active.BackgroundTransparency = transparency
        hex.Text = "#" .. color:ToHex():upper()
        local match
        for _, sw in ipairs(swatches) do
            local selected = sw.Hex == hex.Text
            sw.Ring.Enabled = selected
            sw.Inner.Enabled = selected
            if selected and sw.Preset then
                match = sw.Preset
            end
        end
        selectedPreset.Text = if match then "Preset " .. match .. " selected" else "Custom color"
        if live then
            status.Text = ""
        end
        for i, n in ipairs({ color.R * 255, color.G * 255, color.B * 255 }) do
            rgb[i].Text = tostring(math.round(n))
        end
        for i, n in ipairs({ h * 360, s * 100, v * 100 }) do
            hsv[i].Text = tostring(math.round(n))
        end
        if live and options.OnPreview then
            local ok, reason = pcall(options.OnPreview, value)
            if not ok then
                warn("[Monolith] Color preview: " .. tostring(reason))
            end
        end
    end

    local function fromHex(raw)
        local text = raw:match("^%s*#?(%x%x%x%x%x%x)%s*$")
        if not text then
            return false
        end
        h, s, v = Color3.fromHex(text):ToHSV()
        paint(true)
        return true
    end

    local copy = UI.Button(scope, fields, "Copy", function()
        local clipboard = options.Clipboard
        if clipboard and clipboard.Write then
            local ok, result = pcall(clipboard.Write, hex.Text)
            status.Text = if ok and result ~= false
                then "Copied RGB only · transparency unchanged"
                else "Clipboard unavailable"
        else
            hex:CaptureFocus()
            hex.SelectionStart = 1
            hex.CursorPosition = #hex.Text + 1
            status.Text = "Use your system copy shortcut"
        end
    end, toolWidth, colorHeight)
    copy.Position = UDim2.fromOffset(if narrow then 200 else 296, colorY)
    local paste = UI.Button(scope, fields, "Paste", function()
        local clipboard = options.Clipboard
        if clipboard and clipboard.Read then
            local ok, result = pcall(clipboard.Read)
            status.Text = if ok
                    and type(result) == "string"
                    and fromHex(result)
                then "Pasted RGB · transparency unchanged"
                else "No valid hex color"
        else
            hex:CaptureFocus()
            status.Text = "Paste into the hex field"
        end
    end, toolWidth, colorHeight)
    paste.Position = UDim2.fromOffset(if narrow then 248 else 334, colorY)

    local function clipboardIcon(button, identifier, label)
        button.Name = label
        UI.New(
            "UIStroke",
            button,
            { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.Edge, Transparency = 0.45 }
        )
        button.TextTransparency = 1
        local icon = options.Icons:CreateInterface(button, identifier, C.Text)
        local function tintClipboard(colors)
            UI.TintIcon(icon, colors.Icon or colors.Text or C.Text)
        end
        options.Window.Theme:BindColors(scope, { Icon = true, Text = true }, tintClipboard)
        tintClipboard(options.Window.Theme.Colors)
        local tooltip = UI.Frame(
            if wide then panel else fields,
            if wide then side elseif narrow then 172 else 246,
            if wide then 272 else colorY + colorHeight + 1,
            120,
            23,
            C.Control,
            6
        )
        tooltip.ZIndex = 5
        tooltip.Visible = false
        local caption = UI.Label(tooltip, label, 0, 0, 120, 23, 13)
        caption.TextXAlignment = Enum.TextXAlignment.Center
        caption.ZIndex = 6
        local function show()
            tooltip.Visible = true
        end
        local function hide()
            tooltip.Visible = false
        end
        scope:Connect(button.MouseEnter, show)
        scope:Connect(button.MouseLeave, hide)
        scope:Connect(button.SelectionGained, show)
        scope:Connect(button.SelectionLost, hide)
    end
    clipboardIcon(copy, "lucide:copy", "Copy hex")
    clipboardIcon(paste, "lucide:clipboard", "Paste hex")
    scope:Connect(hex.FocusLost, function()
        if not fromHex(hex.Text) then
            status.Text = "Enter six hex digits"
            paint(false)
        end
    end)
    local function field(input, max, set)
        scope:Connect(input.FocusLost, function()
            local n = tonumber(input.Text)
            if n and n >= 0 and n <= max then
                set(n / max)
                paint(true)
            else
                status.Text = "Value must be 0–" .. max
                paint(false)
            end
        end)
    end
    local channels = { "R", "G", "B" }
    for i, input in ipairs(rgb) do
        field(input, 255, function(n)
            local color = Color3.fromHSV(h, s, v)
            local values = { color.R, color.G, color.B }
            values[i] = n
            h, s, v = Color3.new(values[1], values[2], values[3]):ToHSV()
        end)
        input.Name = channels[i]
    end
    for i, input in ipairs(hsv) do
        field(input, if i == 1 then 360 else 100, function(n)
            if i == 1 then
                h = n
            elseif i == 2 then
                s = n
            else
                v = n
            end
        end)
    end
    UI.Drag(scope, area, function(nx, ny)
        s, v = nx, 1 - ny
        paint(true)
    end)
    UI.Drag(scope, hueTarget, function(nx)
        h = nx
        paint(true)
    end)
    UI.Drag(scope, alphaTarget, function(nx)
        transparency = nx
        paint(true)
    end)

    UI.Label(fields, "Recent", side, recentY - 17, width, 16, 13, C.Muted).FontFace = UI.Medium
    local function swatch(color, label, index, y)
        local control = UI.Button(scope, fields, "", function()
            h, s, v = color:ToHSV()
            paint(true)
        end, if narrow then 44 else 46, if narrow then 44 else 40)
        control.Name = label
        control.Position = UDim2.fromOffset(side + (index - 1) * (if narrow then 47 else 51), y)
        control.BackgroundTransparency = 0.44
        local sample = UI.Frame(control, if narrow then 5 else 6, if narrow then 8 else 6, 34, 28, color, 4)
        local border = UI.New("UIStroke", sample, { Color = black, Thickness = 2 })
        local outer = UI.New(
            "UIStroke",
            control,
            { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = white, Thickness = 1.5 }
        )
        table.insert(swatches, {
            Inner = border,
            Ring = outer,
            Hex = "#" .. color:ToHex():upper(),
            Preset = if y == presetY then index else nil,
        })
    end
    for index = 1, math.min(6, #(options.Presets or palette)) do
        local entry = (options.Presets or palette)[index]
        local color = if typeof(entry) == "Color3"
            then entry
            else if type(entry) == "string" and entry:match("^#?%x%x%x%x%x%x$")
                then Color3.fromHex((entry:gsub("#", "")))
                else nil
        if color then
            swatch(color, "Preset " .. index, index, presetY)
        end
    end
    for index, entry in ipairs(recent) do
        swatch(entry.Color, "Recent " .. index, index, recentY)
    end
    if #recent == 0 then
        UI.Label(fields, "No recent colors", side, recentY, if wide then 280 else width, 32, 13, C.Muted)
    end
    if not narrow then
        UI.Frame(fields, 16, 487, 350, 1, C.Rule).BackgroundTransparency = 0.45
    end
    local footerY = if wide then 478 elseif narrow then 501 else 494
    local cancel = UI.Button(scope, fields, "Cancel", function()
        close(false)
    end, 92, if narrow then 44 else 36)
    cancel.Position = UDim2.fromOffset(if narrow then 100 else 174, footerY)
    local apply = UI.Button(scope, fields, "Apply", function()
        close(true)
    end, 92, if narrow then 44 else 36)
    apply.Position = UDim2.fromOffset(if narrow then 200 else 274, footerY)
    UI.BindOverlay(scope, panel, options.Window, apply)
    local function tintClose(colors)
        UI.TintIcon(closeIcon, colors.MutedIcon or colors.Muted or C.Muted)
    end
    options.Window.Theme:BindColors(scope, { MutedIcon = true, Muted = true }, tintClose)
    tintClose(options.Window.Theme.Colors)
    paint(false)
    return function()
        close(false)
    end
end

return Editor
