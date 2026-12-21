--!strict

local Icons = require(script.Parent.Icons)
local Material = require(script.Parent.Runtime.Material)
local UI = require(script.Parent.Runtime.UI)
local drawSymbol = require(script.Parent.Runtime.Symbols)
local Appearance = require(script.Parent.Runtime.Appearance)
local Default = require(script.Tokens)
local defaultIcons: Icons.Handle = Icons.new()
local builder = "rbxasset://fonts/families/BuilderSans.json"
local regular = Font.new(builder, Enum.FontWeight.Regular)
local medium = Font.new(builder, Enum.FontWeight.Medium)
local separators: { [Instance]: (GuiObject, Frame) -> () } = {}

local function groupSeparators(parent: Frame)
    local byRow: { [GuiObject]: Frame } = {}
    local watchers: { [Instance]: { RBXScriptConnection } } = {}
    local scheduled: thread? = nil
    local function schedule()
        if scheduled then
            return
        end
        scheduled = task.defer(function()
            scheduled = nil
            local first: number? = nil
            for item in pairs(watchers) do
                if item:IsA("GuiObject") and item.Visible and (first == nil or item.LayoutOrder < first) then
                    first = item.LayoutOrder
                end
            end
            for row, divider in pairs(byRow) do
                local visible = first ~= nil and row.Visible and row.LayoutOrder > first
                if divider.Visible ~= visible then
                    divider.Visible = visible
                end
            end
        end)
    end
    local function add(child: Instance)
        if child.Parent ~= parent or not child:IsA("GuiObject") or watchers[child] then
            return
        end
        watchers[child] = {
            child:GetPropertyChangedSignal("Visible"):Connect(schedule),
            child:GetPropertyChangedSignal("LayoutOrder"):Connect(schedule),
        }
        schedule()
    end
    local function remove(child: Instance)
        for _, connection in ipairs(watchers[child] or {}) do
            connection:Disconnect()
        end
        watchers[child] = nil
        if child:IsA("GuiObject") then
            byRow[child] = nil
        end
    end
    local added = parent.ChildAdded:Connect(add)
    local removed = parent.ChildRemoved:Connect(function(child)
        if child.Parent ~= parent then
            remove(child)
            schedule()
        end
    end)
    local closed = false
    parent.Destroying:Once(function()
        closed = true
        added:Disconnect()
        removed:Disconnect()
        if scheduled then
            task.cancel(scheduled)
        end
        for child in pairs(watchers) do
            remove(child)
        end
        separators[parent] = nil
    end)
    separators[parent] = function(row, divider)
        if not closed then
            byRow[row] = divider
            add(row)
            schedule()
        end
    end
end

export type Options = {
    Title: string,
    Description: string?,
    Icon: (string | number)?,
    IconStyle: Icons.Style?,
    Icons: Icons.Handle?,
    Theme: typeof(Default)?,
    Controls: { GuiObject }?,
    Actions: { GuiObject }?,
    LabelFraction: number?,
    FullWidth: boolean?,
    Header: boolean?,
    Dividers: boolean?,
    LayoutOrder: number?,
    OnActivated: (() -> ())?,
    Value: (string | number)?,
}

local function frame(parent: Instance?, name: string, fill: Color3?, radius: number?): Frame
    local item = Instance.new("Frame")
    item.Name = name
    item.Size = UDim2.fromScale(1, 0)
    item.AutomaticSize = Enum.AutomaticSize.Y
    item.BackgroundTransparency = if fill then 0 else 1
    item.BorderSizePixel = 0
    if fill then
        item.BackgroundColor3 = fill
    end
    if radius and radius > 0 then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = item
    end
    item.Parent = parent
    return item
end

local function padding(parent: Instance, horizontal: number, vertical: number)
    local inset = Instance.new("UIPadding")
    inset.PaddingLeft = UDim.new(0, horizontal)
    inset.PaddingRight = UDim.new(0, horizontal)
    inset.PaddingTop = UDim.new(0, vertical)
    inset.PaddingBottom = UDim.new(0, vertical)
    inset.Parent = parent
    return inset
end

local function stack(parent: Instance, vertical: boolean, spacing: number, alignRight: boolean?)
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.FillDirection = if vertical then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0, spacing)
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    if alignRight then
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    end
    layout.Parent = parent
    return layout
end

local function text(parent: Instance, name: string, value: string, size: number, color: Color3, face: Font): TextLabel
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = UDim2.fromScale(1, 0)
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.BackgroundTransparency = 1
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.FontFace = face
    label.TextSize = size
    label.TextColor3 = color
    label.Text = value
    label.Parent = parent
    return label
end

local function copy(parent: Instance, options: Options, titleSize: number, width: number, face: Font?)
    local theme = options.Theme or Default
    local slot = frame(parent, "Label", nil)
    slot.Size = UDim2.new(width, -theme.Gap, 0, 0)
    stack(slot, false, theme.Gap)
    local icon: GuiObject? = nil
    local iconSize = 0
    local implicitTint = false
    local currentIconColor = theme.Icon
    local words = frame(slot, "Copy", nil)
    words.LayoutOrder = 1
    stack(words, true, 3)
    local title = text(words, "Title", options.Title, titleSize, theme.Text, face or regular)
    local detail: TextLabel? = nil
    local detailColor = theme.Muted
    local detailFont, detailSize = regular, theme.Detail
    local function setTextColors(primary: Color3?, secondary: Color3?)
        title.TextColor3 = primary or theme.Text
        detailColor = secondary or theme.Muted
        if detail then
            detail.TextColor3 = detailColor
        end
    end
    local function setTypography(style)
        title.FontFace = Appearance.Font(style, face or regular)
        title.TextSize = (if titleSize == theme.Heading then style.HeadingSize else style.Size) or titleSize
        detailFont = Appearance.Font(style, regular)
        detailSize = style.DetailSize or theme.Detail
        if detail then
            detail.FontFace, detail.TextSize = detailFont, detailSize
        end
    end
    local function setDescription(description: string?)
        if description ~= nil then
            if detail then
                detail.Text = description
            else
                local created = text(words, "Description", description, detailSize, detailColor, detailFont)
                created.LayoutOrder = 1
                detail = created
            end
        elseif detail then
            detail:Destroy()
            detail = nil
        end
    end
    local function setIcon(identifier: (string | number)?, style: Icons.Style?): (boolean, string?)
        local nextIcon: GuiObject? = nil
        if identifier then
            local iconStyle: Icons.Style = if style then table.clone(style) else {}
            iconStyle.Color = iconStyle.Color or theme.Icon
            local registry: Icons.Handle = options.Icons or defaultIcons
            if not style then
                nextIcon = registry:CreateInterface(slot, identifier, theme.Icon)
            end
            if not nextIcon then
                local created, reason = registry:Create(slot, identifier, iconStyle)
                if not created then
                    return false, reason
                end
                nextIcon = created.Frame
            end
            local resolved = assert(nextIcon)
            resolved.AnchorPoint = Vector2.zero
            resolved.Position = UDim2.new()
            resolved.LayoutOrder = 0
            iconSize = iconStyle.Size or 16
        end
        if icon then
            icon:Destroy()
        end
        icon, implicitTint = nextIcon, style == nil
        if implicitTint then
            UI.TintIcon(icon, currentIconColor)
        end
        words.Size = UDim2.new(1, if icon then -iconSize - theme.Gap else 0, 0, 0)
        return true
    end
    setIcon(options.Icon, options.IconStyle)
    setDescription(options.Description)
    return {
        Root = slot,
        Title = title,
        SetDescription = setDescription,
        SetIcon = setIcon,
        SetTextColors = setTextColors,
        SetIconColor = function(color: Color3?)
            currentIconColor = color or theme.Icon
            if implicitTint then
                UI.TintIcon(icon, currentIconColor)
            end
        end,
        SetTypography = setTypography,
    }
end

local function controls(parent: Instance, children: { GuiObject }?, fraction: number, gap: number): Frame
    local destination = frame(parent, "InlineControls", nil)
    destination.Size = UDim2.fromScale(fraction, 0)
    destination.LayoutOrder = 1
    stack(destination, false, gap, true)
    for index, child in ipairs(children or {}) do
        child.LayoutOrder = index
        child.Parent = destination
    end
    return destination
end

local Components = {}

function Components.Container(parent: Instance, render: ((Frame) -> ())?, theme: typeof(Default)?): Frame
    local style = theme or Default
    local container = frame(parent, "CustomContent", style.Raised, style.Radius)
    padding(container, style.Padding, style.Padding)
    stack(container, true, style.Gap)
    if render then
        local ok, reason = pcall(function()
            render(container)
            return nil
        end)
        if not ok then
            container:Destroy()
            error(reason, 0)
        end
    end
    return container
end

function Components.Section(parent: Instance, options: Options, material: Material.Settings?)
    local theme = options.Theme or Default
    local section = frame(parent, options.Title, nil)
    section.LayoutOrder = options.LayoutOrder or 0
    stack(section, true, theme.Gap)
    local label, actions
    if options.Header ~= false then
        local header = frame(section, "Header", nil)
        padding(header, theme.Padding, 0)
        stack(header, false, theme.Gap)
        local labelWidth = if options.Actions and #options.Actions > 0 then 0.62 else 1
        label = copy(header, options, theme.Heading, labelWidth, UI.Bold)
        actions = controls(header, options.Actions, 1 - labelWidth, theme.Gap)
    end
    local body = frame(section, "Body", theme.Surface, if options.Theme then theme.Radius else 13)
    Material.apply(body, "Section", material or Material.Default, if options.Theme then theme.Surface else nil)
    body:SetAttribute("MonolithGroupedRows", true)
    if options.Dividers ~= false then
        groupSeparators(body)
    end
    body.LayoutOrder = 1
    stack(body, true, 0)
    return { Root = section, Body = body, Actions = actions, Label = label }
end

function Components.Row(parent: Instance, options: Options)
    local theme = options.Theme or Default
    local width = options.LabelFraction or (if options.Controls and #options.Controls > 0 then 0.62 else 1)
    assert(width > 0 and width <= 1, "LabelFraction must be greater than zero and at most 1")
    local root = frame(nil, options.Title, nil)
    root.LayoutOrder = options.LayoutOrder or 0
    local content = root
    local attachDivider = separators[parent]
    local divider: Frame? = nil
    if attachDivider then
        stack(root, true, 0).HorizontalAlignment = Enum.HorizontalAlignment.Center
        local separator = Instance.new("Frame")
        separator.Name = "Separator"
        separator.Size = UDim2.new(1, -2 * theme.Padding, 0, 1)
        separator.BackgroundColor3 = theme.Border
        separator.BackgroundTransparency = 0.58
        separator.Visible = false
        separator.BorderSizePixel = 0
        separator.Parent = root
        divider = separator
        content = frame(root, "Content", nil)
        content.LayoutOrder = 1
    end
    local inset = padding(content, theme.Padding, theme.Gap + 2)
    local layout = stack(content, false, theme.Gap)
    local ok, label = pcall(copy, content, options, theme.Body, width)
    if not ok then
        root:Destroy()
        error(label, 0)
    end
    local inline = controls(content, options.Controls, 1 - width, theme.Gap)
    local inlineLayout = assert(inline:FindFirstChildOfClass("UIListLayout"))
    local widgets = options.Controls or {}
    local rowPadding, gap = theme.Padding, theme.Gap
    local function fit()
        local preferred = 0
        for index, widget in ipairs(widgets) do
            preferred += math.max(0, widget.Size.X.Offset) + (if index > 1 then gap else 0)
        end
        local available = math.max(0, content.AbsoluteSize.X - 2 * rowPadding)
        local hasControls = #widgets > 0
        local vertical = hasControls
            and (options.FullWidth == true or (available > 0 and available < preferred + 120 + gap))
        layout.FillDirection = if vertical then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        inline.Visible = hasControls
        if vertical or not hasControls then
            label.Root.Size = UDim2.new(1, 0, 0, 0)
            inline.Size = UDim2.fromScale(1, 0)
            inlineLayout.FillDirection = if options.FullWidth or (available > 0 and preferred > available)
                then Enum.FillDirection.Vertical
                else Enum.FillDirection.Horizontal
            inlineLayout.HorizontalAlignment = if options.FullWidth
                then Enum.HorizontalAlignment.Left
                else Enum.HorizontalAlignment.Right
        else
            local reserved = math.max(preferred, available * (1 - width))
            if available > 0 then
                reserved = math.min(reserved, math.max(0, available - 120 - gap))
            end
            label.Root.Size = UDim2.new(1, -reserved - gap, 0, 0)
            inline.Size = UDim2.fromOffset(reserved, 0)
            inlineLayout.FillDirection = Enum.FillDirection.Horizontal
            inlineLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        end
    end
    root:SetAttribute("MonolithFullWidth", options.FullWidth == true)
    local resize = content:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    root.Destroying:Once(function()
        resize:Disconnect()
    end)
    root.Parent = parent
    fit()
    if attachDivider and divider then
        attachDivider(root, divider)
    end
    local function setMetrics(settings)
        if rowPadding == (settings.Padding or theme.Padding) and gap == (settings.Gap or theme.Gap) then
            return
        end
        rowPadding = settings.Padding or theme.Padding
        gap = settings.Gap or theme.Gap
        inset.PaddingLeft, inset.PaddingRight = UDim.new(0, rowPadding), UDim.new(0, rowPadding)
        inset.PaddingTop, inset.PaddingBottom = UDim.new(0, gap + 2), UDim.new(0, gap + 2)
        layout.Padding, inlineLayout.Padding = UDim.new(0, gap), UDim.new(0, gap)
        if divider then
            divider.Size = UDim2.new(1, -2 * rowPadding, 0, 1)
        end
        fit()
    end
    return { Root = root, Controls = inline, Label = label, SetMetrics = setMetrics, Divider = divider }
end

function Components.NavigationRow(parent: Instance, options: Options)
    local onActivated = assert(options.OnActivated, "NavigationRow requires a callback")
    local theme = options.Theme or Default
    local button = Instance.new("TextButton")
    button.Name = options.Title
    button.Size = UDim2.fromScale(1, 0)
    button.AutomaticSize = Enum.AutomaticSize.Y
    button.Text = ""
    button.BackgroundColor3 = theme.Surface
    button.BorderSizePixel = 0
    button.LayoutOrder = options.LayoutOrder or 0
    button.Activated:Connect(onActivated)
    if parent:GetAttribute("MonolithGroupedRows") then
        button.BackgroundTransparency = 1
        button.MouseEnter:Connect(function()
            button.BackgroundTransparency = 0.7
        end)
        button.MouseLeave:Connect(function()
            button.BackgroundTransparency = 1
        end)
    end
    local props = table.clone(options)
    local disclosure: GuiObject? = nil
    if props.Controls == nil then
        local chevron = UI.Frame(nil, 0, 0, 20, 23)
        disclosure = drawSymbol(chevron, "Forward", theme.Muted, 14)
        props.Controls = { chevron }
        props.LabelFraction = props.LabelFraction or 1
    end
    local item = Components.Row(button, props)
    button.Parent = parent
    local attachDivider = separators[parent]
    if attachDivider then
        local divider = UI.Frame(button, theme.Padding, 0, 0, 1, theme.Border)
        divider.Size = UDim2.new(1, -2 * theme.Padding, 0, 1)
        divider.BackgroundTransparency = 0.58
        attachDivider(button, divider)
    end
    return { Root = button, Controls = item.Controls, Label = item.Label, Disclosure = disclosure }
end

function Components.Statistic(parent: Instance, options: Options)
    local theme = options.Theme or Default
    local stat = frame(parent, options.Title, theme.Raised, theme.Radius)
    stat.LayoutOrder = options.LayoutOrder or 0
    stack(stat, true, 5)
    padding(stat, theme.Padding, theme.Padding)
    local label = copy(stat, options, theme.Detail, 1)
    local value = text(stat, "Value", tostring(options.Value or 0), theme.Statistic, theme.Text, medium)
    value.LayoutOrder = 1
    return { Root = stat, Value = value, Label = label }
end

Components.Tokens = Default
return Components
