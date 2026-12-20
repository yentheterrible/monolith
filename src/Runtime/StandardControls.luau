local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local C = UI.Color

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

local function numberEntry(window, scope, parent, handle, x, width, options, read, write, prefix)
    local entry = UI.Entry(parent, "", x, 0, width, UI.ControlHeight(window, 28))
    entry.TextSize = 15
    entry.TextTruncate = Enum.TextTruncate.AtEnd
    UI.BindFocus(scope, window, entry, 0.3)
    local function paint()
        if not entry:IsFocused() then
            entry.Text = (prefix or "") .. formatValue(options, read())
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
            entry.Text = (prefix or "") .. formatValue(options, read())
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
        local face = UI.ButtonFace(button, section.Window)
        UI.Round(face, 6)
        button.TextTransparency = 1
        local tick = section.Window.Icons:CreateInterface(face, "lucide:check", C.Window)
        local mixed = UI.Frame(face, 6, 11, 12, 2, C.Window, 1)
        local border = UI.New(
            "UIStroke",
            face,
            { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.Edge, Transparency = 0.12, Thickness = 1.5 }
        )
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
                then theme:Color("Checked", accent)
                else theme:Color("Unchecked", theme:Color("Control", C.Control))
            UI.StyleButton(
                button,
                fill,
                fill:Lerp(C.Text, 0.09),
                fill:Lerp(Color3.new(), 0.16),
                window.Motion,
                nil,
                face
            )
            local ink = theme.Colors.AccentForeground or Theme.Foreground(fill)
            UI.TintIcon(tick, ink)
            mixed.BackgroundColor3 = ink
            border.Enabled = value == false
        end
        row(section, options, { button }, scope, handle)
        handle.Paint(handle:GetValue())
        section.Window.Theme:BindColors(scope, nil, function()
            handle.Paint(handle:GetValue())
        end)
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
        local target = UI.ControlHeight(section.Window, if segmented then 27 else 28)
        local height = if segmented then target + 4 else #choices * (target + 2)
        local group = UI.Frame(nil, 0, 0, width, height, if segmented then C.Surface else nil, 8)
        local states = {}
        local window = section.Window
        local colors = window.Appearance:Overrides(options.AppearanceFamily, options.ItemAppearance).Colors
        local function role(key, fallback)
            return colors[key] or window.Theme:Color(key, fallback)
        end
        local step = width / #choices
        for index, choice in ipairs(choices) do
            local button = UI.Button(scope, group, "", function()
                handle:SetValue(choice.Id)
            end, if segmented then step - 4 else width, target)
            button.Name = choice.Id
            button.Position = if segmented
                then UDim2.fromOffset((index - 1) * step + 2, 2)
                else UDim2.fromOffset(0, (index - 1) * (target + 2))
            button.Interactable = not choice.Disabled
            button.Selectable = not choice.Disabled
            local label = UI.Label(
                button,
                choice.Title,
                if segmented then 4 else 25,
                0,
                if segmented then step - 12 else width - 26,
                target,
                14
            )
            label.TextTruncate = Enum.TextTruncate.AtEnd
            label.TextXAlignment = if segmented then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
            local bead
            if segmented then
                -- One persistent selection cue, independent of hover and keyboard focus.
                bead = UI.Frame(button, 0, 0, math.min(26, step - 16), 2, nil, 1)
                bead.Name = "SelectionMark"
                bead.AnchorPoint = Vector2.new(0.5, 1)
                bead.Position = UDim2.new(0.5, 0, 1, -2)
            else
                local indicator = UI.Frame(button, 5, (target - 14) / 2, 14, 14, C.Control, 7)
                UI.New("UIStroke", indicator, { Color = C.Edge, Transparency = 0.3 })
                local dot = UI.Frame(indicator, 3, 3, 8, 8, section.Window.Theme.Colors.Accent, 4)
                bead = dot
            end
            local hover, focused = false, false
            local rim = UI.New("UIStroke", button, {
                Name = "FocusRim",
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Thickness = 1.5,
                Enabled = false,
            })
            local function render()
                local selected = handle:GetValue() == choice.Id
                local disabled = not button.Interactable
                rim.Enabled = focused and not disabled
                rim.Color = role("Focus", C.Focus)
                local accent = role("Accent", C.Accent)
                local color = if selected
                    then role("Selected", role("AccentSurface", C.Hover))
                    else role("Control", C.Control)
                UI.StyleButton(
                    button,
                    color,
                    if selected then color:Lerp(accent, 0.14) else role("Hover", C.Hover),
                    if selected then color:Lerp(accent, 0.32) else role("Pressed", C.Edge):Lerp(accent, 0.18),
                    window.Motion
                )
                -- Keep the opacity transition separate from press feedback.
                window.Motion:Play(scope, "Hover", button, {
                    BackgroundTransparency = if disabled
                        then (if selected then 0.38 elseif segmented then 0.72 else 1)
                        elseif selected then 0.05
                        elseif hover then 0.17
                        elseif segmented then 0.45
                        else 1,
                }, nil, label)
                local text = role("Text", C.Text)
                label.TextColor3 = if disabled
                    then role("DisabledText", role("Muted", C.Muted))
                    elseif selected then role("SelectedText", text)
                    else text
                label.TextTransparency = if disabled and window.ThemePreset ~= "HighContrastDark" then 0.15 else 0
                label.FontFace = if selected then UI.Bold else UI.Font
                bead.Visible = selected
                bead.BackgroundColor3 = if disabled then label.TextColor3 else accent
                bead.BackgroundTransparency = 0
            end
            scope:Connect(button.SelectionGained, function()
                focused = true
                render()
            end)
            scope:Connect(button.SelectionLost, function()
                focused = false
                render()
            end)
            scope:Connect(button.MouseEnter, function()
                hover = button.Interactable
                render()
            end)
            scope:Connect(button.MouseLeave, function()
                hover = false
                render()
            end)
            scope:Connect(button:GetPropertyChangedSignal("Interactable"), function()
                hover = false
                render()
            end)
            table.insert(states, render)
        end
        handle.Paint = function()
            for _, paint in ipairs(states) do
                paint()
            end
        end
        row(section, options, { group }, scope, handle)
        window.Theme:BindColors(scope, nil, handle.Paint)
        window.Appearance:Bind(scope, function()
            colors = window.Appearance:Overrides(options.AppearanceFamily, options.ItemAppearance).Colors
            handle.Paint()
        end)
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
        local height = UI.ControlHeight(section.Window, 28)
        local width = options.Width or (if stepped then 86 + 2 * height else 110)
        assert(finite(width) and width >= 86, "Numeric control needs at least 86 pixels")
        local handle = make(section, options, minimum, normalize)
        local group = UI.Frame(nil, 0, 0, width, height)
        local edge = math.min(height, math.floor((width - 30) / 2))
        local entryWidth = if stepped then width - 2 * (edge + 4) else width
        local function stepBy(direction)
            handle:SetValue(math.clamp(handle:GetValue() + direction * step, minimum, maximum))
        end
        local minus, plus
        if stepped then
            minus = UI.Button(handle.Scope, group, "−", function()
                stepBy(-1)
            end, edge, height)
            plus = UI.Button(handle.Scope, group, "+", function()
                stepBy(1)
            end, edge, height)
            plus.Position = UDim2.fromOffset(width - edge, 0)
        end
        local repaint = numberEntry(
            section.Window,
            handle.Scope,
            group,
            handle,
            if stepped then edge + 4 else 0,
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
        handle.Paint = function()
            repaint()
            if minus and plus then
                for button, canStep in { [minus] = handle:GetValue() > minimum, [plus] = handle:GetValue() < maximum } do
                    local enabled = canStep and not handle.Disabled
                    button.Interactable, button.Selectable = enabled, enabled
                    button.TextTransparency = if enabled then 0 else 0.58
                end
            end
        end
        if stepped then
            local disable = handle.SetDisabled
            function handle:SetDisabled(value)
                local ok, reason = disable(self, value)
                if ok then
                    handle.Paint()
                end
                return ok, reason
            end
        end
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
        local height = UI.ControlHeight(section.Window, 27)
        local group = UI.Frame(nil, 0, 0, width, height * 2)
        local target = UI.Frame(group, 7, height, width - 14, height)
        local track = UI.Frame(target, 0, math.round((height - 4) / 2), width - 14, 4, C.Rule, 2)
        local fill = UI.Frame(track, 0, 0, 0, 4, section.Window.Theme.Colors.Accent:Lerp(C.Rule, 0.06), 2)
        section.Window.Theme:Bind(scope, function(accent)
            fill.BackgroundColor3 = accent:Lerp(C.Rule, 0.06)
        end)
        local dots = {
            UI.Frame(track, 0, 2, 13, 13, C.Text, 7),
            UI.Frame(track, 0, 2, 13, 13, C.Text, 7),
        }
        for _, dot in ipairs(dots) do
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        local low = numberEntry(section.Window, scope, group, handle, 0, (width - 8) / 2, options, function()
            return handle:GetValue().Min
        end, function(value)
            handle:SetValue({ Min = value, Max = handle:GetValue().Max })
        end, if width >= 184 then "Min " else nil)
        local high = numberEntry(
            section.Window,
            scope,
            group,
            handle,
            (width + 8) / 2,
            (width - 8) / 2,
            options,
            function()
                return handle:GetValue().Max
            end,
            function(value)
                handle:SetValue({ Min = handle:GetValue().Min, Max = value })
            end,
            if width >= 184 then "Max " else nil
        )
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
            local chooseOnDrag = prior.Max == prior.Min
                and math.abs(seed - prior.Min) * target.AbsoluteSize.X / (maximum - minimum) < 8
            local function move(delta)
                if handle.Disabled then
                    return
                end
                if chooseOnDrag then
                    if math.abs(delta.X) < 1 then
                        return
                    end
                    lower = delta.X < 0
                    chooseOnDrag = false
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

    local function textRow(section, options)
        assert(type(options.Title) == "string", "Text control requires a Title")
        local scope = Scope.new()
        local handle = {}
        local root = row(section, options, {}, scope, handle)
        local title = root:FindFirstChild("Title", true)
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
        return textRow(section, options)
    end

    function Controls.Heading(section, options)
        return textRow(section, options)
    end

    function Controls.Paragraph(section, options)
        return textRow(section, options)
    end

    function Controls.RichText(section, options)
        local settings = table.clone(options)
        settings.RichText = true
        return textRow(section, settings)
    end
end
