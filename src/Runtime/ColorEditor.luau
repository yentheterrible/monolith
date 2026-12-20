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
    panel, scope = UI.Popup(host, anchor, if wide then 750 else 382, if wide then 331 else 538, function()
        close(false)
    end, options.Material, "Dialog", options.Motion, options.Window.Root)
    panel.Name = "ColorEditor"
    local title = UI.Label(panel, options.Title, 14, 9, 270, 26, 19)
    title.FontFace = UI.Bold
    local x = UI.Button(scope, panel, "", function()
        close(false)
    end, 44, 44)
    x.Name = "Close color editor"
    x.Position = UDim2.fromOffset(if wide then 700 else 332, 0)
    x.BackgroundTransparency = 1
    local closeIcon = drawSymbol(x, "Close", C.Muted, 18)

    local area = UI.Frame(panel, 16, 45, 350, 123, Color3.fromHSV(h, 1, 1), 7)
    area.Name = "SaturationAndBrightness"
    UI.Gradient(UI.Frame(area, 0, 0, 350, 123, white, 7), ColorSequence.new(white), 0, NumberSequence.new(0, 1))
    UI.Gradient(UI.Frame(area, 0, 0, 350, 123, black, 7), ColorSequence.new(black), 90, NumberSequence.new(1, 0))
    local svCursor = ring(area, 13)

    local hueTarget = UI.Frame(panel, 16, 181, 350, 32)
    local hue = UI.Frame(hueTarget, 0, 11, 350, 10, white, 5)
    UI.Label(panel, "Hue", 16, 172, 164, 16, 13, C.Muted)
    local stops = {}
    for index = 0, 6 do
        table.insert(stops, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 1, 1)))
    end
    UI.Gradient(hue, ColorSequence.new(stops))
    local hueCursor = ring(hue, 15)
    local alphaTarget = UI.Frame(panel, 16, 216, 350, 32)
    local alpha = UI.Frame(alphaTarget, 0, 11, 350, 10, white)
    local alphaLabel = UI.Label(panel, "", 16, 207, 190, 16, 13, C.Muted)
    checker(alpha, 350, 10, 5)
    UI.New("UIStroke", alpha, { Color = C.Edge, Transparency = 0.35 })
    local tint = UI.Frame(alpha, 0, 0, 350, 10, current.Color)
    UI.Gradient(tint, ColorSequence.new(white), 0, NumberSequence.new(0, 1))
    local alphaCursor = ring(alpha, 15)
    local fields = if wide then UI.Frame(panel, 368, -207, 382, 538) else panel
    UI.Label(fields, "Previous", 16, 246, 78, 17, 13, C.Muted)
    UI.Label(fields, "Current", 103, 246, 78, 17, 13, C.Muted)
    local previews = UI.Frame(fields, 16, 266, 78, 28, white)
    checker(previews, 78, 28, 7)
    local prior = UI.Frame(previews, 0, 0, 78, 28, current.Color, 4)
    prior.BackgroundTransparency = current.Transparency
    local currentSwatch = UI.Frame(fields, 103, 266, 78, 28, white)
    checker(currentSwatch, 78, 28, 7)
    local active = UI.Frame(currentSwatch, 0, 0, 78, 28, current.Color, 4)
    UI.Label(fields, "Hex · RGB only", 200, 246, 162, 17, 13, C.Muted)
    local hex = UI.Entry(fields, "", 200, 266, 90, 28)
    local status = UI.Label(fields, "Copy and paste change RGB only", 16, 298, 350, 17, 13, C.Muted)
    local rgb, hsv = {}, {}
    local swatches = {}
    local presets = UI.Label(fields, "Presets", 16, 374, 78, 16, 13, C.Muted)
    local selectedPreset = UI.Label(fields, "", 108, 374, 207, 16, 13, C.Muted)
    selectedPreset.TextXAlignment = Enum.TextXAlignment.Right
    presets.FontFace = UI.Medium
    UI.Label(fields, "RGB", 16, 317, 45, 18, 13, C.Muted).FontFace = UI.Medium
    UI.Label(fields, "HSV", 196, 317, 45, 18, 13, C.Muted).FontFace = UI.Medium
    for i, name in ipairs({ "R", "G", "B", "H", "S", "V" }) do
        local column = (i - 1) % 3
        local left = (if i <= 3 then 16 else 196) + column * 58
        UI.Label(fields, name, left, 337, 12, 34, 14, C.Muted)
        local input = UI.Entry(fields, "", left + 14, 337, 41, 34)
        input.Name = name
        input.TextSize = 15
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
            status.Text = "Copy and paste change RGB only"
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
    end, 32, 28)
    copy.Position = UDim2.fromOffset(296, 266)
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
    end, 32, 28)
    paste.Position = UDim2.fromOffset(334, 266)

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
        local tooltip = UI.Frame(fields, 246, 314, 120, 23, C.Control, 6)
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

    UI.Label(fields, "Recent", 16, 429, 350, 16, 13, C.Muted).FontFace = UI.Medium
    local function swatch(color, label, index, y)
        local control = UI.Button(scope, fields, "", function()
            h, s, v = color:ToHSV()
            paint(true)
        end, 46, 40)
        control.Name = label
        control.Position = UDim2.fromOffset(16 + (index - 1) * 51, y - 1)
        control.BackgroundTransparency = 0.44
        local sample = UI.Frame(control, 6, 6, 34, 28, color, 4)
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
            Preset = if y == 391 then index else nil,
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
            swatch(color, "Preset " .. index, index, 391)
        end
    end
    for index, entry in ipairs(recent) do
        swatch(entry.Color, "Recent " .. index, index, 446)
    end
    if #recent == 0 then
        UI.Label(fields, "No recent colors", 16, 446, 350, 32, 13, C.Muted)
    end
    UI.Frame(fields, 16, 487, 350, 1, C.Rule).BackgroundTransparency = 0.45
    local cancel = UI.Button(scope, fields, "Cancel", function()
        close(false)
    end, 92, 36)
    cancel.Position = UDim2.fromOffset(174, 494)
    local apply = UI.Button(scope, fields, "Apply", function()
        close(true)
    end, 92, 36)
    apply.Position = UDim2.fromOffset(274, 494)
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
