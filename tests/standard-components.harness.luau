local storage = game:GetService("ReplicatedStorage")

local function check(library)
    local target = Instance.new("ScreenGui")
    local window = library.CreateWindow(target)
    local section = window:CreateTab({ Title = "Standard" }):Section({ Title = "Regression" })
    window.Relayout(false, false)
    assert(window.Rail.Size.X.Offset == 178)
    local extra = window:CreateTab({ Title = "Another" })
    window.Relayout(false, false)
    assert(window.Rail.Size.X.Offset == 204)
    local long = window:CreateTab({ Title = "Additional settings" })
    assert(window.Rail.Size.X.Offset == 231)
    long:Destroy()
    assert(window.Rail.Size.X.Offset == 204)
    extra:Destroy()
    window.Relayout(false, false)
    assert(window.Rail.Size.X.Offset == 178)
    assert(window:SetBranding({ Enabled = false, Title = false, Subtitle = false }))
    assert(not window.Rail.Visible and window.Title.Visible)
    local nextTab = window:CreateTab({ Title = "Other" })
    assert(window.Rail.Visible)
    nextTab:Destroy()
    assert(not window.Rail.Visible)
    assert(window:SetBranding({ Title = "Settings" }) and window.Rail.Visible)
    local tri = section:TriStateCheckbox({ Title = "Inherit", Id = "inherited" })
    assert(tri:SetValue("mixed"))
    assert(not tri:SetValue("other"))
    assert(tri:SetTitle("Inheritance"))
    assert(tri:SetDescription("Automatic from window"))
    assert(tri:SetIcon("lucide:check"))
    assert(not tri:SetIcon("lucide:invalid-icon-never-found"))
    assert(tri:SetDisabled(true))
    assert(tri:SetDisabled(false))
    assert(tri:SetVisible(false))
    assert(not tri.Root.Visible)
    local choices = section:SegmentedControl({
        Title = "Choices",
        Options = { "First", { Id = "locked", Title = "Locked", Disabled = true } },
    })
    assert(choices:GetValue() == "First")
    assert(not choices:SetValue("locked"))
    local first = choices.Root:FindFirstChild("First", true)
    local lockedChoice = choices.Root:FindFirstChild("locked", true)
    assert(first.SelectionMark.Visible and not lockedChoice.SelectionMark.Visible)
    assert(choices:SetDisabled(true) and not first.Interactable)
    assert(choices:SetDisabled(false) and first.Interactable and not lockedChoice.Interactable)
    assert(window:UseTheme("Light") and first.SelectionMark.BackgroundColor3 == window:GetTheme().Accent)
    assert(window:UseTheme("Graphite") and first.SelectionMark.Visible)

    local names = {}
    for index = 1, 1000 do
        names[index] = "Option " .. index
    end
    local dropdownChanges = 0
    local dropdown = section:Dropdown({
        Title = "Large dropdown",
        Options = names,
        Default = "Option 980",
        Labels = { ["Option 980"] = "High Contrast Dark" },
        Callback = function()
            dropdownChanges += 1
        end,
    })
    names[980] = "External edit"
    assert(dropdown:GetValue() == "Option 980")
    local notice = assert(window:Notify({ Title = "Saved", Duration = 0 }))
    assert(dropdown.Open())
    assert(not notice.Panel.Visible, "Dropdown left a notification in front")
    local scroller = window.Overlay:FindFirstChild("DropdownOptions", true)
    assert(scroller and #scroller:GetChildren() <= 7, "Dropdown must bound row allocation")
    assert(scroller.CanvasSize.Y.Offset == 34000)
    assert(scroller.ScrollingEnabled and scroller.ScrollBarThickness == 2)
    local mark = assert(scroller:FindFirstChild("SelectionMark", true))
    assert(mark.Visible and mark.Parent.Text == "Option 980")
    assert(mark.Parent:FindFirstChildWhichIsA("TextLabel").Size.X.Offset > 115, "Selected label did not expand")
    assert(mark.Parent:FindFirstChildWhichIsA("TextLabel").Text == "High Contrast Dark")
    scroller.CanvasPosition = Vector2.new(0, 34 * 45)
    task.wait()
    local firstRow = scroller:FindFirstChildWhichIsA("TextButton")
    assert(not mark.Visible)
    scroller.CanvasPosition = Vector2.new(0, 34 * 979)
    task.wait()
    assert(mark.Visible and mark.Parent.Text == "Option 980")
    assert(mark.Parent:FindFirstChildWhichIsA("TextLabel").Text == "High Contrast Dark")
    scroller.CanvasPosition = Vector2.new(0, 34 * 45)
    task.wait()
    assert(firstRow:FindFirstChildWhichIsA("TextLabel").Text == "Option 46")
    assert(firstRow.Text == "Option 46", "Dropdown rows did not follow the canvas")
    assert(dropdown:SetValue("Option 980", true))
    assert(dropdown:SetValue("Option 800", true))
    assert(mark.Visible and mark.Parent.Text == "Option 800", "Open dropdown lost its new selection")
    assert(dropdown:SetValue("Option 980", true))
    assert(dropdown:SetOptions({ "New", "Option 980" }))
    assert(dropdown:GetValue() == "Option 980" and dropdownChanges == 0)
    assert(window.Overlay:FindFirstChild("DropdownOptions", true) == nil)
    assert(dropdown:Open())
    local short = window.Overlay:FindFirstChild("DropdownOptions", true)
    assert(not short.ScrollingEnabled and short.ScrollBarThickness == 0)
    dropdown:Close()
    assert(not dropdown:SetOptions({ "" }))
    assert(dropdown:SetOptions({ "New", "Another" }))
    assert(dropdown:GetValue() == "New" and dropdownChanges == 1)
    assert(dropdown:SetValue("Another"))
    assert(dropdown:Reset() and dropdown:GetValue() == "New")
    local locked = section:Dropdown({ Title = "Locked", Options = { "A", "B", "A" }, Disabled = true })
    local trigger = locked.Root:FindFirstChildWhichIsA("TextButton", true)
    local label = trigger:FindFirstChildWhichIsA("TextLabel")
    assert(label.TextTransparency > 0 and not locked.Open())
    assert(locked:SetDisabled(false))
    task.wait()
    assert(label.TextTransparency == 0 and locked.Open())
    local active = window.Overlay:FindFirstChild("SelectionMark", true)
    assert(active.Parent.Position.Y.Offset == 0, "Repeated value must mark its first row")
    assert(locked:SetDisabled(true))
    task.wait()
    assert(label.TextTransparency > 0 and not window.Overlay:FindFirstChild("DropdownOptions", true))
    locked:Destroy()
    local dialog = window:Dialog({ Title = "Modal ownership", Description = "Selection stays closed" })
    assert(not dropdown.Open())
    assert(window.Overlay:FindFirstChild("DropdownOptions", true) == nil)
    assert(window.Overlay:FindFirstChild("PopupShield") == nil)
    dialog:Close()

    assert(not window.Popup and not window.Modal and notice.Panel.Visible)
    notice:Dismiss()
    local accent = Color3.fromRGB(80, 120, 230)
    local scheme = { Accent = accent }
    assert(window:RegisterTheme("Periwinkle", scheme))
    assert(not window:RegisterTheme("Graphite", scheme))
    scheme.Accent = Color3.new(1, 0, 0)
    assert(window:UseTheme("Periwinkle"))
    assert(window:GetTheme().Accent == accent)
    local exportedTheme = window:ExportTheme()
    assert(window:ResetTheme())
    assert(not window:ImportTheme('{"Version":1,"Colors":{"Accent":[1,0,42]}}'))
    assert(window:GetTheme().Accent ~= accent)
    assert(window:ImportTheme(exportedTheme) and window:GetTheme().Accent == accent)

    local spinner = section:Spinner({ Title = "Activity" })
    assert(spinner:SetVisible(false))
    local dots = {}
    for _, item in ipairs(spinner.Root:GetDescendants()) do
        if item:IsA("Frame") and item.Size.X.Offset == 4 and item.Size.Y.Offset == 4 then
            dots[item] = item.BackgroundTransparency
        end
    end
    assert(next(dots) ~= nil)
    task.wait(0.3)
    for dot, transparency in pairs(dots) do
        assert(dot.BackgroundTransparency == transparency, "A hidden spinner still animated")
    end
    assert(spinner:SetVisible(true))
    task.wait(0.15)
    local dot, hiddenTransparency = next(dots)
    assert(dot.BackgroundTransparency ~= hiddenTransparency, "Spinner did not resume when shown")

    local anchor = dropdown.Root:FindFirstChildWhichIsA("TextButton", true)
    local tooltip = assert(window:AttachTooltip(anchor, "Choose the active project"))
    assert(tooltip:Show())
    assert(window.Overlay:FindFirstChild("MonolithTooltip") ~= nil)
    assert(dropdown.Open())
    assert(window.Overlay:FindFirstChild("MonolithTooltip") == nil)
    assert(not tooltip:Show())
    dropdown:Close()
    assert(tooltip:Show())
    dropdown:Destroy()
    task.wait()
    assert(window.Overlay:FindFirstChild("MonolithTooltip") == nil)

    local events = 0
    local search = section:SearchField({
        Title = "Filter projects",
        MaxLength = 8,
        Callback = function()
            events += 1
        end,
    })
    local entry = search.Root:FindFirstChildWhichIsA("TextBox", true)
    entry.Text = "Test"
    task.wait()
    assert(search:GetValue() == "Test" and events == 1)
    entry.Text = "Too many characters"
    task.wait()
    assert(entry.Text == "Test" and events == 1)
    assert(search:Clear() and search:GetValue() == "" and events == 2)
    local text = search.Root:FindFirstChild("Title", true)
    local textColor = Color3.fromRGB(255, 240, 211)
    local inputColor = Color3.fromRGB(31, 36, 48)
    assert(window:SetTheme({ Text = textColor, Input = inputColor }))
    assert(text.TextColor3 == textColor and entry.TextColor3 == textColor and entry.BackgroundColor3 == inputColor)
    local anotherTheme = window:ExportTheme()
    assert(window:ResetTheme() and entry.TextColor3 ~= textColor and entry.BackgroundColor3 ~= inputColor)
    assert(window:ImportTheme(anotherTheme) and entry.TextColor3 == textColor)

    local tableControl = section:DataTable({
        Title = "Data",
        VisibleRows = 8,
        Columns = { { Id = "_search", Title = "Label", Weight = 2 }, { Id = "Count", Title = "Count" } },
        Rows = { { _search = "Alpha", Count = 1 }, { _search = "Beta", Count = 2 } },
    })
    assert(tableControl:GetVisibleCount() == 2)
    local captionFound = false
    for _, item in ipairs(tableControl.Root:GetDescendants()) do
        if item:IsA("TextLabel") and (item.Text == "2 items" or item.Text == "Alpha") then
            assert(item.TextSize >= 15)
            if item.Text == "Alpha" then
                assert(item.Position.X.Offset == 8 and item.Size.X.Offset == -16, "Column inset must not stretch")
            end
            captionFound = captionFound or item.Text == "2 items"
        end
    end
    assert(captionFound)
    assert(tableControl:SetQuery("ALPHA") and tableControl:GetVisibleCount() == 1)
    assert(not tableControl:SetRows({ { _search = {} } }) and tableControl:GetVisibleCount() == 1)
    assert(tableControl:SetRows({ { _search = "Gamma", Count = 3 } }) and tableControl:GetVisibleCount() == 0)
    assert(tableControl:SetQuery("GAMMA") and tableControl:GetVisibleCount() == 1)

    local chart = section:LineChart({ Title = "Throughput", Default = { 1, 2, 3 }, Unit = "items", Gridlines = true })
    local axes = section:LineChart({ Title = "Times", Category = "Lap", Default = { 12, 13 } })
    local muted = Color3.fromHex("CFB384")
    assert(window:SetTheme({ Muted = muted }))
    local axisFound = false
    for _, axisLabel in axes.Root:GetDescendants() do
        if axisLabel:IsA("TextLabel") and axisLabel.Text == "Lap 1" then
            axisFound = true
            assert(axisLabel.TextColor3 == muted, "Axis retained the old theme")
        end
    end
    assert(axisFound)
    axes:Destroy()
    local drawing = chart.Root:FindFirstChild("ChartDrawing", true)
    local parts = drawing:GetChildren()
    assert(chart:SetValue({ 8, 4, 6 }))
    assert(#drawing:GetChildren() == #parts)
    for _, part in ipairs(parts) do
        assert(part.Parent == drawing, "A chart primitive was recreated")
    end
    assert(chart:SetValue({ 4 }))
    local hidden = 0
    for _, part in ipairs(parts) do
        if not part.Visible then
            hidden += 1
        end
    end
    assert(hidden == 4, "Unused chart segments and markers should be hidden")

    local lap = section:BarChart({
        Title = "Speed",
        Category = "Lap",
        Highlight = "Minimum",
        Unit = "km/h",
        Default = {
            15,
            10,
            18,
        },
    })
    local panel = lap.Root:FindFirstChild("ChartDrawing", true).Parent
    local function summary()
        for _, child in ipairs(panel:GetChildren()) do
            if child:IsA("TextLabel") and child.Text:find("Minimum") then
                return child.Text
            end
        end
    end
    assert(summary() == "Lap 2  ·  Minimum 10 km/h")
    for _, item in ipairs(panel:GetChildren()) do
        if item:IsA("TextLabel") then
            assert(item.TextSize >= 14)
        end
    end
    local function hasLabel(name, expected)
        for _, item in ipairs(panel:GetChildren()) do
            if item:IsA("TextLabel") and item.Visible and item.Text == expected and (not name or item.Name == name) then
                return true
            end
        end
        return false
    end
    assert(hasLabel(nil, "Lap 3") and hasLabel("BarValue", "18"))
    assert(lap:SetValue({ -2, 5 }) and summary() == "Lap 1  ·  Minimum -2 km/h")
    assert(not hasLabel(nil, "Lap 3") and not hasLabel("BarValue", "18") and hasLabel("BarValue", "-2"))

    local copied
    local code = section:CodeViewer({
        Title = "Snippet",
        Default = 'local tag = "<b>"\n-- line\nreturn tag',
        Language = "luau",
        LineNumbers = true,
        Wrap = false,
        OnCopy = function(value)
            copied = value
        end,
    })
    local listing = code.Root:FindFirstChild("CodeText", true)
    assert(listing.RichText and not listing.TextWrapped)
    assert(listing.Text:find(">return</font>", 1, true) and listing.Text:find("&lt;b&gt;", 1, true))
    assert(code:Copy() and copied == code:GetValue())
    assert(code:SetValue("return [=[hello\nworld]=]"))
    assert(listing.Text:find("world]=]</font>", 1, true))

    local console = section:Console({ Title = "Activity log", Capacity = 2 })
    assert(console:Append("Info", "Started"))
    assert(console:Append("Warning", "Image unavailable"))
    assert(console:Append("Error", "Preview unavailable"))
    assert(not console:GetValue():find("Started", 1, true))
    assert(console:SetFilter("UNAVAILABLE", "Warning"))
    assert(console:GetValue() == "[Warning] Image unavailable")
    assert(not console:Append("unknown", "Invalid") and console:Clear() and console:GetValue() == "")

    local part = Instance.new("Part")
    part.Anchored = true
    local embedded = Instance.new("LocalScript")
    embedded.Parent = part
    local viewport = section:Viewport({ Title = "Preview", Object = part })
    local canvas = viewport.Root:FindFirstChild("ModelViewport", true)
    assert(canvas.CurrentCamera and canvas:FindFirstChildWhichIsA("Part") ~= part)
    assert(not canvas:FindFirstChildWhichIsA("LocalScript", true) and embedded.Parent == part)
    for _, name in { "OrbitLeft", "OrbitRight", "ZoomIn", "ZoomOut" } do
        local button = assert(canvas.Parent:FindFirstChild(name))
        assert(button.TextSize == 24 and button.Size.Y.Offset == 36)
    end
    assert(canvas.Parent.ResetView.TextSize == 16)
    assert(not viewport:SetObject("Invalid"))
    assert(canvas:FindFirstChildWhichIsA("Part"))
    assert(viewport:SetObject(nil) and not canvas:FindFirstChildWhichIsA("Part"))
    part:Destroy()

    local stepper = section:Stepper({ Title = "Count", Id = "count", Min = 0, Max = 12, Step = 2 })
    local minus = assert(stepper.Root:FindFirstChild("−", true))
    local plus = assert(stepper.Root:FindFirstChild("+", true))
    assert(not minus.Interactable and plus.Interactable)
    assert(stepper:SetValue(12) and minus.Interactable and not plus.Interactable)
    assert(stepper:SetDisabled(true) and not minus.Interactable)
    assert(stepper:SetDisabled(false) and minus.Interactable and not plus.Interactable)
    assert(stepper:SetValue(5) and stepper:GetValue() == 6)
    local changes = 0
    local range = section:RangeSlider({
        Title = "Range",
        Id = "range",
        Min = 0,
        Max = 12,
        Callback = function()
            changes += 1
        end,
    })
    assert(range:SetValue({ Min = 3, Max = 8 }))
    assert(range:SetValue({ Min = 3, Max = 8 }) and changes == 1)
    assert(not range:SetValue({ Min = 8, Max = 3 }))
    assert(window.Profiles:Save("controls"))
    assert(range:Reset() and range:GetValue().Max == 12)
    assert(window.Profiles:Load("controls") and range:GetValue().Max == 8)
    local notes = section:MultilineInput({ Title = "Notes", MaxLength = 12 })
    assert(notes:SetValue("One\nTwo") and not notes:SetValue(string.rep("x", 20)))
    local heading = section:Heading({ Title = "Summary" })
    assert(heading:SetTitle("Review"))
    heading:Destroy()
    assert(heading.Root.Parent == nil)
    window:Destroy()
    assert(#target:GetDescendants() == 0)
    assert(not tri:SetVisible(true) and not range:SetValue({ Min = 1, Max = 3 }))
    target:Destroy()
end

return function()
    check(require(storage.Monolith))
    check(require(storage.MonolithBundle))
    print("StandardComponentsPassed")
end
