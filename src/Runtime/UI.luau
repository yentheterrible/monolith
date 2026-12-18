local Scope = require(script.Parent.Scope)
local Material = require(script.Parent.Material)
local Input = game:GetService("UserInputService")
local UI = {}
local buttonStyles = setmetatable({}, { __mode = "k" })

UI.Color = table.freeze({
    Window = Color3.fromHex("1B1C20"),
    Control = Color3.fromHex("383B44"),
    Hover = Color3.fromHex("484D59"),
    Surface = Color3.fromHex("292B33"),
    Text = Color3.fromHex("EDEEF0"),
    Muted = Color3.fromHex("C0C4CD"),
    Accent = Color3.fromHex("72B4F1"),
    Rule = Color3.fromHex("444753"),
    Edge = Color3.fromHex("747887"),
    Focus = Color3.fromHex("858F9F"),
})
local face = "rbxasset://fonts/families/BuilderSans.json"
UI.Font = Font.new(face)
UI.Medium = Font.new(face, Enum.FontWeight.Medium)
UI.Bold = Font.new(face, Enum.FontWeight.Bold)

function UI.New(class, parent, properties)
    local item = Instance.new(class)
    for name, value in pairs(properties or {}) do
        item[name] = value
    end
    item.Parent = parent
    return item
end

function UI.Round(root, radius)
    local corner = root:FindFirstChildOfClass("UICorner") or UI.New("UICorner", root)
    corner.CornerRadius = UDim.new(0, radius)
    return root
end

function UI.Frame(parent, x, y, w, h, color, radius)
    local root = UI.New("Frame", parent, {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BorderSizePixel = 0,
        BackgroundTransparency = color and 0 or 1,
        BackgroundColor3 = color or UI.Color.Surface,
    })
    return if radius then UI.Round(root, radius) else root
end

function UI.Label(parent, content, x, y, w, h, size, color)
    return UI.New("TextLabel", parent, {
        Text = content,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        TextSize = size or 14,
        FontFace = UI.Font,
        TextColor3 = color or UI.Color.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
    })
end

function UI.Button(scope, parent, title, action, width, height)
    local button = UI.Round(
        UI.New("TextButton", parent, {
            Name = title,
            Text = title,
            TextSize = 16,
            FontFace = UI.Font,
            TextColor3 = UI.Color.Text,
            Size = UDim2.fromOffset(width or 96, height or 30),
            BorderSizePixel = 0,
            BackgroundColor3 = UI.Color.Control,
            AutoButtonColor = false,
        }),
        8
    )
    local style = { Rest = UI.Color.Control, Hover = UI.Color.Hover, Pressed = UI.Color.Edge, Motion = nil }
    local hovered, pressed, styled, focused = false, false, false, false
    local function paint(transition)
        local color = if pressed then style.Pressed elseif hovered or focused then style.Hover else style.Rest
        if style.Motion and button.Parent then
            style.Motion:Play(
                scope,
                transition or (if pressed then "Press" else "Hover"),
                button,
                { BackgroundColor3 = color }
            )
        else
            button.BackgroundColor3 = color
        end
    end
    buttonStyles[button] = function(rest, hover, press, motion, transition)
        local first = not styled
        styled = true
        style.Rest, style.Hover, style.Pressed, style.Motion = rest, hover, press, motion
        if first then
            button.BackgroundColor3 = rest
            scope:Connect(button.SelectionGained, function()
                focused = true
                paint()
            end)
            scope:Connect(button.SelectionLost, function()
                focused = false
                paint()
            end)
            scope:Connect(button.InputBegan, function(input)
                if
                    input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch
                then
                    pressed = true
                    paint()
                end
            end)
            scope:Connect(button.InputEnded, function(input)
                if
                    pressed
                    and (
                        input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch
                    )
                then
                    pressed = false
                    paint()
                end
            end)
        else
            paint(transition)
        end
    end
    scope:Give(function()
        buttonStyles[button] = nil
    end)
    scope:Connect(button.Activated, function(...)
        if pressed then
            pressed = false
            paint()
        end
        action(...)
    end)
    scope:Connect(button.MouseEnter, function()
        hovered = true
        paint()
    end)
    scope:Connect(button.MouseLeave, function()
        hovered, pressed = false, false
        paint()
    end)
    return button
end

function UI.StyleButton(button, rest, hover, pressed, motion, transition)
    local paint = buttonStyles[button]
    if paint then
        paint(rest, hover, pressed, motion, transition)
    else
        button.BackgroundColor3 = rest
    end
end

-- Text fields share a focus treatment without replacing their input color.
function UI.BindFocus(scope, window, input, resting)
    local theme = window.Theme
    local ring = UI.New("UIStroke", input, { Name = "FocusRim", ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
    local function paint()
        local focused = input:IsFocused()
        local border = theme:Color("Border", UI.Color.Edge)
        ring.Color = if focused
            then theme:Color("Focus", theme.Colors.Accent)
            else border:Lerp(theme:Color("Text", UI.Color.Text), 0.12)
        ring.Thickness = if focused then 2 else 1
        ring.Transparency = if focused then 0 elseif window.Material.Borders then resting else 1
        Material.focus(input, window.Material, focused)
    end
    theme:BindColors(scope, { Focus = true, Accent = true, Border = true, Text = true, Shadow = true }, paint)
    scope:Connect(input.Focused, paint)
    scope:Connect(input.FocusLost, paint)
    paint()
end

-- Collect semantic targets once per open overlay. Leave swatches and custom fills untouched.
function UI.BindOverlay(scope, panel, window, primary)
    local targets = {}
    local C = UI.Color
    for _, item in ipairs(panel:GetDescendants()) do
        if item:IsA("TextBox") then
            UI.BindFocus(scope, window, item, 0.18)
        end
        if item:IsA("TextBox") or item:IsA("TextLabel") or item:IsA("TextButton") then
            table.insert(targets, {
                Item = item,
                Muted = item.TextColor3 == C.Muted,
                Entry = item:IsA("TextBox"),
                Button = item:IsA("TextButton") and item.BackgroundColor3 == C.Control,
                Highlight = item:IsA("TextButton") and item.BackgroundColor3 == C.Hover,
            })
        elseif item:IsA("Frame") and item.BackgroundColor3 == C.Control and item.BackgroundTransparency < 1 then
            table.insert(targets, { Item = item, Surface = true })
        end
    end
    local theme = window.Theme
    local function paint()
        for _, target in ipairs(targets) do
            local item = target.Item
            if target.Surface then
                item.BackgroundColor3 = theme:Color("Control", C.Control)
                continue
            end
            item.TextColor3 = if target.Muted then theme:Color("Muted", C.Muted) else theme:Color("Text", C.Text)
            if target.Entry then
                item.PlaceholderColor3 = theme:Color("Placeholder", C.Muted)
                item.BackgroundColor3 = theme:Color("Input", C.Control)
            elseif item == primary then
                local accent = theme.Colors.Accent
                item.TextColor3 = theme:Color("AccentForeground")
                UI.StyleButton(item, accent, theme:Color("AccentHover"), theme:Color("AccentPressed"), window.Motion)
            elseif target.Button then
                UI.StyleButton(
                    item,
                    theme:Color("Control", C.Control),
                    theme:Color("Hover", C.Hover),
                    theme:Color("Pressed", C.Edge),
                    window.Motion
                )
            elseif target.Highlight then
                item.BackgroundColor3 = theme:Color("Selected", C.Hover)
            end
        end
    end
    theme:BindColors(scope, nil, paint)
    paint()
end

function UI.TintIcon(icon, color, transparency)
    if not icon then
        return
    end
    local alpha = transparency or 0
    for _, item in ipairs(icon:GetDescendants()) do
        if item:IsA("ImageLabel") then
            item.ImageColor3, item.ImageTransparency = color, alpha
        elseif item:IsA("UIStroke") and item.Name == "SymbolOutline" then
            item.Color, item.Transparency = color, alpha
        elseif item:IsA("Frame") and item.BackgroundTransparency < 1 then
            item.BackgroundColor3, item.BackgroundTransparency = color, alpha
        end
    end
end

function UI.ButtonIcon(icons, button, identifier, color)
    if identifier == nil then
        return nil
    end
    local icon = icons:CreateInterface(button, identifier, color, 16)
    if not icon then
        return nil
    end
    local label
    if button.Text ~= "" then
        icon.Position = UDim2.new(0, 16, 0.5, 0)
        label = UI.Label(button, button.Text, 28, 0, 0, 0, button.TextSize, button.TextColor3)
        label.Name = "ButtonLabel"
        label.Size = UDim2.new(1, -34, 1, 0)
        label.TextTruncate = Enum.TextTruncate.AtEnd
        button.TextTransparency = 1
    end
    local function paint()
        local alpha = if button.Interactable then 0 else 0.42
        UI.TintIcon(icon, button.TextColor3, alpha)
        if label then
            label.Text, label.TextColor3 = button.Text, button.TextColor3
            label.FontFace, label.TextSize = button.FontFace, button.TextSize
            label.TextTransparency = alpha
        end
    end
    for _, property in ipairs({ "Text", "TextColor3", "FontFace", "TextSize", "Interactable" }) do
        button:GetPropertyChangedSignal(property):Connect(paint)
    end
    paint()
    return icon
end

function UI.Entry(parent, initial, x, y, w, h)
    return UI.Round(
        UI.New("TextBox", parent, {
            Text = initial,
            ClearTextOnFocus = false,
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h or 27),
            FontFace = UI.Font,
            TextSize = 13,
            TextColor3 = UI.Color.Text,
            BackgroundColor3 = UI.Color.Control,
            BorderSizePixel = 0,
        }),
        5
    )
end

function UI.Gradient(parent, colors, rotation, transparency)
    return UI.New("UIGradient", parent, {
        Color = colors,
        Rotation = rotation or 0,
        Transparency = transparency or NumberSequence.new(0),
    })
end

local activePointers = {}
local pointerEvents

local function release(gesture)
    activePointers[gesture] = nil
    if pointerEvents and next(activePointers) == nil then
        pointerEvents:Destroy()
        pointerEvents = nil
    end
end

local function dispatchPointer(input, ending)
    for gesture in pairs(activePointers) do
        local matches = not input
            or input == gesture.Held
            or (
                gesture.Held.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType
                    == (if ending then Enum.UserInputType.MouseButton1 else Enum.UserInputType.MouseMovement)
            )
        if matches then
            if ending then
                release(gesture)
                gesture.End(input)
            else
                gesture.Update(input)
            end
        end
    end
end

local function bindPointer(scope, target, begin)
    target.Active = true
    local current
    scope:Connect(target.InputBegan, function(input)
        if
            current
            or (
                input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch
            )
        then
            return
        end
        local update, finish = begin(input)
        if not update or scope.closed then
            return
        end
        current = {
            Held = input,
            Update = update,
            End = function(finalInput)
                current = nil
                if finish then
                    finish(finalInput)
                end
            end,
        }
        activePointers[current] = true
        if not pointerEvents then
            pointerEvents = Scope.new()
            pointerEvents:Connect(Input.InputChanged, function(changed)
                dispatchPointer(changed, false)
            end)
            pointerEvents:Connect(Input.InputEnded, function(ended)
                dispatchPointer(ended, true)
            end)
            pointerEvents:Connect(Input.WindowFocusReleased, function()
                dispatchPointer(nil, true)
            end)
        end
    end)
    scope:Give(function()
        if current then
            release(current)
            current = nil
        end
    end)
end

function UI.Drag(scope, target, update)
    local function report(input)
        local size, origin = target.AbsoluteSize, target.AbsolutePosition
        if size.X > 0 and size.Y > 0 then
            update(
                math.clamp((input.Position.X - origin.X) / size.X, 0, 1),
                math.clamp((input.Position.Y - origin.Y) / size.Y, 0, 1)
            )
        end
    end
    bindPointer(scope, target, function(input)
        report(input)
        return report,
            function(finalInput)
                if finalInput then
                    report(finalInput)
                end
            end
    end)
end

function UI.PointerGesture(scope, target, begin)
    bindPointer(scope, target, function(input)
        local origin = Vector2.new(input.Position.X, input.Position.Y)
        local update, finish = begin(origin)
        if not update then
            return nil
        end
        return function(changed)
            update(Vector2.new(changed.Position.X, changed.Position.Y) - origin)
        end,
            finish
    end)
end

function UI.Popup(host, anchor, width, height, close, material, role, motion, owner)
    local scope = Scope.new()
    local cover = UI.New("TextButton", host, {
        Name = "PopupShield",
        Size = UDim2.fromScale(1, 1),
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
    })
    local panel = UI.Frame(cover, 0, 0, width, height, UI.Color.Surface, 15)
    Material.apply(panel, role or "Popup", material or Material.Default)
    local transition = if role == "Dialog" then "Dialog" else "Dropdown"
    panel.Active = true
    local scale = UI.New("UIScale", panel, {})
    local destination
    local function position()
        local bounds = cover.AbsoluteSize
        if bounds.X <= 16 or bounds.Y <= 16 then
            return
        end
        local factor = math.min(1, (bounds.X - 16) / width, (bounds.Y - 16) / height)
        scale.Scale = factor
        local anchorOffset = anchor.AbsolutePosition - cover.AbsolutePosition
        local scaledWidth, scaledHeight = width * factor, height * factor
        local x = anchorOffset.X + anchor.AbsoluteSize.X - scaledWidth
        local below = anchorOffset.Y + anchor.AbsoluteSize.Y + 7
        local above = anchorOffset.Y - scaledHeight - 7
        local y = below
        if below + scaledHeight > bounds.Y - 8 then
            local left = anchorOffset.X - scaledWidth - 8
            local right = anchorOffset.X + anchor.AbsoluteSize.X + 8
            if above < 8 and (left >= 8 or right + scaledWidth <= bounds.X - 8) then
                x = if left >= 8 then left else right
                y = anchorOffset.Y + (anchor.AbsoluteSize.Y - scaledHeight) / 2
            elseif above >= 8 or anchorOffset.Y > bounds.Y - below then
                y = above
            end
        end
        local function place(value, size, limit, axis)
            local low, high = 8, math.max(8, limit - size - 8)
            if owner then
                local origin = owner.AbsolutePosition[axis] - cover.AbsolutePosition[axis]
                local start = math.max(low, origin + 14)
                local finish = math.min(high, origin + owner.AbsoluteSize[axis] - size - 14)
                if start <= finish then
                    low, high = start, finish
                end
            end
            return math.clamp(value, low, high)
        end
        local nextPosition =
            UDim2.fromOffset(place(x, scaledWidth, bounds.X, "X"), place(y, scaledHeight, bounds.Y, "Y"))
        if destination ~= nextPosition then
            if motion then
                motion:Cancel(panel)
            end
            destination = nextPosition
            panel.Position = nextPosition
        end
    end
    position()
    if motion then
        motion:Enter(scope, transition, panel, UDim2.fromOffset(0, 4))
    end
    local function dismiss(animated)
        if animated and motion and motion:Enabled(transition) and cover.Parent then
            cover.Interactable = false
            motion:Play(scope, transition, scale, { Scale = scale.Scale * 0.96 }, function()
                scope:Destroy()
            end)
        else
            scope:Destroy()
        end
    end
    scope:Connect(cover:GetPropertyChangedSignal("AbsoluteSize"), position)
    scope:Connect(anchor:GetPropertyChangedSignal("AbsolutePosition"), position)
    scope:Connect(anchor:GetPropertyChangedSignal("AbsoluteSize"), position)
    if owner then
        scope:Connect(owner:GetPropertyChangedSignal("AbsolutePosition"), position)
        scope:Connect(owner:GetPropertyChangedSignal("AbsoluteSize"), position)
    end
    scope:Connect(cover.Activated, function(input)
        local point = input.Position
        local origin, bounds = panel.AbsolutePosition, panel.AbsoluteSize
        if
            point.X < origin.X
            or point.Y < origin.Y
            or point.X >= origin.X + bounds.X
            or point.Y >= origin.Y + bounds.Y
        then
            close()
        end
    end)
    scope:Connect(Input.InputBegan, function(input)
        if input.KeyCode == Enum.KeyCode.Escape and not Input:GetFocusedTextBox() then
            close()
        end
    end)
    scope:Give(function()
        cover:Destroy()
    end)
    return panel, scope, dismiss
end

return UI
