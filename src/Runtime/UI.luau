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
local fontFamily = "rbxasset://fonts/families/BuilderSans.json"
UI.Font = Font.new(fontFamily)
UI.Medium = Font.new(fontFamily, Enum.FontWeight.Medium)
UI.Bold = Font.new(fontFamily, Enum.FontWeight.Bold)
UI.Numerals = Font.new("rbxasset://fonts/families/BuilderMono.json", Enum.FontWeight.Medium)

-- These neutral multipliers keep the authored color and animated state
-- on the instance. No listener or new gradient is needed during a repaint.
local white = Color3.new(1, 1, 1)
local raised = ColorSequence.new(white, Color3.fromRGB(230, 233, 238))
local recessed = ColorSequence.new(Color3.fromRGB(238, 240, 244), white)
function UI.Finish(target, window, inset)
    if window.Material.Lighting and not target:FindFirstChildOfClass("UIGradient") then
        UI.New("UIGradient", target, { Name = "FaceLight", Rotation = 96, Color = if inset then recessed else raised })
    end
end

function UI.SliderThumb(parent, window)
    local knob = UI.Frame(parent, 0, 2, 13, 13, UI.Color.Text, 7)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.Finish(knob, window)
    return knob
end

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

UI.Metrics = table.freeze({ Control = 32, Touch = 44, Radius = 6, PopupInset = 8, PopupGap = 7 })

function UI.ControlHeight(window, height)
    return if window.Geometry.Tablet or window.Geometry.TouchMode == "Portrait"
        then UI.Metrics.Touch
        else height or UI.Metrics.Control
end

-- Small symbols keep their proportions within a larger press target.
function UI.ButtonFace(button, window)
    if not window.Geometry.Tablet and window.Geometry.TouchMode ~= "Portrait" then
        return button
    end
    local w, h = button.Size.X.Offset, button.Size.Y.Offset
    local face = UI.Frame(button, 0, 0, w, h, button.BackgroundColor3)
    face.AnchorPoint = Vector2.new(0.5, 0.5)
    face.Position = UDim2.fromScale(0.5, 0.5)
    button.Size = UDim2.fromOffset(math.max(w, UI.Metrics.Touch), UI.Metrics.Touch)
    button.BackgroundTransparency = 1
    return face
end

-- Tabs and recycled rows paint their own state. Installing the generic
-- hover handler as well would let it overwrite the themed selection color.
function UI.ButtonBase(parent, title, width, height)
    return UI.Round(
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
        UI.Metrics.Radius
    )
end

function UI.Button(scope, parent, title, action, width, height)
    local button = UI.ButtonBase(parent, title, width, height)
    local face = button
    local style = { Rest = UI.Color.Control, Hover = UI.Color.Hover, Pressed = UI.Color.Edge, Motion = nil }
    local hovered, pressed, styled, focused = false, false, false, false
    local function paint(transition)
        local color = if pressed then style.Pressed elseif hovered or focused then style.Hover else style.Rest
        -- Physical keyboard and controller focus must stay distinguishable
        -- from a pointer hovering over the same button.
        if focused and not pressed and button.Interactable then
            color = color:Lerp(button.TextColor3, 0.12)
        end
        if style.Motion and button.Parent then
            style.Motion:Play(
                scope,
                transition or (if pressed then "Press" else "Hover"),
                face,
                { BackgroundColor3 = color }
            )
        else
            face.BackgroundColor3 = color
        end
    end
    buttonStyles[button] = function(rest, hover, press, motion, transition, target)
        face = target or button
        local first = not styled
        styled = true
        style.Rest, style.Hover, style.Pressed, style.Motion = rest, hover, press, motion
        if first then
            face.BackgroundColor3 = rest
            scope:Connect(button.SelectionGained, function()
                focused = true
                paint()
            end)
            scope:Connect(button.SelectionLost, function()
                focused = false
                paint()
            end)
            UI.BindPress(scope, button, function(down)
                if pressed ~= down then
                    pressed = down
                    paint()
                end
            end)
            scope:Connect(button:GetPropertyChangedSignal("Interactable"), function()
                if not button.Interactable then
                    pressed, hovered, focused = false, false, false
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
        hovered = button.Interactable
        paint()
    end)
    scope:Connect(button.MouseLeave, function()
        hovered, pressed = false, false
        paint()
    end)
    return button
end

function UI.StyleButton(button, rest, hover, pressed, motion, transition, target)
    local paint = buttonStyles[button]
    if paint then
        paint(rest, hover, pressed, motion, transition, target)
    else
        button.BackgroundColor3 = rest
    end
end

-- Text fields share a focus treatment without replacing their input color.
function UI.BindFocus(scope, window, input, resting, litResting)
    local theme = window.Theme
    UI.Finish(input, window, true)
    local ring = UI.New("UIStroke", input, { Name = "FocusRim", ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
    local function paint()
        local focused = input:IsFocused()
        local border = theme:Color("Border", UI.Color.Edge)
        ring.Color = if focused
            then theme:Color("Focus", theme.Colors.Accent)
            else border:Lerp(theme:Color("Text", UI.Color.Text), 0.06)
        ring.Thickness = if focused then 2 else 1
        -- Flat surfaces and high contrast rely on the full outline for separation.
        local edge = if litResting
                and window.Material.Lighting
                and window.ThemePreset ~= "HighContrastDark"
            then litResting
            else resting
        ring.Transparency = if focused then 0 elseif window.Material.Borders then edge else 1
        Material.focus(input, window.Material, focused)
    end
    theme:BindColors(scope, { Focus = true, Accent = true, Border = true, Text = true, Shadow = true }, paint)
    scope:Connect(input.Focused, paint)
    scope:Connect(input.FocusLost, paint)
    paint()
end

-- Collect semantic targets once per open overlay. Leave swatches and custom fills untouched.
function UI.BindOverlay(scope, panel, window, primary, entryTransparency)
    local targets = {}
    local C = UI.Color
    for _, item in ipairs(panel:GetDescendants()) do
        if item:IsA("TextBox") then
            UI.BindFocus(scope, window, item, 0.18, entryTransparency)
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
                UI.Finish(item, window)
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

-- A native touch scrollbar fades out after a gesture. Keep the page position
-- visible in the existing right gutter without obscuring or intercepting rows.
function UI.BindScrollIndicator(scope, page, window)
    local track, thumb
    local function tint(colors)
        local color = colors.Muted or UI.Color.Muted
        page.ScrollBarImageColor3 = color
        if track then
            track.BackgroundColor3 = color
            thumb.BackgroundColor3 = color
        end
    end
    local function update()
        local touch = window.Geometry.TouchMode ~= nil
        local thickness = if touch then 0 else 3
        if page.ScrollBarThickness ~= thickness then
            page.ScrollBarThickness = thickness
        end
        local height, canvas = page.AbsoluteWindowSize.Y, page.AbsoluteCanvasSize.Y
        if not touch or not page.Visible or height < 24 or canvas <= height + 1 then
            if track then
                track.Visible = false
            end
            return
        end
        if not track then
            track = UI.Frame(window.Root, 0, 0, 2, 0, UI.Color.Muted, 1)
            track.Name = "PageScrollIndicator"
            track.BackgroundTransparency = 1
            thumb = UI.Frame(track, 0, 0, 2, 0, UI.Color.Muted, 1)
            thumb.Name = "ScrollThumb"
            thumb.BackgroundTransparency = 0.48
            tint(window.Theme.Colors)
        end
        local length = math.clamp(height / canvas, math.min(0.75, 30 / height), 0.75)
        local progress = math.clamp(page.CanvasPosition.Y / (canvas - height), 0, 1)
        track.Visible = true
        track.Position = page.Position + UDim2.new(page.Size.X.Scale, page.Size.X.Offset - 4, 0, 0)
        track.Size = UDim2.new(0, 2, page.Size.Y.Scale, page.Size.Y.Offset)
        thumb.Size = UDim2.fromScale(1, length)
        thumb.Position = UDim2.fromScale(0, progress * (1 - length))
    end
    -- Keep the idle indicator quiet. Emphasize the thumb only during a scroll.
    local idle
    scope:Connect(page:GetPropertyChangedSignal("CanvasPosition"), function()
        if not thumb or not track.Visible then
            return
        end
        if idle then
            task.cancel(idle)
        end
        thumb.BackgroundTransparency = 0.18
        idle = task.delay(0.42, function()
            idle = nil
            thumb.BackgroundTransparency = 0.48
        end)
    end)
    scope:Give(function()
        if idle then
            task.cancel(idle)
        end
        if track then
            track:Destroy()
        end
    end)
    for _, property in ipairs({
        "CanvasPosition",
        "AbsoluteCanvasSize",
        "AbsoluteWindowSize",
        "Visible",
        "Position",
        "Size",
    }) do
        scope:Connect(page:GetPropertyChangedSignal(property), update)
    end
    window.Theme:BindColors(scope, { Muted = true }, tint)
    tint(window.Theme.Colors)
    update()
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
            if ending or (input and input.UserInputState == Enum.UserInputState.Cancel) then
                release(gesture)
                gesture.End(if input and input.UserInputState ~= Enum.UserInputState.Cancel then input else nil)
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

-- Capture the initiating pointer until it ends, even outside the hit
-- target. Other fingers must not release a held button.
function UI.BindPress(scope, button, change)
    bindPointer(scope, button, function()
        if not button.Interactable then
            return nil
        end
        change(true)
        return function() end, function()
            change(false)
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
        local last = origin
        local function move(changed)
            local point = Vector2.new(changed.Position.X, changed.Position.Y)
            if point ~= last then
                last = point
                update(point - origin)
            end
        end
        return move,
            function(finalInput)
                if finalInput then
                    move(finalInput)
                end
                if finish and not scope.closed then
                    finish(finalInput)
                end
            end
    end)
end

-- Overlay coordinates exclude the top inset, keyboard coordinates do not.
-- Visit clipped text and interactive regions only when an overlay is placed.
-- Bound work for deep or custom windows, even if every page is populated.
function UI.VisitContent(window, bounds, protect)
    local root, origin = window.Root, window.Overlay.AbsolutePosition
    local remaining = 512
    local function scan(parent, low, high)
        for _, node in parent:GetChildren() do
            if remaining <= 0 then
                return
            end
            remaining -= 1
            if not node:IsA("GuiObject") or not node.Visible then
                continue
            end
            local pos = node.AbsolutePosition - origin
            local extent = pos + node.AbsoluteSize
            local start = Vector2.new(math.max(low.X, pos.X), math.max(low.Y, pos.Y))
            local finish = Vector2.new(math.min(high.X, extent.X), math.min(high.Y, extent.Y))
            if finish.X > start.X and finish.Y > start.Y then
                local input = node:IsA("TextBox") or (node:IsA("GuiButton") and node.Interactable)
                local label = node:IsA("TextLabel") and node.Text ~= "" and node.TextTransparency < 1
                if
                    node.Name == "ChartDrawing"
                    or node.Name == "ProgressTrack"
                    or node.Name == "WindowControls"
                    or (node:IsA("GuiButton") and (node.Name == "Back" or node.Name == "Forward"))
                then
                    protect(start.X, start.Y, finish.X - start.X, finish.Y - start.Y, 500)
                elseif input or label then
                    if label and node.TextBounds.X > 0 then
                        local pad = math.max(0, node.AbsoluteSize.X - node.TextBounds.X)
                        local offset = if node.TextXAlignment == Enum.TextXAlignment.Left
                            then 0
                            elseif node.TextXAlignment == Enum.TextXAlignment.Center then pad / 2
                            else pad
                        start = Vector2.new(math.max(start.X, pos.X + offset), start.Y)
                        finish = Vector2.new(math.min(finish.X, pos.X + offset + node.TextBounds.X), finish.Y)
                    end
                    local weight = if input then 75 elseif node.TextSize >= 17 then 45 else 14
                    protect(start.X, start.Y, finish.X - start.X, finish.Y - start.Y, weight)
                end
            elseif node.ClipsDescendants then
                continue
            end
            scan(node, if node.ClipsDescendants then start else low, if node.ClipsDescendants then finish else high)
        end
    end
    scan(root, Vector2.zero, bounds)
end

function UI.PopupBounds(host)
    local bounds = host.AbsoluteSize
    if Input.OnScreenKeyboardVisible and Input.OnScreenKeyboardSize.Y > 0 then
        local inset = game:GetService("GuiService"):GetGuiInset()
        local bottom = Input.OnScreenKeyboardPosition.Y - host.AbsolutePosition.Y - inset.Y
        if bottom > 2 * UI.Metrics.PopupInset then
            return Vector2.new(bounds.X, math.min(bounds.Y, bottom))
        end
    end
    return bounds
end

function UI.Popup(host, anchor, width, height, close, material, role, motion, owner, avoid, row)
    local scope = Scope.new()
    local cover = UI.New("TextButton", host, {
        Name = "PopupShield",
        ZIndex = 12,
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
    local destination, dismissing
    local inset, gap = UI.Metrics.PopupInset, UI.Metrics.PopupGap
    local function position()
        local bounds = UI.PopupBounds(cover)
        if role == "Dialog" and width > height then
            -- Use the larger landscape inset only when the targets fit at full scale.
            inset = if bounds.Y >= height + 24 and bounds.X >= width + 24 then 12 else UI.Metrics.PopupInset
        end
        if dismissing or bounds.X <= 2 * inset or bounds.Y <= 2 * inset then
            return
        end
        local factor = math.min(1, (bounds.X - 2 * inset) / width, (bounds.Y - 2 * inset) / height)
        scale.Scale = factor
        local anchorOffset = anchor.AbsolutePosition - cover.AbsolutePosition
        local scaledWidth, scaledHeight = width * factor, height * factor
        local x = anchorOffset.X + anchor.AbsoluteSize.X - scaledWidth
        -- Include wrapped descriptions and stacked controls in the exclusion area.
        local rowTop = if row then row.AbsolutePosition.Y - cover.AbsolutePosition.Y else anchorOffset.Y
        local rowBottom = rowTop + (if row then row.AbsoluteSize.Y else anchor.AbsoluteSize.Y)
        local fieldEnd = anchorOffset.Y + anchor.AbsoluteSize.Y
        local below = math.max(rowBottom, fieldEnd) + gap
        -- On stacked rows the padding below the field is usable space.
        -- Prefer a clear lower window edge when the menu fits inside it.
        local bottomLimit = bounds.Y - inset
        if role == "Dropdown" and owner then
            local windowBottom = owner.AbsolutePosition.Y - cover.AbsolutePosition.Y + owner.AbsoluteSize.Y
            bottomLimit = math.min(bottomLimit, windowBottom - 12)
        end
        if
            row
            and anchorOffset.Y > (rowTop + rowBottom) / 2
            and below + scaledHeight > bottomLimit
            and fieldEnd + gap + scaledHeight <= bounds.Y - inset
        then
            below = fieldEnd + gap
        end
        local above = math.min(rowTop, anchorOffset.Y) - scaledHeight - gap
        local y = below
        if below + scaledHeight > bounds.Y - inset then
            local rowX = if row then row.AbsolutePosition.X - cover.AbsolutePosition.X else anchorOffset.X
            local left = rowX - scaledWidth - gap
            local right = rowX + (if row then row.AbsoluteSize.X else anchor.AbsoluteSize.X) + gap
            if above < inset and left < inset and right + scaledWidth > bounds.X - inset then
                -- A full-height menu on a small screen may only fit beside the field.
                left = anchorOffset.X - scaledWidth - gap
                right = anchorOffset.X + anchor.AbsoluteSize.X + gap
            end
            if above < inset and (left >= inset or right + scaledWidth <= bounds.X - inset) then
                x = if left >= inset then left else right
                -- Align the nearest ends when opening beside a touch field.
                y = if avoid and anchorOffset.Y > bounds.Y - below
                    then below - scaledHeight
                    elseif avoid then anchorOffset.Y - gap
                    else anchorOffset.Y + (anchor.AbsoluteSize.Y - scaledHeight) / 2
            elseif above >= inset or anchorOffset.Y > bounds.Y - below then
                y = above
            end
        end
        local function place(value, size, limit, axis)
            local low, high = inset, math.max(inset, limit - size - inset)
            if owner and role ~= "Dropdown" then
                local origin = owner.AbsolutePosition[axis] - cover.AbsolutePosition[axis]
                local start = math.max(low, origin + 14)
                local finish = math.min(high, origin + owner.AbsoluteSize[axis] - size - 14)
                if start <= finish then
                    low, high = start, finish
                end
            end
            return math.clamp(value, low, high)
        end
        if role == "Dialog" then
            -- Opening from a command can leave the anchor outside the scrolled page.
            local offscreen = anchorOffset.Y >= bounds.Y
                or fieldEnd <= 0
                or anchorOffset.X >= bounds.X
                or anchorOffset.X + anchor.AbsoluteSize.X <= 0
            if owner then
                local origin = owner.AbsolutePosition - cover.AbsolutePosition
                offscreen = offscreen
                    or anchorOffset.Y >= origin.Y + owner.AbsoluteSize.Y
                    or fieldEnd <= origin.Y
                    or anchorOffset.X >= origin.X + owner.AbsoluteSize.X
                    or anchorOffset.X + anchor.AbsoluteSize.X <= origin.X
            end
            local blocked = above < inset
                and below + scaledHeight > bounds.Y - inset
                and anchorOffset.X < scaledWidth + gap + inset
                and anchorOffset.X + anchor.AbsoluteSize.X + scaledWidth + gap + inset > bounds.X
            if offscreen or blocked then
                x = (bounds.X - scaledWidth) / 2
                y = (bounds.Y - scaledHeight) / 2
            end
        end
        x = place(x, scaledWidth, bounds.X, "X")
        y = place(y, scaledHeight, bounds.Y, "Y")
        -- Keep the whole controls hit area clear, including the popup entry tween.
        if avoid and avoid.Parent and avoid.Visible and avoid.AbsoluteSize.X > 0 then
            local start = avoid.AbsolutePosition - cover.AbsolutePosition
            local edge = start + avoid.AbsoluteSize
            local left, right = start.X - gap - scaledWidth, edge.X + gap
            local top, bottom = start.Y - gap - scaledHeight, edge.Y + gap
            if x > left and x < right and y > top and y < bottom then
                if left >= inset and (right + scaledWidth > bounds.X - inset or x - left <= right - x) then
                    x = left
                elseif right + scaledWidth <= bounds.X - inset then
                    x = right
                elseif bottom + scaledHeight <= bounds.Y - inset then
                    y = bottom
                elseif top >= inset then
                    y = top
                end
            end
        end
        local nextPosition = UDim2.fromOffset(x, y)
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
        dismissing = true
        if animated and motion and motion:Enabled(transition) and cover.Parent then
            cover.Interactable = false
            motion:Play(scope, transition, scale, { Scale = scale.Scale * 0.96 }, function()
                scope:Destroy()
            end)
        else
            scope:Destroy()
        end
    end
    for _, property in ipairs({ "OnScreenKeyboardVisible", "OnScreenKeyboardPosition", "OnScreenKeyboardSize" }) do
        scope:Connect(Input:GetPropertyChangedSignal(property), position)
    end
    scope:Connect(cover:GetPropertyChangedSignal("AbsoluteSize"), position)
    scope:Connect(anchor:GetPropertyChangedSignal("AbsolutePosition"), position)
    scope:Connect(anchor:GetPropertyChangedSignal("AbsoluteSize"), position)
    if row then
        scope:Connect(row:GetPropertyChangedSignal("AbsolutePosition"), position)
        scope:Connect(row:GetPropertyChangedSignal("AbsoluteSize"), position)
    end
    if owner then
        scope:Connect(owner:GetPropertyChangedSignal("AbsolutePosition"), position)
        scope:Connect(owner:GetPropertyChangedSignal("AbsoluteSize"), position)
    end
    if avoid then
        scope:Connect(avoid:GetPropertyChangedSignal("AbsolutePosition"), position)
        scope:Connect(avoid:GetPropertyChangedSignal("AbsoluteSize"), position)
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
        if
            not dismissing
            and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB)
            and not Input:GetFocusedTextBox()
        then
            close()
        end
    end)
    scope:Give(function()
        cover:Destroy()
    end)
    return panel, scope, dismiss
end

return UI
