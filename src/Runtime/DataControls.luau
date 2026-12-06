local UI = require(script.Parent.UI)
local Scope = require(script.Parent.Scope)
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
            if child:IsA("GuiObject") then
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

local function pager(scope, panel, width, y, size, getCount, paint)
    local page = 1
    local caption = UI.Label(panel, "", 44, y, width - 88, 30, 13, C.Muted)
    caption.TextXAlignment = Enum.TextXAlignment.Center
    local previous, nextButton
    local function update()
        local total = math.max(1, math.ceil(getCount() / size))
        page = math.clamp(page, 1, total)
        caption.Text = tostring(page) .. " / " .. tostring(total)
        previous.Interactable = page > 1
        nextButton.Interactable = page < total
        paint((page - 1) * size + 1)
    end
    previous = UI.Button(scope, panel, "‹", function()
        page -= 1
        update()
    end, 36, 30)
    previous.Position = UDim2.fromOffset(0, y)
    nextButton = UI.Button(scope, panel, "›", function()
        page += 1
        update()
    end, 36, 30)
    nextButton.Position = UDim2.fromOffset(width - 36, y)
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
            end, width, 24)
            button.Position = UDim2.fromOffset(0, (i - 1) * 27)
            button.TextSize = 13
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
        end, paint)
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
            table.insert(columns, table.clone(column))
        end
        local scope = Scope.new()
        local handle = {}
        local width, count = 250, 5
        local panel = UI.Frame(nil, 0, 0, width, 210)
        local search = UI.Entry(panel, "", 0, 0, width, 27)
        search.PlaceholderText = "Filter rows..."
        local source, filtered = {}, {}
        local columnWidth = width / #columns
        local sortKey, descending
        local headers, cells = {}, {}
        local refresh
        local function filter()
            table.clear(filtered)
            local query = string.lower(search.Text)
            for _, record in ipairs(source) do
                local pieces = {}
                for _, column in ipairs(columns) do
                    local value = record[column.Id]
                    table.insert(pieces, if value == nil then "" else tostring(value))
                end
                if string.find(string.lower(table.concat(pieces, " ")), query, 1, true) then
                    table.insert(filtered, record)
                end
            end
            if sortKey then
                table.sort(filtered, function(a, b)
                    local x, y = a[sortKey], b[sortKey]
                    if x == y then
                        return a._order < b._order
                    end
                    local less
                    local kinds = { ["nil"] = 1, boolean = 2, number = 3, string = 4 }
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
                headers[index].Text = column.Title
                    .. (if sortKey == column.Id then (if descending then " ↓" else " ↑") else "")
            end
            refresh(true)
        end
        for index, column in ipairs(columns) do
            local button = UI.Button(scope, panel, column.Title, function()
                if sortKey == column.Id then
                    descending = not descending
                else
                    sortKey = column.Id
                    descending = false
                end
                filter()
            end, columnWidth - 2, 25)
            button.Position = UDim2.fromOffset((index - 1) * columnWidth, 31)
            button.TextSize = 12
            button.TextTruncate = Enum.TextTruncate.AtEnd
            headers[index] = button
        end
        for index = 1, count do
            local labels = {}
            local background = UI.Frame(panel, 0, 60 + (index - 1) * 23, width, 22, C.Surface, 3)
            for col = 1, #columns do
                local label = UI.Label(background, "", (col - 1) * columnWidth + 3, 0, columnWidth - 6, 22, 12)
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
                        local value = record[column.Id]
                        slot.Labels[col].Text = if value == nil then "" else tostring(value)
                    end
                end
            end
        end)
        function handle:SetRows(rows)
            if scope.closed or type(rows) ~= "table" or #rows > 5000 then
                return false, "Expected at most 5000 rows"
            end
            local nextRows = {}
            for index, record in ipairs(rows) do
                if type(record) ~= "table" then
                    return false, "Invalid row"
                end
                local copy = { _order = index }
                for _, column in ipairs(columns) do
                    local value = record[column.Id]
                    if value ~= nil and not scalar(value) then
                        return false, "Invalid cell"
                    end
                    copy[column.Id] = value
                end
                table.insert(nextRows, copy)
            end
            source = nextRows
            filter()
            return true
        end
        function handle:SetQuery(query)
            if scope.closed or type(query) ~= "string" then
                return false
            end
            search.Text = query
            filter()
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
        scope:Connect(search:GetPropertyChangedSignal("Text"), filter)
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
            end, width, 25)
            button.Position = UDim2.fromOffset(0, (index - 1) * 28)
            button.TextSize = 13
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
                    local symbol = if #node.Children > 0 then (if expanded[node.Id] then "⌄ " else "› ") else "  "
                    button.Text = string.rep("  ", record.Depth) .. symbol .. node.Title
                    button.BackgroundTransparency = if selected == node.Id then 0.1 else 0.65
                end
            end
        end)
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
        local handle = make(section, settings, "", function(value)
            return if type(value) == "string" and #value <= 20000 then value else nil
        end)
        local panel = UI.New("ScrollingFrame", nil, {
            Size = UDim2.fromOffset(240, options.Height or 130),
            BorderSizePixel = 0,
            BackgroundColor3 = C.Window,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 3,
        })
        UI.Round(panel, 7)
        local label = UI.Label(panel, "", 8, 4, 224, 20, 12, C.Text)
        label.Font = Enum.Font.Code
        label.TextWrapped = true
        label.TextYAlignment = Enum.TextYAlignment.Top
        label.AutomaticSize = Enum.AutomaticSize.Y
        handle.Paint = function(value)
            label.Text = value
        end
        row(section, fullWidth(options, panel, 240), { panel }, handle.Scope, handle)
        handle.Paint(handle:GetValue())
        return handle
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
        local function tick()
            timer = nil
            if handle.Scope.closed or not handle:GetValue() then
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
        handle.Paint = function(active)
            stop()
            panel.Visible = active
            if active and not section.Window.ReducedMotion then
                tick()
            end
        end
        handle.Scope:Give(stop)
        section.Window:BindMotion(handle.Scope, function()
            handle.Paint(handle:GetValue())
        end)
        section.Window.Theme:Bind(handle.Scope, function(accent)
            for _, dot in ipairs(segments) do
                dot.BackgroundColor3 = accent
            end
        end)
        row(section, options, { panel }, handle.Scope, handle)
        handle.Paint(handle:GetValue())
        return handle
    end

    local function state(section, options, isError)
        local scope = Scope.new()
        local handle = {}
        local panel = UI.Frame(nil, 0, 0, 160, 38, C.Surface, 8)
        local label = UI.Label(
            panel,
            options.Text or (if isError then "Unable to load" else "Nothing to display"),
            8,
            0,
            144,
            38,
            13,
            if isError then Color3.fromHex("E89A9C") else C.Muted
        )
        label.TextWrapped = true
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
            local replacement = icons:CreateInterface(button, id, C.Text)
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
        return own(section, row, options, button, scope, handle)
    end
end
