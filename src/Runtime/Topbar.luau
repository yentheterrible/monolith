local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local UI = require(script.Parent.UI)
local Scope = require(script.Parent.Scope)
local Branding = require(script.Parent.Branding)
local Material = require(script.Parent.Material)

local Topbar = {}
local hosts = setmetatable({}, { __mode = "k" })

local function inset()
    local insetOk, band = pcall(function()
        return Gui.TopbarInset
    end)
    if insetOk and typeof(band) == "Rect" then
        return band.Width, band.Height
    end
    local areaOk, area = pcall(function()
        return Gui:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
    end)
    -- With the native bar disabled, some clients return the entire viewport.
    if areaOk and typeof(area) == "Rect" and area.Height <= 128 then
        return area.Width, area.Height
    end
    return 0, 0
end

function Topbar.Place(entries, width, height)
    local ordered = table.clone(entries)
    table.sort(ordered, function(a, b)
        if a.Options.Order == b.Options.Order then
            return a.Serial < b.Serial
        end
        return a.Options.Order < b.Options.Order
    end)
    local left, right = 0, width
    local slots = {}
    for _, entry in ipairs(ordered) do
        if entry.Wanted then
            local options = entry.Options
            local h = math.min(options.Size, height - options.MarginY * 2)
            local w = entry.Width
            local first = left + options.Margin
            local last = right - options.Margin
            if options.Alignment == "Right" then
                last = math.min(last, width - options.RightReserve - options.Margin)
            end
            if h >= 26 and last - first >= w then
                local x = if options.Alignment == "Right" then last - w else first
                slots[entry] = { X = x, Y = height - h - options.MarginY, Width = w, Height = h }
                if options.Alignment == "Right" then
                    right = x
                else
                    left = x + w
                end
            end
        end
    end
    return slots
end

local function layout(host)
    local width, height = inset()
    local bounds = host.Bounds.AbsoluteSize
    if bounds.X > 0 and bounds.Y > 0 then
        width, height = math.min(width, bounds.X), math.min(height, bounds.Y)
    end
    local slots = Topbar.Place(host.Entries, width, height)
    local overflow = 0
    for _, entry in ipairs(table.clone(host.Entries)) do
        local slot = slots[entry]
        if not entry.Scope.closed then
            entry.Button.Visible = slot ~= nil
            if slot then
                entry.Button.Position = UDim2.fromOffset(slot.X, slot.Y)
                entry.Button.Size = UDim2.fromOffset(slot.Width, slot.Height)
                entry.IconSlot.Size = UDim2.fromOffset(entry.Options.Size, slot.Height)
            elseif entry.Wanted then
                overflow += 1
            end
            entry.OnPlacement(slot ~= nil, overflow)
        end
    end
end

local function getHost(parent)
    if hosts[parent] then
        return hosts[parent]
    end
    local screen = Instance.new("ScreenGui")
    local available = pcall(function()
        screen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
    end)
    if not available then
        screen:Destroy()
        return nil
    end
    local scope = Scope.new()
    screen.Name = "MonolithTopbar"
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 12
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.Parent = parent
    local bounds = UI.Frame(screen, 0, 0, 0, 0)
    bounds.Name = "AvailableSpace"
    bounds.Size = UDim2.fromScale(1, 1)
    local host = { Scope = scope, Screen = screen, Bounds = bounds, Entries = {}, Serial = 0 }
    hosts[parent] = host
    local function refresh()
        layout(host)
    end
    local ok, signal = pcall(Gui.GetPropertyChangedSignal, Gui, "TopbarInset")
    if ok then
        scope:Connect(signal, refresh)
    end
    scope:Connect(bounds:GetPropertyChangedSignal("AbsoluteSize"), refresh)
    scope:Give(function()
        hosts[parent] = nil
        screen:Destroy()
    end)
    return host
end

function Topbar.new(scope, window, parent, options, onPlacement, activate)
    if not parent then
        return nil, "Topbar requires a PlayerGui"
    end
    local host = getHost(parent)
    if not host then
        return nil, "Topbar safe insets are unavailable"
    end
    host.Serial += 1
    local text = options.Label or options.Caption
    local textWidth = if text then math.clamp(#text * 7 + 12, 48, 148) else 0
    local button = UI.New("TextButton", host.Screen, {
        Name = options.Label or options.Tooltip or "MonolithLauncher",
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
        BackgroundTransparency = options.BackgroundTransparency,
        Visible = false,
    })
    button:SetAttribute("MonolithLauncher", true)
    UI.Round(button, options.CornerRadius)
    local iconSlot = UI.Frame(button, 0, 0, options.Size, options.Size)
    iconSlot.Name = "LauncherIcon"
    local tooltip
    if options.Tooltip and options.Tooltip ~= "" then
        tooltip = UI.Frame(window.Surface, 0, 0, 0, 28, UI.Color.Surface, 6)
        tooltip.Name = "LauncherTooltip"
        tooltip.Visible = false
        tooltip.ZIndex = 24
        Material.apply(tooltip, "Tooltip", window.Material)
        local label = UI.Label(tooltip, options.Tooltip, 9, 0, 0, 28, 13)
        label.Size = UDim2.new(1, -18, 1, 0)
        label.TextTruncate = Enum.TextTruncate.AtEnd
        window.Theme:Bind(scope, function()
            label.TextColor3 = window.Theme:Color("Text", UI.Color.Text)
        end)
        label.TextColor3 = window.Theme:Color("Text", UI.Color.Text)
        scope:Give(function()
            tooltip:Destroy()
        end)
    end
    local brand = {
        Parent = iconSlot,
        Size = options.IconSize,
        Stone = Branding.Stone(iconSlot, options.IconSize * 38 / 26),
        Icon = nil,
    }
    brand.Stone.Name = "LauncherStone"
    local icon = if options.Icon == "Monolith" then nil else options.Icon
    local accepted, reason = Branding.Set(window, brand, icon, options.IconColor)
    if not accepted then
        button:Destroy()
        if #host.Entries == 0 then
            host.Scope:Destroy()
        end
        return nil, reason
    end
    if text then
        local label = UI.Label(button, text, options.Size, 0, textWidth - options.Padding, 30, 14)
        label.Size = UDim2.new(0, textWidth - options.Padding, 1, 0)
        label.TextTruncate = Enum.TextTruncate.AtEnd
        if options.Label and options.Caption then
            label.Size = UDim2.new(0, textWidth - options.Padding, 0.57, 0)
            local caption =
                UI.Label(button, options.Caption, options.Size, 0, textWidth - options.Padding, 14, 10, UI.Color.Muted)
            caption.Position = UDim2.new(0, options.Size, 0.52, 0)
            caption.Size = UDim2.new(0, textWidth - options.Padding, 0.40, 0)
            caption.TextTruncate = Enum.TextTruncate.AtEnd
        end
    end
    local hovered, pressed, focused = false, false, false
    local entry = {
        Options = options,
        Scope = scope,
        Serial = host.Serial,
        Button = button,
        IconSlot = iconSlot,
        Width = options.Size + textWidth,
        OnPlacement = onPlacement,
    }
    local function color()
        local key, role = "BackgroundColor", "Topbar"
        if pressed then
            key, role = "PressedColor", "Pressed"
        elseif hovered or focused then
            key, role = "HoverColor", "Hover"
        elseif window:IsVisible() then
            key, role = "SelectedColor", "Selected"
        end
        return options[key] or window.Theme:Color(role, options[key .. "Default"])
    end
    local function updateTooltip()
        if not tooltip then
            return
        end
        local surface = window.Surface.AbsoluteSize
        tooltip.Visible = button.Visible and not pressed and (hovered or focused) and surface.X > 16
        if tooltip.Visible then
            local width = math.min(surface.X - 16, math.clamp(#options.Tooltip * 7 + 18, 68, 260))
            local point = button.AbsolutePosition - window.Surface.AbsolutePosition
            tooltip.Size = UDim2.fromOffset(width, 28)
            tooltip.Position = UDim2.fromOffset(
                math.clamp(point.X, 8, surface.X - width - 8),
                math.clamp(point.Y + button.AbsoluteSize.Y + 6, 6, math.max(6, surface.Y - 34))
            )
        end
    end
    button.BackgroundColor3 = color()
    local stroke = UI.New("UIStroke", button, { Color = UI.Color.Focus, Transparency = 1 })
    local function paint()
        button:SetAttribute("Selected", window:IsVisible())
        stroke.Color = window.Theme:Color("Focus", UI.Color.Focus)
        stroke.Transparency = if focused then 0.1 elseif window:IsVisible() then 0.52 else 1
        updateTooltip()
        if button.Visible then
            window.Motion:Play(scope, "Launcher", button, { BackgroundColor3 = color() })
        else
            window.Motion:Cancel(button)
            button.BackgroundColor3 = color()
        end
    end
    scope:Connect(button.MouseEnter, function()
        hovered = true
        paint()
    end)
    scope:Connect(button.MouseLeave, function()
        hovered, pressed = false, false
        paint()
    end)
    scope:Connect(button.SelectionGained, function()
        focused = true
        paint()
    end)
    scope:Connect(button.SelectionLost, function()
        focused, pressed = false, false
        paint()
    end)
    local function pointer(input)
        return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
    end
    scope:Connect(button.InputBegan, function(input)
        if pointer(input) then
            pressed = true
            paint()
        end
    end)
    scope:Connect(button.InputEnded, function(input)
        if pointer(input) then
            pressed = false
            paint()
        end
    end)
    scope:Connect(button.Activated, function(input)
        pressed = false
        activate(input)
        if not scope.closed then
            paint()
        end
    end)
    window.Theme:Bind(scope, paint)
    if tooltip then
        scope:Connect(button:GetPropertyChangedSignal("AbsolutePosition"), updateTooltip)
        scope:Connect(button:GetPropertyChangedSignal("Visible"), updateTooltip)
        scope:Connect(window.Surface:GetPropertyChangedSignal("AbsoluteSize"), updateTooltip)
    end
    scope:Connect(Input.WindowFocusReleased, function()
        pressed = false
        paint()
    end)
    table.insert(host.Entries, entry)
    scope:Give(function()
        local index = table.find(host.Entries, entry)
        if index then
            table.remove(host.Entries, index)
        end
        if brand.Icon then
            brand.Icon:Destroy()
        end
        button:Destroy()
        if #host.Entries == 0 then
            host.Scope:Destroy()
        else
            layout(host)
        end
    end)
    function entry:Refresh(wanted)
        self.Wanted = wanted
        layout(host)
        paint()
    end
    return entry
end

return Topbar
