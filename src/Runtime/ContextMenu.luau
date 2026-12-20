local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local UI = require(script.Parent.UI)

local ContextMenu = {}

function ContextMenu.Open(window, anchor, options)
    if window.Scope.closed or window.Destroying or not window:IsVisible() then
        return nil, "Expected a visible window"
    end
    if typeof(anchor) ~= "Instance" or not anchor:IsA("GuiObject") or not anchor:IsDescendantOf(window.Root) then
        return nil, "Expected a GUI anchor inside the window"
    end
    local supplied = type(options) == "table" and options.Actions
    if type(supplied) ~= "table" or #supplied == 0 or #supplied > 12 then
        return nil, "Expected 1–12 context actions"
    end
    local actions = {}
    for index = 1, #supplied do
        local action = supplied[index]
        if
            type(action) ~= "table"
            or type(action.Title) ~= "string"
            or action.Title == ""
            or type(action.Callback) ~= "function"
            or (action.Selected ~= nil and type(action.Selected) ~= "boolean")
            or (action.Disabled ~= nil and type(action.Disabled) ~= "boolean")
        then
            return nil, "Invalid context action at index " .. index
        end
        actions[index] = table.clone(action)
    end

    local previouslySelected = Gui.SelectedObject
    local panel, scope, finish
    local closing = false
    local function close(animated)
        if scope.closed or closing then
            return
        end
        closing = true
        local selection = Gui.SelectedObject
        local restore = selection and selection:IsDescendantOf(panel)
        window:UntrackPopup(close)
        finish(animated)
        if restore and previouslySelected and previouslySelected.Parent and window:IsFocused() then
            Gui.SelectedObject = previouslySelected
        end
    end
    local height = if window.Compact or Input.TouchEnabled then 44 else 36
    panel, scope, finish = UI.Popup(window.Overlay, anchor, 224, #actions * height + 12, function()
        close(true)
    end, window.Material, "ContextMenu", window.Motion)
    window.Scope:Own(scope)
    panel.Name = "MonolithContextMenu"
    if not window:TrackPopup(close) then
        close()
        return nil, "Context menu could not open"
    end
    scope:Connect(anchor.Destroying, close)
    scope:Connect(anchor.AncestryChanged, function()
        if not anchor:IsDescendantOf(window.Root) then
            close()
        end
    end)
    local enabled = {}
    local handlers = {}
    local selectedPaint = {}
    for index, action in ipairs(actions) do
        local function activate()
            if scope.closed or closing or action.Disabled then
                return
            end
            close(true)
            local ok, reason = pcall(action.Callback)
            if not ok then
                warn("[Monolith] Context action: " .. tostring(reason))
            end
        end
        local button = UI.Button(scope, panel, action.Title, activate, 212, height - 2)
        button.Position = UDim2.fromOffset(6, 6 + (index - 1) * height)
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.TextTruncate = Enum.TextTruncate.AtEnd
        UI.New(
            "UIPadding",
            button,
            { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, if action.Selected then 32 else 9) }
        )
        if action.Selected then
            local mark = UI.Label(button, "✓", 0, 0, 20, height - 2, 17)
            mark.Name = "SelectionMark"
            mark.Position = UDim2.new(1, 6, 0, 0)
            mark.TextXAlignment = Enum.TextXAlignment.Center
            button.FontFace = UI.Medium
            local function paint()
                button.BackgroundColor3 = window.Theme:Color("Selected", UI.Color.Hover)
                button.TextColor3 = window.Theme:Color("SelectedText", UI.Color.Text)
                mark.TextColor3 = button.TextColor3
            end
            table.insert(selectedPaint, paint)
        end
        button.Interactable = not action.Disabled
        button.Selectable = not action.Disabled
        if action.Disabled then
            button.TextTransparency = if action.Selected then 0 else 0.45
        else
            table.insert(enabled, button)
            handlers[button] = activate
        end
    end
    UI.BindOverlay(scope, panel, window)
    for _, repaint in ipairs(selectedPaint) do
        window.Theme:BindColors(scope, nil, repaint)
        repaint()
    end
    if #enabled > 0 then
        -- Keep native gamepad selection on actionable rows, including at the ends.
        for index, button in ipairs(enabled) do
            button.NextSelectionUp = enabled[(index - 2) % #enabled + 1]
            button.NextSelectionDown = enabled[index % #enabled + 1]
        end
        local cursor
        local function focus(index)
            cursor = index
            Gui.SelectedObject = enabled[index]
        end
        if previouslySelected == anchor then
            focus(1)
        end
        scope:Connect(Input.InputBegan, function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard or Input:GetFocusedTextBox() then
                return
            end
            local key = input.KeyCode
            if key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
                local direction = if key == Enum.KeyCode.Up then -1 else 1
                focus(
                    if cursor then (cursor - 1 + direction) % #enabled + 1 else (if direction > 0 then 1 else #enabled)
                )
            elseif cursor and (key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter) then
                handlers[enabled[cursor]]()
            end
        end)
    end
    return {
        Close = close,
        IsOpen = function()
            return not scope.closed and not closing
        end,
    }
end

return ContextMenu
