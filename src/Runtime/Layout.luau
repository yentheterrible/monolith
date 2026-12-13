local UI = require(script.Parent.UI)
local Scope = require(script.Parent.Scope)
local C = UI.Color

local Layout = {}
local Box = {}
Box.__index = Box

function Layout.Group(parent, scope, options, order)
    local gap = options.Gap or 10
    local minimum = options.MinColumnWidth or 230
    local columns = options.Columns or (if options.Direction == "Horizontal" then 2 else 1)
    assert(
        type(columns) == "number" and columns >= 1 and columns <= 12 and columns % 1 == 0,
        "Group Columns must be 1–12"
    )
    assert(type(gap) == "number" and gap >= 0 and gap <= 80, "Invalid group gap")
    assert(type(minimum) == "number" and minimum > 0 and minimum < math.huge, "Invalid minimum column width")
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
        local count = math.max(1, math.min(columns, math.floor((root.AbsoluteSize.X + gap) / (minimum + gap))))
        list.FillDirection = if count == 1 then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
        list.Wraps = count > 1
        local inset = -gap * (count - 1) / count
        for _, item in ipairs(root:GetChildren()) do
            if item:IsA("GuiObject") then
                item.Size = UDim2.new(1 / count, inset, item.Size.Y.Scale, item.Size.Y.Offset)
            end
        end
    end
    if columns > 1 then
        scope:Connect(root.ChildAdded, update)
        scope:Connect(root:GetPropertyChangedSignal("AbsoluteSize"), update)
    end
    return root
end

function Layout.TabBox(section, options, addSection)
    local rootScope = Scope.new()
    section.Scope:Own(rootScope)
    local root = Layout.Group(section.Body, rootScope, options, section:NextOrder())
    local navigation = UI.Frame(root, 0, 0, 0, 36)
    navigation.Size = UDim2.new(1, 0, 0, 36)
    UI.New("UIListLayout", navigation, {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 8),
    })
    return setmetatable({
        Owner = section,
        Scope = rootScope,
        Navigation = navigation,
        Root = root,
        Items = {},
        AddSection = addSection,
    }, Box)
end

function Box:CreateTab(options)
    assert(not self.Scope.closed and type(options.Title) == "string", "Tab box is closed or title is missing")
    local page = self.AddSection(self.Scope, self.Root, self.Owner.Tab, options, #self.Items + 1)
    page.Box = self
    local button = UI.Button(page.Scope, self.Navigation, options.Title, function()
        self:SelectTab(page)
    end, options.TabWidth or 115, 30)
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
    theme:BindColors(
        page.Scope,
        {
            Text = true,
            Muted = true,
            SelectedText = true,
            Selected = true,
            Control = true,
            Hover = true,
            Pressed = true,
        },
        paint
    )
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
            self.Active = nil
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
            self.Active = page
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
