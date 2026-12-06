local Gui = game:GetService("GuiService")
local Components = require(script.Parent.Parent.Components)
local Editor = require(script.Parent.ColorEditor)
local registerStandard = require(script.Parent.StandardControls)
local registerAdvanced = require(script.Parent.AdvancedControls)
local registerData = require(script.Parent.DataControls)
local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local Value = require(script.Parent.Value)
local Keybinds = require(script.Parent.Keybinds)
local C = UI.Color
local Controls = {}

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
            composition.Label.Title.TextTransparency = if disabled then 0.34 else 0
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
    local button = UI.Button(scope, nil, options.Text or "Run", function()
        if options.Callback then
            local ok, reason = pcall(options.Callback)
            if not ok then
                warn("[Monolith] Button: " .. tostring(reason))
            end
        end
    end, options.Width)
    local handle = {}
    local root = row(section, options, { button }, scope, handle)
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
    UI.Round(control, 10)
    local dot = UI.Frame(control, 3, 3, 16, 16, C.Text, 8)
    local hovered = false
    handle.Paint = function(value)
        control.Text = if value then "On" else "Off"
        control.TextTransparency = 1
        local track = if value then section.Window.Theme.Colors.Accent else C.Hover
        control.BackgroundColor3 = if hovered then track:Lerp(C.Text, 0.16) else track
        dot.Position = UDim2.fromOffset(if value then 21 else 3, 3)
    end
    handle.Scope:Connect(control.MouseEnter, function()
        hovered = true
        handle.Paint(handle:GetValue())
    end)
    handle.Scope:Connect(control.MouseLeave, function()
        hovered = false
        handle.Paint(handle:GetValue())
    end)
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    handle.Paint(handle:GetValue())
    section.Window.Theme:Bind(handle.Scope, function()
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
    local control = UI.Frame(nil, 0, 0, 198, 28)
    control.Name = "Slider"
    local target = UI.Frame(control, 0, 0, 147, 28)
    local track = UI.Frame(target, 0, 12, 147, 4, C.Rule, 2)
    local fill = UI.Frame(track, 0, 0, 0, 4, section.Window.Theme.Colors.Accent:Lerp(C.Rule, 0.2), 2)
    section.Window.Theme:Bind(handle.Scope, function(accent)
        fill.BackgroundColor3 = accent:Lerp(C.Rule, 0.2)
    end)
    local dot = UI.Frame(track, 0, 2, 13, 13, C.Text, 7)
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    local number = UI.Entry(control, "", 155, 2, 43, 24)
    number.Name = "SliderValue"
    number.TextSize = 15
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
        number.Text = string.format("%.4g", handle:GetValue())
    end)
    handle.Paint = function(value)
        local fraction = (value - min) / (max - min)
        fill.Size = UDim2.new(fraction, 0, 0, 4)
        dot.Position = UDim2.new(fraction, 0, 0, 2)
        if not number:IsFocused() then
            number.Text = string.format("%.4g", value)
        end
    end
    UI.Drag(handle.Scope, target, function(x)
        if not handle.Disabled then
            handle:SetValue(min + x * (max - min))
        end
    end)
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    handle.Paint(handle:GetValue())
    return handle
end

function Controls.Dropdown(section, options)
    local choices = table.clone(options.Options)
    assert(#choices > 0, "Dropdown requires at least one option")
    for _, item in ipairs(choices) do
        assert(type(item) == "string" and item ~= "", "Invalid dropdown option")
    end
    local handle = make(section, options, choices[1], function(value)
        if table.find(choices, value) then
            return value
        end
        return nil
    end)
    local control, edge, chevron, close
    local focused = false
    local icons = section.Window.Icons
    local function open()
        if handle.Scope.closed or handle.Disabled or not handle.Root.Visible then
            return
        end
        if close then
            close()
            return
        end
        local panel, scope = UI.Popup(section.Window.Overlay, control, 170, math.min(#choices, 6) * 34 + 12, function()
            close()
        end, section.Window.Material)
        edge.Color = C.Focus
        edge.Transparency = 0.32
        chevron.Rotation = 180
        close = function()
            if scope.closed then
                return
            end
            section.Window:UntrackPopup(close)
            scope:Destroy()
            close = nil
            edge.Color = if focused then C.Focus else C.Rule
            edge.Transparency = if focused then 0.32 else 0.15
            chevron.Rotation = 0
        end
        section.Window:TrackPopup(close)
        local scroll = UI.New("ScrollingFrame", panel, {
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 1, -10),
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.fromOffset(0, #choices * 34),
            ScrollBarThickness = 1,
        })
        for index, choice in ipairs(choices) do
            local entry = UI.Button(scope, scroll, choice, function()
                close()
                handle:SetValue(choice)
            end, 158, 34)
            entry.Position = UDim2.fromOffset(0, (index - 1) * 34)
            entry.TextTransparency = 1
            local selected = choice == handle:GetValue()
            local restingAlpha = if selected then 0.45 else 1
            entry.BackgroundTransparency = restingAlpha
            local label = UI.Label(entry, choice, 10, 0, 115, 34, 16)
            label.TextTruncate = Enum.TextTruncate.AtEnd
            if selected then
                label.FontFace = UI.Medium
                local mark = UI.Frame(entry, 132, 0, 20, 34)
                icons:CreateInterface(mark, "lucide:check", C.Text)
            end
            scope:Connect(entry.MouseEnter, function()
                entry.BackgroundTransparency = 0
            end)
            scope:Connect(entry.MouseLeave, function()
                entry.BackgroundTransparency = restingAlpha
            end)
        end
    end
    control = UI.Button(handle.Scope, nil, "", open, 170, 32)
    control.BackgroundTransparency = 0.4
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    control.TextTransparency = 1
    edge = UI.New("UIStroke", control, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = C.Rule,
        Transparency = 0.15,
    })
    local valueLabel = UI.Label(control, "", 14, 0, 120, 32, 16)
    valueLabel.FontFace = UI.Medium
    valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
    local glyphSlot = UI.Frame(control, 139, 0, 26, 32)
    chevron = icons:CreateInterface(glyphSlot, "lucide:chevron-down", C.Muted)
    valueLabel.TextTransparency = if options.Disabled then 0.45 else 0
    handle.Scope:Connect(control.SelectionGained, function()
        focused = true
        edge.Color = C.Focus
        edge.Transparency = 0.32
    end)
    handle.Scope:Connect(control.SelectionLost, function()
        focused = false
        if not close then
            edge.Color = C.Rule
            edge.Transparency = 0.15
        end
    end)
    handle.Paint = function(value)
        control.Text = value
        valueLabel.Text = value
    end
    handle.Close = function()
        if close then
            close()
        end
    end
    handle.Paint(handle:GetValue())
    handle.Scope:Give(function()
        if close then
            close()
        end
    end)
    return handle
end

function Controls.Input(section, options)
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
        options.Width or 146,
        if options.Multiline then (options.Height or 78) else nil
    )
    control.MultiLine = options.Multiline == true
    if options.Multiline then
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
    control.PlaceholderText = options.Placeholder or ""
    handle.Paint = function(value)
        control.Text = value
    end
    handle.Scope:Connect(control.FocusLost, function()
        if handle.Disabled then
            handle.Paint(handle:GetValue())
            return
        end
        if not handle:SetValue(control.Text) then
            handle.Paint(handle:GetValue())
        end
    end)
    handle.Root = row(section, options, { control }, handle.Scope, handle)
    return handle
end

function Controls.Keybind(section, options)
    local mode = options.Mode or "Press"
    assert(mode == "Press" or mode == "Hold" or mode == "Toggle", "Invalid keybind mode")
    local handle = make(section, options, "K", Keybinds.Normalize)
    local manager = section.Window.Keybinds
    local control, entry
    control = UI.Button(handle.Scope, nil, "", function()
        if manager.Recording and manager.Recording.Entry == entry then
            manager:CancelCapture()
        elseif
            manager:Capture(entry, function(key)
                if not handle.Scope.closed then
                    if key then
                        handle:SetValue(key)
                    end
                    control.Text = handle:GetValue()
                end
            end)
        then
            control.Text = "Press a key"
        end
    end, 104, 28)
    control.FontFace = UI.Medium
    control.TextSize = 14
    control.TextTruncate = Enum.TextTruncate.AtEnd
    UI.Round(control, 8)
    handle.Paint = function(value)
        control.Text = value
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
    control = UI.Button(handle.Scope, nil, "", open, 116)
    swatch = UI.Frame(control, 9, 8, 14, 14, C.Accent, 4)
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
