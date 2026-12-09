local storage = game:GetService("ReplicatedStorage")
local input = game:GetService("UserInputService")

local function check(library, playerGui)
    local window = library.CreateWindow(playerGui, {
        Title = "Core fixture",
        Branding = { Enabled = false },
        WindowControls = { Style = "Custom", Close = { Icon = 12345 } },
        Appearance = { Components = { Toggle = { Accent = Color3.fromRGB(40, 180, 120) } } },
    })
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

return function()
    local players = game:GetService("Players")
    local player = players.LocalPlayer or players:GetPlayers()[1]
    local gui = player:WaitForChild("PlayerGui")
    check(require(storage.Monolith), gui)
    check(require(storage.MonolithBundle), gui)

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
