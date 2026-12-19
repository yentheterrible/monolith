local UI = require(script.Parent.UI)
local Scope = require(script.Parent.Scope)
local Navigation = require(script.Parent.Navigation)
local Input = game:GetService("UserInputService")
local C = UI.Color

local Layout = {}
local Box = {}
Box.__index = Box

function Layout.Group(parent, scope, options, order)
    local gap = options.Gap or 10
    local minimum = options.MinColumnWidth or 230
    local weights = options.ColumnWeights
    assert(weights == nil or type(weights) == "table", "Group ColumnWeights must be an array")
    local columns = options.Columns or (if weights then #weights elseif options.Direction == "Horizontal" then 2 else 1)
    assert(
        type(columns) == "number" and columns >= 1 and columns <= 12 and columns % 1 == 0,
        "Group Columns must be 1–12"
    )
    assert(type(gap) == "number" and gap >= 0 and gap <= 80, "Invalid group gap")
    assert(type(minimum) == "number" and minimum > 0 and minimum < math.huge, "Invalid minimum column width")
    local ratios, requiredWidth = {}, 0
    if weights then
        local total, smallest = 0, math.huge
        for index, weight in pairs(weights) do
            assert(
                type(index) == "number" and index % 1 == 0 and index >= 1 and index <= columns,
                "ColumnWeights must match Columns"
            )
            assert(
                type(weight) == "number" and weight > 0 and weight < math.huge,
                "Expected positive finite column weights"
            )
            total += weight
            smallest = math.min(weight, smallest)
        end
        assert(total < math.huge, "Column weight sum too large")
        for i = 1, columns do
            assert(weights[i], "ColumnWeights must match Columns")
            ratios[i] = weights[i] / total
        end
        -- Keep master/detail pairs together until the smaller pane can no longer fit.
        requiredWidth = minimum * total / smallest + gap * (columns - 1)
    end
    local root = UI.Frame(parent, 0, 0, 0, 0)
    root.Name = options.Title or "ComponentGroup"
    root.LayoutOrder = order
    root.Size = UDim2.fromScale(1, 0)
    root.AutomaticSize = Enum.AutomaticSize.Y
    local list = UI.New("UIListLayout", root, {
        Padding = UDim.new(0, gap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Top,
    })
    scope:Give(function()
        root:Destroy()
    end)
    local function update()
        local width = root.AbsoluteSize.X
        local count = if weights
            then (if width >= requiredWidth then columns else 1)
            else math.max(1, math.min(columns, math.floor((width + gap) / (minimum + gap))))
        list.FillDirection = if count == 1 then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
        list.Wraps = count > 1
        local index = 0
        for _, item in ipairs(root:GetChildren()) do
            if item:IsA("GuiObject") then
                local fraction = if count > 1 and weights then ratios[index % count + 1] else 1 / count
                -- UDim offsets truncate fractions. Round the inset up to prevent a spurious wrap.
                local inset = gap * (count - 1) * fraction
                item.Size = UDim2.new(fraction, -math.ceil(inset), item.Size.Y.Scale, item.Size.Y.Offset)
                index += 1
            end
        end
    end
    if columns > 1 then
        scope:Connect(root.ChildAdded, update)
        if weights then
            scope:Connect(root.ChildRemoved, update)
        end
        scope:Connect(root:GetPropertyChangedSignal("AbsoluteSize"), update)
    end
    return root
end

function Layout.TabBox(section, options, addSection)
    local rootScope = Scope.new()
    local root = Layout.Group(section.Body, rootScope, options, section:NextOrder())
    section.Scope:Own(rootScope)
    local height = UI.ControlHeight(section.Window, 30)
    local navigation = UI.New("ScrollingFrame", root, {
        Size = UDim2.new(1, 0, 0, height + 6),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 2,
        ClipsDescendants = true,
    })
    UI.New("UIListLayout", navigation, {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    local box = setmetatable({
        Height = height,
        Order = 0,
        Owner = section,
        Scope = rootScope,
        Navigation = navigation,
        Root = root,
        Items = {},
        AddSection = addSection,
    }, Box)
    local function reveal()
        if box.ActiveButton then
            Navigation.RevealButton(section.Window, navigation, box.ActiveButton, true)
        end
    end
    rootScope:Connect(navigation:GetPropertyChangedSignal("AbsoluteWindowSize"), reveal)
    rootScope:Connect(navigation:GetPropertyChangedSignal("AbsoluteCanvasSize"), reveal)
    return box
end

function Box:CreateTab(options)
    assert(not self.Scope.closed and type(options.Title) == "string", "Tab box is closed or title is missing")
    self.Order += 1
    local page = self.AddSection(self.Scope, self.Root, self.Owner.Tab, options, self.Order)
    page.Box = self
    local button = UI.Button(page.Scope, self.Navigation, options.Title, function()
        self:SelectTab(page)
    end, options.TabWidth or 115, self.Height)
    button.LayoutOrder = self.Order
    local theme = self.Owner.Window.Theme
    local function paint()
        local selected = self.Active == page
        button.TextColor3 = if selected
            then theme:Color("SelectedText", theme:Color("Text", C.Text))
            else theme:Color("Muted", C.Muted)
        UI.StyleButton(
            button,
            if selected then theme:Color("Selected", C.Hover) else theme:Color("Control", C.Control),
            theme:Color("Hover", C.Hover),
            theme:Color("Pressed", C.Edge),
            self.Owner.Window.Motion
        )
    end
    button.TextTruncate = Enum.TextTruncate.AtEnd
    theme:BindColors(page.Scope, {
        Text = true,
        Muted = true,
        SelectedText = true,
        Selected = true,
        Control = true,
        Hover = true,
        Pressed = true,
    }, paint)
    paint()
    local item = { Page = page, Button = button, Paint = paint }
    table.insert(self.Items, item)
    page.Scope:Give(function()
        button:Destroy()
        local index = table.find(self.Items, item)
        if index then
            table.remove(self.Items, index)
        end
        if self.Active == page then
            self.Active, self.ActiveButton = nil, nil
            if not self.Scope.closed and self.Items[1] then
                self:SelectTab(self.Items[1].Page)
            end
        end
    end)
    page.Root.Visible = false
    if not self.Active then
        self:SelectTab(page)
    end
    return page
end

function Box:SelectTab(page)
    for _, item in ipairs(self.Items) do
        if item.Page == page then
            local previous = self.Active
            local window = self.Owner.Window
            if previous and previous ~= page and window.PageVisible(previous, true) then
                local focused = Input:GetFocusedTextBox()
                if focused and focused:IsDescendantOf(previous.Root) then
                    focused:ReleaseFocus()
                end
                window:_closePopup()
                window.Keybinds:Cancel()
                -- Focus and hold callbacks can destroy or redirect the selection.
                if self.Scope.closed or page.Scope.closed or self.Active ~= previous then
                    return false
                end
            end
            self.Active, self.ActiveButton = page, item.Button
            Navigation.RevealButton(window, self.Navigation, item.Button, true)
            for _, entry in ipairs(self.Items) do
                local selected = entry.Page == page
                entry.Page.Root.Visible = selected
                entry.Button.BackgroundTransparency = if selected then 0.05 else 0.68
                entry.Paint()
            end
            return true
        end
    end
    return false
end

function Box:Destroy()
    self.Scope:Destroy()
end

return Layout
