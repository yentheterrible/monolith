local UI = require(script.Parent.UI)
local draw = require(script.Parent.Symbols)
local Scope = require(script.Parent.Scope)

local Chrome = {}
local styles = { Monolith = true, TrafficLights = true, Minimal = true, Windows = true, Custom = true, None = true }
local defaults = { Close = "F66A64", Minimize = "EFC061", Maximize = "65C981" }
local leftOrder = { "Close", "Minimize", "Maximize" }
local rightOrder = { "Minimize", "Maximize", "Close" }

local function number(value, default, minimum, maximum)
    value = value or default
    assert(type(value) == "number" and value >= minimum and value <= maximum, "Invalid window control dimension")
    return value
end

function Chrome.Validate(raw, legacy)
    raw = raw or {}
    assert(type(raw) == "table", "WindowControls must be a table")
    local style = raw.Style
        or (if legacy == false then "None" elseif legacy == true then "TrafficLights" else "Monolith")
    local keys = style == "Monolith"
    assert(styles[style], "Invalid window control style")
    local alignment = raw.Alignment or (if keys or style == "TrafficLights" then "Left" else "Right")
    assert(alignment == "Left" or alignment == "Right", "Invalid window control alignment")
    local order, seen = raw.Order or (if style == "Windows" or style == "Minimal" then rightOrder else leftOrder), {}
    assert(type(order) == "table" and #order <= 3, "Invalid window control order")
    local buttons = {}
    for index, name in ipairs(order) do
        assert(defaults[name] and not seen[name], "Invalid or duplicate window control")
        seen[name] = true
        local item = raw[name] or {}
        assert(type(item) == "table", "Invalid window control options")
        assert(item.Enabled == nil or type(item.Enabled) == "boolean", "Invalid window control visibility")
        local config = {
            Name = name,
            Enabled = item.Enabled ~= false,
            IconSize = number(item.IconSize or raw.IconSize, if keys then 14 else 16, 8, 32),
            Size = number(
                item.Size or raw.Size,
                if style == "TrafficLights" then 22 elseif keys then 24 else 32,
                18,
                52
            ),
            Radius = number(
                item.CornerRadius or raw.CornerRadius,
                if style == "Windows" then 3 elseif keys then 5 else 8,
                0,
                26
            ),
            Icon = item.Icon,
            RestoreIcon = item.RestoreIcon,
        }
        for _, key in ipairs({ "Icon", "RestoreIcon" }) do
            assert(
                config[key] == nil or type(config[key]) == "string" or type(config[key]) == "number",
                "Invalid chrome icon"
            )
            if raw.IconPack and type(config[key]) == "string" and not config[key]:find(":", 1, true) then
                config[key] = raw.IconPack .. ":" .. config[key]
            end
        end
        for _, key in ipairs({ "IconColor", "BackgroundColor", "HoverColor", "PressedColor", "DisabledColor" }) do
            config[key] = item[key] or raw[key]
            assert(config[key] == nil or typeof(config[key]) == "Color3", "Invalid chrome color " .. key)
        end
        buttons[index] = config
    end
    return {
        Style = style,
        Alignment = alignment,
        Buttons = buttons,
        Spacing = number(raw.Spacing, if style == "TrafficLights" then 0 else 4, 0, 18),
        Margin = number(raw.Margin, 10, 0, 24),
    }
end

function Chrome.Build(window, root, rail, settings)
    local scope = Scope.new()
    window.Scope:Own(scope)
    if settings.Style == "None" then
        return scope, function()
            return 0, 0, 8
        end
    end
    local container = UI.Frame(root, 0, 0, 0, 0)
    container.Name = "WindowControls"
    container.ZIndex = 5
    scope:Give(function()
        container:Destroy()
    end)
    local keys = settings.Style == "Monolith"
    local entries = {}
    local function glyph(parent, item, name, custom)
        if custom then
            local ok, icon = pcall(
                window.Icons.Create,
                window.Icons,
                parent,
                custom,
                { Size = item.IconSize, Color = item.IconColor or UI.Color.Text }
            )
            if ok and icon then
                icon.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
                icon.Frame.Position = UDim2.fromScale(0.5, 0.5)
                return icon.Frame
            end
        end
        return draw(
            parent,
            name,
            item.IconColor or (if settings.Style == "TrafficLights" then UI.Color.Window else UI.Color.Text),
            item.IconSize
        )
    end
    for _, item in ipairs(settings.Buttons) do
        if item.Enabled then
            local name = item.Name
            local button = UI.New("TextButton", container, {
                Name = name,
                Text = "",
                AutoButtonColor = false,
                BorderSizePixel = 0,
                BackgroundTransparency = 1,
            })
            UI.Round(button, item.Radius)
            local isTraffic = settings.Style == "TrafficLights"
            local rest = item.BackgroundColor
                or (if isTraffic then Color3.fromHex(defaults[name]) else UI.Color.Control)
            local mark = if isTraffic
                then UI.Frame(button, 0, 0, 14, 14, rest, 10)
                elseif keys then UI.Frame(button, 0, 0, item.Size, item.Size, rest, item.Radius)
                else button
            if keys then
                UI.Finish(mark, window)
            end
            if isTraffic or keys then
                mark.Position, mark.AnchorPoint = UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
            end
            mark.BackgroundColor3 = rest
            local icon = glyph(mark, item, name, item.Icon)
            local restore = if name == "Maximize" then glyph(mark, item, "Restore", item.RestoreIcon) else nil
            local entry = { Button = button, Face = mark, Icon = icon, Restore = restore, Item = item }
            table.insert(entries, entry)
            local hovered, pressed, focused = false, false, false
            function entry.Paint()
                local highlighted = hovered or focused or pressed
                local enabled = button.Interactable
                local maximum = restore and window.Geometry and window.Geometry.Maximized
                local show = not isTraffic or highlighted or window.Compact == true
                local theme = window.Theme
                if keys and not item.BackgroundColor then
                    rest = theme:Color("Control", UI.Color.Control)
                end
                local ink = item.IconColor
                    or (
                        if isTraffic
                            then UI.Color.Window
                            elseif keys and name == "Close" and highlighted then theme:Color(
                                "Error",
                                Color3.fromHex("FF9A94")
                            )
                            elseif keys then theme:Color("Muted", UI.Color.Muted)
                            else theme:Color("Icon", theme:Color("Text", UI.Color.Text))
                    )
                UI.TintIcon(icon, ink, if enabled then 0 else 0.4)
                UI.TintIcon(restore, ink, if enabled then 0 else 0.4)
                icon.Visible = show and not maximum
                if restore then
                    restore.Visible = show and maximum == true
                end
                local shade = if not enabled
                    then item.DisabledColor or rest
                    elseif pressed then item.PressedColor or (if isTraffic
                        then rest:Lerp(Color3.new(), 0.22)
                        else theme:Color("Pressed", UI.Color.Edge))
                    elseif highlighted then item.HoverColor or (if isTraffic
                        then rest:Lerp(UI.Color.Text, 0.20)
                        else theme:Color("Hover", UI.Color.Hover))
                    else rest
                local alpha = if not enabled
                    then 0.7
                    elseif isTraffic or highlighted or item.BackgroundColor then 0
                    elseif keys then 0.14
                    else 1
                window.Motion:Play(
                    scope,
                    if pressed then "Press" else "Hover",
                    mark,
                    { BackgroundColor3 = shade, BackgroundTransparency = alpha }
                )
            end
            window.Theme:BindColors(
                scope,
                { Icon = true, Text = true, Hover = true, Pressed = true, Control = true, Muted = true, Error = true },
                entry.Paint
            )
            scope:Connect(button.MouseEnter, function()
                hovered = true
                entry.Paint()
            end)
            scope:Connect(button.MouseLeave, function()
                hovered, pressed = false, false
                entry.Paint()
            end)
            scope:Connect(button.SelectionGained, function()
                focused = true
                entry.Paint()
            end)
            scope:Connect(button.SelectionLost, function()
                focused, pressed = false, false
                entry.Paint()
            end)
            UI.BindPress(scope, button, function(down)
                if pressed ~= down then
                    pressed = down
                    entry.Paint()
                end
            end)
            scope:Connect(button.Activated, function()
                if name == "Close" then
                    window:RequestClose()
                elseif name == "Minimize" then
                    window:Minimize()
                else
                    window:SetMaximized(not window.Geometry.Maximized)
                end
            end)
        end
    end
    local function layout(compact, rightReserve, landscape)
        local inRail = (keys or settings.Style == "TrafficLights")
            and settings.Alignment == "Left"
            and (not compact or (landscape and not window.SidebarTabsOnly))
        container.Parent = if inRail then rail else root
        local x, height = 0, 0
        for _, entry in ipairs(entries) do
            local size = if compact then math.max(40, entry.Item.Size) else entry.Item.Size
            if keys then
                local keySize = if compact then math.min(size, entry.Item.Size + 6) else size
                entry.Face.Size = UDim2.fromOffset(keySize, keySize)
            elseif settings.Style == "TrafficLights" then
                local diameter = if compact then 20 else 14
                entry.Icon.Parent.Size = UDim2.fromOffset(diameter, diameter)
            end
            local enabled = entry.Item.Name ~= "Maximize"
                or not compact
                or landscape
                or (window.Geometry ~= nil and window.Geometry.Maximized)
            entry.Button.Visible, entry.Button.Interactable, entry.Button.Selectable = enabled, enabled, enabled
            entry.Button.Position = UDim2.fromOffset(x, 0)
            entry.Button.Size = UDim2.fromOffset(size, size)
            entry.Paint()
            if enabled then
                x += size + settings.Spacing
                height = math.max(height, size)
            end
        end
        local width = math.max(0, x - settings.Spacing)
        local right = settings.Alignment == "Right"
        local compactTraffic = compact and (keys or settings.Style == "TrafficLights")
        container.Size = UDim2.fromOffset(width, height)
        container.Position = if inRail
            then UDim2.fromOffset(settings.Margin, if keys and compact then 4 else 11)
            elseif right or compactTraffic then UDim2.new(
                1,
                -rightReserve - width - settings.Margin,
                0,
                math.max(5, (54 - height) / 2)
            )
            else UDim2.fromOffset(
                if compact then 50 + settings.Margin else window.ContentX + settings.Margin,
                math.max(5, (54 - height) / 2)
            )
        return if not inRail and not right and not compactTraffic then width + settings.Margin * 2 else 0,
            if not inRail and (right or compactTraffic) then width + settings.Margin else 0,
            if inRail and width > 0 then 19 + height else 8
    end
    return scope, layout
end

return Chrome
