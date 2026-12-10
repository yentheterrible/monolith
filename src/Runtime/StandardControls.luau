local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local C = UI.Color
local Theme = require(script.Parent.Theme)

local function finite(value)
    return type(value) == "number" and math.abs(value) < math.huge
end

local function bounds(options, fallbackStep)
    local minimum, maximum, step = options.Min or 0, options.Max or 100, options.Step or fallbackStep
    assert(
        finite(minimum) and finite(maximum) and minimum < maximum and finite(step) and step > 0,
        "Invalid numeric range"
    )
    local function normalize(value)
        if not finite(value) or (not options.Clamp and (value < minimum or value > maximum)) then
            return nil
        end
        if value >= maximum then
            return maximum
        elseif value <= minimum then
            return minimum
        end
        return math.min(maximum, minimum + math.round((value - minimum) / step) * step)
    end
    return minimum, maximum, step, normalize
end

local function formatValue(options, value)
    local precision = options.Precision
    local number = if precision then string.format("%." .. precision .. "f", value) else string.format("%.6g", value)
    return number .. (options.Suffix or "")
end

local function numberEntry(scope, parent, handle, x, width, options, read, write)
    local entry = UI.Entry(parent, "", x, 0, width, 28)
    entry.TextSize = 15
    local function paint()
        if not entry:IsFocused() then
            entry.Text = formatValue(options, read())
        end
    end
    scope:Connect(entry.Focused, function()
        entry.Text = tostring(read())
        entry.CursorPosition = #entry.Text + 1
        entry.SelectionStart = 1
    end)
    scope:Connect(entry.FocusLost, function(_, input)
        local value = tonumber(entry.Text)
        if value and not handle.Disabled and (not input or input.KeyCode ~= Enum.KeyCode.Escape) then
            write(value)
        end
        if not scope.closed then
            entry.Text = formatValue(options, read())
        end
    end)
    return paint
end

local function validateFormat(options)
    local precision = options.Precision
    assert(
        precision == nil or (finite(precision) and precision % 1 == 0 and precision >= 0 and precision <= 8),
        "Precision must be an integer from zero to eight"
    )
    assert(options.Suffix == nil or type(options.Suffix) == "string", "Suffix must be a string")
end

local function radioOptions(options)
    assert(
        type(options.Options) == "table" and #options.Options > 0 and #options.Options <= 8,
        "Expected one to eight choices"
    )
    local choices, byId = {}, {}
    for _, candidate in ipairs(options.Options) do
        local option = if type(candidate) == "string" then { Id = candidate, Title = candidate } else candidate
        assert(
            type(option) == "table"
                and type(option.Id) == "string"
                and option.Id ~= ""
                and type(option.Title) == "string"
                and not byId[option.Id],
            "Invalid or duplicate option"
        )
        local record = table.clone(option)
        byId[record.Id] = record
        table.insert(choices, record)
    end
    return choices, byId
end

return function(Controls, row, make)
    local function checkbox(section, options, tristate)
        local handle = make(section, options, false, function(value)
            if type(value) == "boolean" or (tristate and value == "mixed") then
                return value
            end
            return nil
        end)
        local scope = handle.Scope
        local button = UI.Button(scope, nil, "", function()
            local value = handle:GetValue()
            if tristate then
                if value == false then
                    handle:SetValue(true)
                elseif value == true then
                    handle:SetValue("mixed")
                else
                    handle:SetValue(false)
                end
            else
                handle:SetValue(not value)
            end
        end, 24, 24)
        UI.Round(button, 6)
        button.TextTransparency = 1
        local tick = section.Window.Icons:CreateInterface(button, "lucide:check", C.Window)
        local mixed = UI.Frame(button, 6, 11, 12, 2, C.Window, 1)
        local border = UI.New(
            "UIStroke",
            button,
            { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.Edge, Transparency = 0.5 }
        )
        local hovered = false
        handle.Paint = function(value)
            if tick then
                tick.Visible = value == true
            end
            mixed.Visible = value == "mixed"
            button.Text = if value == "mixed" then "Mixed" elseif value then "Checked" else "Unchecked"
            local window = section.Window
            local theme = window.Theme
            local accent = window.Appearance:Overrides(options.AppearanceFamily, options.ItemAppearance).Colors.Accent
                or theme.Colors.Accent
            local fill = if value
                then theme:Color("Checked", accent:Lerp(C.Text, if hovered then 0.15 else 0))
                elseif hovered then theme:Color("Hover", C.Hover)
                else theme:Color("Unchecked", theme:Color("Control", C.Control))
            window.Motion:Play(scope, "Controls", button, {
                BackgroundColor3 = if handle.Disabled then theme:Color("Disabled", fill:Lerp(C.Window, 0.52)) else fill,
            })
            border.Enabled = value == false
            border.Color = theme:Color("Border", C.Edge)
            border.Transparency = 0.20
            local ink = Theme.Foreground(fill)
            UI.TintIcon(tick, ink, if handle.Disabled then 0.4 else 0)
            mixed.BackgroundColor3 = ink
            mixed.BackgroundTransparency = if handle.Disabled then 0.4 else 0
        end
        scope:Connect(button.MouseEnter, function()
            hovered = true
            handle.Paint(handle:GetValue())
        end)
        scope:Connect(button.MouseLeave, function()
            hovered = false
            handle.Paint(handle:GetValue())
        end)
        scope:Connect(button:GetPropertyChangedSignal("Interactable"), function()
            handle.Paint(handle:GetValue())
        end)
        row(section, options, { button }, scope, handle)
        handle.Paint(handle:GetValue())
        section.Window.Theme:BindColors(
            scope,
            { Accent = true, Checked = true, Unchecked = true, Border = true },
            function()
                handle.Paint(handle:GetValue())
            end
        )
        return handle
    end

    function Controls.Checkbox(section, options)
        return checkbox(section, options, false)
    end

    function Controls.TriStateCheckbox(section, options)
        return checkbox(section, options, true)
    end

    local function choiceGroup(section, options, segmented)
        local choices, byId = radioOptions(options)
        local default
        for _, choice in ipairs(choices) do
            if not choice.Disabled then
                default = choice.Id
                break
            end
        end
        local width = options.Width or (if segmented then math.max(184, #choices * 34) else 184)
        assert(
            finite(width) and width >= (if segmented then 28 * #choices else 80),
            "Choice control width is too small"
        )
        local handle = make(section, options, default, function(value)
            local option = byId[value]
            return if option and not option.Disabled then value else nil
        end)
        local scope = handle.Scope
        local height = if segmented then 31 else #choices * 30
        local group = UI.Frame(nil, 0, 0, width, height, if segmented then C.Surface else nil, 8)
        local states = {}
        local step = width / #choices
        for index, choice in ipairs(choices) do
            local button = UI.Button(scope, group, "", function()
                handle:SetValue(choice.Id)
            end, if segmented then step - 4 else width, if segmented then 27 else 28)
            button.Name = choice.Id
            button.Position = if segmented
                then UDim2.fromOffset((index - 1) * step + 2, 2)
                else UDim2.fromOffset(0, (index - 1) * 30)
            button.Interactable = not choice.Disabled
            button.Selectable = not choice.Disabled
            local label = UI.Label(
                button,
                choice.Title,
                if segmented then 4 else 25,
                0,
                if segmented then step - 12 else width - 26,
                28,
                14
            )
            label.TextTruncate = Enum.TextTruncate.AtEnd
            label.TextXAlignment = if segmented then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
            local bead
            if not segmented then
                local indicator = UI.Frame(button, 5, 7, 14, 14, C.Control, 7)
                UI.New("UIStroke", indicator, { Color = C.Edge, Transparency = 0.3 })
                local dot = UI.Frame(indicator, 4, 4, 6, 6, section.Window.Theme.Colors.Accent, 3)
                bead = dot
                section.Window.Theme:Bind(scope, function(accent)
                    dot.BackgroundColor3 = accent
                end)
            end
            local hover = false
            local function render()
                local selected = handle:GetValue() == choice.Id
                local window = section.Window
                local theme = window.Theme
                local color = if selected
                    then theme:Color("Selected", theme:Color("AccentSurface", C.Hover))
                    elseif hover then theme:Color("Hover", C.Hover)
                    else theme:Color("Control", C.Control)
                window.Motion:Play(scope, "Controls", button, {
                    BackgroundColor3 = color,
                    BackgroundTransparency = if selected or hover then 0.15 else 1,
                })
                local text = theme:Color("Text", C.Text)
                label.TextColor3 = if choice.Disabled
                    then theme:Color("DisabledText", theme:Color("Muted", C.Muted))
                    elseif selected then theme:Color("SelectedText", text)
                    else text
                label.TextTransparency = if choice.Disabled then 0.38 else 0
                label.FontFace = if selected then UI.Medium else UI.Font
                if bead then
                    bead.Visible = selected
                end
            end
            scope:Connect(button.MouseEnter, function()
                hover = not choice.Disabled
                render()
            end)
            scope:Connect(button.MouseLeave, function()
                hover = false
                render()
            end)
            section.Window.Theme:Bind(scope, render)
            table.insert(states, render)
        end
        handle.Paint = function()
            for _, paint in ipairs(states) do
                paint()
            end
        end
        row(section, options, { group }, scope, handle)
        handle.Paint()
        return handle
    end

    function Controls.RadioGroup(section, options)
        return choiceGroup(section, options, false)
    end

    function Controls.SegmentedControl(section, options)
        return choiceGroup(section, options, true)
    end

    local function numeric(section, options, stepped)
        validateFormat(options)
        local minimum, maximum, step, normalize = bounds(options, if stepped then 1 else 0.01)
        local width = options.Width or (if stepped then 142 else 110)
        assert(finite(width) and width >= 86, "Numeric control needs at least 86 pixels")
        local handle = make(section, options, minimum, normalize)
        local group = UI.Frame(nil, 0, 0, width, 28)
        local entryWidth = if stepped then width - 64 else width
        local function stepBy(direction)
            handle:SetValue(math.clamp(handle:GetValue() + direction * step, minimum, maximum))
        end
        if stepped then
            UI.Button(handle.Scope, group, "−", function()
                stepBy(-1)
            end, 28, 28)
            local plus = UI.Button(handle.Scope, group, "+", function()
                stepBy(1)
            end, 28, 28)
            plus.Position = UDim2.fromOffset(width - 28, 0)
        end
        handle.Paint = numberEntry(
            handle.Scope,
            group,
            handle,
            if stepped then 32 else 0,
            entryWidth,
            options,
            function()
                return handle:GetValue()
            end,
            function(value)
                handle:SetValue(value)
            end
        )
        row(section, options, { group }, handle.Scope, handle)
        handle.Paint()
        return handle
    end

    function Controls.NumberInput(section, options)
        return numeric(section, options, false)
    end

    function Controls.Stepper(section, options)
        return numeric(section, options, true)
    end

    function Controls.RangeSlider(section, options)
        validateFormat(options)
        local minimum, maximum, _, normalize = bounds(options, 1)
        local width = options.Width or 194
        assert(finite(width) and width >= 128, "Range slider needs at least 128 pixels")
        local handle = make(section, options, { Min = minimum, Max = maximum }, function(value)
            if type(value) ~= "table" then
                return nil
            end
            local lower, higher = normalize(value.Min), normalize(value.Max)
            if lower == nil or higher == nil or lower > higher then
                return nil
            end
            return table.freeze({ Min = lower, Max = higher })
        end, function(a, b)
            return a.Min == b.Min and a.Max == b.Max
        end)
        local scope = handle.Scope
        local group = UI.Frame(nil, 0, 0, width, 61)
        local target = UI.Frame(group, 7, 27, width - 14, 34)
        local track = UI.Frame(target, 0, 15, width - 14, 4, C.Edge, 2)
        local fill = UI.Frame(track, 0, 0, 0, 4, section.Window.Theme.Colors.Accent, 2)
        local dots = {
            UI.Frame(track, 0, 2, 13, 13, C.Text, 7),
            UI.Frame(track, 0, 2, 13, 13, C.Text, 7),
        }
        for _, dot in ipairs(dots) do
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        local theme = section.Window.Theme
        local function paintTrack()
            fill.BackgroundColor3 = theme.Colors.Accent
            for _, dot in ipairs(dots) do
                dot.BackgroundColor3 = theme:Color("Text", C.Text)
            end
        end
        theme:BindColors(scope, { Accent = true, Text = true }, paintTrack)
        paintTrack()
        local low = numberEntry(scope, group, handle, 0, (width - 8) / 2, options, function()
            return handle:GetValue().Min
        end, function(value)
            handle:SetValue({ Min = value, Max = handle:GetValue().Max })
        end)
        local high = numberEntry(scope, group, handle, (width + 8) / 2, (width - 8) / 2, options, function()
            return handle:GetValue().Max
        end, function(value)
            handle:SetValue({ Min = handle:GetValue().Min, Max = value })
        end)
        handle.Paint = function(value)
            local first = (value.Min - minimum) / (maximum - minimum)
            local last = (value.Max - minimum) / (maximum - minimum)
            dots[1].Position = UDim2.new(first, 0, 0, 2)
            dots[2].Position = UDim2.new(last, 0, 0, 2)
            fill.Size = UDim2.new(last - first, 0, 0, 4)
            fill.Position = UDim2.new(first, 0, 0, 0)
            low()
            high()
        end
        UI.PointerGesture(scope, target, function(origin)
            if handle.Disabled or target.AbsoluteSize.X < 1 then
                return nil
            end
            local function fromX(x)
                return minimum
                    + math.clamp((x - target.AbsolutePosition.X) / target.AbsoluteSize.X, 0, 1)
                        * (maximum - minimum)
            end
            local prior = handle:GetValue()
            local seed = fromX(origin.X)
            local lower = math.abs(seed - prior.Min) < math.abs(seed - prior.Max)
                or (prior.Max == prior.Min and seed < prior.Min)
            local function move(delta)
                if handle.Disabled then
                    return
                end
                local value = fromX(origin.X + delta.X)
                local current = handle:GetValue()
                handle:SetValue(
                    if lower
                        then { Min = math.min(value, current.Max), Max = current.Max }
                        else { Min = current.Min, Max = math.max(value, current.Min) },
                    options.CommitOnRelease == true
                )
            end
            move(Vector2.zero)
            return move,
                function()
                    local current = handle:GetValue()
                    if options.CommitOnRelease and (current.Min ~= prior.Min or current.Max ~= prior.Max) then
                        handle:FireChanged()
                    end
                end
        end)
        row(section, options, { group }, scope, handle)
        handle.Paint(handle:GetValue())
        return handle
    end

    Controls.TextInput = Controls.Input

    function Controls.MultilineInput(section, options)
        local settings = table.clone(options)
        settings.Multiline = true
        return Controls.Input(section, settings)
    end

    local function textRow(section, options, kind)
        assert(type(options.Title) == "string", "Text control requires a Title")
        local scope = Scope.new()
        local handle = {}
        local root = row(section, options, {}, scope, handle)
        local title = root:FindFirstChild("Title", true)
        if kind == "heading" then
            title.TextSize = 20
            title.FontFace = UI.Medium
        elseif kind == "paragraph" then
            title.TextSize = 15
            title.TextColor3 = C.Muted
        end
        if options.RichText then
            title.RichText = true
        end
        section.Scope:Own(scope)
        scope:Give(function()
            root:Destroy()
        end)
        handle.Destroy = function()
            scope:Destroy()
        end
        return handle
    end

    function Controls.Label(section, options)
        return textRow(section, options, "label")
    end

    function Controls.Heading(section, options)
        return textRow(section, options, "heading")
    end

    function Controls.Paragraph(section, options)
        return textRow(section, options, "paragraph")
    end

    function Controls.RichText(section, options)
        local settings = table.clone(options)
        settings.RichText = true
        return textRow(section, settings, "label")
    end
end
