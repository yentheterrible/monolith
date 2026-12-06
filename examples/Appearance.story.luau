--!strict
-- Stage 1 native visual fixture. The framework's controls will supply behavior.

local colors = {
    Backdrop = Color3.fromHex("202124"),
    Window = Color3.fromHex("141414"),
    Rail = Color3.fromHex("202020"),
    Surface = Color3.fromHex("1B1B1B"),
    Control = Color3.fromHex("292929"),
    Border = Color3.fromHex("414141"),
    Divider = Color3.fromHex("2A2A2A"),
    Selected = Color3.fromHex("343434"),
    Text = Color3.fromHex("EDEDED"),
    Secondary = Color3.fromHex("B3B3B3"),
    Muted = Color3.fromHex("A0A0A0"),
    Accent = Color3.fromHex("5DAAF3"),
    Focus = Color3.fromHex("ACD5FF"),
    Mark = Color3.fromHex("2D3B48"),
}

local radius = { Control = 6, Group = 12, Rail = 17, Window = 22 }
local typeSize = { Meta = 13, Body = 15, Section = 16, Brand = 18 }
local railWidth = 264
local paneWidth = 682
local paneX = railWidth + 29
local windowHeight = 648
local face = "rbxasset://fonts/families/BuilderSans.json"
local regular = Font.new(face, Enum.FontWeight.Regular)
local strong = Font.new(face, Enum.FontWeight.SemiBold)
local left = Enum.TextXAlignment.Left
local center = Enum.TextXAlignment.Center
local right = Enum.TextXAlignment.Right

local function box(
    parent: Instance,
    name: string,
    x: number,
    y: number,
    width: number,
    height: number,
    color: Color3,
    round: number?,
    stroke: Color3?
): Frame
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.Position = UDim2.fromOffset(x, y)
    frame.Size = UDim2.fromOffset(width, height)
    frame.BackgroundColor3 = color
    frame.BorderSizePixel = 0
    if round and round > 0 then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, round)
        corner.Parent = frame
    end
    if stroke then
        local outline = Instance.new("UIStroke")
        outline.Thickness = 1
        outline.Color = stroke
        outline.Parent = frame
    end
    frame.Parent = parent
    return frame
end

local function label(
    parent: Instance,
    name: string,
    value: string,
    x: number,
    y: number,
    width: number,
    height: number,
    size: number,
    color: Color3,
    weight: Font?,
    align: Enum.TextXAlignment?
): TextLabel
    local text = Instance.new("TextLabel")
    text.Name = name
    text.Position = UDim2.fromOffset(x, y)
    text.Size = UDim2.fromOffset(width, height)
    text.BackgroundTransparency = 1
    text.FontFace = weight or regular
    text.TextSize = size
    text.Text = value
    text.TextColor3 = color
    text.TextXAlignment = align or left
    text.Parent = parent
    return text
end

local function segment(parent: Instance, x1: number, y1: number, x2: number, y2: number, tint: Color3)
    local delta = Vector2.new(x2 - x1, y2 - y1)
    local line = box(parent, "IconStroke", (x1 + x2) / 2, (y1 + y2) / 2, delta.Magnitude, 1.5, tint, 1)
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
end

local function nav(parent: Instance, title: string, y: number, active: boolean, icon: { { number } })
    local item = box(parent, title, 10, y, railWidth - 20, 34, if active then colors.Selected else colors.Rail, 7)
    local tile = box(item, "IconTile", 8, 6, 22, 22, if active then colors.Rail else colors.Control, 5)
    local ink = if active then colors.Text else colors.Secondary
    for _, mark in ipairs(icon) do
        box(tile, "IconStroke", 4 + mark[1], 4 + mark[2], mark[3], mark[4], ink, 1)
    end
    label(
        item,
        "Label",
        title,
        40,
        0,
        railWidth - 68,
        34,
        typeSize.Body,
        colors.Text,
        if active then strong else regular
    )
end

local function section(pane: Frame, name: string, y: number, height: number, title: string?): Frame
    if title then
        label(pane, name .. "Heading", title, 14, y - 35, paneWidth - 28, 22, typeSize.Section, colors.Text, strong)
    end
    return box(pane, name, 0, y, paneWidth, height, colors.Surface, radius.Group)
end

local function row(parent: Frame, title: string, y: number, height: number, description: string?): Frame
    local container = box(parent, title, 0, y, paneWidth, height, colors.Surface)
    container.BackgroundTransparency = 1
    if y > 0 then
        box(container, "Divider", 14, 0, paneWidth - 28, 1, colors.Divider)
    end
    local titleY = if description then (height - 40) / 2 else 0
    local titleHeight = if description then 21 else height
    label(container, "Title", title, 14, titleY, 390, titleHeight, typeSize.Body, colors.Text)
    if description then
        label(container, "Description", description, 14, titleY + 21, 404, 19, typeSize.Meta, colors.Muted)
    end
    return container
end

local function choice(parent: Frame, value: string, height: number)
    label(parent, "Value", value, paneWidth - 181, 0, 147, height, typeSize.Body, colors.Text, nil, right)
    local x = paneWidth - 24
    local y = height / 2
    segment(parent, x - 4, y - 2, x, y + 2, colors.Muted)
    segment(parent, x, y + 2, x + 4, y - 2, colors.Muted)
end

local function toggle(parent: Frame, enabled: boolean, height: number)
    local track = box(
        parent,
        "Switch",
        paneWidth - 53,
        (height - 18) / 2,
        37,
        18,
        if enabled then colors.Accent else colors.Selected,
        9
    )
    box(track, "Thumb", if enabled then 20 else 3, 2, 14, 14, if enabled then colors.Text else colors.Secondary, 7)
end

local function buildRail(window: Frame)
    local rail =
        box(window, "Navigation", 10, 10, railWidth, windowHeight - 20, colors.Rail, radius.Rail, colors.Border)
    label(rail, "WindowTitle", "Monolith", 18, 9, 144, 29, typeSize.Brand, colors.Text, strong)

    local minimize = box(rail, "Minimize", railWidth - 79, 11, 21, 23, colors.Rail, radius.Control)
    segment(minimize, 5, 12, 16, 12, colors.Secondary)
    local maximize = box(rail, "Maximize", railWidth - 55, 11, 21, 23, colors.Rail, radius.Control)
    box(maximize, "Square", 6, 7, 9, 9, colors.Rail, 2, colors.Secondary)
    local close = box(rail, "Close", railWidth - 31, 11, 21, 23, colors.Rail, radius.Control)
    segment(close, 6, 7, 15, 16, colors.Secondary)
    segment(close, 6, 16, 15, 7, colors.Secondary)

    local mark = box(rail, "MonolithMark", 18, 56, 36, 36, colors.Mark, 10)
    box(mark, "Short", 8, 17, 4, 11, colors.Accent, 1)
    box(mark, "Middle", 15, 13, 4, 15, colors.Accent, 1)
    box(mark, "Tall", 22, 9, 4, 19, colors.Focus, 1)
    label(rail, "Profile", "Default profile", 65, 55, 170, 20, typeSize.Body, colors.Text, strong)
    label(rail, "ProfileScope", "Local settings", 65, 75, 170, 17, typeSize.Meta, colors.Muted)

    nav(
        rail,
        "General",
        111,
        false,
        { { 1, 1, 12, 2 }, { 1, 6, 12, 2 }, { 1, 11, 12, 2 }, { 4, 0, 2, 4 }, { 8, 5, 2, 4 } }
    )
    nav(rail, "Appearance", 147, true, { { 1, 2, 12, 2 }, { 3, 6, 10, 2 }, { 1, 10, 8, 2 } })
    nav(rail, "Input", 183, false, { { 1, 3, 13, 2 }, { 1, 7, 4, 2 }, { 7, 7, 7, 2 }, { 3, 11, 9, 2 } })
    nav(rail, "Accessibility", 219, false, { { 5, 0, 4, 4 }, { 0, 5, 14, 2 }, { 6, 7, 2, 7 }, { 3, 11, 8, 2 } })
    nav(
        rail,
        "Profiles",
        255,
        false,
        { { 1, 2, 12, 2 }, { 1, 2, 2, 10 }, { 11, 2, 2, 10 }, { 1, 10, 12, 2 }, { 5, 6, 4, 2 } }
    )
    nav(rail, "Diagnostics", 291, false, { { 1, 10, 3, 3 }, { 5, 6, 3, 7 }, { 9, 2, 3, 11 } })
    box(rail, "NavigationDivider", 16, 338, railWidth - 32, 1, colors.Border)
    label(rail, "Showcase", "Showcase", 18, 350, 190, 19, typeSize.Meta, colors.Muted, strong)
    nav(rail, "Components", 376, false, { { 1, 1, 5, 5 }, { 9, 1, 5, 5 }, { 1, 9, 5, 5 }, { 9, 9, 5, 5 } })
    nav(rail, "Layout", 412, false, { { 1, 2, 13, 2 }, { 1, 6, 4, 7 }, { 7, 6, 7, 2 }, { 7, 11, 7, 2 } })
    nav(rail, "Themes", 448, false, { { 1, 2, 5, 5 }, { 8, 2, 5, 5 }, { 1, 9, 12, 4 } })
    nav(
        rail,
        "Overlays",
        484,
        false,
        { { 1, 1, 9, 2 }, { 1, 1, 2, 9 }, { 5, 5, 9, 2 }, { 5, 5, 2, 9 }, { 12, 5, 2, 9 }, { 5, 12, 9, 2 } }
    )

    local search =
        box(rail, "Search", 11, windowHeight - 70, railWidth - 22, 36, colors.Control, radius.Control, colors.Border)
    box(search, "SearchLens", 13, 10, 10, 10, colors.Control, 5, colors.Muted)
    segment(search, 22, 19, 26, 23, colors.Muted)
    label(search, "Prompt", "Find a setting", 35, 0, 147, 36, typeSize.Body, colors.Secondary)
    label(search, "Shortcut", "Ctrl K", railWidth - 80, 0, 44, 36, typeSize.Meta, colors.Muted, strong, right)
end

local function buildSettings(window: Frame)
    local pane = box(window, "Content", paneX, 11, paneWidth, windowHeight - 22, colors.Window)
    local history = box(pane, "History", 0, 2, 68, 32, colors.Surface, 8, colors.Divider)
    box(history, "Separator", 34, 8, 1, 16, colors.Border)
    segment(history, 19, 10, 13, 16, colors.Text)
    segment(history, 13, 16, 19, 22, colors.Text)
    segment(history, 49, 10, 55, 16, colors.Muted)
    segment(history, 55, 16, 49, 22, colors.Muted)
    label(pane, "PageTitle", "Appearance", 81, 2, 210, 32, typeSize.Body, colors.Text, strong)
    local reset = box(pane, "Reset", paneWidth - 108, 4, 108, 28, colors.Surface, radius.Control)
    label(reset, "Label", "Reset defaults", 0, 0, 108, 28, typeSize.Meta, colors.Secondary, nil, center)

    local theme = section(pane, "Theme", 51, 183)
    choice(row(theme, "Color mode", 0, 49), "Dark", 49)

    local accent = row(theme, "Accent color", 49, 67, "Used for active controls, focus, and selection.")
    box(accent, "AccentSwatch", paneWidth - 111, 25, 16, 16, colors.Accent, 5)
    choice(accent, "#5DAAF3", 67)

    local opacity = row(theme, "Window opacity", 116, 67, "Adjust the opacity of the window surface.")
    box(opacity, "SliderTrack", paneWidth - 205, 32, 135, 3, colors.Border, 2)
    box(opacity, "SliderValue", paneWidth - 205, 32, 135, 3, colors.Secondary, 2)
    box(opacity, "SliderThumb", paneWidth - 76, 28, 11, 11, colors.Text, 6)
    label(opacity, "Value", "100%", paneWidth - 66, 0, 50, 67, typeSize.Body, colors.Text, nil, right)

    local interaction = section(pane, "Interaction", 287, 104, "Interaction")
    toggle(row(interaction, "Show keyboard hints", 0, 52), true, 52)
    toggle(row(interaction, "Reduce motion", 52, 52), false, 52)

    local layout = section(pane, "Layout", 444, 123, "Layout")
    choice(row(layout, "Interface scale", 0, 62, "Scale labels, controls, and spacing together."), "100%", 62)
    choice(row(layout, "Row density", 62, 61, "Change the space between settings."), "Compact", 61)
end

local function mount(target: Instance)
    local backdrop = box(target, "Backdrop", 0, 0, 0, 0, colors.Backdrop)
    backdrop.Size = UDim2.fromScale(1, 1)
    local window = box(
        backdrop,
        "Monolith",
        0,
        0,
        paneX + paneWidth + 18,
        windowHeight,
        colors.Window,
        radius.Window,
        colors.Border
    )
    window.AnchorPoint = Vector2.new(0.5, 0.5)
    window.Position = UDim2.fromScale(0.5, 0.5)
    buildRail(window)
    buildSettings(window)

    return function()
        backdrop:Destroy()
    end
end

return mount
