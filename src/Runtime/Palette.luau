local Input = game:GetService("UserInputService")
local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local Material = require(script.Parent.Material)
local C = UI.Color

local Palette = {}
Palette.__index = Palette

local function score(query, value)
    value = string.lower(value)
    if query == "" then
        return 1
    end
    if value == query then
        return 300
    end
    local start = string.find(value, query, 1, true)
    if start then
        return if start == 1 then 240 else 160 - math.min(start, 80)
    end
    local cursor = 1
    local gaps = 0
    for index = 1, #query do
        local found = string.find(value, string.sub(query, index, index), cursor, true)
        if not found then
            return nil
        end
        gaps += found - cursor
        cursor = found + 1
    end
    return math.max(1, 70 - gaps)
end

function Palette.new(window)
    local self = setmetatable({
        Window = window,
        Commands = {},
        Favorites = {},
        Recent = {},
        Sequence = 0,
    }, Palette)
    window.Scope:Give(function()
        self:Close()
        table.clear(self.Commands)
        table.clear(self.Favorites)
        table.clear(self.Recent)
    end)
    return self
end

function Palette:Register(options)
    assert(not self.Window.Scope.closed, "Window is destroyed")
    assert(type(options) == "table" and type(options.Id) == "string" and options.Id ~= "", "Command requires Id")
    assert(
        type(options.Title) == "string" and options.Title ~= "" and type(options.Callback) == "function",
        "Command requires Title and Callback"
    )
    assert(not self.Commands[options.Id], "Duplicate command ID")
    for _, field in ipairs({ "Description", "Category", "Keywords" }) do
        assert(options[field] == nil or type(options[field]) == "string", "Invalid command " .. field)
    end
    local entry = table.clone(options)
    self.Commands[entry.Id] = entry
    return function()
        if self.Commands[entry.Id] == entry then
            self.Commands[entry.Id] = nil
            self.Favorites["command:" .. entry.Id] = nil
            self.Recent["command:" .. entry.Id] = nil
        end
    end
end

function Palette:_componentAvailable(handle)
    if
        not handle
        or handle.Scope.closed
        or not handle.Root
        or not handle.Root.Visible
        or handle.Disabled
        or handle.Searchable == false
    then
        return false
    end
    local section = handle.Section
    if not section or not self.Window.Navigation:Available(section.Tab) then
        return false
    end
    while section do
        if not section.Box and not section.Root.Visible then
            return false
        end
        section = section.ParentSection
    end
    return true
end

function Palette:Search(query)
    assert(type(query) == "string", "Expected search text")
    query = string.lower(string.match(query, "^%s*(.-)%s*$") or "")
    local results = {}
    local function add(kind, id, title, description, category, keywords)
        local relevance = score(query, title)
        local extra = score(query, id .. " " .. description .. " " .. category .. " " .. keywords)
        if extra then
            relevance = math.max(relevance or 0, math.floor(extra * 0.55))
        end
        if not relevance then
            return
        end
        local key = kind .. ":" .. id
        table.insert(results, {
            Id = id,
            Kind = kind,
            Key = key,
            Title = title,
            Description = description,
            Category = category,
            Score = relevance,
            Favorite = self.Favorites[key] == true,
            Recent = self.Recent[key] or 0,
        })
    end
    for id, command in pairs(self.Commands) do
        add(
            "command",
            id,
            command.Title,
            command.Description or "",
            command.Category or "Commands",
            command.Keywords or ""
        )
    end
    for id, handle in pairs(self.Window.Values) do
        if self:_componentAvailable(handle) then
            add(
                "component",
                id,
                handle.Root.Name,
                handle.SearchDescription or "",
                handle.Section.Tab.Title,
                handle.SearchKeywords or ""
            )
        end
    end
    table.sort(results, function(a, b)
        if a.Score ~= b.Score then
            return a.Score > b.Score
        end
        if a.Favorite ~= b.Favorite then
            return a.Favorite
        end
        if a.Recent ~= b.Recent then
            return a.Recent > b.Recent
        end
        if a.Title ~= b.Title then
            return a.Title < b.Title
        end
        return a.Key < b.Key
    end)
    return results
end

function Palette:SetFavorite(kind, id, enabled)
    if (kind ~= "command" and kind ~= "component") or type(id) ~= "string" or type(enabled) ~= "boolean" then
        return false
    end
    if enabled and not (if kind == "command" then self.Commands[id] else self.Window.Values[id]) then
        return false
    end
    self.Favorites[kind .. ":" .. id] = if enabled then true else nil
    return true
end

function Palette:Activate(kind, id)
    if self.Window.Scope.closed then
        return false, "Window is destroyed"
    end
    if type(id) ~= "string" or (kind ~= "command" and kind ~= "component") then
        return false, "Invalid result"
    end
    local command = self.Commands[id]
    if kind == "command" and not command then
        return false, "Command is unavailable"
    elseif kind == "component" and not self:_componentAvailable(self.Window.Values[id]) then
        return false, "Component is unavailable"
    end
    self:Close()
    if kind == "component" then
        local success, reason = self.Window:RevealComponent(id)
        if not success then
            return false, reason
        end
    else
        local success, accepted, reason = pcall(command.Callback)
        if not success or accepted == false then
            return false, tostring(if success then reason or "Command rejected" else accepted)
        end
    end
    if
        not self.Window.Scope.closed
        and (if kind == "command" then self.Commands[id] == command else self.Window.Values[id] ~= nil)
    then
        self.Sequence += 1
        self.Recent[kind .. ":" .. id] = self.Sequence
    end
    return true
end

function Palette:Close()
    local scope = self.OpenScope
    self.OpenScope = nil
    if scope then
        scope:Destroy()
    end
end

function Palette:Open()
    local window = self.Window
    if self.OpenScope then
        return true
    end
    if window.Scope.closed or window.Destroying then
        return false, "Window is destroyed"
    end
    local scope = Scope.new()
    local release, reason = window:AcquireModal(function()
        self:Close()
    end)
    if not release then
        return false, reason
    end
    self.OpenScope = scope
    window.Scope:Own(scope)
    scope:Give(release)
    local function build()
        local cover = UI.New("TextButton", window.Overlay, {
            Name = "CommandPaletteShield",
            Size = UDim2.fromScale(1, 1),
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.55,
            ZIndex = 30,
        })
        scope:Give(function()
            cover:Destroy()
        end)
        local panel = UI.Frame(cover, 0, 0, 540, 430, C.Surface, 16)
        panel.Name = "CommandPalette"
        panel.Position = UDim2.fromScale(0.5, 0.44)
        panel.AnchorPoint = Vector2.new(0.5, 0.5)
        panel.Active = true
        Material.apply(panel, "Palette", window.Material)
        local scale = UI.New("UIScale", panel, {})
        local search = UI.Entry(panel, "", 16, 16, 460, 44)
        search.Size = UDim2.new(1, -80, 0, 44)
        local closeButton = UI.Button(scope, panel, "×", function()
            self:Close()
        end, 44, 44)
        closeButton.Name = "ClosePalette"
        closeButton.Position = UDim2.new(1, -60, 0, 16)
        closeButton.TextSize = 22
        search.Name = "Search"
        search.TextSize = 18
        search.PlaceholderText = "Search commands and settings..."
        search.TextXAlignment = Enum.TextXAlignment.Left
        UI.New("UIPadding", search, { PaddingLeft = UDim.new(0, 39), PaddingRight = UDim.new(0, 12) })
        local iconSlot = UI.Frame(panel, 24, 26, 24, 24)
        local icon = window.Icons:CreateInterface(iconSlot, "lucide:search", C.Muted, 18)
        local label = UI.Label(panel, "Results", 20, 64, 450, 24, 13, C.Muted)
        label.Size = UDim2.new(1, -40, 0, 24)
        local list = UI.Frame(panel, 12, 92, 516, 288)
        list.Size = UDim2.new(1, -24, 0, 288)
        local footer = UI.Label(panel, "", 20, 386, 400, 36, 13, C.Muted)
        footer.Size = UDim2.new(1, -132, 0, 36)
        footer.TextTruncate = Enum.TextTruncate.AtEnd
        footer.Name = "Shortcuts"
        local keys = UI.Frame(panel, 20, 0, 348, 40)
        for i, pair in ipairs({ { "↑ ↓", "Navigate" }, { "Enter", "Open" }, { "Esc", "Close" } }) do
            local offset = ({ 0, 134, 242 })[i]
            local cap = UI.Frame(keys, offset, 8, 44, 24, C.Control, 6)
            UI.Label(cap, pair[1], 0, 0, 44, 24, 13).TextXAlignment = Enum.TextXAlignment.Center
            UI.Label(keys, pair[2], offset + 51, 0, 75, 40, 14, C.Muted)
        end
        local panelHeight = 430
        local destination
        local function fit()
            local size = cover.AbsoluteSize
            local compact = size.X > 0 and size.X < 640
            local width = if compact then math.clamp(size.X - 24, 320, 540) else 540
            panel.Size = UDim2.fromOffset(width, panelHeight)
            if size.X > 24 and size.Y > 24 then
                local factor = math.min(1, (size.X - 24) / width, (size.Y - 24) / panelHeight)
                scale.Scale = factor
                local half = panelHeight * factor / 2
                local center = math.clamp(size.Y * 0.44, half + 12, math.max(half + 12, size.Y - half - 12))
                local position = UDim2.fromScale(0.5, center / size.Y)
                if destination ~= position then
                    window.Motion:Cancel(panel)
                    destination = position
                    panel.Position = position
                end
            end
            local device = Input:GetLastInputType()
            local gamepad = string.find(device.Name, "Gamepad") ~= nil
            local touch = device == Enum.UserInputType.Touch or (Input.TouchEnabled and not Input.KeyboardEnabled)
            keys.Visible = not compact and not touch and not gamepad
            footer.Visible = not keys.Visible
            footer.Text = if gamepad then "A to open" elseif touch then "Tap a result to open" else "Enter to open"
        end
        scope:Connect(cover:GetPropertyChangedSignal("AbsoluteSize"), fit)
        scope:Connect(Input.LastInputTypeChanged, fit)
        fit()
        local rows = {}
        local results = {}
        local selected = 1
        local first = 1
        local function activate(index)
            local result = results[index]
            if result then
                local accepted, message = self:Activate(result.Kind, result.Id)
                if not accepted and not window.Scope.closed then
                    window:Notify({ Title = "Unable to open", Description = tostring(message), Kind = "Error" })
                end
            end
        end
        for index = 1, 6 do
            local button = UI.New("TextButton", list, {
                Size = UDim2.new(1, 0, 0, 46),
                Position = UDim2.fromOffset(0, (index - 1) * 48),
                BorderSizePixel = 0,
                BackgroundColor3 = C.Hover,
                AutoButtonColor = false,
                Text = "",
                Visible = false,
            })
            UI.Round(button, 7)
            local title = UI.Label(button, "", 12, 2, 340, 22, 15)
            title.Size = UDim2.new(0.7, -20, 0, 22)
            title.TextTruncate = Enum.TextTruncate.AtEnd
            local detail = UI.Label(button, "", 12, 24, 340, 18, 12, C.Muted)
            detail.Size = UDim2.new(0.7, -20, 0, 18)
            detail.TextTruncate = Enum.TextTruncate.AtEnd
            local category = UI.Label(button, "", 0, 0, 140, 46, 14, C.Muted)
            category.Position = UDim2.new(0.7, 0, 0, 0)
            category.Size = UDim2.new(0.3, -12, 0, 46)
            category.TextXAlignment = Enum.TextXAlignment.Right
            category.TextTruncate = Enum.TextTruncate.AtEnd
            local marker = UI.Frame(button, 2, 7, 3, 32, C.Accent, 2)
            rows[index] = { Marker = marker, Button = button, Title = title, Detail = detail, Category = category }
            scope:Connect(button.Activated, function()
                activate(first + index - 1)
            end)
        end
        local back, nextPage
        local function paint()
            first = math.clamp(first, math.max(1, selected - 5), math.max(1, selected))
            local visibleCount = math.max(1, math.min(6, #results - first + 1))
            local footerY = 92 + visibleCount * 48 + 2
            local paginated = #results > 6
            list.Size = UDim2.new(1, -24, 0, visibleCount * 48)
            footer.Position = UDim2.fromOffset(20, footerY)
            keys.Position = footer.Position
            footer.Size = UDim2.new(1, if paginated then -132 else -40, 0, 44)
            back.Position = UDim2.new(1, -104, 0, footerY)
            nextPage.Position = UDim2.new(1, -54, 0, footerY)
            back.Visible = paginated
            nextPage.Visible = paginated
            back.Interactable = first > 1
            nextPage.Interactable = first + 5 < #results
            back.TextTransparency = if back.Interactable then 0 else 0.6
            nextPage.TextTransparency = if nextPage.Interactable then 0 else 0.6
            panelHeight = footerY + 52
            fit()
            label.Text = if #results == 0
                then "No matching results"
                else string.format("Results  ·  %d–%d of %d", first, first + visibleCount - 1, #results)
            for index, row in ipairs(rows) do
                local result = results[first + index - 1]
                row.Button.Visible = result ~= nil
                if result then
                    row.Title.Text = result.Title
                    row.Detail.Text = result.Description
                    row.Title.Position = UDim2.fromOffset(12, if row.Detail.Text == "" then 12 else 2)
                    row.Category.Text = result.Category
                    row.Marker.Visible = first + index - 1 == selected
                    row.Title.FontFace = if row.Marker.Visible then UI.Bold else UI.Medium
                    row.Button.BackgroundTransparency = if row.Marker.Visible then 0 else 1
                end
            end
        end
        local function move(delta)
            if #results > 0 then
                selected = math.clamp(selected + delta, 1, #results)
                paint()
            end
        end
        back = UI.Button(scope, panel, "‹", function()
            first = math.max(1, first - 6)
            selected = first
            paint()
        end, 44, 44)
        back.Position = UDim2.new(1, -104, 0, 386)
        nextPage = UI.Button(scope, panel, "›", function()
            first = math.min(#results, first + 6)
            selected = first
            paint()
        end, 44, 44)
        nextPage.Position = UDim2.new(1, -54, 0, 386)
        for button, title in { [back] = "Previous results", [nextPage] = "Next results" } do
            button.Name = title
            local function hint()
                footer.Visible, keys.Visible = true, false
                footer.Text = title
            end
            scope:Connect(button.MouseEnter, hint)
            scope:Connect(button.MouseLeave, fit)
            scope:Connect(button.SelectionGained, hint)
            scope:Connect(button.SelectionLost, fit)
        end
        local function refresh()
            results = self:Search(search.Text)
            selected = 1
            first = 1
            paint()
        end
        scope:Connect(search:GetPropertyChangedSignal("Text"), refresh)
        scope:Connect(Input.InputBegan, function(input)
            if input.KeyCode == Enum.KeyCode.Escape then
                self:Close()
            elseif input.KeyCode == Enum.KeyCode.Down then
                move(1)
            elseif input.KeyCode == Enum.KeyCode.Up then
                move(-1)
            elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
                activate(selected)
            end
        end)
        scope:Connect(cover.Activated, function(input)
            local point = input.Position
            local origin = panel.AbsolutePosition
            local size = panel.AbsoluteSize
            if
                point.X < origin.X
                or point.X >= origin.X + size.X
                or point.Y < origin.Y
                or point.Y >= origin.Y + size.Y
            then
                self:Close()
            end
        end)
        UI.BindOverlay(scope, panel, window)
        local function tint(colors)
            UI.TintIcon(icon, colors.MutedIcon or colors.Muted or C.Muted)
            for _, row in ipairs(rows) do
                row.Marker.BackgroundColor3 = colors.Accent
            end
        end
        window.Theme:BindColors(scope, { Accent = true, Muted = true, MutedIcon = true }, tint)
        tint(window.Theme.Colors)
        refresh()
        window.Motion:Enter(scope, "Dialog", panel, UDim2.fromOffset(0, 5))
        task.defer(function()
            if not scope.closed and not (Input.TouchEnabled and not Input.KeyboardEnabled) then
                search:CaptureFocus()
            end
        end)
    end
    local ok, detail = pcall(build)
    if not ok then
        self:Close()
        return false, tostring(detail)
    end
    return true
end

return Palette
