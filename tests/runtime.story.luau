local storage = game:GetService("ReplicatedStorage")

local function checkQueuedAutosave(Monolith, target)
    local adapter = Monolith.MemoryStorage()
    local window = Monolith.CreateWindow(target, { Storage = adapter, ProfileNamespace = "ui" })
    local profiles = window.Profiles
    local section = window:CreateTab({ Title = "Settings" }):Section({ Title = "Display" })
    local size = section:Slider({ Title = "Size", Id = "size", Max = 20 })
    assert(profiles:Save("first"))
    assert(profiles:StartAutosave({ Name = "first", Delay = 0.05 }))

    assert(size:SetValue(8))
    assert(profiles:Rename("first", "renamed"))
    task.wait(0.1)
    assert(not adapter.Read("ui:first"), "Queued save recreated the original name")
    assert(profiles:Inspect("renamed").values.size == 8, "Rename lost pending edits")

    local remove = adapter.Delete
    adapter.Delete = function(key)
        if key == "ui:renamed" then
            task.wait(0.08) -- Let the queued save come due before storage commits.
        end
        return remove(key)
    end
    assert(size:SetValue(10))
    assert(profiles:Rename("renamed", "second"))
    task.wait(0.1)
    assert(not adapter.Read("ui:renamed") and not adapter.Read("ui:renamed:backup"))
    assert(profiles:Inspect("second").values.size == 10, "Slow rename lost pending edits")

    adapter.Delete = function(key)
        if key == "ui:second" then
            return false
        end
        return remove(key)
    end
    assert(size:SetValue(12))
    assert(not profiles:Rename("second", "failed"))
    task.wait(0.1)
    assert(not adapter.Read("ui:failed") and not adapter.Read("ui:failed:backup"))
    assert(profiles:Inspect("second").values.size == 12, "Failed rename dropped the queued save")
    assert(size:SetValue(14))
    assert(not profiles:Delete("second"))
    task.wait(0.1)
    assert(profiles:Inspect("second").values.size == 14, "Failed deletion dropped the queued save")

    adapter.Delete = remove
    assert(size:SetValue(16))
    assert(profiles:Delete("second"))
    task.wait(0.1)
    assert(not adapter.Read("ui:second"), "Queued save recreated a deleted profile")
    assert(size:SetValue(18))
    task.wait(0.1)
    assert(not adapter.Read("ui:second") and not adapter.Read("ui:second:backup"))
    window:Destroy()
end

local function checkProfileAutomation(Monolith, target)
    local adapter = Monolith.MemoryStorage()
    adapter.Write("settings", '{"version":1,"values":{"old":3}}')
    local window = Monolith.CreateWindow(target, {
        Storage = adapter,
        ProfileSettings = {
            Version = 2,
            DefaultProfile = "settings",
            Migrations = {
                [1] = function(values)
                    return { size = values.old and tostring(values.old) }
                end,
            },
        },
    })
    local section = window:CreateTab({ Title = "Profiles" }):Section({ Title = "Settings" })
    local size = section:Slider({
        Title = "Size",
        Id = "size",
        Max = 20,
        Serializer = { Encode = tostring, Decode = tonumber },
    })
    assert(window.Profiles:StartAutosave({ Load = true, Delay = 0.05 }))
    assert(size:GetValue() == 3 and window.Profiles:Inspect("settings").version == 2)
    assert(size:SetValue(12) and size:SetValue(16))
    local changes = assert(window.Profiles:Preview("settings"))
    assert(#changes == 1 and changes[1].Current == 16 and changes[1].Saved == 3)
    task.wait(0.1)
    assert(window.Profiles:Inspect("settings").values.size == "16")
    adapter.Write("settings", "broken JSON")
    assert(not window.Profiles:LoadDefault() and size:GetValue() == 16)
    assert(window.Profiles:Recover("settings") and window.Profiles:LoadDefault() and size:GetValue() == 3)
    size:SetValue(13)
    window:Destroy()
    task.wait(0.1)
    assert(adapter.Read("settings"):find('"version":1', 1, true))
end

local function check(Monolith, target)
    local storageAdapter = Monolith.MemoryStorage()
    local first = Monolith.CreateWindow(target, { Storage = storageAdapter, ProfileNamespace = "first" })
    local second = Monolith.CreateWindow(target, { Storage = storageAdapter, ProfileNamespace = "second" })
    local firstTab = first:CreateTab({ Title = "First" })
    local secondTab = second:CreateTab({ Title = "Second" })
    assert(not pcall(first.SelectTab, first, secondTab))
    local ignored =
        firstTab:Section({ Title = "Ignored" }):Toggle({ Title = "Transient", Id = "transient", Persist = false })
    assert(first.Profiles:Save("Shared") and #second.Profiles:List() == 0)
    assert(first.Profiles:Inspect("Shared").values.transient == nil)
    assert(first.Profiles:Import('{"version":1,"values":{"transient":true}}') and not ignored:GetValue())
    first:Destroy()
    assert(second.Root.Parent ~= nil)
    second:Destroy()
    local shaded = Monolith.CreateWindow(target, {
        ThemePreset = "OLED",
        Material = { Opaque = true, Lighting = true, SurfaceLighting = true },
    })
    local surface = shaded:CreateTab({ Title = "General" }):Section({ Title = "Controls" }).Body
    local light = assert(surface:FindFirstChild("MaterialLight"))
    assert(light.Rotation == 112 and surface.BackgroundTransparency == 0)
    for _, preset in { "OLED", "Light", "Graphite", "Slate", "Midnight", "HighContrastDark", "OLED" } do
        assert(shaded:UseTheme(preset))
        assert(surface.MaterialLight == light)
        local points = light.Color.Keypoints
        assert(points[1].Value.R > points[3].Value.R)
        assert(points[2].Value == (shaded:GetTheme().Section or shaded:GetTheme().Group))
        if preset == "OLED" then
            for _, point in points do
                local value = point.Value
                assert(value.R == value.G and value.G == value.B)
            end
            for _, point in shaded.Root.MaterialLight.Color.Keypoints do
                assert(point.Value == Color3.new())
            end
        end
    end
    shaded:Destroy()
    local matte = Monolith.CreateWindow(target, { Material = { SurfaceLighting = false } })
    local body = matte:CreateTab({ Title = "General" }):Section({ Title = "Surface" }).Body
    assert(not body:FindFirstChild("MaterialLight") and matte.Root:FindFirstChild("MaterialLight"))
    matte:Destroy()
    local opaque = Monolith.CreateWindow(target, {
        Material = { Opaque = true, Lighting = false, SurfaceLighting = true, Shadows = false },
    })
    local opaqueSection = opaque:CreateTab({ Title = "Opaque" }):Section({ Title = "Preferences" })
    assert(not opaqueSection.Body:FindFirstChild("MaterialLight"))
    assert(opaque.Root.BackgroundTransparency == 0 and opaqueSection.Body.BackgroundTransparency == 0)
    assert(not opaque.Root:FindFirstChild("MaterialLight") and not opaque.Root:FindFirstChildOfClass("UIShadow"))
    local opaquePicker = opaqueSection:ColorPicker({ Title = "Accent" })
    opaquePicker:Open()
    local opaquePopup = opaque.Overlay:FindFirstChild("ColorEditor", true)
    assert(opaquePopup.BackgroundTransparency == 0 and not opaquePopup:FindFirstChild("MaterialLight"))
    local entries = 0
    for _, item in ipairs(opaquePopup:GetDescendants()) do
        if item:IsA("TextBox") then
            entries += 1
            local edge = assert(item:FindFirstChildOfClass("UIStroke"))
            assert(edge.ApplyStrokeMode == Enum.ApplyStrokeMode.Border and edge.Transparency < 0.25)
        end
    end
    assert(entries == 7)
    opaque:Destroy()

    local window = Monolith.CreateWindow(target, { Storage = Monolith.MemoryStorage() })
    local tab = window:CreateTab({ Title = "Test" })
    local section = tab:Section({ Title = "Tests" })
    local events = {}
    local toggle = section:Toggle({
        Title = "Toggle",
        Id = "toggle",
        Callback = function(v)
            table.insert(events, v)
        end,
    })
    local slider = section:Slider({ Title = "Slider", Id = "slider", Default = 3, Max = 10 })
    local key = section:Keybind({ Title = "Keybind", Id = "key", Default = "Shift + Ctrl + K" })
    assert(key:GetValue() == "Ctrl + Shift + K")
    local color = section:ColorPicker({ Title = "Color", Id = "color", Default = Color3.fromRGB(30, 40, 50) })
    assert(toggle:GetValue() == false and slider:GetValue() == 3)
    assert(toggle:SetValue(true) and toggle:SetValue(true) and #events == 1)
    assert(toggle:Reset(true) and #events == 1 and toggle:GetValue() == false)
    assert(window.Profiles:Save("example", "Runtime profile"))
    local snapshot = assert(window.Profiles:Inspect("example"))
    assert(snapshot.metadata.description == "Runtime profile" and snapshot.values.slider == 3)
    assert(window.Profiles:Duplicate("example", "copy") and not window.Profiles:Duplicate("example", "copy"))
    assert(window.Profiles:Rename("copy", "renamed") and window.Profiles:Inspect("copy") == nil)
    assert(window.Profiles:Delete("renamed"))
    local manager = window.Profiles
    local remove = manager.Storage.Delete
    manager.Storage.Delete = function(name)
        if name == "example" then
            return false
        end
        return remove(name)
    end
    assert(not manager:Rename("example", "rollback") and manager:Inspect("rollback") == nil)
    manager.Storage.Delete = remove
    assert(slider:SetValue(8) and color:SetValue({ Color = Color3.new(1, 0, 0), Transparency = 0.45 }))
    assert(not window.Profiles:Import('{"version":1,"values":{"slider":4,"toggle":"oops"}}'))
    assert(slider:GetValue() == 8)
    local normalize = slider.Normalize
    slider.Normalize = function()
        error("Mock normalizer failure")
    end
    assert(not manager:Import('{"version":1,"values":{"slider":4}}') and slider:GetValue() == 8)
    slider.Normalize = normalize
    assert(slider.Root:FindFirstChild("SliderValue", true).Text == "8")
    assert(window.Profiles:Load("example") and slider:GetValue() == 3)
    assert(color:GetValue().Color:ToHex():lower() == "1e2832" and color:GetValue().Transparency == 0)
    assert(window.Profiles:List()[1] == "example" and window.Profiles:Delete("example"))
    assert(not window.Profiles:Load("example"))
    assert(slider:SetValue(6) and manager:Reset() and slider:GetValue() == 3)
    local unsub = toggle:OnChanged(function(value)
        if value then
            toggle:SetValue(false)
        end
    end)
    toggle:SetValue(true)
    assert(#events == 3 and events[2] == true and events[3] == false)
    unsub()
    assert(not pcall(function()
        section:Toggle({ Title = "Duplicate", Id = "toggle" })
    end))
    assert(not pcall(function()
        section:Toggle({ Title = "Invalid", Id = "retry", LabelFraction = 0 })
    end))
    local dynamic = section:Toggle({ Title = "Dynamic", Id = "retry" })
    local retained = #section.Scope.items
    dynamic:Destroy()
    assert(window:GetComponent("retry") == nil and #section.Scope.items == retained - 1)
    local sprite = assert(window.Icons:Create(window.Root, "craft:2d-axis-stroke", { Size = 24 }))
    assert(sprite.Frame["Layer 1"].ImageRectSize == Vector2.new(96, 96))
    local image = sprite.Frame["Layer 1"].Image
    window.Icons:Register("example", { symbol = image })
    local custom = window:CreateTab({ Title = "Custom", Icon = "example:symbol" })
    local customSection = custom:Section({ Title = "Custom section", Icon = "example:symbol" })
    local sample = customSection:Toggle({ Title = "Custom toggle", Icon = "example:symbol" })
    for _, root in ipairs({ custom.Button, customSection.Root.Header, sample.Root }) do
        local layer = assert(root:FindFirstChildWhichIsA("ImageLabel", true), "Custom icon must use an ImageLabel")
        assert(layer.Image == image, "Custom icon must preserve the registered asset")
    end
    local disabled = section:Dropdown({ Title = "Disabled", Options = { "First" }, Disabled = true })
    assert(not disabled.Root:FindFirstChildWhichIsA("TextButton", true).Interactable)
    local icon = assert(window.Icons:Resolve("sf:magnifyingglass"))
    assert(icon.Id == "lucide:search")
    color:Open()
    assert(window.Overlay:FindFirstChild("PopupShield"))
    assert(window.Overlay:FindFirstChild("ColorEditor", true):FindFirstChild("MaterialLight"))
    color:Open()
    assert(not window.Popup and not window.Overlay:FindFirstChild("PopupShield"))
    color:Open()
    window:Destroy()
    window:Destroy()
    assert(window.Root.Parent == nil and window:GetComponent("toggle") == nil)
    assert(not toggle:SetValue(true) and not color:SetValue(Color3.new(0, 0, 0)))
end

local function checkManagers(Monolith, target)
    local window = Monolith.CreateWindow(target, { Title = "Manager fixture", CommandPalette = true })
    local tab = window:CreateTab({ Title = "Appearance" })
    local section = tab:Section({ Title = "Display" })
    local toggle = section:Toggle({ Title = "Keyboard hints", Id = "hints", SearchKeywords = "shortcuts" })
    section:Toggle({ Title = "Private preference", Id = "private", Searchable = false })
    local palette = window.CommandPalette
    local calls = 0
    local remove = palette:Register({
        Id = "refresh",
        Title = "Refresh data",
        Keywords = "reload",
        Callback = function()
            calls += 1
        end,
    })
    assert(palette:Search("keyboard")[1].Id == "hints")
    assert(palette:Search("kbd")[1].Id == "hints")
    assert(#palette:Search("private") == 0)
    assert(palette:Search("reload")[1].Id == "refresh")
    assert(palette:SetFavorite("command", "refresh", true))
    assert(palette:Activate("command", "refresh") and calls == 1)
    assert(palette:Activate("component", "hints"))
    toggle:SetDisabled(true)
    assert(#palette:Search("keyboard") == 0)
    toggle:SetDisabled(false)
    toggle:SetTitle("New title")
    assert(palette:Search("new title")[1].Id == "hints")
    remove()
    assert(#palette:Search("refresh") == 0)
    assert(palette:Open())
    assert(window.Overlay:FindFirstChild("CommandPaletteShield") and window.Modal)
    palette:Close()
    assert(not window.Modal and not window.Overlay:FindFirstChild("CommandPaletteShield"))
    local notices = {}
    for index = 1, 4 do
        notices[index] = assert(window:Notify({ Title = "Notice " .. index, Duration = 0, Progress = 0 }))
    end
    assert(#window.Notifications.Active == 3 and #window.Notifications.Queue == 1)
    assert(notices[4]:SetProgress(0.75))
    assert(not notices[4]:SetProgress(2))
    notices[1]:Dismiss()
    assert(#window.Notifications.Active == 3 and #window.Notifications.Queue == 0)
    assert(notices[4].Panel and notices[4].Progress == 0.75)
    assert(#window.Notifications:GetHistory() == 4)
    window.Notifications:Clear()
    assert(#window.Notifications.Active == 0 and #window.Notifications.Queue == 0)
    assert(notices[4].Scope.closed)
    local dynamic = assert(window:Notify({
        Title = "Download",
        Description = "A notice with a description and an optional progress bar.",
        Duration = 0,
    }))
    local initialHeight = dynamic.Panel.Size.Y.Offset
    assert(dynamic:SetProgress(0) and dynamic.Panel.Size.Y.Offset == initialHeight + 8)
    assert(dynamic:SetProgress(0.5) and dynamic.Panel.Size.Y.Offset == initialHeight + 8)
    assert(dynamic:SetProgress(nil) and dynamic.Panel.Size.Y.Offset == initialHeight)
    dynamic:Dismiss()
    assert(not window:Notify({ Title = "Invalid", Duration = -1 }))
    assert(not window:Notify({ Title = "Invalid", Progress = 2 }))
    local temporary = assert(window:Notify({ Title = "Expires", Duration = 0.02 }))
    task.wait(0.05)
    assert(temporary.Scope.closed and #window.Notifications.Active == 0)
    local active = assert(window:Notify({ Title = "Cleanup", Duration = 30 }))
    assert(palette:Open())
    window:Destroy()
    window:Destroy()
    assert(active.Scope.closed and not active.Panel and not palette.OpenScope)
    assert(not window:Notify({ Title = "Destroyed" }))
end

local function checkBasicControls(Monolith, target)
    local window = Monolith.CreateWindow(target)
    local section = window:CreateTab({ Title = "Controls" }):Section({ Title = "Inputs and text" })
    local checkbox = section:Checkbox({ Title = "Hints" })
    assert(checkbox:SetValue(true) and checkbox:GetValue() == true)
    assert(not checkbox:SetValue("mixed") and checkbox:GetValue() == true)
    local radio = section:RadioGroup({
        Title = "Mode",
        Options = { "Solo", "Duo", { Id = "locked", Title = "Locked", Disabled = true } },
    })
    assert(radio:SetValue("Duo") and radio:GetValue() == "Duo")
    assert(not radio:SetValue("locked") and radio:GetValue() == "Duo")
    local numeric = section:NumberInput({ Title = "Rounds", Min = 1, Max = 10 })
    assert(numeric:SetValue(4) and numeric:GetValue() == 4)
    assert(not numeric:SetValue(0) and numeric:GetValue() == 4)
    local input = section:Input({ Title = "Name", MaxLength = 8 })
    local alias = section:TextInput({ Title = "Alias", MaxLength = 8 })
    for _, control in ipairs({ input, alias }) do
        assert(control:SetValue("Scout") and control:GetValue() == "Scout")
        assert(not control:SetValue("Longer than eight"))
        assert(control.Root:FindFirstChildWhichIsA("TextBox", true).Text == "Scout")
    end
    local label = section:Label({ Title = "Game mode" })
    local paragraph = section:Paragraph({ Title = "Settings apply to this window." })
    local rich = section:RichText({ Title = "<b>Tip</b>" })
    assert(label.Root:FindFirstChild("Title", true).Text == "Game mode")
    assert(paragraph.Root:FindFirstChild("Title", true).Text == "Settings apply to this window.")
    assert(rich.Root:FindFirstChild("Title", true).RichText)
    window:Destroy()
    assert(not input.Root.Parent and not rich.Root.Parent)
end

local function checkWindowOptions(Monolith, target)
    local window = Monolith.CreateWindow(target, {
        CloseBehavior = "Hide",
        CommandPalette = true,
        ReducedMotion = true,
        Logo = "lucide:settings",
        Theme = { Accent = Color3.fromHex("9D82DC"), Window = Color3.fromHex("191629") },
        MobileLauncher = { Mode = "On", ShowWhenOpen = true, Size = 52 },
    })
    local section = window:CreateTab({ Title = "Settings" }):Section({ Title = "Appearance" })
    local toggle = section:Toggle({ Title = "Enabled", Default = true, Id = "enabled" })
    local button = assert(toggle.Root:FindFirstChildWhichIsA("TextButton", true))
    assert(button.BackgroundColor3 == Color3.fromHex("9D82DC"))
    assert(window.Brand.Icon and window.MobileLauncher.Button.Visible)
    assert(window.CommandPalette:Open())
    assert(window:Minimize() and not window.Root.Visible and not window.Overlay.Visible)
    assert(not window.Modal and not window.CommandPalette.OpenScope)
    assert(window.MobileLauncher.Button.Visible and not window.Surface:FindFirstChild("RestoreWindow"))
    assert(window:SetMobileLauncherMode("Off") and window.VisibilityKey == "K")
    assert(not window.MobileLauncher.Button or not window.MobileLauncher.Button.Visible)
    assert(window:RestoreWindow() and window.Root.Visible and window.Overlay.Visible)
    assert(window:SetMaximized(true) and window:GetGeometry().Maximized)
    assert(window:SetMaximized(false) and not window:GetGeometry().Maximized)
    assert(window:SetTheme({ Accent = Color3.fromHex("60CDA0"), Sidebar = Color3.fromHex("252437") }))
    assert(button.BackgroundColor3 == Color3.fromHex("60CDA0"))
    assert(not window:SetTheme({ Accent = "invalid" }))
    assert(window:GetTheme().Accent == Color3.fromHex("60CDA0"))
    local untouched = Monolith.CreateWindow(target, { MobileLauncher = { Mode = "Off" } })
    assert(untouched:GetTheme().Accent == Color3.fromHex("72B4F1"))
    untouched:Destroy()
    assert(window:ResetTheme() and button.BackgroundColor3 == Color3.fromHex("72B4F1"))
    assert(window:GetTheme().Window == Color3.fromHex("181819"))
    assert(window:Focus())
    assert(window:SetLogo(nil) and window.Brand.Stone.Visible and not window.Brand.Icon)
    assert(not window:SetLogo({}))
    assert(window:RequestClose() and not window.Root.Visible and not window.Scope.closed)
    assert(window:RestoreWindow())
    window:Destroy()
    window:Destroy()
    assert(not window:SetMaximized(true))
    assert(not window.MobileLauncher.Button or not window.MobileLauncher.Button.Parent)
    assert(next(window.Theme.Bindings) == nil and next(window.Material.Targets) == nil)
    local denied = Monolith.CreateWindow(target, {
        CloseBehavior = "Destroy",
        OnClose = function()
            return false
        end,
        MobileLauncher = { Mode = "Off" },
    })
    assert(not denied:RequestClose() and denied.Root.Visible)
    denied:Destroy()
    local destroyed = Monolith.CreateWindow(target, { MobileLauncher = { Mode = "Off" }, ReducedMotion = true })
    assert(destroyed:RequestClose() and destroyed.Scope.closed)
end

local function checkAdditionalManagers(Monolith, target)
    local window = Monolith.CreateWindow(target, {
        ThemePreset = "Midnight",
        Localization = {
            Dictionaries = {
                en = { heading = "Display", label = "Enabled {name}" },
                es = { heading = "Pantalla", label = "Activar {name}" },
            },
        },
    })
    local tab = window:CreateTab({ Title = "Display", TitleKey = "heading" })
    local section = tab:Section({ Title = "Options" })
    local toggle = section:Toggle({
        Title = "Enabled",
        TitleKey = "label",
        TranslationParams = { name = "UI" },
        Id = "translated",
    })
    assert(toggle.Root.Name == "Enabled UI")
    assert(window:SetLanguage("es") and tab.Title == "Pantalla" and toggle.Root.Name == "Activar UI")
    assert(window:SetLanguage("unknown") and tab.Title == "Display")
    assert(window:GetTheme().Accent == Color3.fromHex("83A8F6"))
    assert(window:UseTheme("OLED") and window:GetTheme().Window == Color3.new())
    assert(not window:UseTheme("missing"))
    local key = section:Keybind({ Title = "Shortcut", Id = "shortcut", Default = "Ctrl + K", Mode = "Hold" })
    local extra = window.Keybinds:Register({ Id = "other", Key = "Ctrl + K", Callback = function() end })
    local bindings = window.Keybinds:List()
    assert(#bindings == 2 and bindings[1].Conflict and bindings[2].Conflict)
    local shortcut = key.Root:FindFirstChildWhichIsA("TextButton", true)
    assert(shortcut.Text:find("Ctrl + K", 1, true) and shortcut.FocusRim.Enabled)
    assert(key:SetValue("Shift + K") and not window.Keybinds:List()[1].Conflict)
    assert(not shortcut.FocusRim.Enabled)
    extra:Destroy()
    assert(#window.Keybinds:List() == 1)
    assert(not key:SetValue("") and key:SetValue("Backspace"))
    key:Destroy()
    local otherTab = window:CreateTab({ Title = "Other" })
    local first = section:Keybind({ Title = "First", Id = "local1", Default = "M" })
    local second = otherTab:Section({ Title = "Other" }):Keybind({ Title = "Second", Id = "local2", Default = "M" })
    assert(not window.Keybinds:List()[1].Conflict and not window.Keybinds:List()[2].Conflict)
    local global = window.Keybinds:Register({ Id = "global", Key = "M", Callback = function() end })
    assert(window.Keybinds:List()[2].Conflict)
    local button = first.Root:FindFirstChildWhichIsA("TextButton", true)
    assert(button.Text == "Conflict · M" and button.FocusRim.Enabled)
    global:Destroy()
    assert(button.Text == "M" and not button.FocusRim.Enabled)
    first:Destroy()
    second:Destroy()
    otherTab:Destroy()
    local clearable = section:Keybind({ Title = "Optional", Id = "optional", Default = "G", AllowClear = true })
    assert(clearable:Clear() and clearable:GetValue() == "" and #window.Keybinds:List() == 0)
    assert(window.Profiles:Save("unbound") and clearable:Reset() and clearable:GetValue() == "G")
    assert(window.Profiles:Load("unbound") and clearable:GetValue() == "")
    clearable:Destroy()
    assert(#window.Keybinds:List() == 0)
    window:Destroy()
    assert(next(window.Localization.Bindings) == nil)
end

local function checkAdvanced(Monolith, target)
    local window = Monolith.CreateWindow(target, { MobileLauncher = { Mode = "Off" } })
    local section = window:CreateTab({ Title = "Advanced" }):Section({ Title = "Controls" })
    local progress = section:Progress({ Title = "Progress", Id = "progress" })
    assert(progress:SetValue(0.5) and not progress:SetValue(2))
    local badge = section:Badge({ Title = "Status", Default = "Ready" })
    assert(badge:SetValue("Done") and badge:SetColor(Color3.new(1, 0, 0)))
    local choices = { "One", { Id = "two", Title = "Two" }, { Id = "locked", Title = "Locked", Disabled = true } }
    local multi = section:MultiSelect({ Title = "Selections", Id = "selection", Options = choices })
    assert(multi:SetValue({ "two", "One" }) and multi:GetValue()[1] == "One")
    assert(not multi:SetValue({ "locked" }) and not multi:SetValue({ "One", "One" }))
    local picker = section:SearchableDropdown({ Title = "Choice", Options = choices })
    assert(picker:SetValue("two") and not picker:SetValue("locked"))
    picker:Open()
    assert(window.Popup)
    picker:Close()
    local gradient = section:GradientEditor({ Title = "Gradient", Id = "gradient" })
    assert(gradient:SetValue({
        Rotation = 90,
        Stops = { { Position = 0, Color = "#123456" }, { Position = 1, Color = "#ABCDEF", Transparency = 0.3 } },
    }))
    assert(not gradient:SetValue({ Rotation = 90, Stops = {} }))
    assert(window.Profiles:Save("advanced"))
    assert(multi:Reset() and gradient:Reset())
    assert(window.Profiles:Load("advanced") and #multi:GetValue() == 2 and gradient:GetValue().Rotation == 90)
    gradient:Open()
    assert(window.Popup)
    gradient:Close()
    local chart = section:LineChart({ Title = "Trend", Default = { 1, 4, 2 } })
    assert(chart.Root:GetAttribute("MonolithFullWidth") == true)
    assert(chart:SetValue({ -1, 0, 4 }) and not chart:SetValue({ math.huge }))
    local bars = section:BarChart({ Title = "Counts", Default = { -1, 0, 1 } })
    assert(bars:SetValue({ 5, 7 }))
    local closed = 0
    local dialog = assert(window:Dialog({
        Title = "Confirm",
        Actions = { { Id = "cancel", Title = "Cancel" }, { Id = "ok", Title = "Apply" } },
        OnClose = function()
            closed += 1
        end,
    }))
    assert(window.Modal and dialog.Root)
    local link = section:NavigationRow({
        Title = "Open display",
        Description = "Display settings",
        OnActivated = function() end,
    })
    assert(window:SetReducedMotion(true))
    local accent, control = Color3.fromHex("8CEFD0"), Color3.fromHex("D9E3EE")
    local foreground, text = Color3.fromHex("15271F"), Color3.fromHex("182531")
    assert(window:SetTheme({ Accent = accent, AccentForeground = foreground, Control = control, Text = text }))
    local primary, secondary = dialog.Root:FindFirstChild("Apply"), dialog.Root:FindFirstChild("Cancel")
    assert(primary.BackgroundColor3 == accent and primary.TextColor3 == foreground, "Open dialog lost its accent")
    assert(secondary.BackgroundColor3 == control and secondary.TextColor3 == text, "Open dialog lost its theme")
    assert(link.Label.Title.TextColor3 == text, "Navigation row kept stale text after a theme change")
    assert(dialog:Close() and not dialog:Close() and closed == 1 and not window.Modal)
    window:Destroy()
    assert(not progress:SetValue(0.2) and not multi:SetValue({}))
end

local function checkDataControls(Monolith, target)
    local window = Monolith.CreateWindow(target)
    local section = window:CreateTab({ Title = "Data" }):Section({ Title = "Widgets" })
    local list =
        section:ListBox({ Title = "List", Options = { "A", "B", { Id = "C", Title = "Locked", Disabled = true } } })
    assert(list:SetValue("B") and not list:SetValue("C"))
    local data = section:DataTable({
        Title = "Table",
        Columns = { { Id = "name", Title = "Name" }, { Id = "count", Title = "Count" } },
        Rows = { { name = "Alpha", count = 3 }, { name = "Beta", count = 2 } },
    })
    assert(data.Root:GetAttribute("MonolithFullWidth") == true)
    assert(data:GetVisibleCount() == 2)
    assert(data:SetQuery("alpha") and data:GetVisibleCount() == 1)
    assert(data:Sort("count", true))
    assert(not data:SetRows({ { count = {} } }))
    local tree = section:TreeView({
        Title = "Tree",
        Nodes = { { Id = "root", Title = "Root", Children = { { Id = "leaf", Title = "Leaf" } } } },
    })
    assert(tree:SetExpanded("root", true) and not tree:SetExpanded("missing", true))
    local viewer = section:CodeViewer({ Title = "Code", Default = "return true" })
    assert(viewer:SetValue("return false"))
    local gallery = section:ImageGallery({ Title = "Gallery", Images = {} })
    assert(gallery:SetImages({ 123 }) and not gallery:SetImages({ "invalid" }))
    local spinner = section:Spinner({ Title = "Loading", Default = false })
    assert(window:SetReducedMotion(true) and spinner:SetValue(true))
    assert(window:SetReducedMotion(false) and spinner:SetValue(false))
    local image = section:Image({ Title = "Image", Image = 123 })
    assert(image:SetImage(456) and not image:SetImage("invalid"))
    local icon = section:IconButton({ Title = "Refresh", ButtonIcon = "lucide:refresh-cw" })
    assert(icon:SetButtonIcon("lucide:settings"))
    local failure = section:ErrorState({ Title = "Failure", Text = "Unavailable" })
    assert(failure:SetText("Retry"))
    local state = section:EmptyState({ Title = "Results" })
    assert(state:SetText("No results"))
    window:Destroy()
    assert(not data:SetRows({}) and not tree:SetNodes({}) and not spinner:SetValue(true))
end

return function(target)
    checkDataControls(require(storage.Monolith), target)
    checkDataControls(require(storage.MonolithBundle), target)
    checkAdvanced(require(storage.Monolith), target)
    checkAdvanced(require(storage.MonolithBundle), target)
    checkAdditionalManagers(require(storage.Monolith), target)
    checkAdditionalManagers(require(storage.MonolithBundle), target)
    checkWindowOptions(require(storage.Monolith), target)
    checkWindowOptions(require(storage.MonolithBundle), target)
    checkBasicControls(require(storage.Monolith), target)
    checkBasicControls(require(storage.MonolithBundle), target)
    checkManagers(require(storage.Monolith), target)
    checkManagers(require(storage.MonolithBundle), target)
    checkQueuedAutosave(require(storage.Monolith), target)
    checkQueuedAutosave(require(storage.MonolithBundle), target)
    checkProfileAutomation(require(storage.Monolith), target)
    checkProfileAutomation(require(storage.MonolithBundle), target)
    check(require(storage.Monolith), target)
    check(require(storage.MonolithBundle), target)
    local label = Instance.new("TextLabel")
    label.Name = "SourceAndBundlePassed"
    label.Text = "Native source and standalone bundle passed"
    label.Size = UDim2.fromOffset(480, 40)
    label.Parent = target
end
