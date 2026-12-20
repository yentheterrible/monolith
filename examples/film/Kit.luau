-- Shared drawing and lifecycle helpers. Each story owns its composition and data.
local storage = game:GetService("ReplicatedStorage")
local M = require(storage.Monolith)
local raster = require(storage.FilmIcons.Raster)
local Branding = require(storage.Monolith.Runtime.Branding)
local K = {}
local C = Color3.fromHex
local offset = UDim2.fromOffset
local faces = {}
function K.font(weight, family)
    local key = (family or "BuilderSans") .. (weight or "Regular")
    if not faces[key] then
        faces[key] = Font.new(
            "rbxasset://fonts/families/" .. (family or "BuilderSans") .. ".json",
            Enum.FontWeight[weight or "Regular"] :: Enum.FontWeight
        )
    end
    return faces[key]
end
function K.make(class, parent, name, x, y, w, h, color, r)
    local obj = Instance.new(class)
    obj.Name = name
    obj.Position = offset(x, y)
    obj.Size = offset(w, h)
    obj.BorderSizePixel = 0
    obj.BackgroundTransparency = if color then 0 else 1
    if color then
        obj.BackgroundColor3 = C(color)
    end
    if r then
        Instance.new("UICorner", obj).CornerRadius = UDim.new(0, r)
    end
    obj.Parent = parent
    return obj
end
function K.box(parent, x, y, w, h, color, r, name)
    return K.make("Frame", parent, name or "Surface", x, y, w, h, color, r)
end
function K.stroke(obj, color, t)
    local border = Instance.new("UIStroke")
    border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    border.Color = C(color)
    border.Thickness = t or 1
    border.Parent = obj
    return border
end
-- Color only the host. Text, marks and child controls keep their own pigment.
function K.light(host, top, base, bottom, angle)
    local light = host:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
    if not light.Parent then
        light.Name = "PanelLight"
    end
    light.Rotation = angle or 112
    light.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C(top)),
        ColorSequenceKeypoint.new(0.54, C(base)),
        ColorSequenceKeypoint.new(1, C(bottom)),
    })
    host.BackgroundColor3 = Color3.new(1, 1, 1)
    light.Parent = host
end
function K.text(parent, value, x, y, w, h, size, color, weight, align, family)
    local l = K.make("TextLabel", parent, "Caption", x, y, w, h)
    l.Text = value
    l.TextColor3 = C(color)
    l.FontFace = K.font(weight, family)
    l.TextSize = size
    l.TextXAlignment = Enum.TextXAlignment[align or "Left"]
    return l
end
function K.button(parent, name, x, y, w, h, color, r, fn, accent)
    local b = K.make("TextButton", parent, name, x, y, w, h, color, r)
    b.Text = ""
    b.AutoButtonColor = false
    -- Use native local events so recycled rows do not retain global input listeners.
    local edge = K.stroke(b, accent or "8A99AF")
    edge.Enabled = false
    local focus, hover, down = false, false, false
    local function paint()
        edge.Enabled = b.Interactable and (focus or hover or down)
        if accent and edge.Enabled then
            local tint = C(accent)
            edge.Color = if b.BackgroundTransparency < 0.5 and b.BackgroundColor3 == tint
                then tint:Lerp(Color3.new(1, 1, 1), 0.68)
                else tint
        end
        edge.Transparency = if focus or down then 0 else 0.32
        edge.Thickness = if focus or down then 2 else 1
    end
    b:GetPropertyChangedSignal("Interactable"):Connect(paint)
    b.MouseEnter:Connect(function()
        hover = true
        paint()
    end)
    b.MouseLeave:Connect(function()
        hover = false
        down = false
        paint()
    end)
    b.SelectionGained:Connect(function()
        focus = true
        paint()
    end)
    b.SelectionLost:Connect(function()
        focus = false
        down = false
        paint()
    end)
    b.MouseButton1Down:Connect(function()
        down = true
        paint()
    end)
    b.MouseButton1Up:Connect(function()
        down = false
        paint()
    end)
    b.Activated:Connect(fn)
    return b
end
function K.buttons(accent)
    return function(parent, name, x, y, w, h, color, r, fn)
        return K.button(parent, name, x, y, w, h, color, r, fn, accent)
    end
end
function K.search(parent, x, y, w, h, hint, bg, ink, muted)
    local t = K.make("TextBox", parent, "Search", x, y, w, h, bg, 7)
    t.ClearTextOnFocus = false
    t.Text = ""
    t.PlaceholderText = hint
    t.TextColor3 = C(ink)
    t.TextSize = 14
    t.PlaceholderColor3 = C(muted)
    local line = K.stroke(t, muted)
    line.Transparency = 0.62
    t.Focused:Connect(function()
        line.Transparency = 0
        line.Thickness = 2
    end)
    t.FocusLost:Connect(function()
        line.Transparency = 0.62
        line.Thickness = 1
    end)
    t.FontFace = K.font("Medium")
    t.TextXAlignment = Enum.TextXAlignment.Left
    local pad = Instance.new("UIPadding")
    pad.Parent = t
    pad.PaddingLeft = UDim.new(0, 32)
    pad.PaddingRight = UDim.new(0, 9)
    return t
end
function K.icon(window, p, id, x, y, size, col)
    local slot = K.box(p, x, y, size, size, nil, nil, id)
    assert(
        raster(slot, "lucide:" .. id, C(col), size) or window.Icons:CreateInterface(slot, "lucide:" .. id, C(col), size),
        id
    )
    return slot
end
function K.window(props, name, w, h, preset, base, accent, group, control, config)
    local options = props.controls
    local back = K.box(props.target, 0, 0, 0, 0, options.Matte or "202125", nil, "Matte")
    back.Size = UDim2.fromScale(1, 1)
    local settings = {
        Title = name,
        Size = Vector2.new(w, h),
        MaxContentWidth = w,
        Resizable = false,
        Responsive = false,
        Navigation = { Mode = "None", History = false },
        WindowControls = { Style = "TrafficLights" },
        CommandPalette = name == "Universal",
        ThemePreset = preset,
        Theme = {
            Window = C(base),
            Sidebar = if name == "Spectre" then C("0D0E11") else nil,
            Group = C(group),
            Control = C(control),
            Accent = C(accent),
            Input = C(control),
        },
        Appearance = {
            Density = "Compact",
            Geometry = { Gap = 3, Padding = 7, Radius = 10 },
            Typography = { Size = 15, HeadingSize = 22 },
        },
        Material = { Opaque = true, Lighting = true, Borders = true, Shadows = not K.plate(props) },
        Motion = { WindowOpen = false },
    }
    for key, value in config or {} do
        if key == "Theme" then
            for role, color in value do
                settings.Theme[role] = color
            end
        else
            settings[key] = value
        end
    end
    local window = M.CreateWindow(props.target, settings)
    window.Scope:Give(function()
        back:Destroy()
    end)
    local surface = K.box(window.Root, 0, 0, w, h, nil, nil, "Workspace")
    surface.ZIndex = 3
    if settings.Navigation.Mode == "Sidebar" then
        window.Brand.Stone.Visible = false
        K.mark(window.Brand.Parent, name, 4, 4, 30)
        -- Reserve the traffic-light hit area and reclaim the unused header gutter.
        for _, item in
            {
                window.Brand.Parent,
                window.Brand.Title,
                window.Brand.Subtitle,
                window.Rail:FindFirstChild("SidebarSearch"),
            }
        do
            item.Position -= offset(0, 14)
        end
        window.Nav.Position -= offset(0, 14)
        window.Nav.Size += offset(0, 14)
    end
    if options.Replay then
        local input = game:GetService("UserInputService")
        local cursor = K.box(window.Surface, 0, 0, 14, 14, "FFFFFF", 7, "Pointer")
        cursor.Visible = false
        cursor.AnchorPoint = Vector2.new(0.5, 0.5)
        cursor.ZIndex = 100
        cursor.BackgroundTransparency = 0.22
        local rim = K.stroke(cursor, "101524", 1.5)
        window.Scope:Connect(input.InputChanged, function(event)
            if event.UserInputType == Enum.UserInputType.MouseMovement then
                cursor.Visible = true
                cursor.Position = offset(event.Position.X, event.Position.Y)
            end
        end)
        local function press(event, down)
            if event.UserInputType == Enum.UserInputType.MouseButton1 then
                rim.Color = C(if down then accent else "101524")
                cursor.Size = if down then offset(10, 10) else offset(14, 14)
            end
        end
        window.Scope:Connect(input.InputBegan, function(e)
            press(e, true)
        end)
        window.Scope:Connect(input.InputEnded, function(e)
            press(e, false)
        end)
    end
    return window, surface
end
-- Matte passes leave room for a compositor to add its own drop shadow.
function K.plate(props)
    return props.controls.Matte == "000000" or props.controls.Matte == "FFFFFF"
end
function K.isolate(props, win, component)
    if props.controls.Isolate then
        component.Parent = props.target.Matte
        component.AnchorPoint = Vector2.new(0.5, 0.5)
        component.Position = UDim2.fromScale(0.5, 0.5)
        win.Surface.Visible = false
    end
end
function K.page(win, p, tab, x, y, w, h)
    local frame = K.box(p, x, y, w, h, nil, nil, "Page")
    local function refresh()
        frame.Visible = tab.Page.Visible
    end
    win.Scope:Connect(tab.Page:GetPropertyChangedSignal("Visible"), refresh)
    refresh()
    return frame
end
-- Arrange actual Monolith sections in a fixed-size artboard. Tab and window still own them.
function K.section(tab, p, x, y, w)
    local section = tab:Section({})
    local base = tab.Window.Theme:Color("Group")
    if base then
        local light = base.R > 0.85
        K.light(
            section.Body,
            base:Lerp(Color3.new(1, 1, 1), 0.038):ToHex(),
            base:ToHex(),
            base:Lerp(Color3.new(), if light then 0.035 else 0.12):ToHex()
        )
    end
    section.Root.Parent = p
    section.Root.Position = offset(x, y)
    section.Root.Size = offset(w, 0)
    return section
end
function K.line(parent, x1, y1, x2, y2, t, color)
    local dx, dy = x2 - x1, y2 - y1
    local overlap = if t < 3 then 0.7 else t
    local length = math.sqrt(dx * dx + dy * dy) + overlap
    local segment = K.box(parent, (x1 + x2) / 2, (y1 + y2) / 2, length, t, color, t / 2)
    segment.AnchorPoint = Vector2.new(0.5, 0.5)
    segment.Rotation = math.deg(math.atan2(dy, dx))
    return segment
end
function K.mark(p, brand, x, y, size)
    local slot = K.box(p, x, y, size, size, nil, nil, brand .. "Mark")
    if brand == "Monolith" then
        Branding.Stone(slot, size)
        return slot
    end
    local function bar(a, b, w, h, c, r, angle)
        local f = K.box(slot, a * size, b * size, w * size, h * size, c, r and size * r)
        f.Rotation = angle or 0
        return f
    end
    if brand == "Spectre" then
        local ring = bar(0.165, 0.165, 0.67, 0.67, nil, 0.5)
        K.stroke(ring, "6AB8FF", size * 0.072)
        for i = 0, 3 do
            local dir = K.box(slot, 0, 0, size, size)
            dir.Rotation = i * 90
            K.box(dir, size * 0.456, 0, size * 0.088, size * 0.31, "B6DDFF", size * 0.02)
        end
        bar(0.44, 0.44, 0.12, 0.12, "6AB8FF", 0.1)
    elseif brand == "Ascend" then
        local function edge(a, b, c, d, t)
            K.line(slot, a * size, b * size, c * size, d * size, t * size, "F1CE8B")
        end
        edge(0.1, 0.19, 0.1, 0.61, 0.055)
        edge(0.9, 0.19, 0.9, 0.61, 0.055)
        edge(0.1, 0.61, 0.5, 0.94, 0.055)
        edge(0.9, 0.61, 0.5, 0.94, 0.055)
        edge(0.27, 0.59, 0.5, 0.12, 0.091)
        edge(0.73, 0.59, 0.5, 0.12, 0.091)
        bar(0.435, 0.56, 0.13, 0.13, "F1CE8B", nil, 45)
    elseif brand == "Velocity" then
        for i, c in { "FF6022", "FF9B50", "FFEAD7" } do
            bar(0.1 + (i - 1) * 0.274, 0.18, 0.185, 0.64, c, 0.02, 24)
        end
    elseif brand == "Universal" then
        bar(0.04, 0.08, 0.397, 0.60, "293039", 0.2)
        bar(0.54, 0.08, 0.397, 0.60, "5272CE", 0.2)
        bar(0.29, 0.52, 0.397, 0.397, "7B98EC", 0.2)
    end
    return slot
end
return K
