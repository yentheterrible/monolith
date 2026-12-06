--!strict
-- Static measurement fixture. Coordinates are pixels in the reference window crop.

local size = {
    WindowWidth = 1562,
    WindowHeight = 1093,
    RailX = 16,
    RailY = 16,
    RailWidth = 443,
    RailHeight = 1061,
    BodyX = 489,
    BodyWidth = 1042,
    RowPadding = 24,
    NavHeight = 62,
    NavPitch = 66,
    IconBox = 40,
    SwitchWidth = 70,
    SwitchHeight = 31,
}

local color = {
    Canvas = Color3.fromHex("101114"),
    Window = Color3.fromHex("151516"),
    WindowStroke = Color3.fromHex("48494D"),
    RailLight = Color3.fromHex("2B2E36"),
    RailDark = Color3.fromHex("191B20"),
    RailStroke = Color3.fromHex("4A4D54"),
    Surface = Color3.fromHex("1C1C1E"),
    SurfaceRaised = Color3.fromHex("202124"),
    Divider = Color3.fromHex("29292C"),
    Selected = Color3.fromHex("383C45"),
    IconTile = Color3.fromHex("3C3E46"),
    Mark = Color3.fromHex("203345"),
    Text = Color3.fromHex("EDEEF0"),
    Quiet = Color3.fromHex("ABAEB5"),
    Muted = Color3.fromHex("9799A1"),
    Disabled = Color3.fromHex("757982"),
    Accent = Color3.fromHex("72B4F1"),
    Thumb = Color3.fromHex("FAFBFF"),
}

local typeSize = { Support = 26, Navigation = 30, Heading = 31, Body = 31 }
local corner = { Window = 60, Rail = 36, Selection = 20, Group = 28, Tile = 10 }
local face = "rbxasset://fonts/families/BuilderSans.json"
local regular = Font.new(face, Enum.FontWeight.Regular)
local medium = Font.new(face, Enum.FontWeight.Medium)
local right = Enum.TextXAlignment.Right

local function box(
    parent: Instance,
    name: string,
    x: number,
    y: number,
    width: number,
    height: number,
    fill: Color3,
    radius: number?,
    outline: Color3?
): Frame
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.Size = UDim2.fromOffset(width, height)
    frame.Position = UDim2.fromOffset(x, y)
    frame.BackgroundColor3 = fill
    frame.BorderSizePixel = 0
    if radius then
        local round = Instance.new("UICorner")
        round.CornerRadius = UDim.new(0, radius)
        round.Parent = frame
    end
    if outline then
        local border = Instance.new("UIStroke")
        border.Color = outline
        border.Thickness = 2
        border.Parent = frame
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
    textSize: number,
    tint: Color3,
    font: Font?,
    alignment: Enum.TextXAlignment?
)
    local text = Instance.new("TextLabel")
    text.Name = name
    text.Position = UDim2.fromOffset(x, y)
    text.Size = UDim2.fromOffset(width, height)
    text.FontFace = font or regular
    text.TextSize = textSize
    text.Text = value
    text.TextColor3 = tint
    text.TextXAlignment = alignment or Enum.TextXAlignment.Left
    text.BackgroundTransparency = 1
    text.Parent = parent
end

local function path(parent: Instance, x: number, y: number, points: { number }, tint: Color3, thickness: number)
    for index = 1, #points - 2, 2 do
        local a = Vector2.new(points[index], points[index + 1])
        local b = Vector2.new(points[index + 2], points[index + 3])
        local delta = b - a
        local midpoint = (a + b) * 0.5
        local segment = box(
            parent,
            "IconStroke",
            x + midpoint.X,
            y + midpoint.Y,
            delta.Magnitude + 1,
            thickness,
            tint,
            thickness / 2
        )
        segment.AnchorPoint = Vector2.new(0.5, 0.5)
        segment.Rotation = math.deg(math.atan2(delta.Y, delta.X))
    end
end

type NavEntry = { title: string, lines: { { number } }, tile: Color3? }

local preferences: { NavEntry } = {
    {
        title = "General",
        lines = {
            { 1, 5, 23, 5 },
            { 1, 12, 23, 12 },
            { 1, 19, 23, 19 },
            { 7, 2, 7, 8 },
            { 16, 9, 16, 15 },
            {
                9,
                16,
                9,
                22,
            },
        },
    },
    {
        title = "Launcher",
        lines = { { 2, 3, 22, 3, 22, 18, 2, 18, 2, 3 }, { 5, 8, 9, 11, 5, 14 }, { 12, 14, 18, 14 }, { 8, 22, 16, 22 } },
    },
    {
        title = "Shortcuts",
        lines = {
            { 4, 8, 4, 4, 8, 4 },
            { 20, 8, 20, 4, 16, 4 },
            { 4, 16, 4, 20, 8, 20 },
            { 20, 16, 20, 20, 16, 20 },
            { 8, 12, 16, 12 },
            { 12, 8, 12, 16 },
        },
    },
    {
        title = "Keyboard",
        lines = {
            { 1, 5, 23, 5, 23, 19, 1, 19, 1, 5 },
            { 5, 9, 8, 9 },
            { 10.5, 9, 13.5, 9 },
            { 16, 9, 19, 9 },
            { 5, 15, 19, 15 },
        },
    },
    {
        title = "Advanced",
        lines = { { 2, 19, 11, 10, 10, 5, 13, 2, 15, 7, 19, 8, 22, 5, 22, 10, 18, 14, 14, 13, 5, 22, 2, 19 } },
    },
    {
        title = "Profiles",
        lines = {
            { 2, 5, 6, 5, 8, 8, 22, 8, 22, 21, 2, 21, 2, 5 },
            { 6, 13, 17, 13 },
            {
                6,
                17,
                13,
                17,
            },
        },
    },
    {
        title = "About",
        lines = {
            { 8, 2, 16, 2, 22, 8, 22, 16, 16, 22, 8, 22, 2, 16, 2, 8, 8, 2 },
            { 12, 10, 12, 17 },
            {
                12,
                7,
                12,
                7.8,
            },
        },
    },
}

local tools: { NavEntry } = {
    {
        title = "Automation",
        tile = Color3.fromHex("554364"),
        lines = { { 13, 1, 4, 14, 10, 14, 10, 23, 21, 10, 14, 10, 13, 1 } },
    },
    {
        title = "Quick actions",
        tile = Color3.fromHex("3A5763"),
        lines = { { 2, 7, 14, 7, 10, 3 }, { 14, 7, 10, 11 }, { 22, 17, 10, 17, 14, 13 }, { 10, 17, 14, 21 } },
    },
    {
        title = "Applications",
        tile = Color3.fromHex("44474D"),
        lines = {
            { 2, 2, 9, 2, 9, 9, 2, 9, 2, 2 },
            { 15, 2, 22, 2, 22, 9, 15, 9, 15, 2 },
            { 2, 15, 9, 15, 9, 22, 2, 22, 2, 15 },
            { 15, 15, 22, 15, 22, 22, 15, 22, 15, 15 },
        },
    },
    {
        title = "Web search",
        tile = Color3.fromHex("304F77"),
        lines = { { 2, 5, 22, 5, 22, 19, 2, 19, 2, 5 }, { 2, 9, 22, 9 }, { 7, 14, 16, 14 } },
    },
    {
        title = "Calculator",
        tile = Color3.fromHex("645442"),
        lines = {
            { 4, 2, 20, 2, 20, 22, 4, 22, 4, 2 },
            { 7, 7, 17, 7 },
            { 8, 12, 10, 12 },
            { 14, 12, 16, 12 },
            { 8, 17, 10, 17 },
            { 14, 17, 16, 17 },
        },
    },
}

local function drawNavigation(rail: Frame, entries: { NavEntry }, startY: number)
    for index, entry in ipairs(entries) do
        local y = startY + (index - 1) * size.NavPitch
        local active = entry.title == "Launcher"
        local item =
            box(rail, entry.title, 20, y, size.RailWidth - 40, size.NavHeight, color.Selected, corner.Selection)
        item.BackgroundTransparency = if active then 0 else 1
        local tile = box(item, "Icon", 10, 11, size.IconBox, size.IconBox, entry.tile or color.IconTile, corner.Tile)
        for _, points in ipairs(entry.lines) do
            path(tile, 8, 8, points, color.Text, 2.25)
        end
        label(
            item,
            "Title",
            entry.title,
            67,
            0,
            302,
            size.NavHeight,
            typeSize.Navigation,
            color.Text,
            if active then medium else regular
        )
    end
end

local function buildRail(window: Frame)
    local rail = box(
        window,
        "Sidebar",
        size.RailX,
        size.RailY,
        size.RailWidth,
        size.RailHeight,
        Color3.new(1, 1, 1),
        corner.Rail,
        color.RailStroke
    )
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, color.RailLight),
        ColorSequenceKeypoint.new(0.58, color.RailDark),
        ColorSequenceKeypoint.new(1, color.RailDark),
    })
    gradient.Rotation = 123
    gradient.Parent = rail

    local close = box(rail, "Close", 24, 21, 27, 27, color.IconTile, 8)
    path(close, 0, 0, { 8, 8, 19, 19 }, color.Text, 2)
    path(close, 0, 0, { 8, 19, 19, 8 }, color.Text, 2)
    local minimize = box(rail, "Minimize", 68, 21, 27, 27, color.IconTile, 8)
    path(minimize, 0, 0, { 7, 14, 20, 14 }, color.Quiet, 2)
    local maximize = box(rail, "Maximize", 112, 21, 27, 27, color.IconTile, 8)
    path(maximize, 0, 0, { 8, 8, 19, 8, 19, 19, 8, 19, 8, 8 }, color.Quiet, 2)
    label(rail, "Wordmark", "Monolith", 156, 12, 224, 47, typeSize.Support, color.Quiet, medium)

    local mark = box(rail, "ProfileMark", 27, 113, 63, 63, color.Mark, 17)
    box(mark, "Tall", 14, 13, 8, 37, color.Accent, 3)
    box(mark, "Short", 28, 25, 8, 25, color.Accent, 3)
    box(mark, "Mid", 42, 19, 8, 31, color.Thumb, 3)
    label(rail, "ProfileTitle", "Default profile", 106, 112, 320, 36, typeSize.Body, color.Text, medium)
    label(rail, "ProfileSubtitle", "Workspace settings", 106, 147, 312, 29, typeSize.Support, color.Quiet)

    drawNavigation(rail, preferences, 218)
    box(rail, "NavigationDivider", 31, 694, size.RailWidth - 62, 1, color.RailStroke)
    drawNavigation(rail, tools, 711)
end

local function makeGroup(window: Frame, name: string, y: number, height: number): Frame
    return box(window, name, size.BodyX, y, size.BodyWidth, height, color.Surface, corner.Group)
end

local function makeRow(group: Frame, title: string, y: number, height: number, description: { string }?): Frame
    local row = box(group, title, 0, y, size.BodyWidth, height, color.Surface)
    row.BackgroundTransparency = 1
    if y > 0 then
        box(row, "Separator", size.RowPadding, 0, size.BodyWidth - 2 * size.RowPadding, 2, color.Divider)
    end
    if description then
        label(row, "Title", title, size.RowPadding, 23, 670, 39, typeSize.Body, color.Text)
        for index, line in ipairs(description) do
            label(
                row,
                "Description",
                line,
                size.RowPadding,
                61 + (index - 1) * 27,
                888,
                30,
                typeSize.Support,
                color.Muted
            )
        end
    else
        label(row, "Title", title, size.RowPadding, 0, 680, height, typeSize.Body, color.Text)
    end
    return row
end

local function dropdown(row: Frame, value: string, y: number, height: number)
    label(row, "SelectedValue", value, size.BodyWidth - 391, y, 307, height, typeSize.Body, color.Text, nil, right)
    path(row, size.BodyWidth - 57, y + height / 2, { -5, -2, 0, 3, 5, -2 }, color.Quiet, 2.5)
end

local function onSwitch(row: Frame, height: number)
    local track = box(
        row,
        "On",
        size.BodyWidth - size.SwitchWidth - size.RowPadding,
        (height - size.SwitchHeight) / 2,
        size.SwitchWidth,
        size.SwitchHeight,
        color.Accent,
        16
    )
    box(track, "Thumb", 26, 3, 40, 25, color.Thumb, 13)
end

local function groupHeading(window: Frame, title: string, y: number)
    label(window, "GroupHeading", title, size.BodyX + size.RowPadding, y, 700, 52, typeSize.Heading, color.Text, medium)
end

local function buildSettings(window: Frame)
    local history = box(window, "History", 476, 16, 124, 70, color.SurfaceRaised, 33, color.Divider)
    box(history, "Separator", 61, 17, 2, 36, color.WindowStroke)
    path(history, 36, 35, { 6, -12, -7, 0, 6, 12 }, color.Text, 3.1)
    path(history, 90, 35, { -6, -12, 7, 0, -6, 12 }, color.Disabled, 3.1)
    label(window, "PageTitle", "Launcher", 625, 16, 300, 70, typeSize.Heading, color.Text, medium)

    local launcher = makeGroup(window, "LauncherSettings", 101, 381)
    dropdown(makeRow(launcher, "Open Launcher on", 0, 95), "Display with pointer", 0, 95)
    dropdown(
        makeRow(launcher, "Reset search on close", 95, 142, {
            "Choose how long Launcher keeps the last search after you close",
            "the window.",
        }),
        "Immediately",
        23,
        39
    )
    dropdown(
        makeRow(launcher, "Search matching", 237, 144, {
            "Set how closely results must match what you type. Balanced shows",
            "related matches alongside exact matches.",
        }),
        "Balanced",
        23,
        39
    )

    groupHeading(window, "Search sources", 514)
    local sources = makeGroup(window, "Sources", 589, 182)
    onSwitch(makeRow(sources, "Include local files", 0, 91), 91)
    onSwitch(makeRow(sources, "Include contacts", 91, 91), 91)

    groupHeading(window, "Fallback actions", 805)
    local add = makeGroup(window, "AddFallback", 880, 91)
    box(add, "AddIconTile", size.RowPadding + 3, 33, 26, 26, color.Surface, 8, color.Quiet)
    path(add, size.RowPadding + 16, 46, { 0, -6, 0, 6 }, color.Text, 2)
    path(add, size.RowPadding + 16, 46, { -6, 0, 6, 0 }, color.Text, 2)
    label(add, "ActionLabel", "Add fallback action", 72, 0, 480, 91, typeSize.Body, color.Text)

    local fallback = makeGroup(window, "Fallback", 986, 98)
    local webIcon = box(fallback, "ProviderIcon", size.RowPadding, 33, 30, 30, color.Mark, 8)
    path(webIcon, 0, 0, { 8, 22, 22, 8, 12, 8 }, color.Accent, 2.5)
    path(webIcon, 0, 0, { 22, 8, 22, 18 }, color.Accent, 2.5)
    label(fallback, "ActionLabel", "Search the web", 72, 0, 355, 98, typeSize.Body, color.Text)
    label(
        fallback,
        "Provider",
        "Web provider",
        size.BodyWidth - 318,
        0,
        294,
        98,
        typeSize.Navigation,
        color.Muted,
        nil,
        right
    )
end

return function(target: Instance)
    local canvas = box(target, "Canvas", 0, 0, size.WindowWidth, size.WindowHeight, color.Canvas)
    local window = box(
        canvas,
        "MonolithLauncher",
        1,
        1,
        size.WindowWidth - 2,
        size.WindowHeight - 2,
        color.Window,
        corner.Window,
        color.WindowStroke
    )
    buildRail(window)
    buildSettings(window)
    return function()
        canvas:Destroy()
    end
end
