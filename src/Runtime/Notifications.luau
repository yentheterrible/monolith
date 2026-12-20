local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local Material = require(script.Parent.Material)
local Mobile = require(script.Parent.Mobile)
local C = UI.Color
local drawSymbol = require(script.Parent.Symbols)
local TextService = game:GetService("TextService")

local Notifications = {}
Notifications.__index = Notifications

local colors = {
    Info = C.Accent,
    Success = Color3.fromHex("80C8AB"),
    Warning = Color3.fromHex("E5BF82"),
    Error = Color3.fromHex("ECA0A7"),
}

function Notifications.new(window)
    local self = setmetatable({
        Window = window,
        Active = {},
        Exits = {},
        Queue = {},
        History = {},
        Closed = false,
    }, Notifications)
    window.Scope:Give(function()
        self:Destroy()
    end)
    window.Scope:Connect(window.Overlay:GetPropertyChangedSignal("AbsoluteSize"), function()
        self:_advance()
    end)
    window.Scope:Connect(window.Surface:GetPropertyChangedSignal("Visible"), function()
        self:_layout()
    end)
    window.Scope:Connect(window.Overlay:GetPropertyChangedSignal("Visible"), function()
        self:_layout()
    end)
    local function reposition()
        if self.Closed or #self.Active == 0 or self.PendingLayout then
            return
        end
        self.PendingLayout = true
        task.defer(function()
            self.PendingLayout = false
            if not self.Closed then
                self:_layout()
            end
        end)
    end
    window.Scope:Connect(window.Root:GetPropertyChangedSignal("AbsolutePosition"), reposition)
    window.Scope:Connect(window.Root:GetPropertyChangedSignal("AbsoluteSize"), reposition)
    self.Reposition = reposition
    return self
end

function Notifications:_limit()
    local bounds = self.Window.Overlay.AbsoluteSize
    if
        bounds.X > 0
        and (
            bounds.X < 400
            or (Mobile.IsTouch() and (bounds.Y < 560 or bounds.X - self.Window.Root.AbsoluteSize.X < 680))
        )
    then
        return 1
    end
    return if bounds.X > 0 and bounds.X < 640 then 2 else 3
end

-- Keep the toast in overlay coordinates. The transient group covers the
-- right-hand stack and its shadow, and is released once the fade finishes.
local function transitionGroup(item)
    if not item.Group then
        local panel = item.Panel
        local edge = panel.AnchorPoint.Y
        local group = UI.New("CanvasGroup", panel.Parent, {
            Name = "NotificationTransition",
            ZIndex = panel.ZIndex,
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, edge),
            Position = UDim2.fromScale(1, edge),
            Size = UDim2.fromOffset(
                384 + math.max(0, -panel.Position.X.Offset - 4),
                math.abs(panel.Position.Y.Offset) + item.Height + 48
            ),
        })
        panel.Parent = group
        item.Group = group
    end
    return item.Group
end

local function unwrap(item)
    if item.Group then
        item.Panel.Parent = item.Group.Parent
        item.Group:Destroy()
        item.Group = nil
    end
end

function Notifications:_exit(item)
    local window = self.Window
    local panel = item.Panel
    if
        self.Clearing
        or not panel
        or not item.Position
        or not panel.Visible
        or (item.Group and item.Group.GroupTransparency == 1)
        or not window.Surface.Visible
        or not window.Overlay.Visible
        or not window.Motion:Enabled("Overlay")
    then
        return
    end

    -- Release the handle, timer and input now. Only the inert visual survives.
    local group = transitionGroup(item)
    -- Keep any in-flight vertical reflow synchronized with its neighbors.
    local exit = item.Visual
    item.Visual = nil
    self.Exits[exit] = true
    group.Interactable = false
    for _, child in panel:GetChildren() do
        if child:IsA("GuiButton") then
            child.Selectable = false
            child.Interactable = false
        end
    end
    item.Panel = nil
    item.Group = nil
    exit:Give(function()
        self.Exits[exit] = nil
        group:Destroy()
    end)
    window.Motion:Play(exit, "Overlay", group, {
        Position = group.Position + UDim2.fromOffset(12, 0),
        GroupTransparency = 1,
    }, function()
        exit:Destroy()
        self:_advance()
    end)
end

-- Rank a fixed set of placements on layout changes only. Ignore hidden pages
-- and clipped rows. Explicit protected controls take precedence over chrome.
local function placement(window, active, limit, bounds, width, height, preferredTop)
    local origin = window.Overlay.AbsolutePosition
    local root = window.Root
    local p, size = root.AbsolutePosition - origin, root.AbsoluteSize
    local center = math.round((bounds.X - width) / 2)
    local far = bounds.X - width - 16
    local choices = {}
    local function add(x, top, gap)
        x = math.clamp(x, 8, math.max(8, bounds.X - width - 8))
        local y = if top then gap else bounds.Y - gap - height
        if y < 7 or y + height > bounds.Y - 7 then
            return
        end
        table.insert(choices, { X = x, Y = y, Top = top, Gap = gap, Cost = 0 })
    end
    if preferredTop then
        add(center, true, 8)
    end
    add(far, false, 16)
    add(far, true, 16)
    add(math.round(p.X + size.X * 0.6 - width / 2), true, 12)
    add(center, true, 10)
    add(16, false, 16)
    add(16, true, 16)
    add(center, false, 10)
    local function protect(x, y, w, h, weight)
        for _, c in choices do
            if c.X < x + w + 4 and c.X + width > x - 4 and c.Y < y + h + 4 and c.Y + height > y - 4 then
                c.Cost += weight
            end
        end
    end
    for i, item in ipairs(active) do
        if i > limit then
            break
        end
        local avoid = item.Avoid
        if avoid and avoid.Parent and avoid.Visible then
            local offset = avoid.AbsolutePosition - origin
            protect(offset.X, offset.Y, avoid.AbsoluteSize.X, avoid.AbsoluteSize.Y, 100000)
        end
    end
    local first = choices[1]
    if not first or (first.Cost == 0 and (first.X >= p.X + size.X + 4 or first.Y >= p.Y + size.Y + 4)) then
        return preferredTop, if preferredTop then center else 16, if preferredTop then 8 else 16
    end
    UI.VisitContent(window, bounds, protect)
    if preferredTop then
        for _, choice in choices do
            if not choice.Top then
                choice.Cost += 8
            end
        end
    end
    local best = first
    for _, choice in choices do
        if choice.Cost < best.Cost then
            best = choice
        end
    end
    return best.Top, bounds.X - best.X - width, best.Gap
end

function Notifications:_layout()
    if #self.Active == 0 then
        return
    end
    -- A shield owns input for the whole window. Keep pending alerts and their
    -- remaining lifetimes intact until the popup or modal releases that input.
    if self.Window.Modal or self.Window.Popup or not self.Window.Overlay.Visible or not self.Window.Surface.Visible then
        for _, item in ipairs(self.Active) do
            item.Pinned = nil
            item.Panel.Visible = false
            if item.UpdateTimer then
                item.UpdateTimer(false)
            end
        end
        return
    end
    local bounds = self.Window.Overlay.AbsoluteSize
    local limit = self:_limit()
    -- Defer handoffs until the user releases the original target, even
    -- when a different pointer ends or a sibling expires during the press.
    for _, item in ipairs(self.Active) do
        if item.Pinned then
            return
        end
    end
    local height = 0
    local pending = math.max(0, #self.Active - limit) + #self.Queue
    local leaving = next(self.Exits) ~= nil
    for index, item in ipairs(self.Active) do
        local visible = index <= limit and (not leaving or item.Panel.Visible)
        item.Panel.Visible = visible
        item.ShowCount(if index == 1 then pending else 0)
        if item.UpdateTimer then
            item.UpdateTimer(visible)
        end
        if index <= limit then
            height += item.Height + 8
        end
    end
    -- Keep the departing slot clear until it is transparent.
    if leaving then
        return
    end
    local floating = self.Window.Launcher and self.Window.Launcher.Floating
    local launcher = floating and floating.Button
    local top = false
    local available = bounds.Y - 32
    if launcher and launcher.Visible then
        local offset = launcher.AbsolutePosition.Y - self.Window.Overlay.AbsolutePosition.Y
        local above = offset - 28
        local below = bounds.Y - offset - launcher.AbsoluteSize.Y - 28
        top = above >= below
        available = math.min(available, math.max(above, below))
    end
    local scale = math.clamp(math.min((bounds.X - 32) / 320, available / height), 0.1, 1)
    local inset, right = 16, 16
    if not (launcher and launcher.Visible) then
        local short = Mobile.IsTouch() and bounds.Y < 560 and bounds.X > bounds.Y
        top, right, inset = placement(self.Window, self.Active, limit, bounds, 320 * scale, (height - 8) * scale, short)
    end
    local y = if top then inset else -inset
    local drift = 0
    local motion = self.Window.Motion
    for index, item in ipairs(self.Active) do
        if index <= limit then
            item.Scale.Scale = scale
            local edge = if top then 0 else 1
            local panel = item.Panel
            local position = UDim2.new(1, -right, edge, y)
            local flipped = panel.AnchorPoint.Y ~= edge
            panel.AnchorPoint = Vector2.new(1, edge)
            if item.Position and flipped then
                -- Switching launcher sides changes the coordinate origin.
                motion:Cancel(panel)
                if item.Group then
                    motion:Cancel(item.Group)
                    unwrap(item)
                end
                panel.Position = position
            elseif not item.Position then
                panel.Position = position
                if motion:Enabled("Overlay") and self.Window.Surface.Visible and self.Window.Overlay.Visible then
                    -- Follow the preceding toast from its current location during a queue handoff.
                    panel.Position += UDim2.fromOffset(12, drift)
                    local group = transitionGroup(item)
                    group.GroupTransparency = 1
                    motion:Play(item.Scope, "Overlay", group, { GroupTransparency = 0 }, function()
                        unwrap(item)
                    end)
                    motion:Play(item.Visual, "Overlay", panel, { Position = position })
                end
            elseif item.Position ~= position then
                motion:Play(item.Visual, "Overlay", panel, { Position = position })
            end
            item.Position = position
            drift = panel.Position.Y.Offset - position.Y.Offset
            y += (item.Height * scale + 8) * (if top then 1 else -1)
        end
    end
end

function Notifications:_mount(item)
    local window = self.Window
    local scope = item.Scope
    local symbol = if item.Kind == "Success" then "lucide:check" elseif item.Kind ~= "Info" then item.Kind else nil
    local textLeft = if item.Icon or symbol then 44 else 22
    local textWidth = 266 - textLeft
    local body = if item.Description == ""
        then 0
        else math.min(
            52,
            math.ceil(
                TextService:GetTextSize(item.Description, 14, Enum.Font.BuilderSans, Vector2.new(textWidth, 1000)).Y
            ) + 3
        )
    local actionHeight = if Mobile.IsTouch() then 44 else 32
    local contentHeight = 46 + body + (if item.Action then actionHeight + 10 else 0)
    item.Height = math.max(58, contentHeight + (if item.Progress ~= nil then 8 else 0))
    local panel = UI.Frame(window.Overlay, 0, 0, 320, item.Height, C.Surface, 10)
    item.Panel = panel
    item.Visual = Scope.new()
    -- Promote queued handles immediately, but keep the next panel and its timer
    -- hidden while the previous visual finishes leaving.
    panel.Visible = false
    panel.Name = "MonolithNotification"
    panel.AnchorPoint = Vector2.new(1, 1)
    panel.ZIndex = 2
    scope:Give(function()
        if item.Visual then
            item.Visual:Destroy()
            item.Visual = nil
            local root = item.Group or panel
            root:Destroy()
            item.Group = nil
            item.Panel = nil
        end
        item.Scale = nil
    end)
    Material.apply(panel, "Notification", window.Material)
    item.Scale = UI.New("UIScale", panel, {})
    local color = if item.Kind == "Info" then window.Theme.Colors.Accent else colors[item.Kind]
    local iconSlot = if item.Icon or symbol then UI.Frame(panel, 15, 10, 24, 24) else nil
    local icon = iconSlot and item.Icon and window.Icons:CreateInterface(iconSlot, item.Icon, color, 16)
    if iconSlot and not icon and symbol then
        icon = drawSymbol(iconSlot, symbol, color, 17)
    end
    if iconSlot and not icon then
        iconSlot:Destroy()
        iconSlot = nil
        textLeft = 22
        textWidth = 266 - textLeft
    end
    local indicator = UI.Frame(panel, 8, 12, 3, 30, color, 2)
    local title = UI.Label(panel, item.Title, textLeft, 10, textWidth, 24, 17)
    title.FontFace = UI.Bold
    title.TextTruncate = Enum.TextTruncate.AtEnd
    local description = UI.Label(panel, item.Description, textLeft, 34, textWidth, body, 14, C.Muted)
    description.TextWrapped = true
    description.TextYAlignment = Enum.TextYAlignment.Top
    description.TextTruncate = Enum.TextTruncate.AtEnd
    local count = UI.Label(panel, "", 188, 10, 78, 24, 13, C.Muted)
    count.Name = "NotificationQueueCount"
    count.FontFace = UI.Medium
    count.TextXAlignment = Enum.TextXAlignment.Right
    count.Visible = false
    item.ShowCount = function(n)
        count.Visible = n > 0
        count.Text = if n > 0 then n .. " queued" else ""
        title.Size = UDim2.fromOffset(textWidth - (if n > 0 then 80 else 0), 24)
    end
    local close = UI.Button(scope, panel, "", function()
        item:Dismiss()
    end, 44, 44)
    close.Name = "Dismiss notification"
    close.BackgroundTransparency = 1
    local face = UI.Frame(close, 9, 9, 26, 26, nil, 8)
    local closeIcon = drawSymbol(face, "Close", C.Muted, 18)
    local function guard(button)
        local held, over, selected = false, false, false
        local function sync()
            if scope.closed or not item.Panel or not item.Panel.Visible then
                return
            end
            local pinned = held or over or selected
            if item.Pinned == button and not pinned then
                item.Pinned = nil
                -- Activated follows input release. Do not replace this button
                -- with a waiting error between those two events.
                task.defer(function()
                    if not scope.closed then
                        self:_advance()
                    end
                end)
            elseif pinned and not item.Pinned then
                item.Pinned = button
                if item.UpdateTimer then
                    item.UpdateTimer(false)
                end
                window.Motion:Cancel(panel)
                item.Position = panel.Position
            end
        end
        UI.BindPress(scope, button, function(down)
            held = down
            sync()
        end)
        scope:Connect(button.SelectionGained, function()
            selected = true
            sync()
        end)
        scope:Connect(button.SelectionLost, function()
            selected = false
            sync()
        end)
        if not Mobile.IsTouch() then
            scope:Connect(button.MouseEnter, function()
                over = true
                sync()
            end)
            scope:Connect(button.MouseLeave, function()
                over = false
                sync()
            end)
        end
    end
    guard(close)
    local hover, focused = false, false
    local function feedback()
        window.Motion:Play(scope, "Hover", face, {
            BackgroundTransparency = if hover or focused then 0.08 else 1,
        }, nil, close)
    end
    scope:Connect(close.MouseEnter, function()
        hover = true
        feedback()
    end)
    scope:Connect(close.MouseLeave, function()
        hover = false
        feedback()
    end)
    scope:Connect(close.SelectionGained, function()
        focused = true
        feedback()
    end)
    scope:Connect(close.SelectionLost, function()
        focused = false
        feedback()
    end)
    local track = UI.Frame(panel, 0, 0, 276, 4, C.Control, 2)
    track.Position = UDim2.new(0, 22, 1, -14)
    UI.Finish(track, window, true)
    local progress = UI.Frame(track, 0, 0, 0, 4, color, 2)
    local action
    local function paint()
        track.BackgroundColor3 = window.Theme:Color("Control", C.Control)
        UI.StyleButton(
            close,
            track.BackgroundColor3,
            window.Theme:Color("Hover", C.Hover),
            window.Theme:Color("Pressed", C.Edge),
            window.Motion,
            nil,
            face
        )
        if action then
            local text = window.Theme:Color("Text", C.Text)
            local accent = window.Theme:Color("Accent", C.Accent)
            action.TextColor3 = text
            UI.StyleButton(
                action,
                track.BackgroundColor3:Lerp(accent, 0.22),
                window.Theme:Color("Hover", C.Hover):Lerp(accent, 0.34),
                window.Theme:Color("Pressed", C.Edge):Lerp(accent, 0.14),
                window.Motion
            )
        end
        local tint =
            window.Theme:Color(item.Kind, if item.Kind == "Info" then window.Theme.Colors.Accent else colors[item.Kind])
        indicator.BackgroundColor3 = tint
        UI.TintIcon(icon, tint)
        UI.TintIcon(closeIcon, window.Theme:Color("MutedIcon", window.Theme:Color("Muted", C.Muted)))
        progress.BackgroundColor3 = tint
        count.TextColor3 = window.Theme:Color("Muted", C.Muted)
        title.TextColor3 = window.Theme:Color("Text", C.Text)
        description.TextColor3 = window.Theme:Color("Muted", C.Muted)
    end
    window.Theme:BindColors(scope, {
        Accent = true,
        Info = true,
        Control = true,
        Hover = true,
        Pressed = true,
        Success = true,
        Warning = true,
        Error = true,
        Text = true,
        Muted = true,
        MutedIcon = true,
    }, paint)
    paint()
    local function placeContent()
        local singleLine = body == 0 and not item.Action
        local center = if singleLine then (if track.Visible then 23 else 29) else 22
        title.Position = UDim2.fromOffset(textLeft, center - 12)
        count.Position = UDim2.fromOffset(188, center - 12)
        close.Position = UDim2.fromOffset(272, center - 22)
        if iconSlot then
            iconSlot.Position = UDim2.fromOffset(15, center - 12)
        end
        indicator.Position = UDim2.fromOffset(8, if singleLine then center - 15 else 12)
        local height = math.max(58, contentHeight + (if track.Visible then 8 else 0))
        if item.Height ~= height then
            item.Height = height
            panel.Size = UDim2.fromOffset(320, height)
            self:_layout()
        end
    end
    track.Visible = item.Progress ~= nil
    placeContent()
    item.PaintProgress = function()
        if track.Visible ~= (item.Progress ~= nil) then
            track.Visible = item.Progress ~= nil
            placeContent()
        end
        window.Motion:Play(scope, "Controls", progress, { Size = UDim2.fromScale(item.Progress or 0, 1) })
    end
    if track.Visible then
        item.PaintProgress()
    end
    if item.Action then
        action = UI.Button(scope, panel, item.Action.Text, function()
            local callback = item.Action.Callback
            item:Dismiss()
            local ok, reason = pcall(callback)
            if not ok then
                warn("[Monolith] Notification action: " .. tostring(reason))
            end
        end, 132, actionHeight)
        guard(action)
        action.Position = UDim2.fromOffset(166, 44 + body)
        action.TextTruncate = Enum.TextTruncate.AtEnd
        action.FontFace = UI.Medium
        action.TextSize = 15
        UI.New("UIPadding", action, { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
        paint()
    end
    item.ShowSuccess = function()
        if iconSlot then
            iconSlot:Destroy()
        end
        iconSlot = UI.Frame(panel, 15, 10, 24, 24)
        icon = drawSymbol(iconSlot, "lucide:check", colors.Success, 17)
        textLeft, textWidth = 44, 222
        title.Text = item.Title
        description.Text = ""
        body, contentHeight = 0, 46
        track.Visible = false
        paint()
        placeContent()
        self:_layout()
    end
    table.insert(self.Active, item)
    if item.Avoid then
        scope:Connect(item.Avoid:GetPropertyChangedSignal("AbsolutePosition"), self.Reposition)
        scope:Connect(item.Avoid:GetPropertyChangedSignal("AbsoluteSize"), self.Reposition)
    end
    if item.Duration > 0 then
        local timer, started
        local remaining = item.Duration
        item.UpdateTimer = function(visible)
            if visible and not timer then
                started = time()
                timer = task.delay(remaining, function()
                    timer = nil
                    item:Dismiss()
                end)
            elseif not visible and timer then
                remaining = math.max(0, remaining - (time() - started))
                task.cancel(timer)
                timer = nil
            end
        end
        scope:Give(function()
            item.UpdateTimer = nil
            if timer then
                pcall(task.cancel, timer)
                timer = nil
            end
        end)
    end
end

function Notifications:_advance()
    if self.Advancing then
        return
    end
    self.Advancing = true
    local limit = self:_limit()
    while not self.Closed and not self.Clearing and #self.Queue > 0 do
        local interrupt
        if #self.Active >= limit then
            -- One suspended slot lets a persistent stack surface an error
            -- without discarding a handle or consuming an active timer.
            if #self.Active > limit or self.Queue[1].Kind ~= "Error" then
                break
            end
            for i, current in ipairs(self.Active) do
                if current.Pinned or current.Duration > 0 then
                    interrupt = nil
                    break
                end
                if current.Kind ~= "Error" then
                    interrupt = i
                end
            end
            if not interrupt then
                break
            end
        end
        local item = table.remove(self.Queue, 1)
        local ok, reason = pcall(self._mount, self, item)
        if not ok then
            item.Error = tostring(reason)
            item:Dismiss()
        elseif interrupt then
            table.remove(self.Active)
            table.insert(self.Active, interrupt, item)
        end
    end
    self.Advancing = false
    self:_layout()
end

local function validProgress(value)
    return value == nil or (type(value) == "number" and value == value and value >= 0 and value <= 1)
end

function Notifications:Push(options)
    if self.Closed or self.Window.Scope.closed then
        return nil, "Window is destroyed"
    end
    if type(options) ~= "table" or type(options.Title) ~= "string" or options.Title == "" then
        return nil, "Notification requires a title"
    end
    local kind = options.Kind or "Info"
    local duration = if options.Duration == nil then 5 else options.Duration
    if
        type(kind) ~= "string"
        or not colors[kind]
        or type(duration) ~= "number"
        or duration ~= duration
        or duration < 0
        or duration > 3600
    then
        return nil, "Invalid notification kind or duration"
    end
    if options.Description ~= nil and type(options.Description) ~= "string" then
        return nil, "Invalid description"
    end
    if not validProgress(options.Progress) then
        return nil, "Progress must be between zero and one"
    end
    if
        options.Action ~= nil
        and (
            type(options.Action) ~= "table"
            or type(options.Action.Text) ~= "string"
            or type(options.Action.Callback) ~= "function"
        )
    then
        return nil, "Action requires Text and Callback"
    end
    if #self.Queue >= 32 then
        return nil, "Notification queue is full"
    end
    local manager = self
    local item = {
        Error = nil :: string?,
        Title = options.Title,
        Description = options.Description or "",
        Kind = kind,
        Icon = options.Icon,
        Avoid = if typeof(options.Avoid) == "Instance" and options.Avoid:IsA("GuiObject") then options.Avoid else nil,
        Duration = duration,
        Progress = options.Progress,
        Action = if options.Action then table.clone(options.Action) else nil,
        Scope = Scope.new(),
    }
    function item.SetProgress(notice, value)
        if notice.Scope.closed or notice.Completed or not validProgress(value) then
            return false
        end
        notice.Progress = value
        if notice.PaintProgress then
            notice.PaintProgress()
        end
        return true
    end
    -- Finish a progress-only task in its existing queue slot and retain its
    -- lifetime. An action must be dismissed explicitly by its owner.
    function item.Complete(notice, title)
        if notice.Scope.closed or notice.Progress == nil or notice.Action or type(title) ~= "string" or title == "" then
            return false
        end
        notice.Title, notice.Description, notice.Kind = title, "", "Success"
        notice.Progress, notice.Icon, notice.Completed = nil, nil, true
        if notice.Record then
            notice.Record.Title, notice.Record.Description, notice.Record.Kind = title, "", "Success"
        end
        if notice.ShowSuccess then
            notice.ShowSuccess()
        end
        return true
    end
    function item.Dismiss(notice)
        if notice.Scope.closed then
            return
        end
        for _, list in ipairs({ manager.Active, manager.Queue }) do
            local index = table.find(list, notice)
            if index then
                table.remove(list, index)
            end
        end
        manager:_exit(notice)
        notice.Scope:Destroy()
        notice.PaintProgress = nil
        notice.ShowCount, notice.ShowSuccess, notice.Record = nil, nil, nil
        notice.Action = nil
        notice.Pinned = nil
        notice.Avoid = nil
        manager:_advance()
    end
    -- Keep FIFO order within a priority. Never discard an accepted item.
    local index = #self.Queue + 1
    if kind == "Error" then
        while index > 1 and self.Queue[index - 1].Kind ~= "Error" do
            index -= 1
        end
    end
    table.insert(self.Queue, index, item)
    self:_advance()
    if item.Error then
        return nil, item.Error
    end
    item.Record = { Title = item.Title, Description = item.Description, Kind = item.Kind }
    table.insert(self.History, 1, item.Record)
    if #self.Active == 1 then
        self.Reposition()
    end
    if #self.History > 50 then
        table.remove(self.History)
    end
    return item
end

function Notifications:GetHistory()
    local result = {}
    for _, entry in ipairs(self.History) do
        table.insert(result, table.clone(entry))
    end
    return result
end

function Notifications:Clear()
    self.Clearing = true
    for exit in self.Exits do
        exit:Destroy()
    end
    for _, list in ipairs({ table.clone(self.Active), table.clone(self.Queue) }) do
        for _, item in ipairs(list) do
            item:Dismiss()
        end
    end
    self.Clearing = false
end

function Notifications:Destroy()
    if self.Closed then
        return
    end
    self.Closed = true
    self:Clear()
    table.clear(self.History)
end

return Notifications
