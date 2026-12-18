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
    return self
end

function Notifications:_limit()
    local bounds = self.Window.Overlay.AbsoluteSize
    if bounds.Y > 0 and bounds.Y < 560 and bounds.X > bounds.Y and Mobile.IsTouch() then
        return 1
    end
    return if bounds.X > 0 and bounds.X < 640 then 2 else 3
end

function Notifications:_layout()
    if #self.Active == 0 then
        return
    end
    local bounds = self.Window.Overlay.AbsoluteSize
    local limit = self:_limit()
    local height = 0
    for index, item in ipairs(self.Active) do
        local visible = index <= limit
        item.Panel.Visible = visible
        if item.UpdateTimer then
            item.UpdateTimer(visible and self.Window.Surface.Visible)
        end
        if index <= limit then
            height += item.Height + 8
        end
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
    local y = if top then 16 else -16
    for index, item in ipairs(self.Active) do
        if index <= limit then
            item.Scale.Scale = scale
            item.Panel.AnchorPoint = Vector2.new(1, if top then 0 else 1)
            local position = UDim2.new(1, -16, if top then 0 else 1, y)
            if not item.Position then
                item.Panel.Position = position
                self.Window.Motion:Enter(item.Scope, "Overlay", item.Panel, UDim2.fromOffset(5, 0))
            elseif item.Position ~= position then
                self.Window.Motion:Play(item.Scope, "Overlay", item.Panel, { Position = position })
            end
            item.Position = position
            y += (item.Height * scale + 8) * (if top then 1 else -1)
        end
    end
end

function Notifications:_mount(item)
    local window = self.Window
    local scope = item.Scope
    local body = if item.Description == ""
        then 0
        else math.min(
            52,
            math.ceil(TextService:GetTextSize(item.Description, 14, Enum.Font.BuilderSans, Vector2.new(240, 1000)).Y)
                + 3
        )
    local contentHeight = 42 + body + (if item.Action then 38 else 0)
    item.Height = math.max(58, contentHeight + (if item.Progress ~= nil then 8 else 0))
    local panel = UI.Frame(window.Overlay, 0, 0, 320, item.Height, C.Surface, 13)
    item.Panel = panel
    panel.Name = "MonolithNotification"
    panel.AnchorPoint = Vector2.new(1, 1)
    panel.ZIndex = 2
    scope:Give(function()
        panel:Destroy()
        item.Panel = nil
        item.Scale = nil
    end)
    Material.apply(panel, "Notification", window.Material)
    item.Scale = UI.New("UIScale", panel, {})
    local color = if item.Kind == "Info" then window.Theme.Colors.Accent else colors[item.Kind]
    local iconSlot = if item.Icon
        then UI.Frame(panel, 14, if body == 0 and not item.Action then 16 else 10, 24, 24)
        else nil
    local icon = iconSlot and window.Icons:CreateInterface(iconSlot, item.Icon, color, 16)
    if iconSlot and not icon then
        iconSlot:Destroy()
    end
    local indicator = UI.Frame(panel, 7, 12, 4, 30, color, 2)
    local title = UI.Label(
        panel,
        item.Title,
        if icon then 42 else 22,
        if body == 0 and not item.Action then 16 else 9,
        if icon then 226 else 245,
        24,
        17
    )
    title.FontFace = UI.Bold
    title.TextTruncate = Enum.TextTruncate.AtEnd
    local description =
        UI.Label(panel, item.Description, if icon then 42 else 22, 34, if icon then 226 else 238, body, 14, C.Muted)
    description.TextWrapped = true
    description.TextYAlignment = Enum.TextYAlignment.Top
    description.TextTruncate = Enum.TextTruncate.AtEnd
    local close = UI.Button(scope, panel, "", function()
        item:Dismiss()
    end, 44, 44)
    close.Name = "Dismiss notification"
    local closeIcon = drawSymbol(close, "Close", C.Muted, 14)
    close.Position = UDim2.fromOffset(270, if body == 0 and not item.Action then 6 else 0)
    close.BackgroundTransparency = 1
    local track = UI.Frame(panel, 26, item.Height - 13, 272, 4, C.Control, 2)
    track.Position = UDim2.new(0, 26, 1, -13)
    local progress = UI.Frame(track, 0, 0, 0, 4, color, 2)
    local action
    local function paint()
        track.BackgroundColor3 = window.Theme:Color("Control", C.Control)
        if action then
            action.TextColor3 = window.Theme:Color("Text", C.Text)
            UI.StyleButton(
                action,
                track.BackgroundColor3,
                window.Theme:Color("Hover", C.Hover),
                window.Theme:Color("Pressed", C.Edge),
                window.Motion
            )
        end
        local tint =
            window.Theme:Color(item.Kind, if item.Kind == "Info" then window.Theme.Colors.Accent else colors[item.Kind])
        indicator.BackgroundColor3 = tint
        UI.TintIcon(icon, tint)
        UI.TintIcon(closeIcon, window.Theme:Color("MutedIcon", window.Theme:Color("Muted", C.Muted)))
        progress.BackgroundColor3 = tint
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
    item.PaintProgress = function()
        track.Visible = item.Progress ~= nil
        local height = math.max(58, contentHeight + (if track.Visible then 8 else 0))
        if item.Height ~= height then
            item.Height = height
            panel.Size = UDim2.fromOffset(320, height)
            self:_layout()
        end
        window.Motion:Play(scope, "Controls", progress, { Size = UDim2.fromScale(item.Progress or 0, 1) })
    end
    item.PaintProgress()
    if item.Action then
        action = UI.Button(scope, panel, item.Action.Text, function()
            local callback = item.Action.Callback
            item:Dismiss()
            local ok, reason = pcall(callback)
            if not ok then
                warn("[Monolith] Notification action: " .. tostring(reason))
            end
        end, 132, 32)
        action.Position = UDim2.fromOffset(166, 36 + body)
        paint()
    end
    table.insert(self.Active, item)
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
    while not self.Closed and not self.Clearing and #self.Active < self:_limit() and #self.Queue > 0 do
        local item = table.remove(self.Queue, 1)
        local ok, reason = pcall(self._mount, self, item)
        if not ok then
            item.Error = tostring(reason)
            item:Dismiss()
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
        Duration = duration,
        Progress = options.Progress,
        Action = if options.Action then table.clone(options.Action) else nil,
        Scope = Scope.new(),
    }
    function item.SetProgress(notice, value)
        if notice.Scope.closed or not validProgress(value) then
            return false
        end
        notice.Progress = value
        if notice.PaintProgress then
            notice.PaintProgress()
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
        notice.Scope:Destroy()
        notice.PaintProgress = nil
        notice.Action = nil
        manager:_advance()
    end
    table.insert(self.Queue, item)
    self:_advance()
    if item.Error then
        return nil, item.Error
    end
    table.insert(self.History, 1, { Title = item.Title, Description = item.Description, Kind = item.Kind })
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
