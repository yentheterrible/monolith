local TextService = game:GetService("TextService")
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Components = require(script.Parent.Parent.Components)
local Editor = require(script.Parent.ColorEditor)
local registerStandard = require(script.Parent.StandardControls)
local registerAdvanced = require(script.Parent.AdvancedControls)
local registerData = require(script.Parent.DataControls)
local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local Value = require(script.Parent.Value)
local Keybinds = require(script.Parent.Keybinds)
local Appearance = require(script.Parent.Appearance)
local Theme = require(script.Parent.Theme)
local C = UI.Color
local Controls = {}

local bySurface = {
    [C.Window:ToHex()] = "Window",
    [C.Surface:ToHex()] = "Group",
    [C.Hover:ToHex()] = "Hover",
    [C.Control:ToHex()] = "Control",
    [C.Rule:ToHex()] = "Border",
    [C.Edge:ToHex()] = "Border",
    [C.Text:ToHex()] = "Text",
}
local function row(section, options, widgets, scope, handle)
    local props = table.clone(options)
    props.Icons = section.Window.Icons
    props.Title = section.Window:Translate(options.TitleKey, options.Title, options.TranslationParams)
    props.Description = section.Window:Translate(options.DescriptionKey, options.Description, options.TranslationParams)
    props.Controls = widgets
    props.LayoutOrder = section:NextOrder()
    local ok, composition = pcall(Components.Row, section.Body, props)
    if not ok then
        scope:Destroy()
        for _, widget in ipairs(widgets) do
            if not widget.Parent then
                widget:Destroy()
            end
        end
        error(composition, 0)
    end
    local theme = section.Window.Theme
    local appearance = section.Window.Appearance
    local family = options.AppearanceFamily or ""
    local raw = options.ItemAppearance
    local visuals, corners, borders = {}, {}, {}
    local function capture(item)
        if item:IsA("UIStroke") and item.Name ~= "FocusRim" then
            table.insert(
                borders,
                { Object = item, Size = item.Thickness, Alpha = item.Transparency, Color = item.Color }
            )
        elseif item:IsA("UICorner") and item.Parent.Parent == composition.Controls then
            table.insert(corners, { Object = item, Radius = item.CornerRadius })
        elseif item:IsA("GuiObject") then
            local managed = family == "Checkbox"
                or family == "TriStateCheckbox"
                or family == "SegmentedControl"
                or family == "RadioGroup"
            local fill = if item.BackgroundTransparency < 1
                    and family ~= "Toggle"
                    and not (managed and (item:IsA("TextButton") or item.BackgroundColor3 == C.Window))
                then bySurface[item.BackgroundColor3:ToHex()]
                else nil
            local isText = item:IsA("TextButton") or item:IsA("TextLabel") or item:IsA("TextBox")
            if item:IsA("TextBox") and fill == "Control" then
                fill = "Input"
            end
            if fill or isText then
                local foreground = if managed
                    then nil
                    elseif isText and item.TextColor3 == C.Text then "Text"
                    elseif isText and item.TextColor3 == C.Muted then "Muted"
                    else nil
                table.insert(visuals, {
                    Object = item,
                    Outline = if not managed
                            and fill == "Control"
                            and item:IsA("TextButton")
                            and not item:FindFirstChildOfClass("UIStroke")
                        then UI.New(
                            "UIStroke",
                            item,
                            { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false }
                        )
                        else nil,
                    Fill = fill,
                    BaseFill = item.BackgroundColor3,
                    Alpha = item.BackgroundTransparency,
                    Foreground = foreground,
                    BaseText = if isText then item.TextColor3 else nil,
                    Face = if isText then item.FontFace else nil,
                    Size = if isText then item.TextSize else nil,
                    NativeButton = item:IsA("TextButton") and fill == "Control",
                })
            end
        end
    end
    for _, item in ipairs(composition.Controls:GetDescendants()) do
        capture(item)
    end
    if family == "Button" or family == "Dropdown" or family == "SearchableDropdown" then
        for _, entry in ipairs(visuals) do
            if entry.NativeButton then
                UI.Finish(entry.Object, section.Window, family ~= "Button")
            end
        end
    end
    local rowsColors = {
        Text = true,
        Muted = true,
        Icon = true,
        Secondary = true,
        DisabledText = true,
        Window = true,
        Group = true,
        Hover = true,
        Pressed = true,
        Control = true,
        Input = true,
        Placeholder = true,
        Border = true,
        Separator = true,
        Primary = true,
        Accent = true,
        AccentForeground = true,
        AccentHover = true,
        AccentPressed = true,
        Destructive = true,
    }
    local function paintAppearance()
        local style = appearance:Get(family, raw)
        local overrides = appearance:Overrides(family, raw)
        local function color(role, fallback, accent)
            return overrides.Colors[role] or theme:Color(role, fallback, accent)
        end
        composition.Label.SetTextColors(
            if handle and handle.Disabled then color("DisabledText", color("Text")) else color("Text"),
            color("Secondary") or color("Muted")
        )
        composition.Label.SetIconColor(color("Icon"))
        composition.Label.SetTypography(style.Typography)
        if family == "Heading" or family == "Paragraph" then
            local title = composition.Label.Title
            if family == "Heading" then
                title.TextSize = style.Typography.HeadingSize or 20
                title.FontFace = Appearance.Font(style.Typography, UI.Medium)
            else
                title.TextSize = style.Typography.DetailSize or 15
                title.TextColor3 = color("Muted", C.Muted)
            end
        end
        if style.Geometry.ControlHeight and (family == "Button" or family == "Input") then
            local item = widgets[1]
            item.Size = UDim2.new(item.Size.X.Scale, item.Size.X.Offset, 0, style.Geometry.ControlHeight)
        end
        composition.SetMetrics(style.Geometry)

        if composition.Divider then
            composition.Divider.BackgroundColor3 = color("Separator", C.Rule)
        end
        for _, corner in ipairs(corners) do
            corner.Object.CornerRadius = if style.Geometry.Radius
                then UDim.new(0, style.Geometry.Radius)
                else corner.Radius
        end
        for _, border in ipairs(borders) do
            border.Object.Color = color("Border", border.Color)
            border.Object.Thickness = style.Geometry.BorderThickness or border.Size
            border.Object.Transparency = style.Geometry.BorderTransparency or border.Alpha
        end
        for _, entry in ipairs(visuals) do
            local item = entry.Object
            if item:IsA("TextBox") and family == "DataTable" then
                item.PlaceholderColor3 = color("Placeholder", C.Muted)
            end
            if entry.Face then
                -- Choice labels own the weight of the selected item across theme repaints.
                if family ~= "SegmentedControl" and family ~= "RadioGroup" then
                    item.FontFace = Appearance.Font(style.Typography, entry.Face)
                end
                if entry.Foreground then
                    item.TextColor3 = color(entry.Foreground, entry.BaseText)
                end
            end
            if entry.Fill then
                item.BackgroundTransparency = if handle and handle.Disabled
                    then math.max(0.55, entry.Alpha)
                    else style.Geometry.SurfaceTransparency or entry.Alpha
            end
            if entry.Outline then
                entry.Outline.Enabled = section.Window.ThemePreset == "HighContrastDark"
                entry.Outline.Color = color("Border", C.Edge)
            end
            if entry.NativeButton then
                if family == "Button" then
                    item.FontFace = Appearance.Font(style.Typography, UI.Medium)
                end
                local rest = color(entry.Fill, entry.BaseFill)
                local hover = color("Hover", C.Hover)
                local pressed = color("Pressed", C.Edge)
                if family == "Button" and options.Variant == "Primary" then
                    rest = color("Primary", color("Accent", C.Accent))
                    hover, pressed = color("AccentHover", nil, rest), color("AccentPressed", nil, rest)
                    item.TextColor3 = color("AccentForeground", nil, rest)
                elseif family == "Button" and options.Variant == "Destructive" then
                    rest = color("Destructive", Color3.fromHex("A32C42"))
                    hover, pressed = rest:Lerp(Color3.new(1, 1, 1), 0.12), rest:Lerp(Color3.new(), 0.15)
                    item.TextColor3 = Theme.Foreground(rest)
                end
                if family == "Button" and handle and handle.Disabled then
                    item.TextColor3 = color("DisabledText", color("Muted", C.Muted))
                    rest = color("Control", C.Control)
                    hover, pressed = rest, rest
                end
                UI.StyleButton(item, rest, hover, pressed, section.Window.Motion)
            elseif entry.Fill then
                item.BackgroundColor3 = color(entry.Fill, entry.BaseFill)
            end
        end
    end
    appearance:Bind(scope, paintAppearance)
    theme:BindColors(scope, rowsColors, paintAppearance)
    if handle then
        handle.Root = composition.Root
        local original = {}
        local function register(item)
            if item:IsA("GuiButton") or item:IsA("TextBox") then
                original[item] = {
                    Interactable = item.Interactable,
                    Selectable = item.Selectable,
                    TextEditable = if item:IsA("TextBox") then item.TextEditable else nil,
                }
            end
        end
        for _, widget in ipairs(widgets) do
            register(widget)
            for _, descendant in ipairs(widget:GetDescendants()) do
                register(descendant)
            end
        end
        function handle:SetTitle(title)
            if scope.closed or type(title) ~= "string" then
                return false, "Expected a title on a live component"
            end
            composition.Root.Name = title
            composition.Label.Title.Text = title
            return true
        end
        function handle:SetDescription(description)
            if scope.closed or (description ~= nil and type(description) ~= "string") then
                return false, "Expected a description on a live component"
            end
            composition.Label.SetDescription(description)
            handle.SearchDescription = description
            return true
        end
        function handle:SetIcon(identifier, style)
            if scope.closed then
                return false, "Component is destroyed"
            end
            local installed, accepted, reason = pcall(composition.Label.SetIcon, identifier, style)
            if not installed then
                return false, tostring(accepted)
            end
            return accepted, reason
        end
        function handle:SetVisible(visible)
            if scope.closed or type(visible) ~= "boolean" then
                return false, "Expected a visibility flag on a live component"
            end
            composition.Root.Visible = visible
            if not visible and handle.Close then
                handle:Close()
            end
            return true
        end
        function handle:SetDisabled(disabled)
            if scope.closed or type(disabled) ~= "boolean" then
                return false, "Expected a disabled flag on a live component"
            end
            handle.Disabled = disabled
            paintAppearance()
            composition.Label.Title.TextTransparency = if disabled then 0.42 else 0
            for item, initial in pairs(original) do
                if item.Parent then
                    item.Interactable = not disabled and initial.Interactable
                    item.Selectable = not disabled and initial.Selectable
                    if item:IsA("TextBox") then
                        item.TextEditable = not disabled and initial.TextEditable
                        if disabled and item:IsFocused() then
                            item:ReleaseFocus()
                        end
                    end
                end
            end
            if disabled and handle.Close then
                handle:Close()
            end
            return true
        end
        function handle:Focus()
            if scope.closed or handle.Disabled or not composition.Root.Visible then
                return false
            end
            for _, item in ipairs(composition.Controls:GetDescendants()) do
                if item:IsA("TextBox") and item.TextEditable then
                    item:CaptureFocus()
                    return true
                elseif item:IsA("GuiButton") and item.Selectable and item.Interactable then
                    Gui.SelectedObject = item
                    return true
                end
            end
            return false
        end
        scope:Give(function()
            table.clear(original)
        end)
        if options.TitleKey or options.DescriptionKey then
            section.Window.Localization:Bind(scope, function()
                if options.TitleKey then
                    handle:SetTitle(
                        section.Window:Translate(options.TitleKey, options.Title, options.TranslationParams)
                    )
                end
                if options.DescriptionKey then
                    handle:SetDescription(
                        section.Window:Translate(options.DescriptionKey, options.Description, options.TranslationParams)
                    )
                end
            end)
        end
        handle.SearchDescription = props.Description
        if options.Disabled then
            handle:SetDisabled(true)
        end
    end
    return composition.Root
end

local function make(section, options, default, normalize, equal)
    assert(not section.Scope.closed, "Section is destroyed")
    local settings = table.clone(options)
    if settings.Default == nil then
        settings.Default = default
    end
    local id = settings.Id
    if id ~= nil then
        assert(type(id) == "string" and id ~= "" and not section.Window.Values[id], "Invalid or duplicate control ID")
    end
    local handle = Value.new(settings, normalize, equal)
    handle.Section = section
    handle.Searchable = options.Searchable ~= false
    handle.SearchDescription = options.Description
    handle.SearchKeywords = if type(options.SearchKeywords) == "string" then options.SearchKeywords else ""
    local window = section.Window
    if id then
        window.Values[id] = handle
    end
    section.Scope:Own(handle.Scope, function()
        handle:Destroy()
    end)
    handle.Scope:Give(function()
        if id and window.Values[id] == handle then
            window.Values[id] = nil
            if window.CommandPalette then
                window.CommandPalette.Favorites["component:" .. id] = nil
                window.CommandPalette.Recent["component:" .. id] = nil
            end
        end
        if handle.Root then
            handle.Root:Destroy()
        end
    end)
    window.Profiles:_watch(handle)
    return handle
end

function Controls.Button(section, options)
    assert(not section.Scope.closed, "Section is destroyed")
    local scope = Scope.new()
    local button = UI.Button(
        scope,
        nil,
        options.Text or "Run",
        function()
            if options.Callback then
                local ok, reason = pcall(options.Callback)
                if not ok then
                    warn("[Monolith] Button: " .. tostring(reason))
                end
            end
        end,
        options.Width
            or (
                if options.ButtonIcon and options.Text ~= ""
                    then math.max(110, math.min(190, #(options.Text or "Run") * 8 + 38))
                    else nil
            ),
        UI.ControlHeight(section.Window)
    )
    UI.Round(button, 8)
    local handle = {}
    local root = row(section, options, { button }, scope, handle)
    UI.ButtonIcon(section.Window.Icons, button, options.ButtonIcon, button.TextColor3)
    scope:Give(function()
        root:Destroy()
    end)
    section.Scope:Own(scope)
    handle.Destroy = function()
        scope:Destroy()
    end
    return handle
end

function Controls.Toggle(section, options)
    local handle = make(section, options, false, function(value)
        if type(value) == "boolean" then
            return value
        end
        return nil
    end)
    local control = UI.Button(handle.Scope, nil, "", function()
        handle:SetValue(not handle:GetValue())
    end, 40, 22)
    local face = UI.ButtonFace(control, section.Window)
    UI.Round(face, 11)
    UI.Finish(face, section.Window, true)
    local dot = UI.Frame(face, 3, 3, 16, 16, C.Text, 8)
    UI.Finish(dot, section.Window)
    local window = section.Window
    local painted
    handle.Paint = function(value)
        control.Text = if value then "On" else "Off"
        control.TextTransparency = 1
        local style = window.Appearance:Overrides("Toggle", options.ItemAppearance)
        local colors = style.Colors
        local accent = colors.Accent or (if style.InheritAccent == false then C.Accent else window.Theme.Colors.Accent)
        local track = if value
            then colors.Active or window.Theme:Color("Active", accent)
            else colors.Inactive or window.Theme:Color("Inactive", C.Hover)
        local animate = painted ~= nil and painted ~= value and window:IsVisible()
        UI.StyleButton(
            control,
            track,
            track:Lerp(C.Text, 0.16),
            track:Lerp(Color3.new(), 0.12),
            window.Motion,
            if animate then "Toggle" else nil,
            face
        )
        dot.BackgroundColor3 = if value
            then colors.AccentForeground or window.Theme.Colors.AccentForeground or Color3.fromHex("F2F5FA")
            else colors.Text or Color3.fromHex("EDEEF0")
        local position = UDim2.fromOffset(if value then 21 else 3, 3)
        if painted == nil then
            dot.Position = position
        elseif animate then
            window.Motion:Play(handle.Scope, "Toggle", dot, { Position = position })
        elseif painted ~= value then
            window.Motion:Cancel(dot)
            dot.Position = position
        end
        painted = value
    end
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    handle.Paint(handle:GetValue())
    window.Theme:BindColors(
        handle.Scope,
        { Accent = true, Active = true, Inactive = true, AccentForeground = true, Text = true },
        function()
            handle.Paint(handle:GetValue())
        end
    )
    window.Appearance:Bind(handle.Scope, function()
        handle.Paint(handle:GetValue())
    end)
    return handle
end

function Controls.Slider(section, options)
    local min, max, step = options.Min or 0, options.Max or 100, options.Step or 1
    assert(min > -math.huge and max < math.huge and max > min and step > 0 and step < math.huge, "Invalid slider range")
    local handle = make(section, options, min, function(value)
        if type(value) ~= "number" or not (value >= min and value <= max) then
            return nil
        end
        if value == max then
            return max
        end
        return math.min(max, min + math.round((value - min) / step) * step)
    end)
    local suffix = if type(options.Suffix) == "string" then options.Suffix else ""
    local height = UI.ControlHeight(section.Window, 28)
    -- Leave room for a sign or a unit without expanding the whole row.
    local function valueText(n)
        return string.format("%.4g", n) .. suffix
    end
    local characters = math.max(utf8.len(valueText(min)) or 0, utf8.len(valueText(max)) or 0)
    local valueWidth = math.clamp(characters * 9 + 8, if height == 44 then 44 else 43, 84)
    local trackWidth = 198 - valueWidth - 8
    local control = UI.Frame(nil, 0, 0, 198, height)
    control.Name = "Slider"
    local target = UI.Frame(control, 0, 0, trackWidth, height)
    target.Name = "SliderTrack"
    local track = UI.Frame(target, 0, height / 2 - 2, trackWidth, 4, C.Rule, 2)
    local fill = UI.Frame(track, 0, 0, 0, 4, section.Window.Theme.Colors.Accent:Lerp(C.Rule, 0.06), 2)
    section.Window.Theme:Bind(handle.Scope, function(accent)
        fill.BackgroundColor3 = accent:Lerp(C.Rule, 0.06)
    end)
    UI.Finish(track, section.Window, true)
    local dot = UI.SliderThumb(track, section.Window)
    local number = UI.Entry(
        control,
        "",
        trackWidth + 8,
        if height == 28 then 2 else 0,
        valueWidth,
        UI.ControlHeight(section.Window, 24)
    )
    number.Name = "SliderValue"
    UI.BindFocus(handle.Scope, section.Window, number, 1)
    number.TextSize = 14
    number.FontFace = UI.Numerals
    number.BackgroundTransparency = 0.52
    handle.Scope:Connect(number.Focused, function()
        number.BackgroundTransparency = 0.17
        number.Text = tostring(handle:GetValue())
        number.CursorPosition = #number.Text + 1
        number.SelectionStart = 1
    end)
    handle.Scope:Connect(number.FocusLost, function(_, input)
        local typed = tonumber(number.Text)
        if typed and not handle.Disabled and (not input or input.KeyCode ~= Enum.KeyCode.Escape) then
            handle:SetValue(typed)
        end
        number.BackgroundTransparency = 0.52
        number.Text = valueText(handle:GetValue())
    end)
    handle.Paint = function(value)
        local fraction = (value - min) / (max - min)
        fill.Size = UDim2.new(fraction, 0, 0, 4)
        dot.Position = UDim2.new(fraction, 0, 0, 2)
        if not number:IsFocused() then
            number.Text = valueText(value)
        end
    end
    handle.Scope:Connect(number.InputBegan, function(input)
        if handle.Disabled or not number:IsFocused() then
            return
        end
        local key = input.KeyCode
        local up = key == Enum.KeyCode.Up or key == Enum.KeyCode.DPadUp
        if up or key == Enum.KeyCode.Down or key == Enum.KeyCode.DPadDown then
            handle:SetValue(math.clamp(handle:GetValue() + (if up then step else -step), min, max))
            if not handle.Scope.closed then
                number.Text = tostring(handle:GetValue())
            end
        end
    end)
    UI.Drag(handle.Scope, target, function(x)
        if not handle.Disabled then
            handle:SetValue(min + x * (max - min))
        end
    end)
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    handle.Paint(handle:GetValue())
    return handle
end

local function dropdownChoices(options)
    if type(options) ~= "table" or #options == 0 then
        return nil, "Dropdown requires at least one option"
    end
    local choices, indices = {}, {}
    for index = 1, #options do
        local choice = options[index]
        if type(choice) ~= "string" or choice == "" then
            return nil, "Invalid dropdown option"
        end
        choices[index] = choice
        indices[choice] = indices[choice] or index
    end
    return choices, indices
end

function Controls.Dropdown(section, options)
    local labels = options.Labels or {}
    assert(type(labels) == "table", "Expected dropdown labels")
    for id, label in pairs(labels) do
        assert(type(id) == "string" and type(label) == "string", "Expected string dropdown labels")
    end
    local choices, indices = dropdownChoices(options.Options)
    assert(choices, indices)
    local handle = make(section, options, choices[1], function(value)
        return if indices[value] then value else nil
    end)
    local window = section.Window
    local control, edge, chevron, close
    local focused = false
    local icons = window.Icons
    local focusColor = window.Theme.Colors.Focus or C.Focus
    local repaintPopup
    local function open()
        if
            handle.Scope.closed
            or handle.Disabled
            or not handle.Root.Visible
            or not window.PageVisible(section, true)
        then
            return false
        end
        if close then
            close(true)
            return false
        end
        local touch = window.Compact or Input.TouchEnabled
        local rowHeight = if touch then UI.Metrics.Touch else 34
        -- Bound measurement even for virtualized lists with thousands of entries.
        local width = 170
        local viewport = UI.PopupBounds(window.Overlay).X
        local limit = if viewport > 0 then math.clamp(viewport - 2 * UI.Metrics.PopupInset, 170, 440) else 440
        local wrap = false
        local function measure(choice)
            local text = labels[choice] or choice
            local size = TextService:GetTextSize(text, 16, Enum.Font.BuilderSans, Vector2.new(4096, 100))
            local needed = math.ceil(size.X * 1.06) + 60
            wrap = wrap or needed > limit
            width = math.min(limit, math.max(width, needed))
        end
        measure(handle:GetValue())
        for i = 1, math.min(#choices, 48) do
            if width >= limit then
                break
            end
            measure(choices[i])
        end
        if wrap then
            rowHeight = math.max(rowHeight, 48)
        end
        local visibleRows = math.min(#choices, 6)
        if touch then
            -- Use the full height beside the field when it saves a swipe.
            -- UI.Popup tries above and below first if the entire list fits.
            local bounds = UI.PopupBounds(window.Overlay)
            local offset = control.AbsolutePosition - window.Overlay.AbsolutePosition
            local side = math.max(offset.X, bounds.X - offset.X - control.AbsoluteSize.X)
            local top = offset.Y
            local bottom = bounds.Y - top - control.AbsoluteSize.Y
            local margin = UI.Metrics.PopupInset + UI.Metrics.PopupGap + 12
            local available = math.floor((math.max(top, bottom) - margin) / rowHeight)
            local full = math.floor((bounds.Y - 2 * UI.Metrics.PopupInset - 12) / rowHeight)
            local beside = side >= width + UI.Metrics.PopupGap + UI.Metrics.PopupInset
            visibleRows = math.min(visibleRows, math.max(1, if beside or available < 2 then full else available))
        end
        local chrome = window.Root:FindFirstChild("WindowControls") or window.Rail:FindFirstChild("WindowControls")
        local panel, scope, finish = UI.Popup(
            window.Overlay,
            control,
            width,
            visibleRows * rowHeight + 12,
            function()
                if close then
                    close(true)
                end
            end,
            window.Material,
            "Dropdown",
            window.Motion,
            window.Root,
            chrome,
            if handle.SearchDescription and handle.SearchDescription ~= "" then handle.Root else nil
        )
        handle.Scope:Own(scope)
        local function dismiss(animated)
            if scope.closed or close ~= dismiss then
                return
            end
            local selected = Gui.SelectedObject
            local restoreFocus = selected and selected:IsDescendantOf(panel)
            window:UntrackPopup(dismiss)
            close = nil
            repaintPopup = nil
            finish(animated)
            if restoreFocus and window.PageVisible(section) and handle.Root.Visible and not handle.Disabled then
                Gui.SelectedObject = control
            end
            edge.Color = if focused then focusColor else window.Theme:Color("Border", C.Rule)
            edge.Transparency = if focused then 0.32 else 0.15
            chevron.Rotation = 0
        end
        close = dismiss
        if not window:TrackPopup(dismiss) then
            dismiss()
            return false
        end
        edge.Color = focusColor
        edge.Transparency = 0.32
        chevron.Rotation = 180

        local scroll = UI.New("ScrollingFrame", panel, {
            Name = "DropdownOptions",
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 0, visibleRows * rowHeight),
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.fromOffset(0, #choices * rowHeight),
            ScrollBarThickness = if #choices > visibleRows then 2 else 0,
            ScrollingEnabled = #choices > visibleRows,
            ScrollBarImageColor3 = window.Theme:Color("Muted", C.Muted),
            ScrollBarImageTransparency = if touch then 0.5 else 0.15,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        })
        local entries = {}
        -- Exactly one value can be selected, even as rows recycle.
        local mark = UI.Frame(panel, width - 38, 0, 20, rowHeight)
        mark.Name = "SelectionMark"
        mark.Visible = false
        local check = icons:CreateInterface(mark, "lucide:check", C.Text)
        local activeIndex = indices[handle:GetValue()]
        for slot = 1, math.min(#choices, visibleRows + 1) do
            local entry = { Index = 0, Hovered = false, Selected = false, Pressed = false }
            local pressedIndex: number?
            local button = UI.ButtonBase(scroll, "", width - 12, rowHeight)
            scope:Connect(button.Activated, function()
                local choice = choices[entry.Index]
                if close == dismiss and choice and (not pressedIndex or pressedIndex == entry.Index) then
                    dismiss(true)
                    handle:SetValue(choice)
                end
            end)
            button.TextTransparency = 1
            button.Selectable = false
            local label = UI.Label(button, "", 10, 1, width - 54, rowHeight - 2, 16)
            label.TextWrapped = wrap
            label.TextTruncate = Enum.TextTruncate.AtEnd
            local function paint()
                local active = entry.Hovered or entry.Index == activeIndex
                button.BackgroundColor3 = if entry.Pressed
                    then window.Theme:Color("Pressed", C.Edge)
                    elseif entry.Selected then window.Theme:Color(
                        "Selected",
                        window.Theme:Color("AccentSurface", C.Control)
                    )
                    elseif active then window.Theme:Color("Hover", C.Hover)
                    else window.Theme:Color("Control", C.Control)
                label.TextColor3 = window.Theme:Color(
                    if entry.Selected then "SelectedText" else "Text",
                    window.Theme:Color("Text", C.Text)
                )
                if entry.Selected then
                    UI.TintIcon(check, label.TextColor3)
                end
                if entry.Selected and entry.Hovered and not entry.Pressed then
                    button.BackgroundColor3 = button.BackgroundColor3:Lerp(label.TextColor3, 0.08)
                end
                button.BackgroundTransparency = if entry.Pressed or active then 0 elseif entry.Selected then 0.18 else 1
            end
            UI.BindPress(scope, button, function(held)
                entry.Pressed = held
                paint()
            end)
            -- A recycled button may represent a different option on release.
            scope:Connect(button.InputBegan, function(input)
                if
                    input.UserInputType == Enum.UserInputType.Touch
                    or input.UserInputType == Enum.UserInputType.MouseButton1
                then
                    pressedIndex = entry.Index
                end
            end)
            scope:Connect(button.MouseEnter, function()
                entry.Hovered = true
                paint()
            end)
            scope:Connect(button.MouseLeave, function()
                entry.Hovered = false
                paint()
            end)
            entry.Button, entry.Label, entry.Paint = button, label, paint
            entries[slot] = entry
        end
        local function repaint()
            scroll.ScrollBarImageColor3 = window.Theme:Color("Muted", C.Muted)
            local first = math.floor(math.max(0, scroll.CanvasPosition.Y) / rowHeight) + 1
            local selectedIndex = indices[handle:GetValue()]
            local target
            for slot, entry in ipairs(entries) do
                local index = first + slot - 1
                local choice = choices[index]
                if entry.Index ~= index then
                    entry.Index, entry.Hovered, entry.Pressed = index, false, false
                end
                entry.Button.Visible = choice ~= nil
                if choice then
                    entry.Button.Position = UDim2.fromOffset(0, (index - 1) * rowHeight)
                    entry.Button.Text = choice
                    entry.Label.Text = labels[choice] or choice
                    entry.Selected = index == selectedIndex
                    entry.Label.FontFace = if entry.Selected then UI.Medium else UI.Font
                    if entry.Selected then
                        target = entry.Button
                    end
                    entry.Paint()
                end
            end
            if target and mark.Parent ~= target then
                mark.Parent = target
            end
            mark.Visible = target ~= nil
        end
        local function reveal(index)
            local top = (index - 1) * rowHeight
            local offset = scroll.CanvasPosition.Y
            local bottom = offset + visibleRows * rowHeight
            if top < offset then
                scroll.CanvasPosition = Vector2.new(0, top)
            elseif top + rowHeight > bottom then
                scroll.CanvasPosition = Vector2.new(0, top + rowHeight - visibleRows * rowHeight)
            end
            repaint()
        end
        repaintPopup = function()
            activeIndex = indices[handle:GetValue()]
            reveal(activeIndex)
        end
        window.Theme:BindColors(scope, nil, repaint)
        scope:Connect(scroll:GetPropertyChangedSignal("CanvasPosition"), repaint)
        scope:Connect(Input.InputBegan, function(input)
            if close ~= dismiss or input.UserInputType ~= Enum.UserInputType.Keyboard or Input:GetFocusedTextBox() then
                return
            end
            local key = input.KeyCode
            if key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
                activeIndex = math.clamp(activeIndex + (if key == Enum.KeyCode.Up then -1 else 1), 1, #choices)
                reveal(activeIndex)
            elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
                local choice = choices[activeIndex]
                dismiss(true)
                handle:SetValue(choice)
            end
        end)
        reveal(activeIndex)
        return true
    end
    local height = UI.ControlHeight(window)
    control = UI.Button(handle.Scope, nil, "", open, 170, height)
    control.BackgroundTransparency = 0.4
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    control.TextTransparency = 1
    edge = UI.New("UIStroke", control, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = C.Rule,
        Transparency = 0.15,
    })
    local valueLabel = UI.Label(control, "", 10, 0, 129, height, 15)
    valueLabel.FontFace = UI.Medium
    valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
    local glyphSlot = UI.Frame(control, 139, 0, 26, height)
    chevron = icons:CreateInterface(glyphSlot, "lucide:chevron-down", C.Muted)
    handle.Scope:Connect(control.SelectionGained, function()
        focused = true
        edge.Color = focusColor
        edge.Transparency = 0.32
    end)
    local function paintDropdown(colors)
        edge.Color = if focused or close then focusColor else colors.Border or C.Rule
        valueLabel.TextTransparency = if handle.Disabled then 0.45 else 0
        valueLabel.TextColor3 = colors.Text or C.Text
        UI.TintIcon(chevron, colors.MutedIcon or colors.Muted or C.Muted, if handle.Disabled then 0.42 else 0)
    end
    window.Theme:BindColors(handle.Scope, { Text = true, Muted = true, MutedIcon = true, Border = true }, paintDropdown)
    handle.Scope:Connect(control:GetPropertyChangedSignal("Interactable"), function()
        paintDropdown(window.Theme.Colors)
    end)
    paintDropdown(window.Theme.Colors)
    window.Theme:BindColors(handle.Scope, { Focus = true }, function(colors)
        focusColor = colors.Focus or C.Focus
        if focused or close then
            edge.Color = focusColor
        end
    end)
    handle.Scope:Connect(control.SelectionLost, function()
        focused = false
        if not close then
            edge.Color = window.Theme:Color("Border", C.Rule)
            edge.Transparency = 0.15
        end
    end)
    handle.Paint = function(value)
        control.Text = value
        valueLabel.Text = labels[value] or value
        if repaintPopup then
            repaintPopup()
        end
    end
    handle.Open = open
    handle.Close = function()
        if close then
            close()
        end
    end
    function handle:SetOptions(replacement, silent)
        if self.Scope.closed then
            return false, "Component is destroyed"
        end
        local nextChoices, nextIndices = dropdownChoices(replacement)
        if not nextChoices then
            return false, nextIndices
        end
        self:Close()
        local previousChoices, previousIndices, previousDefault = choices, indices, self.Default
        choices, indices = nextChoices, nextIndices
        self.Default = if indices[self.Default] then self.Default else choices[1]
        local current = self:GetValue()
        local ok, reason = self:SetValue(if indices[current] then current else self.Default, silent)
        if not ok then
            choices, indices, self.Default = previousChoices, previousIndices, previousDefault
        end
        return ok, reason
    end
    handle.Paint(handle:GetValue())
    handle.Scope:Give(function()
        if close then
            close()
        end
    end)
    return handle
end

local function textInput(section, options, search)
    local handle = make(section, options, "", function(value)
        if type(value) == "string" and #value <= (options.MaxLength or 256) then
            return value
        end
        return nil
    end)
    local control = UI.Entry(
        nil,
        handle:GetValue(),
        0,
        0,
        options.Width or (if options.Multiline then 286 elseif search then 196 else 170),
        if options.Multiline then options.Height or 78 else UI.ControlHeight(section.Window, if search then 36 else 32)
    )
    control.TextSize = 15
    control.MultiLine = not search and options.Multiline == true
    if not control.MultiLine and not search then
        control.TextXAlignment = Enum.TextXAlignment.Left
        UI.New("UIPadding", control, { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) })
    end
    if control.MultiLine then
        control.TextWrapped = true
        control.TextXAlignment = Enum.TextXAlignment.Left
        control.TextYAlignment = Enum.TextYAlignment.Top
        UI.New("UIPadding", control, {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 6),
            PaddingBottom = UDim.new(0, 6),
        })
    end
    control.PlaceholderText = options.Placeholder or (if search then "Search" else "")
    local theme = section.Window.Theme
    UI.BindFocus(handle.Scope, section.Window, control, 0.25)
    local placeholder = Color3.fromHex("AAB1C0")
    local function paintInput(colors)
        control.PlaceholderColor3 = section.Window.Appearance:Overrides(
            options.AppearanceFamily,
            options.ItemAppearance
        ).Colors.Placeholder or colors.Placeholder or placeholder
    end
    theme:BindColors(handle.Scope, { Placeholder = true }, paintInput)
    section.Window.Appearance:Bind(handle.Scope, function()
        paintInput(theme.Colors)
    end)
    paintInput(theme.Colors)
    local widget = control
    if search then
        widget = UI.Frame(nil, 0, 0, control.Size.X.Offset, control.Size.Y.Offset)
        control.Parent = widget
        control.Size = UDim2.fromScale(1, 1)
        control.TextSize = 14
        control.TextXAlignment = Enum.TextXAlignment.Left
        local iconSlot = UI.Frame(widget, 8, 0, 16, widget.Size.Y.Offset)
        iconSlot.ZIndex = control.ZIndex + 1
        local searchIcon = section.Window.Icons:CreateInterface(iconSlot, "lucide:search", C.Muted)
        local function tint(colors)
            UI.TintIcon(searchIcon, colors.MutedIcon or colors.Muted or C.Muted)
        end
        theme:BindColors(handle.Scope, { MutedIcon = true, Muted = true }, tint)
        tint(theme.Colors)
        local padding = UI.New("UIPadding", control)
        padding.PaddingLeft = UDim.new(0, 30)
        padding.PaddingRight = UDim.new(0, 9)
        function handle:Clear()
            return self:SetValue("")
        end
    end
    handle.Paint = function(value)
        if control.Text ~= value then
            control.Text = value
        end
    end
    local event = if search then control:GetPropertyChangedSignal("Text") else control.FocusLost
    handle.Scope:Connect(event, function()
        if handle.Disabled then
            handle.Paint(handle:GetValue())
            return
        end
        if not handle:SetValue(control.Text) then
            handle.Paint(handle:GetValue())
        end
    end)
    handle.Root = row(section, options, { widget }, handle.Scope, handle)
    return handle
end

function Controls.Input(section, options)
    return textInput(section, options, false)
end

function Controls.SearchField(section, options)
    return textInput(section, options, true)
end

function Controls.Keybind(section, options)
    local mode = options.Mode or "Press"
    assert(mode == "Press" or mode == "Hold" or mode == "Toggle", "Invalid keybind mode")
    -- Keep Backspace bindable unless the caller explicitly enables clearing.
    local allowClear = options.AllowClear == true
    local handle = make(section, options, "K", function(value)
        if allowClear and value == "" then
            return ""
        end
        return Keybinds.Normalize(value)
    end)
    local manager = section.Window.Keybinds
    local control, entry, restore
    local function cancelFeedback()
        if restore then
            task.cancel(restore)
            restore = nil
        end
    end
    handle.Scope:Give(cancelFeedback)
    local function caption(value)
        return if value == "" then "Unbound" else value
    end
    local function hint(message)
        if not handle.Scope.closed then
            control.Text = message
        end
    end
    local function finish(key)
        if handle.Scope.closed then
            return
        end
        local message = "Cancelled"
        if key then
            local binding = if allowClear and key == "Backspace" then "" else key
            local accepted = handle:SetValue(binding)
            if handle.Scope.closed then
                return
            end
            message = if not accepted then "Unsupported" elseif binding == "" then "Cleared" else "Set · " .. binding
            if accepted and binding ~= "" then
                if entry.Conflict then
                    message = "Conflict · " .. binding
                end
            end
        end
        cancelFeedback()
        hint(message)
        restore = task.delay(1.2, function()
            restore = nil
            manager:RefreshConflicts()
        end)
    end
    control = UI.Button(handle.Scope, nil, "", function()
        if manager.Recording and manager.Recording.Entry == entry then
            manager:CancelCapture()
        elseif manager:Capture(entry, finish, hint) then
            cancelFeedback()
            hint("Press a key")
        end
    end, 104, UI.ControlHeight(section.Window))
    if allowClear then
        function handle:Clear()
            return self:SetValue("")
        end
    end
    control.FontFace = UI.Medium
    UI.Finish(control, section.Window)
    control.TextSize = 14
    control.TextTruncate = Enum.TextTruncate.AtEnd
    UI.Round(control, 6)
    UI.New(
        "UIStroke",
        control,
        { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.Edge, Thickness = 1, Transparency = 0.55 }
    )
    local conflict = UI.New("UIStroke", control, {
        Name = "FocusRim",
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = C.Accent,
        Thickness = 2,
        Enabled = false,
    })
    local function paintConflict()
        conflict.Color = section.Window.Theme:Color("Warning", Color3.fromHex("E5BF82"))
    end
    section.Window.Theme:BindColors(handle.Scope, { Warning = true }, paintConflict)
    paintConflict()
    handle.Paint = function(value)
        cancelFeedback()
        control.Text = caption(value)
        if entry then
            manager:RefreshConflicts()
        end
    end
    handle.Close = function()
        if manager.Recording and manager.Recording.Entry == entry then
            manager:CancelCapture()
        end
        if entry and entry.Mode == "Hold" and entry.Active then
            entry.Active = false
            entry.HeldChord = nil
            if options.OnPressed then
                local ok, reason = pcall(options.OnPressed, false)
                if not ok then
                    warn("[Monolith] Keybind: " .. tostring(reason))
                end
            end
        end
    end
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    entry = manager:Register({
        Tab = if options.Global then nil else section.Tab,
        Title = options.Title,
        Id = options.Id,
        GetChord = function()
            return handle:GetValue()
        end,
        Mode = mode,
        Available = function()
            return not handle.Scope.closed
                and not handle.Disabled
                and handle.Root.Visible
                and (options.Global == true or section.Window.PageVisible(section))
        end,
        Callback = options.OnPressed or function() end,
    }, handle.Scope)
    entry.ShowConflict = function(active)
        conflict.Enabled = active
        if not restore and not (manager.Recording and manager.Recording.Entry == entry) then
            local binding = caption(handle:GetValue())
            control.Text = if not active
                then binding
                elseif #binding <= 5 then "Conflict · " .. binding
                else "!  " .. binding
        end
    end
    handle.Paint(handle:GetValue())
    return handle
end

function Controls.ColorPicker(section, options)
    local handle = make(section, options, section.Window.Theme.Colors.Accent, Editor.Normalize, Editor.Equal)
    local close, control, swatch
    local painting = false
    local function paint(value)
        control.Text = "   #" .. value.Color:ToHex():upper()
        swatch.BackgroundColor3 = value.Color
        swatch.BackgroundTransparency = value.Transparency
    end
    local function open()
        if handle.Scope.closed or handle.Disabled or not handle.Root.Visible then
            return
        end
        if close then
            close()
            return
        end
        local settings = table.clone(options)
        settings.Icons = section.Window.Icons
        settings.Material = section.Window.Material
        settings.Window = section.Window
        settings.Motion = section.Window.Motion
        settings.OnPreview = function(value)
            paint(value)
            if options.OnPreview then
                options.OnPreview(value)
            end
        end
        close = Editor.Open(
            section.Window.Overlay,
            control,
            handle:GetValue(),
            settings,
            section.Window.RecentColors,
            function(value)
                section.Window:UntrackPopup(close)
                close = nil
                if handle.Scope.closed then
                    return
                end
                if value then
                    local recent = section.Window.RecentColors
                    for index = #recent, 1, -1 do
                        if Editor.Equal(recent[index], value) then
                            table.remove(recent, index)
                        end
                    end
                    table.insert(recent, 1, value)
                    if #recent > 6 then
                        table.remove(recent)
                    end
                    handle:SetValue(value)
                elseif options.OnPreview and not painting then
                    local ok, reason = pcall(options.OnPreview, handle:GetValue())
                    if not ok then
                        warn("[Monolith] Color preview reset: " .. tostring(reason))
                    end
                end
                if not handle.Scope.closed then
                    paint(handle:GetValue())
                end
            end
        )
        section.Window:TrackPopup(close)
    end
    local height = UI.ControlHeight(section.Window)
    control = UI.Button(handle.Scope, nil, "", open, 116, height)
    swatch = UI.Frame(control, 9, (height - 14) / 2, 14, 14, C.Accent, 4)
    handle.Paint = function(value)
        if close then
            painting = true
            close()
            painting = false
        end
        if not handle.Scope.closed then
            paint(value)
        end
    end
    handle.Open = open
    handle.Close = function()
        if close then
            close()
        end
    end
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    paint(handle:GetValue())
    handle.Scope:Give(function()
        if close then
            close()
        end
    end)
    return handle
end

registerStandard(Controls, row, make)
registerAdvanced(Controls, row, make)
registerData(Controls, row, make)
return Controls
