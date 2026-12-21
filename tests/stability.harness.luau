local storage = game:GetService("ReplicatedStorage")

local function check(library)
    local host = Instance.new("ScreenGui")
    local window = library.CreateWindow(host, { Title = "Session", ReducedMotion = true, CommandPalette = true })
    local section = window:CreateTab({ Title = "Display", Icon = "lucide:sun" }):Section({ Title = "Interface" })
    local toggle = section:Toggle({ Id = "hud", Title = "Show HUD", Default = true })
    local field = section:Input({ Title = "Name", Placeholder = "Preset" })
    local box = field.Root:FindFirstChildWhichIsA("TextBox", true)
    local slider = section:Slider({ Title = "Zoom", Min = 0, Max = 100, Default = 80 })
    local color = section:ColorPicker({ Title = "Accent", Default = Color3.fromHex("72B4F1") })
    assert(section.Body:FindFirstChildOfClass("UICorner").CornerRadius == UDim.new(0, 13))
    local history = window.Back.Parent
    assert(history == window.Forward.Parent and history.BackgroundTransparency == 0)
    assert(history.Size == UDim2.fromOffset(62, 28))
    assert(history:FindFirstChildOfClass("UICorner").CornerRadius == UDim.new(0, 14))
    assert(window.Back.Position == UDim2.fromOffset(0, -1) and window.Forward.Position == UDim2.fromOffset(32, -1))
    for _, arrow in { window.Back, window.Forward } do
        assert(arrow.Size == UDim2.fromOffset(30, 30))
        assert(arrow:FindFirstChildOfClass("UICorner").CornerRadius == UDim.new(0, 14))
    end
    local divider = history:FindFirstChildOfClass("Frame")
    assert(divider.Position == UDim2.fromOffset(30, 7) and divider.Size == UDim2.fromOffset(1, 14))
    assert(math.abs(divider.BackgroundTransparency - 0.68) < 0.001)
    local chrome = assert(window.Root:FindFirstChild("WindowControls", true))
    local lamp = assert(chrome.Close:FindFirstChildOfClass("Frame"))
    assert(lamp.Size.X.Offset == 14 and lamp.BackgroundColor3 == Color3.fromHex("F66A64"))
    assert(window:SetWindowControls({ Style = "Monolith" }))
    local keys = window.Root:FindFirstChild("WindowControls", true)
    assert(keys.Close:FindFirstChildOfClass("Frame").Size.X.Offset == 24)
    assert(window:SetWindowControls({}))
    local function roundThumb(root, size)
        for _, item in ipairs(root:GetDescendants()) do
            if item:IsA("Frame") and item.Size == UDim2.fromOffset(size, size) then
                local corner = item:FindFirstChildOfClass("UICorner")
                assert(corner and corner.CornerRadius.Offset >= size / 2)
                assert(not item:FindFirstChildOfClass("Frame"))
                return
            end
        end
        error("Missing circular control thumb")
    end
    roundThumb(toggle.Root, 16)
    roundThumb(slider.Root, 13)
    local choices = {}
    for i = 1, 1000 do
        choices[i] = "Route " .. tostring(i)
    end
    local menu = section:Dropdown({ Title = "Route", Options = choices })
    local light, rim, shadow =
        window.Root.MaterialLight, window.Root.MaterialRim, window.Root:FindFirstChild("MaterialShadow")
    local presets = window:GetThemePresets()
    assert(#presets == 6)
    local child = section:Section({ Title = "Nested" })
    local saved = window:ExportTheme()
    for _ = 1, 5 do
        for _, preset in ipairs(presets) do
            assert(window:UseTheme(preset))
            local colors = window:GetTheme()
            assert(window.Root.MaterialLight == light and window.Root.MaterialRim == rim)
            assert(window.Root:FindFirstChild("MaterialShadow") == shadow)
            assert(child.Root.Parent.BackgroundTransparency == 1)
            assert(box.PlaceholderColor3 == colors.Placeholder)
            if colors.Input then
                assert(
                    box.BackgroundColor3 == colors.Input
                        and slider.Root:FindFirstChild("SliderValue", true).BackgroundColor3 == colors.Input
                )
            end
            assert(window.Profiles:Save("Player"))
            assert(toggle:SetValue(false))
            assert(window.Profiles:Load("Player"))
            assert(toggle:GetValue() == true)
        end
    end
    assert(window:ImportTheme(saved))
    assert(window:GetTheme().Control == nil and window:GetTheme().Accent == Color3.fromHex("72B4F1"))
    assert(window:UseTheme("OLED"))
    assert(window:GetTheme().Control == Color3.fromHex("22262E"))
    assert(menu.Open())
    local count = #host:GetDescendants()
    assert(window:UseTheme("Light"))
    assert(#host:GetDescendants() == count)
    assert(menu:SetValue("Route 999"))
    menu.Close()
    color.Open()
    local firstEditor = assert(window.Overlay:FindFirstChild("ColorEditor", true))
    local initialHeight = firstEditor.SaturationAndBrightness.Size.Y.Offset
    assert(not firstEditor:FindFirstChild("Recent 1", true))
    assert(firstEditor:FindFirstChild("TransparencyValue", true).Text == "0%")
    color.Close()
    for _ = 1, 6 do
        table.insert(window.RecentColors, color:GetValue())
    end
    color.Open()
    local editor = assert(window.Overlay:FindFirstChild("ColorEditor", true))
    assert(initialHeight > editor.SaturationAndBrightness.Size.Y.Offset)
    local cursor = editor.TransparencyTrack:FindFirstChild("TransparencyCursor", true)
    assert(cursor.Position.X.Offset >= cursor.Size.X.Offset / 2)
    assert(not editor.PreviousChecker.Visible and not editor.CurrentChecker.Visible)
    local last = assert(editor:FindFirstChild("Recent 6", true))
    local rule = assert(editor:FindFirstChild("FooterDivider"))
    local apply = assert(editor:FindFirstChild("Apply"))
    assert(last:FindFirstChildOfClass("UIStroke").BorderStrokePosition == Enum.BorderStrokePosition.Inner)
    assert(last.Position.Y.Offset + last.Size.Y.Offset + 3 <= rule.Position.Y.Offset)
    assert(rule.Position.Y.Offset + rule.Size.Y.Offset + 4 <= apply.Position.Y.Offset)
    local entry = assert(editor:FindFirstChildWhichIsA("TextBox", true))
    assert(window:UseTheme("Midnight"))
    assert(entry.BackgroundColor3 == window:GetTheme().Input)
    color.Close()
    table.clear(window.RecentColors)
    assert(window.CommandPalette:Open())
    local search = assert(window.Overlay:FindFirstChild("Search", true))
    assert(window:UseTheme("Light"))
    assert(search.TextColor3 == window:GetTheme().Text and search.BackgroundColor3 == window:GetTheme().Input)
    window.CommandPalette:Close()
    assert(window:ResetTheme())
    local function bindings()
        local total = 0
        for _ in pairs(window.Theme.Bindings) do
            total += 1
        end
        return total
    end
    local idle = #host:GetDescendants()
    local baseline, owners = bindings(), #window.Scope.items
    for _, preset in ipairs(presets) do
        local tip = assert(window:AttachTooltip(box, "Saved locally"))
        assert(tip:Show())
        assert(window:UseTheme(preset))
        local label = window.Overlay:FindFirstChild("MonolithTooltip"):FindFirstChildWhichIsA("TextLabel")
        assert(label.TextColor3 == (window:GetTheme().Text or Color3.fromHex("EDEEF0")))
        tip:Destroy()
        local gui = game:GetService("GuiService")
        gui.SelectedObject = box
        local context = assert(window:OpenContextMenu(box, {
            Actions = {
                {
                    Title = "Current",
                    Selected = true,
                    Disabled = true,
                    Callback = function()
                        error("Disabled action")
                    end,
                },
                { Title = "Restore", Callback = function() end },
                { Title = "Save", Callback = function() end },
            },
        }))
        local restore = assert(window.Overlay:FindFirstChild("Restore", true))
        assert(window:UseTheme(if preset == "Light" then "OLED" else "Light"))
        assert(restore.TextColor3 == window:GetTheme().Text)
        local current = restore.Parent.Current
        assert(not current.Selectable and not current.Interactable and current.SelectionMark.Visible)
        assert(gui.SelectedObject == restore)
        assert(restore.NextSelectionDown == restore.Parent.Save and restore.Parent.Save.NextSelectionUp == restore)
        assert(restore.Parent.Save.NextSelectionDown == restore and restore.NextSelectionUp == restore.Parent.Save)
        gui.SelectedObject = restore.NextSelectionDown
        context.Close()
        assert(gui.SelectedObject == box)
        gui.SelectedObject = nil
        local dialog = assert(window:Dialog({ Title = "Restore profile?" }))
        local notice = assert(window:Notify({ Title = "Saving", Duration = 0, Progress = 0.5 }))
        assert(window:UseTheme(preset))
        dialog:Close()
        notice:Dismiss()
        assert(#host:GetDescendants() == idle and bindings() == baseline, "Overlay retained GUI or theme bindings")
        assert(#window.Scope.items == owners, "Overlay retained window cleanup callbacks")
    end
    task.wait(30)
    assert(#host:GetDescendants() == idle, "Idle GUI descendant count changed")
    window:Destroy()
    assert(#host:GetDescendants() == 0)
    -- Exercise all component constructors in the shared story, including hidden pages.
    local all = require(storage.MonolithApplications).Components(library, host, {})
    local initial = #host:GetDescendants()
    for _, preset in ipairs(presets) do
        assert(all:UseTheme(preset))
        assert(all.Profiles:Save("Full"))
        assert(all.Profiles:Load("Full"))
        assert(#host:GetDescendants() == initial, "Component count changed on " .. preset)
    end
    all:Destroy()
    assert(#host:GetDescendants() == 0)
    host:Destroy()
end

return function()
    check(require(storage.Monolith))
    check(require(storage.MonolithBundle))
    print("StabilityPassed")
end
