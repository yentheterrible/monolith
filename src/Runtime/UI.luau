local Scope = require(script.Parent.Scope)
local Material = require(script.Parent.Material)
local Input = game:GetService("UserInputService")
local UI = {}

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
    scope:Connect(button.Activated, action)
    scope:Connect(button.MouseEnter, function()
        button.BackgroundColor3 = UI.Color.Hover
    end)
    scope:Connect(button.MouseLeave, function()
        button.BackgroundColor3 = UI.Color.Control
    end)
    return button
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

function UI.Drag(scope, target, update)
    target.Active = true
    local held
    local function report(input)
        local size, origin = target.AbsoluteSize, target.AbsolutePosition
        if size.X > 0 and size.Y > 0 then
            update(
                math.clamp((input.Position.X - origin.X) / size.X, 0, 1),
                math.clamp((input.Position.Y - origin.Y) / size.Y, 0, 1)
            )
        end
    end
    scope:Connect(target.InputBegan, function(input)
        if
            not held
            and (
                input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch
            )
        then
            held = input
            report(input)
        end
    end)
    scope:Connect(Input.InputChanged, function(input)
        if
            held
            and (
                input == held
                or (
                    held.UserInputType == Enum.UserInputType.MouseButton1
                    and input.UserInputType == Enum.UserInputType.MouseMovement
                )
            )
        then
            report(input)
        end
    end)
    scope:Connect(Input.InputEnded, function(input)
        if
            held
            and (
                input == held
                or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == held.UserInputType)
            )
        then
            report(input)
            held = nil
        end
    end)
    scope:Connect(Input.WindowFocusReleased, function()
        held = nil
    end)
end

function UI.PointerGesture(scope, target, begin)
    target.Active = true
    local held, origin, update, finish
    scope:Connect(target.InputBegan, function(input)
        if
            held
            or (
                input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch
            )
        then
            return
        end
        local position = Vector2.new(input.Position.X, input.Position.Y)
        update, finish = begin(position)
        if update then
            held = input
            origin = position
        end
    end)
    scope:Connect(Input.InputChanged, function(input)
        if
            held
            and (
                input == held
                or (
                    held.UserInputType == Enum.UserInputType.MouseButton1
                    and input.UserInputType == Enum.UserInputType.MouseMovement
                )
            )
        then
            update(Vector2.new(input.Position.X, input.Position.Y) - origin)
        end
    end)
    local function stop()
        if not held then
            return
        end
        held = nil
        if finish then
            finish()
        end
        update, finish = nil, nil
    end
    scope:Connect(Input.InputEnded, function(input)
        if
            held
            and (
                input == held
                or (
                    held.UserInputType == Enum.UserInputType.MouseButton1
                    and input.UserInputType == Enum.UserInputType.MouseButton1
                )
            )
        then
            stop()
        end
    end)
    scope:Connect(Input.WindowFocusReleased, stop)
end

function UI.Popup(host, anchor, width, height, close, material)
    local scope = Scope.new()
    local cover = UI.New("TextButton", host, {
        Name = "PopupShield",
        Size = UDim2.fromScale(1, 1),
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
    })
    local panel = UI.Frame(cover, 0, 0, width, height, UI.Color.Surface, 15)
    Material.apply(panel, "Popup", material or Material.Default)
    panel.Active = true
    local scale = UI.New("UIScale", panel, {})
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
        panel.Position = UDim2.fromOffset(
            math.clamp(x, 8, bounds.X - scaledWidth - 8),
            math.clamp(y, 8, bounds.Y - scaledHeight - 8)
        )
    end
    position()
    scope:Connect(cover:GetPropertyChangedSignal("AbsoluteSize"), position)
    scope:Connect(anchor:GetPropertyChangedSignal("AbsolutePosition"), position)
    scope:Connect(anchor:GetPropertyChangedSignal("AbsoluteSize"), position)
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
    return panel, scope
end

return UI
