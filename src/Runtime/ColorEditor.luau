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

local function checker(root, width, height, cell, radius)
    local colors = { Color3.new(0.68, 0.68, 0.68), Color3.new(0.36, 0.36, 0.36) }
    local stripWidth = cell * 8
    for y = 0, height - 1, cell do
        for x = 0, width - 1, stripWidth do
            local span = math.min(stripWidth, width - x)
            local strip = UI.Frame(root, x, y, span, math.min(cell, height - y), white)
            strip.Name = "CheckerStrip"
            if radius and (x == 0 or x + span == width) and (y == 0 or y + cell >= height) then
                local edge = UDim.new(0, radius)
                local corner = UI.New("UICorner", strip, { CornerRadius = UDim.new() })
                if y == 0 then
                    if x == 0 then
                        corner.TopLeftRadius = edge
                    end
                    if x + span == width then
                        corner.TopRightRadius = edge
                    end
                else
                    if x == 0 then
                        corner.BottomLeftRadius = edge
                    end
                    if x + span == width then
                        corner.BottomRightRadius = edge
                    end
                end
            end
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

-- Keep the full drag range. The marker alone is inset at the endpoints.
local function marker(parent, name)
    local face = UI.Frame(parent, 0, 0, 18, 18, white, 9)
    face.Name = name
    face.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.New("UIStroke", face, { Color = black, Thickness = 1, Transparency = 0.46 })
    return face, UI.Frame(face, 2, 2, 14, 14, white, 7)
end

local function markerPosition(fraction, span)
    return math.clamp(math.round(fraction * span), 10, span - 10)
end

local function hairline(parent)
    return UI.New("UIStroke", parent, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        BorderStrokePosition = Enum.BorderStrokePosition.Inner,
        Color = black,
        Thickness = 1,
        Transparency = 0.81,
    })
end

-- Extra samples near the primary colors smooth the steepest part of
-- each channel ramp. Construct once for all open editors.
local function hueSpectrum()
    local points = {}
    for sector = 0, 5 do
        local rising = sector % 2 == 0
        for _, fraction in { 0, if rising then 0.125 else 0.5, if rising then 0.5 else 0.875 } do
            local hue = (sector + fraction) / 6
            table.insert(points, ColorSequenceKeypoint.new(hue, Color3.fromHSV(hue, 1, 1)))
        end
    end
    table.insert(points, ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)))
    return ColorSequence.new(points)
end
local spectrum = hueSpectrum()

function Editor.Open(host, anchor, current, options, recent, finish)
    local h, s, v = current.Color:ToHSV()
    local transparency = current.Transparency
    local closed = false
    local panel, scope
    local viewport = host.AbsoluteSize
    if viewport.X <= 0 and workspace.CurrentCamera then
        viewport = workspace.CurrentCamera.ViewportSize
    end
    local wide = viewport.X >= 568 and viewport.Y < 550 and viewport.X > viewport.Y
    -- Reserve the same 44 px targets for compact editors. On shorter
    -- screens reclaim space from the gutters and the color well first.
    local low = wide and viewport.Y < 316
    local narrow = wide or (viewport.X > 0 and viewport.X < 398) or options.Window.Geometry.TouchMode == "Portrait"
    local short = narrow and not wide and viewport.Y > 0 and viewport.Y < 566
    local hasRecent = #recent > 0
    local actionsBelowWell = low and hasRecent
    -- Use the vacant history row for the color well until the first color is saved.
    local extra = if wide or hasRecent then 0 elseif narrow then 50 else 46
    local fieldWidth = if wide or viewport.X >= 336 then 320 else 304
    local panelWidth = if wide then math.clamp(viewport.X - 32, 552, 750) elseif narrow then fieldWidth else 382
    local panelHeight = if low
        then math.clamp(viewport.Y - 16, 246, 296)
        elseif wide then math.clamp(viewport.Y - 16, 300, 308)
        elseif short then 494
        elseif narrow then 550
        else 538
    local side = if narrow then 12 else 16
    local width = if wide then panelWidth - 378 else panelWidth - 2 * side
    local fieldSpan = if narrow then fieldWidth - 2 * side else width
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
    local title = UI.Label(panel, options.Title, side, if low then 2 else 9, math.min(width, panelWidth - 72), 26, 20)
    title.FontFace = UI.Bold
    title.TextTruncate = Enum.TextTruncate.AtEnd
    local x = UI.Button(scope, panel, "", function()
        close(false)
    end, 44, 44)
    x.Name = "Close color editor"
    x.Position = UDim2.fromOffset(panelWidth - 50, 0)
    x.BackgroundTransparency = 1
    local closeIcon = drawSymbol(x, "Close", C.Muted, 18)

    -- Keep the full drag surface between the title and the two 44 px tracks.
    -- The low layout also reserves a footer below those tracks.
    local areaY = if low then 30 elseif wide then 39 else 45
    local trackBottom = if actionsBelowWell then panelHeight - 48 elseif low then panelHeight - 4 else panelHeight - 28
    local areaHeight = if wide
        then trackBottom - areaY - 96
        elseif short then 64 + extra
        elseif narrow then 90 + extra
        else 123 + extra
    local area = UI.Frame(panel, side, areaY, width, areaHeight, Color3.fromHSV(h, 1, 1), 7)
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
    hairline(area)
    local svCursor, svFill = marker(area, "ColorCursor")

    local function slider(y, name)
        local target = UI.Frame(panel, side, y, width, if narrow then 44 else 32)
        local bar = UI.Frame(target, 0, if narrow then 23 else 10, width, 12, white, 6)
        local captionY = if narrow then y else y - 9
        local caption = UI.Label(panel, name, side, captionY, width - 60, 16, 14)
        caption.FontFace = UI.Medium
        local value = UI.Label(panel, "", side + width - 60, captionY, 60, 16, 14, C.Muted)
        value.TextXAlignment = Enum.TextXAlignment.Right
        value.FontFace = UI.Numerals
        hairline(bar)
        return target, bar, value
    end
    local hueY = if wide then areaY + areaHeight + 4 elseif narrow then areaHeight + 46 else 181 + extra
    local hueTarget, hue, hueValue = slider(hueY, "Hue")
    hueTarget.Name = "HueTrack"
    UI.Gradient(hue, spectrum)
    hueValue.Name = "HueValue"
    local hueCursor, hueFill = marker(hue, "HueCursor")
    local alphaTarget, alpha, alphaValue = slider(hueY + (if narrow then 44 else 35), "Transparency")
    alphaTarget.Name = "TransparencyTrack"
    alphaValue.Name = "TransparencyValue"
    alpha.BackgroundTransparency = 1
    checker(alpha, width, 12, 6, 3)
    local tint = UI.Frame(alpha, 0, 0, width, 12, current.Color, 3)
    UI.Gradient(tint, ColorSequence.new(white), 0, NumberSequence.new(0, 1))
    local alphaCursor, alphaFill = marker(alpha, "TransparencyCursor")
    -- On low landscape screens the actions fit under the well, leaving
    -- the full height of the other column for four rows of color fields.
    local fields = if wide then UI.Frame(panel, panelWidth - 366, 0, fieldWidth, panelHeight) else panel
    local pitch = if wide then math.floor((panelHeight - (if low then 6 else 60)) / 4) else 0
    local tight = low and pitch < 64
    local colorY, channelY, presetY, recentY
    if wide and not hasRecent then
        local spare = panelHeight - 246
        colorY = 19 + math.floor(spare / 6)
        channelY = 80 + math.floor(spare / 2)
        presetY = 145 + math.floor(spare * 0.8)
    elseif wide then
        colorY = if tight then 17 else 19
        channelY = colorY + pitch - (if tight then 1 else 0)
        presetY = channelY + pitch + (if tight then 3 else 7)
        recentY = math.min(presetY + pitch, panelHeight - (if low then 48 else 94))
    else
        colorY = (if short then 214 elseif narrow then 240 else 266) + extra
        channelY = (if short then 274 elseif narrow then 322 else 332) + extra
        presetY = (if short then 339 else 391) + extra
        recentY = if short then 399 elseif narrow then 453 else 449
    end
    local colorHeight = if narrow then 44 else 30
    local toolWidth = if narrow then 44 else 34
    local previewLabelY = colorY - (if tight or short then 16 elseif wide then 18 else 20)
    local function preview(left, caption)
        local cellWidth = if narrow then 48 else 76
        UI.Label(fields, caption, left, previewLabelY, cellWidth, 17, if narrow then 13 else 14, C.Muted).FontFace =
            UI.Medium
        -- One strip per row, with at least 8 px in the last row for the rounded edge.
        local tile = UI.Frame(fields, left, colorY, cellWidth, colorHeight)
        tile.Name = caption .. "Checker"
        checker(tile, cellWidth, colorHeight, if narrow then 9 else 10, 6)
        tile.Visible = current.Transparency > 0
        local fill = UI.Frame(fields, left, colorY, cellWidth, colorHeight, current.Color, 6)
        hairline(fill)
        fill.BackgroundTransparency = current.Transparency
        return fill, tile
    end
    preview(side, "Previous")
    local active, activeChecker = preview(if narrow then 63 else 95, "Current")
    local hexX = if narrow then 119 else 182
    UI.Label(fields, "Hex (RGB)", hexX, previewLabelY, 94, 17, 14, C.Muted).FontFace = UI.Medium
    local hex = UI.Entry(fields, "", hexX, colorY, if narrow then fieldWidth - 229 else 100, colorHeight)
    hex.Name = "Hex"
    hex.FontFace = UI.Numerals
    hex.TextSize = if narrow then 15 else 16
    local status = UI.Label(
        if wide then panel else fields,
        "",
        side,
        if short then 14 elseif low then 5 elseif wide then panelHeight - 24 else colorY + colorHeight + 2,
        if short then panelWidth - 70 else width,
        17,
        13,
        C.Muted
    )
    status.TextTruncate = Enum.TextTruncate.AtEnd
    local sharedTitle = short or low
    if sharedTitle then
        scope:Connect(status:GetPropertyChangedSignal("Text"), function()
            title.Visible = status.Visible and status.Text == ""
        end)
    end
    local rgb, hsv = {}, {}
    local swatches = {}
    local presetLabelY = presetY - (if tight then 14 else 17)
    local presets = UI.Label(fields, "Presets", side, presetLabelY, 78, if tight then 14 else 16, 14)
    local selectedPreset =
        UI.Label(fields, "", 100, presetLabelY, fieldSpan + side - 100, if tight then 14 else 16, 13, C.Muted)
    selectedPreset.TextXAlignment = Enum.TextXAlignment.Right
    presets.FontFace = UI.Medium
    local channelWidth = if narrow then 44 else 52
    local channelHeight = if narrow then 44 else 34
    local spacing = if narrow and fieldWidth == 304 then 4 else 6
    local edge = if narrow and fieldWidth == 304 then 8 else side
    local center = if narrow then fieldWidth / 2 else panelWidth / 2
    local divider = UI.Frame(fields, center, channelY + 7, 1, channelHeight - 14, C.Muted)
    divider.BackgroundTransparency = 0.38
    for i, name in ipairs({ "R", "G", "B", "H", "S", "V" }) do
        local column = (i - 1) % 3
        local left = if i <= 3
            then edge + column * (channelWidth + spacing)
            else 2 * center - edge - channelWidth - (2 - column) * (channelWidth + spacing)
        local label = UI.Label(
            fields,
            name,
            left,
            channelY - (if tight then 15 elseif wide or short then 16 else 18),
            channelWidth,
            if tight then 15 else 16,
            14,
            C.Muted
        )
        label.FontFace = UI.Medium
        label.TextXAlignment = Enum.TextXAlignment.Center
        local input = UI.Entry(fields, "", left, channelY, channelWidth, channelHeight)
        input.Name = name
        input.FontFace = UI.Numerals
        input.TextSize = 16
        table.insert(if i <= 3 then rgb else hsv, input)
    end
    local function paint(live)
        local value = draft()
        local color = value.Color
        area.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.fromOffset(markerPosition(s, width), markerPosition(1 - v, areaHeight))
        hueCursor.Position = UDim2.fromOffset(markerPosition(h, width), 6)
        alphaCursor.Position = UDim2.fromOffset(markerPosition(transparency, width), 6)
        svFill.BackgroundColor3 = color
        hueFill.BackgroundColor3 = area.BackgroundColor3
        alphaFill.BackgroundColor3 = color:Lerp(Color3.new(0.52, 0.52, 0.52), transparency)
        hueValue.Text = math.round(h * 360) .. "°"
        alphaValue.Text = math.round(transparency * 100) .. "%"
        tint.BackgroundColor3 = color
        active.BackgroundColor3 = color
        active.BackgroundTransparency = transparency
        activeChecker.Visible = transparency > 0
        hex.Text = "#" .. color:ToHex():upper()
        local match
        for _, sw in ipairs(swatches) do
            local selected = sw.Hex == hex.Text
            sw.Ring.Enabled = selected
            sw.Check.Visible = selected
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
                then (if low or short then "Copied RGB only" else "Copied RGB only · transparency unchanged")
                else "Clipboard unavailable"
        else
            hex:CaptureFocus()
            hex.SelectionStart = 1
            hex.CursorPosition = #hex.Text + 1
            status.Text = "Use your system copy shortcut"
        end
    end, toolWidth, colorHeight)
    copy.Position = UDim2.fromOffset(if narrow then fieldWidth - 104 else 290, colorY)
    local paste = UI.Button(scope, fields, "Paste", function()
        local clipboard = options.Clipboard
        if clipboard and clipboard.Read then
            local ok, result = pcall(clipboard.Read)
            status.Text = if ok
                    and type(result) == "string"
                    and fromHex(result)
                then (if low or short then "Pasted RGB only" else "Pasted RGB · transparency unchanged")
                else "No valid hex color"
        else
            hex:CaptureFocus()
            status.Text = "Paste into the hex field"
        end
    end, toolWidth, colorHeight)
    paste.Position = UDim2.fromOffset(if narrow then fieldWidth - 56 else 332, colorY)

    local function clipboardIcon(button, identifier, label)
        button.Name = label
        UI.New(
            "UIStroke",
            button,
            { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.Edge, Transparency = 0.73 }
        )
        button.TextTransparency = 1
        local icon = options.Icons:CreateInterface(button, identifier, C.Text, 18)
        local function tintClipboard(colors)
            UI.TintIcon(icon, colors.Icon or colors.Text or C.Text)
        end
        options.Window.Theme:BindColors(scope, { Icon = true, Text = true }, tintClipboard)
        tintClipboard(options.Window.Theme.Colors)
        local tipHeight = if sharedTitle or wide then 23 else 20
        local tooltip = UI.Frame(
            if wide then panel else fields,
            if short or wide then side elseif narrow then 172 else 246,
            if short then 10 elseif low then 3 elseif wide then panelHeight - 26 else colorY + colorHeight,
            120,
            tipHeight,
            C.Control,
            6
        )
        tooltip.ZIndex = 5
        tooltip.Visible = false
        local caption = UI.Label(tooltip, label, 0, 0, 120, tipHeight, 13)
        caption.TextXAlignment = Enum.TextXAlignment.Center
        caption.ZIndex = 6
        local activated = false
        local function show()
            if activated then
                return
            end
            tooltip.Visible = true
            if sharedTitle then
                status.Visible = false
                title.Visible = false
            end
        end
        local function hide()
            tooltip.Visible = false
            if sharedTitle then
                status.Visible = true
                title.Visible = status.Text == ""
            end
        end
        local function leave()
            activated = false
            hide()
        end
        scope:Connect(button.MouseEnter, show)
        scope:Connect(button.MouseLeave, leave)
        -- Keep the result visible even while the pointer or focus stays on the action.
        scope:Connect(button.Activated, function()
            hide()
            activated = true
        end)
        scope:Connect(button.SelectionGained, show)
        scope:Connect(button.SelectionLost, leave)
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

    if hasRecent then
        UI.Label(
            fields,
            "Recent",
            side,
            recentY - (if wide then 15 elseif short then 16 else 17),
            fieldSpan,
            if wide then 15 else 16,
            14
        ).FontFace =
            UI.Medium
    end
    local swatchHeight = if narrow then 44 else 40
    local function swatch(color, label, index, y)
        local control = UI.Button(scope, fields, "", function()
            h, s, v = color:ToHSV()
            paint(true)
        end, if narrow then 44 else 46, swatchHeight)
        control.Name = label
        control.Position = UDim2.fromOffset(side + math.round((index - 1) * (fieldSpan - control.Size.X.Offset) / 5), y)
        control.BackgroundTransparency = 0.80
        UI.Round(control, 8)
        local sample = UI.Frame(control, 3, 3, control.Size.X.Offset - 6, swatchHeight - 6, color, 6)
        hairline(sample)
        local ink = if color.R * 0.299 + color.G * 0.587 + color.B * 0.114 > 0.56 then black else white
        local check = options.Icons:CreateInterface(sample, "lucide:check", ink, 22)
            or drawSymbol(sample, "lucide:check", ink, 22)
        local outer = UI.New("UIStroke", control, {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            BorderStrokePosition = Enum.BorderStrokePosition.Inner,
            Color = white,
            Thickness = 1.5,
        })
        table.insert(swatches, {
            Check = check,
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
    local footer = if actionsBelowWell then panel else fields
    local footerY = if wide then panelHeight - 48 elseif short then 447 elseif narrow then 501 else 494
    if not narrow then
        -- Leave room for the last selected swatch above the footer rule.
        local dividerY = if hasRecent then recentY + swatchHeight + 3 else 487
        footerY = math.max(footerY, dividerY + 5)
        local rule = UI.Frame(fields, 16, dividerY, 350, 1, C.Rule)
        rule.Name = "FooterDivider"
        rule.BackgroundTransparency = 0.45
    end
    local actionWidth = if actionsBelowWell then math.min(92, math.floor((width - 8) / 2)) else 92
    local right = if actionsBelowWell then side + width elseif narrow then fieldWidth - side else 366
    local cancel = UI.Button(scope, footer, "Cancel", function()
        close(false)
    end, actionWidth, if narrow then 44 else 36)
    cancel.Position = UDim2.fromOffset(right - 2 * actionWidth - 8, footerY)
    local apply = UI.Button(scope, footer, "Apply", function()
        close(true)
    end, actionWidth, if narrow then 44 else 36)
    apply.Position = UDim2.fromOffset(right - actionWidth, footerY)
    UI.BindOverlay(scope, panel, options.Window, apply, 0.56)
    local function tintDetails(colors)
        UI.TintIcon(closeIcon, colors.MutedIcon or colors.Muted or C.Muted)
        divider.BackgroundColor3 = colors.Separator or C.Muted
        for _, choice in ipairs(swatches) do
            choice.Ring.Color = colors.Text or C.Text
        end
    end
    options.Window.Theme:BindColors(
        scope,
        { MutedIcon = true, Muted = true, Text = true, Separator = true },
        tintDetails
    )
    tintDetails(options.Window.Theme.Colors)
    paint(false)
    return function()
        close(false)
    end
end

return Editor
