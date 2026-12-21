local storage = game:GetService("ReplicatedStorage")
local input = game:GetService("UserInputService")

local function check(library, playerGui)
    local window = library.CreateWindow(playerGui, {
        Title = "Core fixture",
        Branding = { Enabled = false },
        WindowControls = { Style = "Custom", Close = { Icon = 12345 } },
        Appearance = { Components = { Toggle = { Accent = Color3.fromRGB(40, 180, 120) } } },
    })
    assert(not window.Root:FindFirstChild("Wallpaper"))
    assert(window:SetBackground({
        File = "wall.png",
        Resolve = function(path)
            return "rbxasset://textures/" .. path
        end,
        Transparency = 0.5,
    }))
    local layer = window.Root:FindFirstChild("Wallpaper")
    assert(layer.Image == "rbxasset://textures/wall.png" and layer.ImageTransparency == 0.5)
    assert(layer.ScaleType == Enum.ScaleType.Crop and layer.ZIndex == 0 and not layer.Active)
    assert(not window:SetBackground({
        File = "missing.png",
        Resolve = function()
            error("missing")
        end,
    }))
    assert(not window:SetBackground({ Image = "bad", Dim = 2 }))
    assert(layer.Image == "rbxasset://textures/wall.png")
    assert(window:SetBackground({ Image = "rbxassetid://12345", Target = "Sidebar", ScaleType = "Fit" }))
    assert(layer.Parent == window.Rail and layer.ScaleType == Enum.ScaleType.Fit)
    assert(window:UseTheme("OLED") and layer.Parent == window.Rail)
    assert(window:SetBackground(false) and layer.Parent == nil)
    assert(window:UseTheme("Graphite"))
    assert(window.VisibilityKey == "K" and window.CommandPalette == nil)
    assert(window:SetVisibilityKeybind("Shift+Ctrl+L") and window.VisibilityKey == "Ctrl + Shift + L")
    assert(not window:SetVisibilityKeybind("Ctrl + BadKey"))
    assert(window:SetLogo(12345) and not window.Brand.Parent.Visible)
    assert(window:SetBranding({ Enabled = true, Icon = 12345 }) and window.Brand.Parent.Visible)
    assert(window.Brand.Icon ~= nil)
    assert(window:SetLogo(false) and not window.Brand.Parent.Visible)
    local chrome = window.Root:FindFirstChild("WindowControls", true)
    local close = chrome and chrome:FindFirstChild("Close")
    assert(close and close:FindFirstChildWhichIsA("ImageLabel", true), "custom window control icon not rendered")
    local first = window:CreateTab({ Title = "A" })
    local second = window:CreateTab({ Title = "B" })
    local third = window:CreateTab({ Title = "C" })
    assert(window:UseTheme("Graphite", { Accent = Color3.fromHex("BFA7FC") }))
    local purple = window:GetTheme().Selected
    assert(purple.R > purple.G and purple.B > purple.R)
    assert(window:SetTheme({ Accent = Color3.fromHex("52F6AA") }) and window:GetTheme().Selected.G > purple.G)
    assert(window:SetTheme({ Selected = purple }) and window:SetTheme({ Accent = Color3.new(1, 0, 0) }))
    assert(window:GetTheme().Selected == purple)
    assert(window:UseTheme("Graphite"))
    local accent = Color3.fromRGB(110, 130, 235)
    local section = first:Section({ Title = "Settings", Collapsible = true })
    local toggle = section:Toggle({ Title = "Family override", Default = true })
    local individual =
        section:Toggle({ Title = "Individual override", Default = true, Appearance = { Accent = accent } })
    assert(window.Appearance:Get("Toggle").Colors.Accent == Color3.fromRGB(40, 180, 120))
    assert(window:SetTheme({ Accent = Color3.fromRGB(220, 160, 48) }))
    assert(window:GetTheme().Accent == Color3.fromRGB(220, 160, 48))
    assert(window.Appearance:Get("Toggle", { Colors = { Accent = accent } }).Colors.Accent == accent)
    assert(toggle:GetValue() and individual:GetValue())
    assert(window:UseTheme("Light") and window:GetTheme().Text == Color3.fromHex("1C2635"))
    task.wait(0.05)
    assert(window:SelectTab(second) and window:SelectTab(third) and window:SelectTab(first))
    assert(window.Active == first and first.Page.Visible and not second.Page.Visible and not third.Page.Visible)
    assert(window:SetReducedMotion(true))
    assert(next(window.Motion.Jobs) == nil)
    assert(input.KeyboardEnabled, "Run this fixture with the desktop input profile")
    do
        for _ = 1, 4 do
            assert(window:Minimize() and not window.Root.Visible)
            assert(window:RestoreWindow() and window.Root.Visible)
        end
        assert(window:SetReducedMotion(false))
        assert(window:Minimize())
        local position = window.Root.Position
        task.wait(0.08)
        assert(window.Root.Visible and position ~= window.Root.Position, "No intermediate minimize frame")
        assert(window:RestoreWindow() and window:IsVisible())
        task.wait(0.22)
        assert(window.Root.Visible and window.Root.Position == window.Geometry.FramePosition)
        assert(window:Minimize())
    end
    window:Destroy()
    assert(next(window.Motion.Jobs) == nil)
    assert(not playerGui:FindFirstChild("Core fixture"), "Window destruction left its screen GUI")
end

local function checkMaterialsAndMotion(library, gui)
    local window = library.CreateWindow(gui, { CommandPalette = true })
    local motion = window.Motion
    local function timing(name, milliseconds)
        assert(math.abs(motion.Settings[name].Time * 1000 - milliseconds) < 0.01, name)
    end
    for name, milliseconds in pairs({
        Hover = 110,
        Press = 90,
        Toggle = 180,
        Navigation = 200,
        Dropdown = 180,
        Dialog = 240,
        WindowOpen = 280,
    }) do
        timing(name, milliseconds)
    end
    local opening = assert(motion.Jobs.WindowFrame)
    local first = window:CreateTab({ Title = "Audio" })
    local second = window:CreateTab({ Title = "Video" })
    assert(motion.Jobs.WindowFrame == opening, "Building a sidebar interrupted the opening transition")
    local section = first:Section({ Title = "Volume" })
    assert(window.Root:GetAttribute("MonolithMaterial") == "Foundation")
    assert(window.Rail:GetAttribute("MonolithMaterial") == "Glass")
    assert(section.Body:GetAttribute("MonolithMaterial") == "Surface")
    assert(section.Body:FindFirstChild("MaterialLight") and section.Body.BackgroundTransparency < 0.07)
    assert(section.Body.MaterialLight.Color.Keypoints[2].Value == window:GetTheme().Group)
    local entry = section:Input({ Title = "Device name" }).Root:FindFirstChildWhichIsA("TextBox", true)
    assert(entry.FocusRim.Thickness == 1)
    -- CaptureFocus is unavailable in the offline emulator. Exercise both
    -- material transitions directly on a real text input.
    local material = require(storage.Monolith.Runtime.Material)
    material.focus(entry, window.Material, true)
    assert(entry:GetAttribute("MonolithMaterial") == "Elevated")
    local shadow = entry:FindFirstChild("MaterialShadow")
    material.focus(entry, window.Material, true)
    assert(entry:FindFirstChild("MaterialShadow") == shadow)
    material.focus(entry, window.Material, false)
    assert(not entry:GetAttribute("MonolithMaterial") and not entry:FindFirstChild("MaterialShadow"))
    local sound = section:Toggle({ Title = "Enabled", Default = false })
    local track = sound.Root:FindFirstChildWhichIsA("TextButton", true)
    local thumb = track:FindFirstChildWhichIsA("Frame")
    assert(sound:SetValue(true))
    assert(motion.Jobs[thumb] and motion.Jobs[track])
    window:SetReducedMotion(true)
    assert(thumb.Position.X.Offset == 21 and track.BackgroundColor3 == window:GetTheme().Accent)
    assert(not next(motion.Jobs))
    assert(window:SetReducedMotion(false))
    assert(sound:SetValue(false) and sound:SetValue(true))
    assert(window:SelectTab(second) and window:SelectTab(first))
    assert(window:SetReducedMotion(true))
    assert(thumb.Position.X.Offset == 21 and not next(motion.Jobs))
    local menu = section:Dropdown({ Title = "Output", Options = { "Headphones", "Speakers" } })
    assert(menu.Open())
    local glass = window.Overlay:FindFirstChild("DropdownOptions", true).Parent
    assert(glass:GetAttribute("MonolithMaterial") == "Glass" and glass.BackgroundTransparency == 0)
    menu.Close()
    local dialog = assert(window:Dialog({ Title = "Confirm" }))
    assert(dialog.Root:GetAttribute("MonolithMaterial") == "Elevated")
    dialog:Close()
    assert(window.CommandPalette:Open())
    local palette = window.Overlay:FindFirstChild("CommandPalette", true)
    assert(palette:GetAttribute("MonolithMaterial") == "Elevated")
    assert(window:UseTheme("Light") and palette.BackgroundTransparency == 0)
    window.CommandPalette:Close()
    assert(window:SetMotion({
        Controls = { Duration = 0.15 },
        Speed = 2,
        Toggle = { Duration = 0.26 },
        Overlay = false,
        Window = false,
    }))
    timing("Hover", 75)
    timing("Press", 75)
    timing("Toggle", 130)
    timing("WindowOpen", 0)
    timing("Dropdown", 0)
    timing("Dialog", 0)
    assert(not window:SetMotion({ Dialog = { Duration = -1 } }))
    timing("Dialog", 0)
    window:Destroy()
    assert(not next(motion.Jobs))
end

local function checkTouchGeometry(library, gui)
    local viewport = { AbsoluteSize = Vector2.new(800, 340) }
    local saved
    local options = {
        Title = "Touch resize storage",
        WindowKey = "touch-resize",
        GeometryStorage = {
            Read = function()
                return saved
            end,
            Write = function(_, value)
                saved = value
            end,
        },
        Motion = { Enabled = false },
    }
    local function mount()
        local window = library.CreateWindow(gui, options)
        window.Geometry.Surface = viewport
        window.Geometry.CompactFor = function(bounds)
            local compact = bounds.X < 1024 or bounds.Y < 560
            return compact, compact and bounds.X > bounds.Y, true
        end
        window.Geometry:Layout()
        return window
    end
    local window = mount()
    local phone = viewport.AbsoluteSize
    local testTab = window:CreateTab({ Title = "Display" })
    local testPage = testTab.Page
    viewport.AbsoluteSize = Vector2.new(1366, 966)
    window.Geometry:Layout()
    assert(window.Root.Size.X.Offset > 1000 and window.Root.Size.Y.Offset > 700)
    assert(window.Root.Size.X.Offset + testPage.Size.X.Offset <= 664, "Tablet rows exceed the page limit")
    local geometry = window.Geometry
    local anchor, desktopPosition = geometry.Center, geometry.Position
    geometry:Move(anchor, Vector2.new(-20, 18), false)
    assert(geometry.Center == anchor + Vector2.new(-20, 18) and geometry.Position == desktopPosition)
    geometry:Move(geometry.Center, Vector2.new(20, -18), false)
    local section = testTab:Section({ Title = "Tablet" })
    local toggle = section:Toggle({ Title = "Enabled" })
    local hit = toggle.Root:FindFirstChildWhichIsA("TextButton", true)
    assert(hit.Size == UDim2.fromOffset(44, 44))
    local face = hit:FindFirstChildWhichIsA("Frame")
    assert(face.Size == UDim2.fromOffset(40, 22) and toggle:SetValue(true))
    assert(face.BackgroundColor3 == window:GetTheme().Accent)
    local dropdown = section:Dropdown({ Title = "Menu", Options = { "One", "Two" } })
    assert(dropdown.Root:FindFirstChildWhichIsA("TextButton", true).Size.Y.Offset == 44)
    assert(section:Input({ Title = "Alias" }).Root:FindFirstChildWhichIsA("TextBox", true).Size.Y.Offset == 44)
    assert(window:UseTheme("Light") and toggle:SetValue(false))
    assert(face.BackgroundColor3 == Color3.fromHex("77797F"))
    viewport.AbsoluteSize = phone
    window.Geometry:Layout()
    assert(window:SetBranding({ Enabled = false, Title = false, Subtitle = false }))
    assert(window.HorizontalNavigation and not window.Rail.Visible and window.PageTop < 70)
    assert(
        testPage.Position.X.Offset + testPage.Size.X.Offset < window.Root.WindowResizeGrip.Position.X.Offset,
        "The page overlaps the resize grip"
    )
    assert(window:SetBackground({ Image = "rbxasset://test.jpg", Target = "Sidebar" }))
    assert(window.Rail.Visible and not window.HorizontalNavigation)
    assert(window:SetBackground(false) and window.HorizontalNavigation)
    assert(window:SetBranding({ Title = "Preferences" }) and window.Rail.Visible)
    for _, style in ipairs({ "Windows", "Minimal" }) do
        assert(window:SetWindowControls({ Style = style }))
        local controls = window.Root.WindowControls
        assert(
            controls.Minimize.Position.X.Offset < controls.Maximize.Position.X.Offset
                and controls.Maximize.Position.X.Offset < controls.Close.Position.X.Offset
        )
    end
    assert(window:SetWindowControls({ Style = "Windows", Order = { "Close", "Minimize" } }))
    assert(window.Root.WindowControls.Close.Position.X.Offset == 0)
    local desktop = window:GetGeometry().Size
    local from = Vector2.new(window.Root.Size.X.Offset, window.Root.Size.Y.Offset)
    local topLeft = geometry.Center - from / 2
    assert(geometry:Resize(from, topLeft, Vector2.new(-80, -30), 1))
    local landscape = window:GetGeometry().TouchSize
    assert(landscape == from - Vector2.new(80, 30))
    geometry:Commit()
    assert(window:GetGeometry().Size == desktop)
    assert(window:SetMaximized(true) and not geometry:CanResize())
    assert(window:SetMaximized(false) and geometry:CanResize())
    assert(window.Root.Size == UDim2.fromOffset(landscape.X, landscape.Y))
    viewport.AbsoluteSize = Vector2.new(390, 780)
    geometry:Layout()
    assert(geometry.TouchMode == "Portrait" and window:GetGeometry().TouchSize == nil)
    assert(window:IsVisible() and window.Surface.Visible and window.Root.Visible, "Portrait must remain accessible")
    local portrait = testTab:Section({ Title = "Touch targets" })
    local field = portrait:Input({ Title = "Field" })
    assert(field.Root:FindFirstChildWhichIsA("TextBox", true).Size.Y.Offset == 44)
    assert(
        testPage.Position.Y.Offset + testPage.Size.Y.Offset < window.Root.WindowResizeGrip.Position.Y.Offset,
        "Portrait page must clear the resize handle"
    )
    portrait:Destroy()
    assert(window:SetGeometry({ TouchSize = Vector2.new(285, 420) }))
    assert(window:GetGeometry().TouchSize == Vector2.new(285, 420))
    window:Destroy()

    window = mount()
    assert(window:GetGeometry().TouchSize == Vector2.new(285, 420))
    window:Minimize()
    viewport.AbsoluteSize = Vector2.new(800, 340)
    window.Geometry:Layout()
    assert(not window:IsVisible(), "Rotation reopened a minimized window")
    window:RestoreWindow()
    assert(window:IsVisible() and window.Surface.Visible)
    assert(window:GetGeometry().TouchSize == landscape)
    assert(window:GetGeometry().Size == desktop)
    window:Destroy()
end

local function checkNotificationMotion(library, gui)
    local window = library.CreateWindow(gui, { Motion = { WindowOpen = false } })
    local manager = window.Notifications
    manager._limit = function()
        return 1
    end
    local first = assert(window:Notify({ Title = "First", Duration = 0 }))
    local nextNotice = assert(window:Notify({ Title = "Second", Duration = 0 }))
    assert(first.Group and not nextNotice.Panel)
    task.wait(0.06)
    first:Dismiss()
    first:Dismiss()
    assert(first.Scope.closed and not first.Panel and not first:SetProgress(0.5))
    assert(
        next(manager.Exits) and nextNotice.Panel and not nextNotice.Panel.Visible,
        "The active exit must reserve its slot"
    )
    assert(window:SetReducedMotion(true))
    assert(not next(manager.Exits) and nextNotice.Panel and nextNotice.Panel.Position == nextNotice.Position)
    assert(not window.Overlay:FindFirstChild("NotificationTransition"))
    nextNotice:Dismiss()
    assert(not next(manager.Exits))
    assert(window:SetReducedMotion(false))
    local rapid = assert(window:Notify({ Title = "Rapid", Duration = 0 }))
    task.wait(0.04)
    rapid:Dismiss()
    manager:Clear()
    assert(not next(manager.Exits) and not window.Overlay:FindFirstChild("NotificationTransition"))
    assert(window:SetMotion({ Overlay = false }))
    local actionable = assert(window:Notify({
        Title = "Sync paused",
        Action = { Text = "Resume", Callback = function() end },
        Duration = 0,
    }))
    local close = actionable.Panel["Dismiss notification"]
    local resume = actionable.Panel.Resume
    assert(
        close.Position.Y.Offset + close.Size.Y.Offset <= resume.Position.Y.Offset,
        "Close and action targets overlap on title-only notifications"
    )
    assert(actionable:SetProgress(0.5))
    assert(resume.Position.Y.Offset + resume.Size.Y.Offset <= actionable.Panel.Size.Y.Offset - 14)
    actionable:Dismiss()
    local hold = assert(window:Notify({ Title = "Hold", Duration = 8 }))
    local queued = assert(window:Notify({ Title = "Waiting", Duration = 0 }))
    local failure = assert(window:Notify({ Title = "Failed", Kind = "Error", Duration = 0 }))
    local failure2 = assert(window:Notify({ Title = "Offline", Kind = "Error", Duration = 0 }))
    assert(manager.Queue[1] == failure and manager.Queue[2] == failure2 and manager.Queue[3] == queued)
    assert(hold.Panel.NotificationQueueCount.Visible and hold.Panel.NotificationQueueCount.Text == "3 queued")
    hold:Dismiss()
    assert(failure.Panel.Visible and not queued.Panel)
    failure:Dismiss()
    failure2:Dismiss()
    assert(queued.Panel.Visible)
    queued:Dismiss()
    local persistent = assert(window:Notify({ Title = "Syncing", Duration = 0 }))
    local urgent = assert(window:Notify({ Title = "Network failure", Kind = "Error", Duration = 0 }))
    assert(urgent.Panel.Visible and not persistent.Panel.Visible and not persistent.Scope.closed)
    urgent:Dismiss()
    assert(persistent.Panel.Visible)
    persistent:Dismiss()
    for i = 1, 12 do
        local transient = assert(window:Notify({ Title = "Saving", Progress = i / 12, Duration = 0 }))
        assert(transient:Complete("Done"))
        transient:Dismiss()
    end
    assert(not next(manager.Exits) and #manager.Active == 0)
    local sync = assert(window:Notify({ Title = "Sync", Progress = 0.25, Duration = 0 }))
    local slot = sync.Panel
    local waiting = assert(window:Notify({ Title = "Waiting", Progress = 0.4, Duration = 0 }))
    assert(waiting:Complete("Uploaded") and waiting.Panel == nil)
    assert(sync:SetProgress(1) and sync:Complete("Saved"))
    assert(sync.Panel == slot and sync.Kind == "Success" and sync.Progress == nil)
    assert(not sync:SetProgress(0.8) and not sync:Complete("Again"))
    assert(manager:GetHistory()[1].Title == "Uploaded" and manager:GetHistory()[2].Title == "Saved")
    sync:Dismiss()
    assert(waiting.Panel.Visible and waiting.Kind == "Success" and not waiting.Panel.NotificationQueueCount.Visible)
    waiting:Dismiss()
    local instant = assert(window:Notify({ Title = "Instant", Duration = 0 }))
    assert(not instant.Group)
    instant:Dismiss()
    assert(not next(manager.Exits))
    window.Overlay.Visible = false
    local paused = assert(window:Notify({ Title = "Paused", Duration = 0.06 }))
    task.wait(0.12)
    assert(not paused.Scope.closed, "Hidden overlay consumed its notification timer")
    window.Overlay.Visible = true
    local modal = assert(window:Dialog({ Title = "Apply changes?" }))
    assert(not paused.Panel.Visible)
    task.wait(0.09)
    assert(not paused.Scope.closed, "A modal consumed the notification timer")
    modal:Close()
    assert(paused.Panel.Visible)
    task.wait(0.12)
    assert(paused.Scope.closed)
    window:SetMotion({})
    local ending = assert(window:Notify({ Title = "End", Duration = 0 }))
    task.wait(0.04)
    ending:Dismiss()
    assert(next(manager.Exits))
    window:Destroy()
    assert(not next(manager.Exits) and not next(window.Motion.Jobs))
end

local function checkNotificationResize(library, gui)
    local screen = Instance.new("ScreenGui")
    screen.Parent = gui
    local host = Instance.new("Frame")
    host.Size = UDim2.fromOffset(800, 450)
    host.Parent = screen
    local window = library.CreateWindow(host, { Motion = { Enabled = false } })
    task.wait()
    local first = assert(window:Notify({ Title = "First", Duration = 0 }))
    assert(window:Notify({ Title = "Second", Duration = 0 }))
    local third = assert(window:Notify({ Title = "Third", Duration = 0.2 }))
    assert(third.Panel.Visible)
    -- Drive the narrow-layout limit directly because this harness has no native layout pass.
    window.Notifications._limit = function()
        return 2
    end
    window.Notifications:_advance()
    assert(not third.Panel.Visible, "Narrow host should hide a third notice")
    task.wait(0.25)
    assert(not third.Scope.closed, "A notice expired while hidden by a narrower layout")
    first:Dismiss()
    assert(third.Panel.Visible, "The waiting notice did not return")
    task.wait(0.25)
    assert(third.Scope.closed, "The notice did not expire after returning")
    window:Destroy()
    screen:Destroy()
end

return function()
    local players = game:GetService("Players")
    local player = players.LocalPlayer or players:GetPlayers()[1]
    local gui = player:WaitForChild("PlayerGui")
    for _, module in ipairs({ storage.Monolith, storage.MonolithBundle }) do
        local library = require(module)
        check(library, gui)
        checkMaterialsAndMotion(library, gui)
        checkTouchGeometry(library, gui)
        checkNotificationResize(library, gui)
        checkNotificationMotion(library, gui)
    end

    local first = require(storage.Monolith).CreateWindow(gui, { Launcher = { Desktop = { Enabled = true } } })
    local second = require(storage.Monolith).CreateWindow(gui, { Launcher = { Desktop = { Enabled = true } } })
    local host = assert(gui:FindFirstChild("MonolithTopbar"), "Shared launcher GUI was not created")
    assert(first.Launcher.Topbar.Button ~= second.Launcher.Topbar.Button)
    first:Destroy()
    assert(host.Parent == gui and second.Launcher.Topbar.Button.Parent == host)
    second:Destroy()
    assert(not gui:FindFirstChild("MonolithTopbar"), "Last window left a launcher GUI")

    local Topbar = require(storage.Monolith.Runtime.Topbar)
    local function entry(serial, order, alignment)
        return {
            Wanted = true,
            Serial = serial,
            Width = 44,
            Options = { Order = order, Alignment = alignment, Size = 44, MarginY = 2, Margin = 6, RightReserve = 0 },
        }
    end
    local left = entry(2, 0, "Left")
    local right = entry(3, 1, "Right")
    local priority = entry(1, 0, "Left")
    local wide = Topbar.Place({ left, right, priority }, 160, 58)
    assert(wide[priority].X < wide[left].X and wide[left].X + 44 <= wide[right].X)
    local narrow = Topbar.Place({ left, right, priority }, 108, 58)
    assert(narrow[priority] and narrow[left] and not narrow[right])
    assert(next(Topbar.Place({ left, right, priority }, 105, 0)) == nil)
    print("CoreExperiencePassed")
end
