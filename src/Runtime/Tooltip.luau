local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local Material = require(script.Parent.Material)

local Tooltip = {}

function Tooltip.Attach(window, anchor, options)
    if window.Scope.closed or window.Destroying then
        return nil, "Window is destroyed"
    end
    if typeof(anchor) ~= "Instance" or not anchor:IsA("GuiObject") or not anchor:IsDescendantOf(window.Root) then
        return nil, "Expected a GUI anchor inside the window"
    end
    if type(options) == "string" then
        options = { Text = options }
    end
    if type(options) ~= "table" or type(options.Text) ~= "string" or #options.Text == 0 or #options.Text > 240 then
        return nil, "Expected tooltip text of 1–240 bytes"
    end
    local delay = options.Delay or 0.4
    if type(delay) ~= "number" or not (delay >= 0 and delay <= 5) then
        return nil, "Expected a tooltip delay from 0 to 5 seconds"
    end

    local scope = Scope.new()
    window.Scope:Own(scope)
    local handle = {}
    local text = options.Text
    local visible, timer
    local hovered, selected = false, false
    local function hide()
        if timer then
            task.cancel(timer)
            timer = nil
        end
        if visible then
            visible:Destroy()
            visible = nil
        end
        if window.Tooltip == hide then
            window.Tooltip = nil
        end
    end
    local function canShow()
        if scope.closed or window.Modal or window.Popup or not window:IsFocused() then
            return false
        end
        local item = anchor
        while item and item:IsA("GuiObject") do
            if not item.Visible then
                return false
            end
            item = item.Parent
        end
        return anchor:IsDescendantOf(window.Root)
    end
    function handle:Show()
        if not canShow() then
            return false
        end
        if window.Tooltip then
            window.Tooltip()
        end
        local owner = Scope.new()
        visible = owner
        window.Tooltip = hide
        local box = UI.Frame(window.Overlay, 0, 0, 220, 0, UI.Color.Surface, 6)
        box.Name = "MonolithTooltip"
        box.ZIndex = 8
        box.AutomaticSize = Enum.AutomaticSize.Y
        Material.apply(box, "Tooltip", window.Material)
        local label = UI.Label(box, text, 9, 0, 1, 28, 13)
        label.Size = UDim2.new(1, -18, 0, 28)
        local function paint()
            label.TextColor3 = window.Theme:Color("Text", UI.Color.Text)
        end
        window.Theme:BindColors(owner, { Text = true }, paint)
        paint()
        label.TextWrapped = true
        label.AutomaticSize = Enum.AutomaticSize.Y
        owner:Give(function()
            box:Destroy()
        end)
        local function position()
            if not canShow() then
                self:Hide()
                return
            end
            local viewport = window.Overlay.AbsoluteSize
            box.Visible = viewport.X > 20 and viewport.Y > 20
            if not box.Visible then
                return
            end
            local point, size = anchor.AbsolutePosition - window.Overlay.AbsolutePosition, anchor.AbsoluteSize
            box.Size = UDim2.fromOffset(math.min(220, viewport.X - 16), 0)
            local maxX = math.max(8, viewport.X - box.AbsoluteSize.X - 8)
            local maxY = math.max(8, viewport.Y - box.AbsoluteSize.Y - 8)
            local below = point.Y + size.Y + 6
            local y = if below <= maxY then below else point.Y - box.AbsoluteSize.Y - 6
            box.Position = UDim2.fromOffset(math.clamp(point.X, 8, maxX), math.clamp(y, 8, maxY))
        end
        owner:Connect(anchor:GetPropertyChangedSignal("AbsolutePosition"), position)
        owner:Connect(anchor:GetPropertyChangedSignal("AbsoluteSize"), position)
        owner:Connect(window.Overlay:GetPropertyChangedSignal("AbsoluteSize"), position)
        owner:Connect(box:GetPropertyChangedSignal("AbsoluteSize"), position)
        position()
        window.Motion:Enter(owner, "Overlay", box, UDim2.fromOffset(0, 3))
        return true
    end
    function handle:Hide()
        hide()
    end
    function handle:Destroy()
        scope:Destroy()
    end
    local function refresh()
        if not hovered and not selected then
            hide()
        elseif not visible and not timer then
            timer = task.delay(delay, function()
                timer = nil
                handle:Show()
            end)
        end
    end
    scope:Connect(anchor.MouseEnter, function()
        hovered = true
        refresh()
    end)
    scope:Connect(anchor.MouseLeave, function()
        hovered = false
        refresh()
    end)
    scope:Connect(anchor.SelectionGained, function()
        selected = true
        refresh()
    end)
    scope:Connect(anchor.SelectionLost, function()
        selected = false
        refresh()
    end)
    local item = anchor
    while item and item:IsA("GuiObject") do
        local ancestor = item
        scope:Connect(ancestor:GetPropertyChangedSignal("Visible"), function()
            if not ancestor.Visible then
                hovered, selected = false, false
                hide()
            end
        end)
        item = item.Parent
    end
    scope:Connect(anchor.Destroying, function()
        handle:Destroy()
    end)
    scope:Connect(anchor.AncestryChanged, function()
        if not anchor:IsDescendantOf(window.Root) then
            handle:Destroy()
        end
    end)
    scope:Give(hide)
    return handle
end

return Tooltip
