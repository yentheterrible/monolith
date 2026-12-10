local UI = require(script.Parent.UI)
local Scope = require(script.Parent.Scope)
local Material = require(script.Parent.Material)
local Input = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local Dialog = {}

function Dialog.Open(window, options)
    if
        type(options) ~= "table"
        or type(options.Title) ~= "string"
        or options.Title == ""
        or (options.Description ~= nil and type(options.Description) ~= "string")
    then
        return nil, "Invalid dialog options"
    end
    if options.OnClose ~= nil and type(options.OnClose) ~= "function" then
        return nil, "OnClose must be a function"
    end
    local actions = options.Actions or { { Title = "OK", Id = "ok" } }
    if type(actions) ~= "table" or #actions < 1 or #actions > 3 then
        return nil, "Expected one to three dialog actions"
    end
    for _, action in ipairs(actions) do
        if
            type(action) ~= "table"
            or type(action.Title) ~= "string"
            or type(action.Id) ~= "string"
            or (action.Callback ~= nil and type(action.Callback) ~= "function")
        then
            return nil, "Invalid dialog action"
        end
    end
    local scope = Scope.new()
    local result = { Scope = scope }
    local function close(id)
        if scope.closed then
            return false
        end
        scope:Destroy()
        if options.OnClose then
            local ok, reason = pcall(options.OnClose, id)
            if not ok then
                warn("[Monolith] Dialog: " .. tostring(reason))
            end
        end
        return true
    end
    local release, reason = window:AcquireModal(function()
        close(nil)
    end)
    if not release then
        return nil, reason
    end
    window.Scope:Own(scope)
    scope:Give(release)
    function result:Close()
        return close(nil)
    end
    local ok, detail = pcall(function()
        local cover = UI.New("TextButton", window.Overlay, {
            Name = "DialogShield",
            Size = UDim2.fromScale(1, 1),
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = Color3.new(),
            BackgroundTransparency = 0.48,
            ZIndex = 30,
        })
        scope:Give(function()
            cover:Destroy()
        end)
        local body = options.Description or ""
        local bodyHeight = if body == ""
            then 0
            else math.ceil(TextService:GetTextSize(body, 15, Enum.Font.BuilderSans, Vector2.new(356, 10000)).Y) + 2
        local bodyVisible = math.min(128, bodyHeight)
        local footerY = 54 + bodyVisible + (if bodyHeight > 0 then 12 else 0)
        local panelHeight = footerY + 48
        local panel = UI.Frame(cover, 0, 0, 392, panelHeight, UI.Color.Surface, 13)
        panel.Name = "Dialog"
        panel.AnchorPoint = Vector2.new(0.5, 0.5)
        panel.Position = UDim2.fromScale(0.5, 0.5)
        panel.Active = true
        result.Root = panel
        window.Motion:Enter(scope, "Overlay", panel, UDim2.fromOffset(0, 5))
        Material.apply(panel, "Dialog", window.Material)
        local scale = UI.New("UIScale", panel, {})
        local function fit()
            local size = cover.AbsoluteSize
            scale.Scale = math.clamp(math.min((size.X - 24) / 392, (size.Y - 24) / panelHeight), 0.1, 1)
        end
        scope:Connect(cover:GetPropertyChangedSignal("AbsoluteSize"), fit)
        fit()
        local iconSlot, icon
        if options.Icon ~= nil then
            iconSlot = UI.Frame(panel, 16, 16, 22, 22)
            icon = window.Icons:CreateInterface(iconSlot, options.Icon, UI.Color.Text, 18)
            if not icon then
                iconSlot:Destroy()
            end
        end
        local title = UI.Label(panel, options.Title, if icon then 46 else 18, 10, if icon then 328 else 356, 36, 21)
        title.FontFace = UI.Semibold
        title.TextTruncate = Enum.TextTruncate.AtEnd
        local description
        if bodyHeight > 0 then
            local host = panel
            if bodyHeight > bodyVisible then
                host = UI.New("ScrollingFrame", panel, {
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(18, 49),
                    Size = UDim2.fromOffset(356, bodyVisible),
                    CanvasSize = UDim2.fromOffset(0, bodyHeight),
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 3,
                })
            end
            description = UI.Label(
                host,
                body,
                if host == panel then 18 else 0,
                if host == panel then 49 else 0,
                352,
                bodyHeight,
                15,
                UI.Color.Muted
            )
            description.TextWrapped = true
            description.TextYAlignment = Enum.TextYAlignment.Top
        end
        local function paint()
            title.TextColor3 = window.Theme:Color("Text", UI.Color.Text)
            if description then
                description.TextColor3 = window.Theme:Color("Muted", UI.Color.Muted)
            end
            UI.TintIcon(icon, window.Theme:Color("Icon", title.TextColor3))
        end
        window.Theme:BindColors(scope, { Text = true, Muted = true, Icon = true }, paint)
        paint()
        for i, action in ipairs(actions) do
            local button = UI.Button(scope, panel, action.Title, function()
                if close(action.Id) and action.Callback then
                    local ran, message = pcall(action.Callback)
                    if not ran then
                        warn("[Monolith] Dialog action: " .. tostring(message))
                    end
                end
            end, 112, 34)
            if #actions == 1 or action.Id == "ok" then
                local theme = window.Theme
                local accent = theme.Colors.Accent
                button.TextColor3 = theme:Color("AccentForeground", UI.Color.Window)
                UI.StyleButton(
                    button,
                    accent,
                    theme:Color("AccentHover", accent),
                    theme:Color("AccentPressed", accent),
                    window.Motion
                )
            end
            button.TextTruncate = Enum.TextTruncate.AtEnd
            UI.ButtonIcon(window.Icons, button, action.Icon, button.TextColor3)
            button.Position = UDim2.fromOffset(374 - (#actions - i + 1) * 112 - (#actions - i) * 8, footerY)
        end
        scope:Connect(Input.InputBegan, function(input)
            if input.KeyCode == Enum.KeyCode.Escape and options.Dismissible ~= false then
                close(nil)
            end
        end)
    end)
    if not ok then
        scope:Destroy()
        return nil, tostring(detail)
    end
    return result
end

return Dialog
