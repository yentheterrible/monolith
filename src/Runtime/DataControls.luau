local UI = require(script.Parent.UI)
local Scope = require(script.Parent.Scope)
local CodeText = require(script.Parent.CodeText)
local Viewport = require(script.Parent.Viewport)
local C = UI.Color

local function scalar(value)
    return type(value) == "string"
        or type(value) == "boolean"
        or (type(value) == "number" and math.abs(value) < math.huge)
end

local function fullWidth(options, panel, width)
    local props = table.clone(options)
    props.FullWidth = true
    panel.Size = UDim2.new(1, 0, 0, panel.Size.Y.Offset)
    -- Convert horizontal coordinates of the collection's fixed slots to fractions.
    -- Leave vertical hit targets and font sizes in pixels.
    local function stretch(parent, designWidth)
        for _, child in ipairs(parent:GetChildren()) do
            if child:IsA("GuiObject") and child.Name ~= "TreeDisclosure" then
                local position, size = child.Position, child.Size
                local childWidth = size.X.Offset
                if childWidth > 0 and size.X.Scale == 0 then
                    child.Position = UDim2.new(position.X.Offset / designWidth, 0, position.Y.Scale, position.Y.Offset)
                    child.Size = UDim2.new(childWidth / designWidth, 0, size.Y.Scale, size.Y.Offset)
                    stretch(child, childWidth)
                end
            end
        end
    end
    stretch(panel, width)
    return props
end

local function own(section, row, options, widget, scope, handle)
    local root = row(section, options, { widget }, scope, handle)
    handle.Scope = scope
    section.Scope:Own(scope)
    scope:Give(function()
        root:Destroy()
    end)
    function handle:Destroy()
        scope:Destroy()
    end
    return handle
end

local function call(callback, ...)
    if callback then
        local ok, reason = pcall(callback, ...)
        if not ok then
            warn("[Monolith] Component: " .. tostring(reason))
        end
    end
end

local function pager(scope, panel, width, y, size, getCount, paint, layout)
    local page = 1
    local caption = UI.Label(panel, "", 44, y, width - 88, 44, 15, C.Muted)
    caption.TextXAlignment = Enum.TextXAlignment.Center
    local previous, nextButton
    local function update()
        local count = getCount()
        local total = math.max(1, math.ceil(count / size))
        page = math.clamp(page, 1, total)
        local paginated = total > 1
        local footerY = if layout
            then layout.Start + math.max(1, math.min(size, count - (page - 1) * size)) * layout.Stride + 6
            else y
        caption.Text = if paginated
            then tostring(page) .. " / " .. tostring(total)
            else (if count == 0
                then "No results"
                else tostring(count) .. (if count == 1 then " item" else " items"))
        previous.Visible = paginated
        nextButton.Visible = paginated
        previous.Interactable = paginated and page > 1
        nextButton.Interactable = paginated and page < total
        for _, item in ipairs({ caption, previous, nextButton }) do
            item.Position = UDim2.new(item.Position.X.Scale, item.Position.X.Offset, 0, footerY)
        end
        caption.Size = UDim2.new(caption.Size.X.Scale, caption.Size.X.Offset, 0, if paginated then 44 else 22)
        if layout then
            panel.Size = UDim2.new(panel.Size.X.Scale, panel.Size.X.Offset, 0, footerY + (if paginated then 44 else 22))
        end
        paint((page - 1) * size + 1)
    end
    previous = UI.Button(scope, panel, "‹", function()
        page -= 1
        update()
    end, 44, 44)
    previous.Position = UDim2.fromOffset(0, y)
    nextButton = UI.Button(scope, panel, "›", function()
        page += 1
        update()
    end, 44, 44)
    nextButton.Position = UDim2.fromOffset(width - 44, y)
    return function(reset)
        if reset then
            page = 1
        end
        update()
    end
end

return function(Controls, row, make)
    function Controls.ListBox(section, options)
        assert(
            type(options.Options) == "table" and #options.Options > 0 and #options.Options <= 2000,
            "Expected 1–2000 items"
        )
        local items, lookup = {}, {}
        for _, candidate in ipairs(options.Options) do
            local item = if type(candidate) == "string" then { Id = candidate, Title = candidate } else candidate
            assert(
                type(item) == "table"
                    and type(item.Id) == "string"
                    and type(item.Title) == "string"
                    and not lookup[item.Id],
                "Invalid list item"
            )
            lookup[item.Id] = table.clone(item)
            table.insert(items, lookup[item.Id])
        end
        local default
        for _, item in ipairs(items) do
            if not item.Disabled then
                default = item.Id
                break
            end
        end
        assert(default, "List has no selectable items")
        local handle = make(section, options, default, function(value)
            return if type(value) == "string" and lookup[value] and not lookup[value].Disabled then value else nil
        end)
        local scope = handle.Scope
        local width, count = 210, 5
        local panel = UI.Frame(nil, 0, 0, width, 166)
        local buttons = {}
        local offset = 1
        for i = 1, count do
            local button = UI.Button(scope, panel, "", function()
                local item = items[offset + i - 1]
                if item and not item.Disabled and not handle.Disabled then
                    handle:SetValue(item.Id)
                end
            end, width, 44)
            button.Position = UDim2.fromOffset(0, (i - 1) * 47)
            button.TextSize = 15
            button.TextXAlignment = Enum.TextXAlignment.Left
            UI.New("UIPadding", button, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10) })
            button.TextTruncate = Enum.TextTruncate.AtEnd
            buttons[i] = button
        end
        local function paint(start)
            offset = start
            for i, button in ipairs(buttons) do
                local item = items[offset + i - 1]
                button.Visible = item ~= nil
                if item then
                    local selected = item.Id == handle:GetValue()
                    button.Text = (if selected then "✓  " else "") .. item.Title
                    button.Interactable = not item.Disabled and not handle.Disabled
                    button.Selectable = button.Interactable
                    button.BackgroundTransparency = if selected then 0.1 else 0.55
                end
            end
        end
        local refresh = pager(scope, panel, width, 138, count, function()
            return #items
        end, paint, { Start = 0, Stride = 47 })
        handle.Paint = function()
            refresh(false)
        end
        row(section, fullWidth(options, panel, width), { panel }, scope, handle)
        refresh(true)
        return handle
    end

    function Controls.DataTable(section, options)
        assert(
            type(options.Columns) == "table" and #options.Columns >= 1 and #options.Columns <= 4,
            "Expected one to four columns"
        )
        local columns, ids = {}, {}
        local totalWeight = 0
        for _, column in ipairs(options.Columns) do
            assert(
                type(column) == "table"
                    and type(column.Id) == "string"
                    and type(column.Title) == "string"
                    and column.Id ~= "_order"
                    and not ids[column.Id],
                "Invalid column"
            )
            ids[column.Id] = true
            local weight = column.Weight or 1
            assert(type(weight) == "number" and weight >= 0.5 and weight <= 4, "Expected column weight from 0.5 to 4")
            totalWeight += weight
            table.insert(columns, { Id = column.Id, Title = column.Title, Weight = weight })
        end
        local count = options.VisibleRows or 5
        assert(
            type(count) == "number" and count % 1 == 0 and count >= 1 and count <= 12,
            "Expected 1–12 visible rows"
        )
        local scope = Scope.new()
        local handle = {}
        local width = 250
        local panel = UI.Frame(nil, 0, 0, width, 210)
        local search = UI.Entry(panel, "", 0, 0, width, 36)
        UI.BindFocus(scope, section.Window, search, 0.5)
        search.PlaceholderText = "Filter rows..."
        search.TextSize = 15
        search.TextXAlignment = Enum.TextXAlignment.Left
        UI.New("UIPadding", search, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
        local heading = UI.Frame(panel, 0, 42, width, 44, C.Control, 6)
        local source, filtered = {}, {}
        local position = 0
        for _, column in ipairs(columns) do
            column.X = position
            column.Width = width * column.Weight / totalWeight
            column.Inset = math.min(8, column.Width / 6)
            position += column.Width
        end
        local sortKey, descending
        local headers, cells = {}, {}
        local refresh
        local appliedQuery
        local kinds = { ["nil"] = 1, boolean = 2, number = 3, string = 4 }
        local function filter()
            table.clear(filtered)
            local query = string.lower(search.Text)
            appliedQuery = query
            for _, record in ipairs(source) do
                if string.find(record.Search, query, 1, true) then
                    table.insert(filtered, record)
                end
            end
            if sortKey then
                table.sort(filtered, function(a, b)
                    local x, y = a.Cells[sortKey], b.Cells[sortKey]
                    if x == y then
                        return a.Order < b.Order
                    end
                    local less
                    if type(x) ~= type(y) then
                        less = kinds[type(x)] < kinds[type(y)]
                    elseif type(x) == "number" then
                        less = x < y
                    else
                        less = tostring(x) < tostring(y)
                    end
                    return if descending then not less else less
                end)
            end
            for index, column in ipairs(columns) do
                local arrow = if sortKey == column.Id then (if descending then "↓" else "↑") else "↕"
                local title = column.Title:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
                headers[index].Text = title .. '  <font size="19"><b>' .. arrow .. "</b></font>"
            end
            refresh(true)
        end
        local function alignColumns()
            for index, column in ipairs(columns) do
                local alignment = if column.Numeric then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
                headers[index].TextXAlignment = alignment
                for _, slot in ipairs(cells) do
                    slot.Labels[index].TextXAlignment = alignment
                end
            end
        end
        for index, column in ipairs(columns) do
            local button = UI.Button(scope, heading, column.Title, function()
                if sortKey == column.Id then
                    descending = not descending
                else
                    sortKey = column.Id
                    descending = false
                end
                filter()
            end, column.Width, 44)
            button.RichText = true
            button.Position = UDim2.fromOffset(column.X, 0)
            button.BackgroundTransparency = 1
            button.FontFace = UI.Bold
            button.TextSize = 15
            button.TextXAlignment = Enum.TextXAlignment.Left
            UI.New(
                "UIPadding",
                button,
                { PaddingLeft = UDim.new(0, column.Inset), PaddingRight = UDim.new(0, column.Inset) }
            )
            button.TextTruncate = Enum.TextTruncate.AtEnd
            local hover, focus = false, false
            local function feedback()
                button.BackgroundTransparency = if button.Interactable and (hover or focus) then 0.15 else 1
            end
            scope:Connect(button.MouseEnter, function()
                hover = true
                feedback()
            end)
            scope:Connect(button.MouseLeave, function()
                hover = false
                feedback()
            end)
            scope:Connect(button.SelectionGained, function()
                focus = true
                feedback()
            end)
            scope:Connect(button.SelectionLost, function()
                focus = false
                feedback()
            end)
            scope:Connect(button:GetPropertyChangedSignal("Interactable"), feedback)
            headers[index] = button
        end
        -- Transparent headers are outside the generic row fill capture.
        local function paintHeader()
            local theme = section.Window.Theme
            local colors = section.Window.Appearance:Overrides("DataTable", options.ItemAppearance).Colors
            for _, button in headers do
                UI.StyleButton(
                    button,
                    colors.Control or theme:Color("Control", C.Control),
                    colors.Hover or theme:Color("Hover", C.Hover),
                    colors.Pressed or theme:Color("Pressed", C.Edge),
                    section.Window.Motion
                )
            end
        end
        section.Window.Appearance:Bind(scope, paintHeader)
        section.Window.Theme:BindColors(scope, { Control = true, Hover = true, Pressed = true }, paintHeader)
        for index = 1, count do
            local labels = {}
            local stripe = index % 2 == 0
            local background =
                UI.Frame(panel, 0, 90 + (index - 1) * 34, width, 33, if stripe then C.Control else C.Surface, 3)
            background.BackgroundTransparency = if stripe then 0.60 else 0.1
            for col, column in ipairs(columns) do
                -- Preserve the header inset in pixels when fullWidth stretches columns.
                local label = UI.Label(background, "", 0, 0, 0, 33, 15)
                if col == 1 then
                    label.FontFace = UI.Medium
                end
                label.Position = UDim2.new(column.X / width, column.Inset, 0, 0)
                label.Size = UDim2.new(column.Width / width, -2 * column.Inset, 0, 33)
                label.TextTruncate = Enum.TextTruncate.AtEnd
                labels[col] = label
            end
            cells[index] = { Root = background, Labels = labels }
        end
        refresh = pager(scope, panel, width, 180, count, function()
            return #filtered
        end, function(start)
            for index, slot in ipairs(cells) do
                local record = filtered[start + index - 1]
                slot.Root.Visible = record ~= nil
                if record then
                    for col, column in ipairs(columns) do
                        local value = record.Cells[column.Id]
                        slot.Labels[col].Text = if value == nil then "" else tostring(value)
                    end
                end
            end
        end, { Start = 90, Stride = 34 })
        function handle:SetRows(rows)
            if scope.closed or type(rows) ~= "table" or #rows > 5000 then
                return false, "Expected at most 5000 rows"
            end
            local nextRows = {}
            local columnTypes = {}
            for index, record in ipairs(rows) do
                if type(record) ~= "table" then
                    return false, "Invalid row"
                end
                local copy = {}
                local pieces = {}
                for columnIndex, column in ipairs(columns) do
                    local value = record[column.Id]
                    if value ~= nil and not scalar(value) then
                        return false, "Invalid cell"
                    end
                    copy[column.Id] = value
                    pieces[columnIndex] = if value == nil then "" else tostring(value)
                    if value ~= nil and columnTypes[columnIndex] ~= false then
                        columnTypes[columnIndex] = type(value) == "number"
                    end
                end
                table.insert(
                    nextRows,
                    { Cells = copy, Order = index, Search = string.lower(table.concat(pieces, " ")) }
                )
            end
            source = nextRows
            for index, column in ipairs(columns) do
                column.Numeric = columnTypes[index] == true
            end
            alignColumns()
            filter()
            return true
        end
        function handle:SetQuery(query)
            if scope.closed or type(query) ~= "string" then
                return false
            end
            search.Text = query
            if appliedQuery ~= string.lower(query) then
                filter()
            end
            return true
        end
        function handle:GetVisibleCount()
            return #filtered
        end
        function handle:Sort(column, reverse)
            if scope.closed or not ids[column] or type(reverse) ~= "boolean" then
                return false
            end
            sortKey, descending = column, reverse
            filter()
            return true
        end
        scope:Connect(search:GetPropertyChangedSignal("Text"), function()
            if appliedQuery ~= string.lower(search.Text) then
                filter()
            end
        end)
        assert(handle:SetRows(options.Rows or {}))
        return own(section, row, fullWidth(options, panel, width), panel, scope, handle)
    end

    function Controls.TreeView(section, options)
        local scope = Scope.new()
        local handle = {}
        local width, count = 210, 6
        local panel = UI.Frame(nil, 0, 0, width, 204)
        local nodes, lookup, expanded, visible = {}, {}, {}, {}
        local slots, refresh, selected = {}, nil, nil
        local arrows = {}
        local function flatten(list, depth)
            for _, node in ipairs(list) do
                table.insert(visible, { Node = node, Depth = depth })
                if expanded[node.Id] then
                    flatten(node.Children, depth + 1)
                end
            end
        end
        local function update(reset)
            table.clear(visible)
            flatten(nodes, 0)
            refresh(reset)
        end
        local start = 1
        for index = 1, count do
            local button = UI.Button(scope, panel, "", function()
                local record = visible[start + index - 1]
                if not record then
                    return
                end
                local node = record.Node
                if #node.Children > 0 then
                    expanded[node.Id] = not expanded[node.Id]
                    update(false)
                else
                    selected = node.Id
                    update(false)
                    call(options.Callback, selected)
                end
            end, width, 44)
            button.Position = UDim2.fromOffset(0, (index - 1) * 47)
            button.TextSize = 15
            UI.New("UIPadding", button, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
            button.TextXAlignment = Enum.TextXAlignment.Left
            button.TextTruncate = Enum.TextTruncate.AtEnd
            slots[index] = button
        end
        refresh = pager(scope, panel, width, 174, count, function()
            return #visible
        end, function(offset)
            start = offset
            for index, button in ipairs(slots) do
                local record = visible[offset + index - 1]
                button.Visible = record ~= nil
                if record then
                    local node = record.Node
                    local arrow = arrows[index]
                    local branch = #node.Children > 0
                    if branch and not arrow then
                        arrow = section.Window.Icons:CreateInterface(button, "lucide:chevron-down", C.Muted, 16)
                        if arrow then
                            arrow.Name = "TreeDisclosure"
                            arrow.Position = UDim2.new(0, -12, 0.5, 0)
                            arrows[index] = arrow
                            local function tint(colors)
                                UI.TintIcon(arrow, colors.MutedIcon or colors.Muted or C.Muted)
                            end
                            section.Window.Theme:BindColors(scope, { Muted = true, MutedIcon = true }, tint)
                            tint(section.Window.Theme.Colors)
                        end
                    end
                    if arrow then
                        arrow.Visible = branch
                        arrow.Rotation = if expanded[node.Id] then 0 else -90
                    end
                    button.UIPadding.PaddingLeft = UDim.new(0, 31 + math.min(84, record.Depth * 14))
                    button.Text = node.Title
                    button.FontFace = if node.Id == options.Current then UI.Bold else UI.Font
                    button.BackgroundTransparency = if selected == node.Id then 0.1 else 0.65
                end
            end
        end, { Start = 0, Stride = 47 })
        function handle:SetNodes(value)
            if scope.closed or type(value) ~= "table" then
                return false
            end
            local newLookup, total = {}, 0
            local function parse(list, depth)
                assert(type(list) == "table" and depth <= 16, "Invalid tree depth")
                local result = {}
                for _, node in ipairs(list) do
                    total += 1
                    assert(
                        total <= 2000
                            and type(node) == "table"
                            and type(node.Id) == "string"
                            and type(node.Title) == "string"
                            and not newLookup[node.Id],
                        "Invalid tree node"
                    )
                    local copy = { Id = node.Id, Title = node.Title }
                    newLookup[copy.Id] = copy
                    copy.Children = parse(node.Children or {}, depth + 1)
                    table.insert(result, copy)
                end
                return result
            end
            local ok, nextNodes = pcall(parse, value, 0)
            if not ok then
                return false, tostring(nextNodes)
            end
            nodes, lookup, selected = nextNodes, newLookup, nil
            table.clear(expanded)
            update(true)
            return true
        end
        function handle:SetExpanded(id, value)
            if scope.closed or not lookup[id] or type(value) ~= "boolean" then
                return false
            end
            expanded[id] = value
            update(false)
            return true
        end
        function handle:GetSelected()
            return selected
        end
        assert(handle:SetNodes(options.Nodes or {}))
        return own(section, row, fullWidth(options, panel, width), panel, scope, handle)
    end

    function Controls.CodeViewer(section, options)
        local settings = table.clone(options)
        settings.Persist = options.Persist == true
        local language = options.Language or "text"
        assert(language == "text" or language == "luau", "CodeViewer language must be text or luau")
        assert(options.OnCopy == nil or type(options.OnCopy) == "function", "OnCopy must be a function")
        local wrap = options.Wrap ~= false
        local numbers = options.LineNumbers == true
        local handle = make(section, settings, "", function(value)
            return if type(value) == "string" and #value <= 20000 then value else nil
        end)
        local panel = UI.New("ScrollingFrame", nil, {
            Size = UDim2.fromOffset(240, options.Height or 130),
            BorderSizePixel = 0,
            BackgroundColor3 = C.Window,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = if wrap then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY,
            ScrollingDirection = if wrap then Enum.ScrollingDirection.Y else Enum.ScrollingDirection.XY,
            ScrollBarThickness = 3,
        })
        UI.Round(panel, 7)
        local label = UI.Label(panel, "", 8, 4, if wrap then 224 else 0, 20, 12, C.Text)
        label.Name = "CodeText"
        label.Font = Enum.Font.Code
        label.TextWrapped = wrap
        label.TextYAlignment = Enum.TextYAlignment.Top
        label.AutomaticSize = if wrap then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY
        label.RichText = language == "luau" or numbers
        handle.Paint = function(value)
            label.Text = if label.RichText then CodeText.Render(value, language, numbers) else value
            panel.CanvasPosition = Vector2.zero
        end
        function handle:Copy()
            if self.Scope.closed or not options.OnCopy then
                return false, "No copy handler is available"
            end
            local ok, result = pcall(options.OnCopy, self:GetValue())
            if not ok or result == false then
                return false, if ok then "The copy handler rejected the value" else tostring(result)
            end
            return true
        end
        row(section, fullWidth(options, panel, 240), { panel }, handle.Scope, handle)
        handle.Paint(handle:GetValue())
        return handle
    end

    function Controls.Console(section, options)
        local capacity = options.Capacity or 100
        assert(
            type(capacity) == "number" and capacity % 1 == 0 and capacity >= 1 and capacity <= 200,
            "Expected 1–200 log entries"
        )
        local settings = table.clone(options)
        settings.Default = ""
        settings.Persist = false
        settings.Callback = nil
        settings.Language = "text"
        settings.LineNumbers = false
        local handle = Controls.CodeViewer(section, settings)
        local entries = {}
        local levels = { Debug = true, Info = true, Warning = true, Error = true }
        local query = ""
        local levelFilter
        local function paint()
            local selected = {}
            local size = 0
            for index = 1, #entries do
                local item = entries[index]
                if (not levelFilter or item.Level == levelFilter) and item.Search:find(query, 1, true) then
                    local line = "[" .. item.Level .. "] " .. item.Message
                    size += #line + 1
                    table.insert(selected, line)
                end
            end
            local first = 1
            while size > 20000 do
                size -= #selected[first] + 1
                first += 1
            end
            return handle:SetValue(table.concat(selected, "\n", first), true)
        end
        function handle:Append(level, message)
            if self.Scope.closed or not levels[level] or type(message) ~= "string" or #message > 512 then
                return false, "Expected a supported severity and a message of up to 512 bytes"
            end
            if #entries >= capacity then
                table.remove(entries, 1)
            end
            table.insert(entries, { Level = level, Message = message, Search = string.lower(message) })
            return paint()
        end
        function handle:SetFilter(text, level)
            if self.Scope.closed or type(text) ~= "string" or (level ~= nil and not levels[level]) then
                return false, "Expected a query and an optional severity"
            end
            query, levelFilter = string.lower(text), level
            return paint()
        end
        function handle:Clear()
            if self.Scope.closed then
                return false, "Component is destroyed"
            end
            table.clear(entries)
            return paint()
        end
        handle.Scope:Give(function()
            table.clear(entries)
        end)
        return handle
    end

    function Controls.Viewport(section, options)
        local scope = Scope.new()
        local panel, handle = Viewport.Create(scope, options)
        local props = table.clone(options)
        props.FullWidth = true
        return own(section, row, props, panel, scope, handle)
    end

    function Controls.ImageGallery(section, options)
        local scope = Scope.new()
        local handle = {}
        local width = 210
        local panel = UI.Frame(nil, 0, 0, width, 166)
        local image = UI.New("ImageLabel", panel, {
            Size = UDim2.fromOffset(width, 132),
            BackgroundColor3 = C.Surface,
            BorderSizePixel = 0,
            ScaleType = Enum.ScaleType.Fit,
        })
        UI.Round(image, 8)
        local images = {}
        local refresh = pager(scope, panel, width, 138, 1, function()
            return #images
        end, function(index)
            image.Image = images[index] or ""
        end)
        function handle:SetImages(values)
            if scope.closed or type(values) ~= "table" or #values > 100 then
                return false
            end
            local result = {}
            for _, value in ipairs(values) do
                if type(value) == "number" and value > 0 and value < math.huge and value % 1 == 0 then
                    value = "rbxassetid://" .. tostring(value)
                end
                if type(value) ~= "string" or not value:match("^rbxassetid://%d+$") then
                    return false
                end
                table.insert(result, value)
            end
            images = result
            refresh(true)
            return true
        end
        assert(handle:SetImages(options.Images or {}))
        return own(section, row, fullWidth(options, panel, width), panel, scope, handle)
    end

    function Controls.Spinner(section, options)
        local handle = make(section, options, true, function(value)
            return if type(value) == "boolean" then value else nil
        end)
        local panel = UI.Frame(nil, 0, 0, 26, 26)
        local segments = {}
        for index = 1, 8 do
            local angle = (index - 1) * math.pi / 4
            local dot = UI.Frame(
                panel,
                13 + math.cos(angle) * 9,
                13 + math.sin(angle) * 9,
                4,
                4,
                section.Window.Theme.Colors.Accent,
                2
            )
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
            dot.BackgroundTransparency = (index - 1) / 9
            segments[index] = dot
        end
        local timer, phase = nil, 0
        local ancestors = {}
        local function shouldAnimate()
            if handle.Scope.closed or not handle:GetValue() or section.Window.ReducedMotion then
                return false
            end
            for _, ancestor in ipairs(ancestors) do
                if not ancestor.Visible then
                    return false
                end
            end
            return true
        end
        local function tick()
            timer = nil
            if not shouldAnimate() then
                return
            end
            phase = (phase + 1) % 8
            for index, dot in ipairs(segments) do
                dot.BackgroundTransparency = ((index + phase) % 8) / 9
            end
            timer = task.delay(0.12, tick)
        end
        local function stop()
            if timer then
                pcall(task.cancel, timer)
                timer = nil
            end
        end
        local function syncAnimation()
            if not shouldAnimate() then
                stop()
            elseif not timer then
                tick()
            end
        end
        handle.Paint = function(active)
            panel.Visible = active
            syncAnimation()
        end
        handle.Scope:Give(stop)
        section.Window:BindMotion(handle.Scope, syncAnimation)
        section.Window.Theme:Bind(handle.Scope, function(accent)
            for _, dot in ipairs(segments) do
                dot.BackgroundColor3 = accent
            end
        end)
        row(section, options, { panel }, handle.Scope, handle)
        local ancestor = panel.Parent
        while ancestor and ancestor:IsA("GuiObject") do
            table.insert(ancestors, ancestor)
            handle.Scope:Connect(ancestor:GetPropertyChangedSignal("Visible"), syncAnimation)
            ancestor = ancestor.Parent
        end
        handle.Paint(handle:GetValue())
        return handle
    end

    local function state(section, options, isError)
        local scope = Scope.new()
        local handle = {}
        local panel = UI.Frame(nil, 0, 0, 166, 38)
        panel.AutomaticSize = Enum.AutomaticSize.Y
        local label = UI.Label(
            panel,
            options.Text or (if isError then "Unable to load" else "Nothing to display"),
            8,
            0,
            154,
            38,
            15,
            if isError then Color3.fromHex("E89A9C") else C.Muted
        )
        label.TextWrapped = true
        label.AutomaticSize = Enum.AutomaticSize.Y
        label.TextXAlignment = Enum.TextXAlignment.Right
        if isError then
            label.FontFace = UI.Medium
            local function paintError(colors)
                label.TextColor3 = colors.Error or Color3.fromHex("FFB3B9")
            end
            section.Window.Theme:BindColors(scope, { Error = true }, paintError)
            paintError(section.Window.Theme.Colors)
        end
        function handle:SetText(text)
            if scope.closed or type(text) ~= "string" then
                return false
            end
            label.Text = text
            return true
        end
        return own(section, row, options, panel, scope, handle)
    end

    function Controls.EmptyState(section, options)
        return state(section, options, false)
    end

    function Controls.ErrorState(section, options)
        return state(section, options, true)
    end

    function Controls.Image(section, options)
        local scope = Scope.new()
        local handle = {}
        local image = UI.New("ImageLabel", nil, {
            Size = UDim2.fromOffset(180, 104),
            BorderSizePixel = 0,
            BackgroundColor3 = C.Surface,
            ScaleType = Enum.ScaleType.Fit,
        })
        UI.Round(image, 8)
        function handle:SetImage(value)
            if scope.closed then
                return false
            end
            if type(value) == "number" and value > 0 and value < math.huge and value % 1 == 0 then
                value = "rbxassetid://" .. tostring(value)
            end
            if type(value) ~= "string" or not value:match("^rbxassetid://%d+$") then
                return false, "Expected a Roblox image asset ID"
            end
            image.Image = value
            return true
        end
        if options.Image ~= nil then
            assert(handle:SetImage(options.Image))
        end
        return own(section, row, options, image, scope, handle)
    end

    function Controls.IconButton(section, options)
        assert(type(options.ButtonIcon) == "string" or type(options.ButtonIcon) == "number", "Expected ButtonIcon")
        assert(options.Callback == nil or type(options.Callback) == "function", "Expected Callback")
        local scope = Scope.new()
        local handle = { Disabled = false }
        local button = UI.Button(scope, nil, "", function()
            if not handle.Disabled then
                call(options.Callback)
            end
        end, 40, 32)
        local icons = section.Window.Icons
        local icon
        function handle:SetButtonIcon(id)
            if scope.closed then
                return false
            end
            local replacement = icons:CreateInterface(button, id, section.Window.Theme:Color("Icon", C.Text))
            if not replacement then
                return false, "Unknown icon"
            end
            if icon then
                icon:Destroy()
            end
            icon = replacement
            return true
        end
        assert(handle:SetButtonIcon(options.ButtonIcon))
        section.Window.Theme:BindColors(scope, { Icon = true, Text = true }, function(colors)
            UI.TintIcon(icon, colors.Icon or colors.Text or C.Text)
        end)
        return own(section, row, options, button, scope, handle)
    end
end
