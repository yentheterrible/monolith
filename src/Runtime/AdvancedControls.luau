local UI = require(script.Parent.UI)
local C = UI.Color

local function finite(value)
    return type(value) == "number" and math.abs(value) < math.huge
end

local function arrayEqual(a, b)
    if #a ~= #b then
        return false
    end
    for index, value in ipairs(a) do
        if value ~= b[index] then
            return false
        end
    end
    return true
end

local function parseOptions(options)
    assert(type(options) == "table" and #options > 0 and #options <= 2000, "Expected 1–2000 options")
    local records, lookup = {}, {}
    for _, raw in ipairs(options) do
        local entry = if type(raw) == "string" then { Id = raw, Title = raw } else raw
        assert(
            type(entry) == "table"
                and type(entry.Id) == "string"
                and entry.Id ~= ""
                and type(entry.Title) == "string"
                and not lookup[entry.Id],
            "Invalid or duplicate option"
        )
        assert(entry.Description == nil or type(entry.Description) == "string", "Invalid option description")
        assert(entry.Group == nil or type(entry.Group) == "string", "Invalid option group")
        local copy = table.clone(entry)
        lookup[copy.Id] = copy
        table.insert(records, copy)
    end
    return records, lookup
end

local function gradientValue(value)
    if
        type(value) ~= "table"
        or not finite(value.Rotation)
        or value.Rotation < 0
        or value.Rotation > 360
        or type(value.Stops) ~= "table"
        or #value.Stops < 2
        or #value.Stops > 6
    then
        return nil
    end
    local result = {}
    local last = -1
    for _, stop in ipairs(value.Stops) do
        if
            type(stop) ~= "table"
            or not finite(stop.Position)
            or stop.Position < 0
            or stop.Position > 1
            or stop.Position <= last
        then
            return nil
        end
        local alpha = if stop.Transparency == nil then 0 else stop.Transparency
        if not finite(alpha) or alpha < 0 or alpha > 1 then
            return nil
        end
        local color = stop.Color
        if typeof(color) == "Color3" then
            color = color:ToHex()
        end
        if type(color) ~= "string" or not color:match("^#?%x%x%x%x%x%x$") then
            return nil
        end
        color = "#" .. color:gsub("#", ""):upper()
        table.insert(result, table.freeze({ Position = stop.Position, Color = color, Transparency = alpha }))
        last = stop.Position
    end
    if result[1].Position ~= 0 or result[#result].Position ~= 1 then
        return nil
    end
    return table.freeze({ Rotation = value.Rotation, Stops = table.freeze(result) })
end

local function gradientEqual(a, b)
    if a.Rotation ~= b.Rotation or #a.Stops ~= #b.Stops then
        return false
    end
    for i, stop in ipairs(a.Stops) do
        local other = b.Stops[i]
        if stop.Position ~= other.Position or stop.Color ~= other.Color or stop.Transparency ~= other.Transparency then
            return false
        end
    end
    return true
end

local function paintGradient(gradient, value)
    local colors, transparency = {}, {}
    for _, stop in ipairs(value.Stops) do
        table.insert(colors, ColorSequenceKeypoint.new(stop.Position, Color3.fromHex(stop.Color:sub(2))))
        table.insert(transparency, NumberSequenceKeypoint.new(stop.Position, stop.Transparency))
    end
    gradient.Color = ColorSequence.new(colors)
    gradient.Transparency = NumberSequence.new(transparency)
    gradient.Rotation = value.Rotation
end

return function(Controls, row, make)
    function Controls.Progress(section, options)
        local handle = make(section, options, 0, function(value)
            return if finite(value) and value >= 0 and value <= 1 then value else nil
        end)
        local track = UI.Frame(nil, 0, 0, 132, 8, C.Rule, 4)
        track.Name = "ProgressTrack"
        UI.Finish(track, section.Window, true)
        local fill = UI.Frame(track, 0, 0, 0, 8, section.Window.Theme.Colors.Accent, 4)
        UI.Finish(fill, section.Window)
        local number = UI.Label(nil, "", 0, 0, 48, 28, 14, C.Muted)
        number.FontFace = UI.Numerals
        number.TextXAlignment = Enum.TextXAlignment.Right
        handle.Paint = function(value)
            local size = UDim2.fromScale(value, 1)
            if fill.Size.X.Scale == 0 and number.Text == "" then
                fill.Size = size
            else
                section.Window.Motion:Play(handle.Scope, "Controls", fill, { Size = size })
            end
            number.Text = tostring(math.round(value * 100)) .. "%"
        end
        row(section, options, { track, number }, handle.Scope, handle)
        section.Window.Theme:Bind(handle.Scope, function(accent)
            fill.BackgroundColor3 = accent
        end)
        handle.Paint(handle:GetValue())
        return handle
    end

    function Controls.Badge(section, options)
        local handle = make(section, options, "Ready", function(value)
            return if type(value) == "string" and #value <= 120 then value else nil
        end)
        local pill = UI.Frame(nil, 0, 0, options.Width or 104, 25, C.Control, 8)
        pill.BackgroundTransparency = 1
        local label = UI.Label(pill, "", 5, 0, 1, 25, 14, C.Muted)
        label.FontFace = UI.Medium
        label.Size = UDim2.new(1, -10, 0, 25)
        label.TextXAlignment = Enum.TextXAlignment.Right
        label.TextTruncate = Enum.TextTruncate.AtEnd
        handle.Paint = function(value)
            label.Text = value
        end
        function handle:SetColor(color)
            if self.Scope.closed or typeof(color) ~= "Color3" then
                return false
            end
            pill.BackgroundColor3 = color
            pill.BackgroundTransparency = 0
            label.TextXAlignment = Enum.TextXAlignment.Center
            return true
        end
        if typeof(options.Color) == "Color3" then
            handle:SetColor(options.Color)
        end
        row(section, options, { pill }, handle.Scope, handle)
        handle.Paint(handle:GetValue())
        return handle
    end

    local function picker(section, options, multiple)
        local records, lookup = parseOptions(options.Options)
        local searchText = {}
        local first
        for _, item in ipairs(records) do
            searchText[item.Id] = string.lower(
                item.Title .. " " .. item.Id .. " " .. (item.Group or "") .. " " .. (item.Description or "")
            )
            if not first and not item.Disabled then
                first = item.Id
            end
        end
        assert(multiple or first, "No selectable options")
        local function normalize(value)
            if not multiple then
                return if type(value) == "string" and lookup[value] and not lookup[value].Disabled then value else nil
            end
            if type(value) ~= "table" or #value > #records then
                return nil
            end
            local chosen = {}
            for _, id in ipairs(value) do
                if type(id) ~= "string" or not lookup[id] or lookup[id].Disabled or chosen[id] then
                    return nil
                end
                chosen[id] = true
            end
            local result = {}
            for _, item in ipairs(records) do
                if chosen[item.Id] then
                    table.insert(result, item.Id)
                end
            end
            return table.freeze(result)
        end
        local handle =
            make(section, options, if multiple then {} else first, normalize, if multiple then arrayEqual else nil)
        local close, control, refresh
        local function summary()
            local value = handle:GetValue()
            if not multiple then
                return lookup[value].Title
            end
            if #value == 0 then
                return options.Placeholder or "Select options"
            elseif #value == 1 then
                return lookup[value[1]].Title
            end
            return tostring(#value) .. " selected"
        end
        local function open()
            if close then
                close()
                return
            end
            if handle.Scope.closed or handle.Disabled or not handle.Root.Visible or section.Window.Modal then
                return
            end
            local panel, scope
            close = function()
                local previous = close
                close = nil
                refresh = nil
                section.Window:UntrackPopup(previous)
                if scope then
                    scope:Destroy()
                end
            end
            panel, scope = UI.Popup(
                section.Window.Overlay,
                control,
                324,
                340,
                close,
                section.Window.Material,
                "Dropdown",
                section.Window.Motion,
                section.Window.Root,
                section.Window.Root:FindFirstChild("WindowControls")
                    or section.Window.Rail:FindFirstChild("WindowControls"),
                if handle.SearchDescription and handle.SearchDescription ~= "" then handle.Root else nil
            )
            panel.Name = "SearchablePicker"
            if not section.Window:TrackPopup(close) then
                return
            end
            local search = UI.Entry(panel, "", 12, 12, 300, 32)
            search.PlaceholderText = "Search..."
            search.TextXAlignment = Enum.TextXAlignment.Left
            UI.New("UIPadding", search, { PaddingLeft = UDim.new(0, 9) })
            local count = UI.Label(panel, "", 14, 48, 296, 20, 12, C.Muted)
            local offset = 1
            local filtered = {}
            local slots = {}
            local function selectItem(item)
                if not item or item.Disabled then
                    return
                end
                if multiple then
                    local selected = table.clone(handle:GetValue())
                    local index = table.find(selected, item.Id)
                    if index then
                        table.remove(selected, index)
                    else
                        table.insert(selected, item.Id)
                    end
                    handle:SetValue(selected)
                else
                    close()
                    handle:SetValue(item.Id)
                end
            end
            for index = 1, 5 do
                local button = UI.Button(scope, panel, "", function()
                    selectItem(filtered[offset + index - 1])
                end, 300, 44)
                button.Position = UDim2.fromOffset(12, 72 + (index - 1) * 46)
                local title = UI.Label(button, "", 8, 1, 250, 22, 14)
                title.TextTruncate = Enum.TextTruncate.AtEnd
                local detail = UI.Label(button, "", 8, 22, 250, 18, 11, C.Muted)
                detail.TextTruncate = Enum.TextTruncate.AtEnd
                local check = UI.Label(button, "", 268, 0, 28, 44, 16)
                slots[index] = { Button = button, Title = title, Detail = detail, Check = check }
            end
            local prev, nextPage
            local function paint()
                offset = math.clamp(offset, 1, math.max(1, #filtered))
                prev.Interactable, nextPage.Interactable = offset > 1, offset + 4 < #filtered
                prev.Selectable, nextPage.Selectable = prev.Interactable, nextPage.Interactable
                prev.TextTransparency = if prev.Interactable then 0 else 0.55
                nextPage.TextTransparency = if nextPage.Interactable then 0 else 0.55
                local value = handle:GetValue()
                count.Text = if #filtered == 0
                    then "No matches"
                    else string.format("%d–%d of %d", offset, math.min(#filtered, offset + 4), #filtered)
                for index, slot in ipairs(slots) do
                    local item = filtered[offset + index - 1]
                    slot.Button.Visible = item ~= nil
                    if item then
                        slot.Button.Interactable = not item.Disabled
                        slot.Button.Selectable = not item.Disabled
                        slot.Title.Text = item.Title
                        slot.Detail.Text = item.Description or item.Group or ""
                        slot.Title.Position = UDim2.fromOffset(8, if slot.Detail.Text == "" then 11 else 2)
                        local selected = if multiple then table.find(value, item.Id) ~= nil else value == item.Id
                        slot.Check.Text = if selected then "✓" else ""
                        slot.Check.TextColor3 = section.Window.Theme.Colors.Accent
                        slot.Title.FontFace = if selected then UI.Bold else UI.Font
                        slot.Detail.TextTransparency = if item.Disabled then 0.46 else 0
                        slot.Title.TextTransparency = if item.Disabled then 0.5 else 0
                        slot.Button.BackgroundTransparency = if selected then 0.1 else 0.65
                    end
                end
            end
            refresh = paint
            local function filter()
                local query = string.lower(search.Text)
                table.clear(filtered)
                for _, item in ipairs(records) do
                    if string.find(searchText[item.Id], query, 1, true) then
                        table.insert(filtered, item)
                    end
                end
                offset = 1
                paint()
            end
            prev = UI.Button(scope, panel, "Previous", function()
                offset -= 5
                paint()
            end, 94, 28)
            prev.Position = UDim2.fromOffset(12, 304)
            nextPage = UI.Button(scope, panel, "Next", function()
                offset += 5
                paint()
            end, 94, 28)
            nextPage.Position = UDim2.fromOffset(115, 304)
            local done = UI.Button(scope, panel, "Done", function()
                close()
            end, 94, 28)
            done.Position = UDim2.fromOffset(218, 304)
            scope:Connect(search:GetPropertyChangedSignal("Text"), filter)
            UI.BindOverlay(scope, panel, section.Window, done)
            section.Window.Theme:Bind(scope, paint)
            filter()
        end
        local height = UI.ControlHeight(section.Window)
        control = UI.Button(handle.Scope, nil, "", open, options.Width or 170, height)
        control.BackgroundTransparency = 0.4
        control.TextTransparency = 1
        UI.New("UIStroke", control, {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = C.Rule,
            Transparency = 0.15,
        })
        local valueLabel = UI.Label(control, "", 14, 0, 1, 32, 16)
        valueLabel.Size = UDim2.new(1, -46, 0, height)
        valueLabel.FontFace = UI.Medium
        valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
        local slot = UI.Frame(control, 0, 0, 26, height)
        slot.Position = UDim2.new(1, -30, 0, 0)
        local glyph = section.Window.Icons:CreateInterface(slot, "lucide:chevron-down", C.Muted)
        local function tint(colors)
            UI.TintIcon(glyph, colors.MutedIcon or colors.Muted or C.Muted)
        end
        section.Window.Theme:BindColors(handle.Scope, { MutedIcon = true, Muted = true }, tint)
        tint(section.Window.Theme.Colors)
        handle.Paint = function()
            control.Text = summary()
            valueLabel.Text = control.Text
            if refresh then
                refresh()
            end
        end
        handle.Open = open
        handle.Close = function()
            if close then
                close()
            end
        end
        handle.Scope:Give(handle.Close)
        row(section, options, { control }, handle.Scope, handle)
        handle.Paint()
        return handle
    end

    function Controls.SearchableDropdown(section, options)
        return picker(section, options, false)
    end

    function Controls.MultiSelect(section, options)
        return picker(section, options, true)
    end

    function Controls.GradientEditor(section, options)
        local default = {
            Rotation = 0,
            Stops = {
                { Position = 0, Color = "#72B4F1" },
                { Position = 1, Color = "#A99BEB" },
            },
        }
        local handle = make(section, options, default, gradientValue, gradientEqual)
        local close, control
        local function open()
            if close then
                close()
                return
            end
            if handle.Scope.closed or handle.Disabled or not handle.Root.Visible or section.Window.Modal then
                return
            end
            local panel, scope
            close = function()
                local old = close
                close = nil
                section.Window:UntrackPopup(old)
                if scope then
                    scope:Destroy()
                end
            end
            panel, scope = UI.Popup(
                section.Window.Overlay,
                control,
                352,
                382,
                close,
                section.Window.Material,
                "Dialog",
                section.Window.Motion
            )
            panel.Name = "GradientEditor"
            if not section.Window:TrackPopup(close) then
                return
            end
            local draft = handle:GetValue()
            local preview = UI.Frame(panel, 12, 12, 328, 36, Color3.new(1, 1, 1), 7)
            local previewGradient = UI.Gradient(preview, ColorSequence.new(Color3.new(1, 1, 1)))
            UI.Label(panel, "Position", 12, 52, 84, 22, 12, C.Muted)
            UI.Label(panel, "Hex color", 90, 52, 136, 22, 12, C.Muted)
            UI.Label(panel, "Transparency", 226, 52, 110, 22, 12, C.Muted)
            local fields = {}
            for index = 1, 6 do
                local y = 80 + (index - 1) * 34
                fields[index] = {
                    Position = UI.Entry(panel, "", 12, y, 70, 28),
                    Color = UI.Entry(panel, "", 90, y, 128, 28),
                    Transparency = UI.Entry(panel, "", 226, y, 114, 28),
                }
            end
            UI.Label(panel, "Rotation", 12, 288, 78, 28, 13)
            local rotation = UI.Entry(panel, "", 90, 288, 76, 28)
            local status = UI.Label(panel, "", 12, 320, 328, 20, 12, C.Muted)
            -- Keep the precise draft separate from the short, unfocused labels.
            local shown = {}
            local function display(entry, value)
                local text = tostring(value)
                if #text > 7 then
                    text = string.format(if value >= 1 then "%.2f" else "%.4f", value):gsub("0+$", ""):gsub("%.$", "")
                end
                shown[entry] = { Text = text, Value = value }
                entry.Text = text
            end
            local function number(entry)
                local last = shown[entry]
                return if last and last.Text == entry.Text then last.Value else tonumber(entry.Text)
            end
            local function sync()
                display(rotation, draft.Rotation)
                for index, field in ipairs(fields) do
                    local stop = draft.Stops[index]
                    field.Position.Visible = stop ~= nil
                    field.Color.Visible = stop ~= nil
                    field.Transparency.Visible = stop ~= nil
                    if stop then
                        display(field.Position, stop.Position)
                        field.Color.Text = stop.Color
                        display(field.Transparency, stop.Transparency)
                        field.Position.TextEditable = index ~= 1 and index ~= #draft.Stops
                    end
                end
                paintGradient(previewGradient, draft)
            end
            local function read()
                local stops = {}
                for index = 1, #draft.Stops do
                    local field = fields[index]
                    local transparency = number(field.Transparency)
                    if transparency == nil then
                        status.Text = "Transparency must be a number (0–1)."
                        return false
                    end
                    table.insert(stops, {
                        Position = number(field.Position),
                        Color = field.Color.Text,
                        Transparency = transparency,
                    })
                end
                local candidate = gradientValue({ Rotation = number(rotation), Stops = stops })
                if candidate then
                    draft = candidate
                    paintGradient(previewGradient, draft)
                    status.Text = ""
                    return true
                end
                status.Text = "Check colors, positions and transparency (0–1)."
                return false
            end
            local function bindField(entry)
                entry.TextTruncate = Enum.TextTruncate.AtEnd
                scope:Connect(entry.Focused, function()
                    local last = shown[entry]
                    if last and last.Text == entry.Text then
                        entry.Text = tostring(last.Value)
                        shown[entry] = nil
                    end
                end)
                scope:Connect(entry.FocusLost, function()
                    if read() then
                        sync()
                    end
                end)
            end
            for _, field in ipairs(fields) do
                for _, entry in pairs(field) do
                    bindField(entry)
                end
            end
            bindField(rotation)
            local add = UI.Button(scope, panel, "+ Stop", function()
                if not read() or #draft.Stops >= 6 then
                    return
                end
                local stops = table.clone(draft.Stops)
                local widest, gap = 1, 0
                for i = 1, #stops - 1 do
                    local distance = stops[i + 1].Position - stops[i].Position
                    if distance > gap then
                        widest, gap = i, distance
                    end
                end
                local left, right = stops[widest], stops[widest + 1]
                local color = Color3.fromHex(left.Color:sub(2)):Lerp(Color3.fromHex(right.Color:sub(2)), 0.5)
                table.insert(stops, widest + 1, {
                    Position = (left.Position + right.Position) / 2,
                    Color = color,
                    Transparency = (left.Transparency + right.Transparency) / 2,
                })
                draft = assert(gradientValue({ Rotation = draft.Rotation, Stops = stops }))
                sync()
            end, 76, 28)
            add.Position = UDim2.fromOffset(182, 288)
            local remove = UI.Button(scope, panel, "− Stop", function()
                if not read() or #draft.Stops <= 2 then
                    return
                end
                local stops = table.clone(draft.Stops)
                local interiorIndex = #stops - 1
                table.remove(stops, interiorIndex)
                draft = assert(gradientValue({ Rotation = draft.Rotation, Stops = stops }))
                sync()
            end, 76, 28)
            remove.Position = UDim2.fromOffset(264, 288)
            local cancel = UI.Button(scope, panel, "Cancel", close, 86, 28)
            cancel.Position = UDim2.fromOffset(160, 344)
            local apply = UI.Button(scope, panel, "Apply", function()
                if read() then
                    local value = draft
                    close()
                    handle:SetValue(value)
                end
            end, 86, 28)
            apply.Position = UDim2.fromOffset(254, 344)
            UI.BindOverlay(scope, panel, section.Window, apply)
            sync()
        end
        control = UI.Button(handle.Scope, nil, "", open, options.Width or 170, UI.ControlHeight(section.Window))
        control.BackgroundColor3 = C.Control
        local edge = UI.New("UIStroke", control, {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = C.Rule,
            Transparency = 0.15,
        })
        local swatch = UI.Frame(control, 2, 2, 166, 28, Color3.new(1, 1, 1), 6)
        swatch.Size = UDim2.new(1, -4, 1, -4)
        handle.Scope:Connect(control.SelectionGained, function()
            edge.Color = C.Focus
            edge.Transparency = 0
        end)
        handle.Scope:Connect(control.SelectionLost, function()
            edge.Color = C.Rule
            edge.Transparency = 0.15
        end)
        local gradient = UI.Gradient(swatch, ColorSequence.new(Color3.new(1, 1, 1)))
        handle.Paint = function(value)
            paintGradient(gradient, value)
        end
        handle.Open = open
        handle.Close = function()
            if close then
                close()
            end
        end
        handle.Scope:Give(handle.Close)
        row(section, options, { control }, handle.Scope, handle)
        handle.Paint(handle:GetValue())
        return handle
    end

    local function chart(section, options, bars)
        local handle = make(section, options, { 2, 4, 3, 7, 5 }, function(value)
            if type(value) ~= "table" or #value < 1 or #value > 80 then
                return nil
            end
            local copy = {}
            for _, number in ipairs(value) do
                if not finite(number) then
                    return nil
                end
                table.insert(copy, number)
            end
            return table.freeze(copy)
        end, arrayEqual)
        local annotated = type(options.Category) == "string"
        local width, height = 210, if annotated then 68 else 88
        local inset = if annotated then 55 else 8
        local headroom = if bars and annotated then 16 else 0
        local plot = UI.Frame(nil, 0, 0, width, 110 + headroom, C.Surface, 7)
        plot.Size = UDim2.new(1, 0, 0, 110 + headroom)
        local drawing = UI.Frame(plot, inset, if annotated then 9 + headroom else 5, width - 16, height)
        drawing.Name = "ChartDrawing"
        drawing.Size = UDim2.new(1, if annotated then -82 else -16, 0, height)
        local ticks, labels, readings = {}, {}, {}
        if annotated then
            for i = 0, 2 do
                local tick = UI.Label(plot, "", 3, 5 + headroom + i * (height - 8) / 2, 46, 16, 14, C.Muted)
                tick.FontFace = UI.Numerals
                tick.TextXAlignment = Enum.TextXAlignment.Right
                tick.TextTruncate = Enum.TextTruncate.AtEnd
                table.insert(ticks, tick)
            end
        end
        if options.Gridlines == true then
            for index = 0, 4 do
                local line = UI.Frame(drawing, 0, 4 + (height - 8) * index / 4, 0, 1, C.Rule)
                line.Size = UDim2.new(1, 0, 0, 1)
                line.BackgroundTransparency = if index % 2 == 0 then 0.52 else 0.78
            end
        end
        local footer = UI.Label(plot, "", 8, 92 + headroom, width - 16, 16, 14, C.Muted)
        footer.Size = UDim2.new(1, -16, 0, 16)
        local units = if type(options.Unit) == "string" and options.Unit ~= "" then " " .. options.Unit else ""
        footer.TextTruncate = Enum.TextTruncate.AtEnd
        local segments, markers = {}, {}
        local function primitive(pool, index, radius, accent)
            local item = pool[index]
            if not item then
                item = UI.Frame(drawing, 0, 0, 0, 0, accent, radius)
                if bars then
                    UI.Finish(item, section.Window)
                end
                pool[index] = item
            end
            item.BackgroundColor3 = accent
            item.Visible = true
            return item
        end
        local function paint(value)
            local low, high = math.huge, -math.huge
            for _, number in ipairs(value) do
                low, high = math.min(low, number), math.max(high, number)
            end
            local minValue, maxValue = low, high
            if bars then
                low, high = math.min(low, 0), math.max(high, 0)
            end
            if annotated and high > low and high - low >= 1 and high - low < math.huge then
                local step = 10 ^ math.floor(math.log10((high - low) / 2))
                low, high = math.floor(low / step) * step, math.ceil(high / step) * step
            end
            local span = math.max(high - low, 0.000001)
            local scale = drawing.AbsoluteSize.Y / height
            local w = if scale > 0 and drawing.AbsoluteSize.X > 0
                then math.max(16, drawing.AbsoluteSize.X / scale)
                else width - 16
            local theme = section.Window.Theme
            local accent = theme.Colors.Accent
            local muted = theme:Color("Muted", C.Muted)
            footer.TextColor3 = muted
            local best = if options.Highlight == "Minimum"
                then table.find(value, minValue)
                elseif options.Highlight == "Maximum" then table.find(value, maxValue)
                else nil
            for i, tick in ipairs(ticks) do
                tick.Text = string.format("%.4g", high - (i - 1) * (high - low) / 2)
                tick.TextColor3 = muted
                tick.Visible = low ~= high or i == 3
            end
            local showLabels = annotated and #value <= 16 and w / #value >= (if bars then 46 else 27)
            local compactLabels = w / #value < 46 and not bars
            for i, label in ipairs(labels) do
                label.Visible = showLabels and i <= #value
                if readings[i] then
                    readings[i].Visible = label.Visible
                end
            end
            local function y(number)
                return height - 4 - (number - low) / span * (height - 8)
            end
            local previous
            for i, number in ipairs(value) do
                if showLabels then
                    local x = if bars then (i - 0.5) * w / #value else 3 + (i - 1) / math.max(1, #value - 1) * (w - 6)
                    local label = labels[i]
                    if not label then
                        label = UI.Label(plot, "", 0, 0, 46, 16, 14)
                        label.TextXAlignment = Enum.TextXAlignment.Center
                        label.TextTruncate = Enum.TextTruncate.AtEnd
                        labels[i] = label
                    end
                    label.Position = UDim2.fromOffset(inset + x - 23, 76 + headroom)
                    label.Text = if compactLabels then tostring(i) else options.Category .. " " .. i
                    label.TextColor3 = if best == i then accent else muted
                    label.FontFace = if best == i then UI.Bold else UI.Font
                    if bars then
                        local reading = readings[i]
                        if not reading then
                            reading = label:Clone()
                            reading.Name = "BarValue"
                            reading.Parent = plot
                            readings[i] = reading
                        end
                        reading.Position = UDim2.fromOffset(inset + x - 23, headroom + y(math.max(0, number)) - 8)
                        reading.Text = string.format("%.4g", number)
                        reading.TextColor3 = label.TextColor3
                        reading.FontFace = label.FontFace
                    end
                end
                if bars then
                    local cell = w / #value
                    local base = y(0)
                    local top = y(number)
                    local bar = primitive(segments, i, 2, accent)
                    local gutter = math.clamp(cell * 0.12, 1, 8)
                    bar.Position = UDim2.fromOffset((i - 1) * cell + gutter, math.min(base, top))
                    bar.Size = UDim2.fromOffset(math.max(1, cell - 2 * gutter), math.max(1, math.abs(base - top)))
                else
                    local point = Vector2.new(3 + (i - 1) / math.max(1, #value - 1) * (w - 6), y(number))
                    if previous then
                        local delta = point - previous
                        local middle = (point + previous) / 2
                        local line = primitive(segments, i - 1, 1, accent)
                        line.Position = UDim2.fromOffset(middle.X, middle.Y)
                        line.Size = UDim2.fromOffset(math.max(1, delta.Magnitude), 2)
                        line.AnchorPoint = Vector2.new(0.5, 0.5)
                        line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                    end
                    if #value <= 16 then
                        local dot = primitive(markers, i, 3, accent)
                        dot.Position = UDim2.fromOffset(point.X, point.Y)
                        dot.Size = if best == i then UDim2.fromOffset(10, 10) else UDim2.fromOffset(6, 6)
                        dot.AnchorPoint = Vector2.new(0.5, 0.5)
                    end
                    previous = point
                end
            end
            local used = if bars then #value else #value - 1
            for index = used + 1, #segments do
                segments[index].Visible = false
            end
            local markerCount = if not bars and #value <= 16 then #value else 0
            for index = markerCount + 1, #markers do
                markers[index].Visible = false
            end
            footer.Text = if best and annotated
                then string.format(
                    "%s %d  ·  %s %.4g%s",
                    options.Category,
                    best,
                    options.Highlight,
                    value[best],
                    units
                )
                else string.format("%.4g – %.4g%s", low, high, units)
        end
        handle.Paint = paint
        local props = table.clone(options)
        props.FullWidth = true
        row(section, props, { plot }, handle.Scope, handle)
        handle.Scope:Connect(drawing:GetPropertyChangedSignal("AbsoluteSize"), function()
            paint(handle:GetValue())
        end)
        -- Generated axis labels are created after row capture.
        section.Window.Theme:BindColors(handle.Scope, { Accent = true, Muted = true }, function()
            paint(handle:GetValue())
        end)
        paint(handle:GetValue())
        return handle
    end

    function Controls.LineChart(section, options)
        return chart(section, options, false)
    end

    function Controls.BarChart(section, options)
        return chart(section, options, true)
    end
end
