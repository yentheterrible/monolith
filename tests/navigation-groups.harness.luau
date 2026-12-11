local storage = game:GetService("ReplicatedStorage")

local function verify(library, screen)
    local window = library.CreateWindow(screen, { Motion = { Enabled = false }, Navigation = { GroupSpacing = 6 } })
    local production = window:CreateGroup({ Title = "Production", Divider = true })
    local first = production:CreateTab({ Title = "Overview", Icon = "lucide:house" })
    local plain = production:CreateTab({ Title = "Notes" })
    local silent = window:CreateGroup({ Label = false, Spacing = 0 })
    local fallback = silent:CreateTab({ Title = "Settings", Icon = "missing:unknown" })
    local header = window.Nav:FindFirstChild("Production Group")
    assert(header and header.Visible and header.LayoutOrder < first.Button.LayoutOrder)
    assert(header:FindFirstChild("GroupDivider") and not window.Nav:FindFirstChild("NavigationGroup"))
    local expected = first.Button:FindFirstChildWhichIsA("TextLabel").Position
    assert(plain.Button:FindFirstChildWhichIsA("TextLabel").Position == expected)
    assert(not fallback.Button:FindFirstChild("NavigationIcon"))
    assert(not plain:SetIcon("missing:unknown"))
    assert(plain:SetIcon("lucide:radio") and plain.Button:FindFirstChild("NavigationIcon"))
    assert(plain:SetIcon(false) and not plain.Button:FindFirstChild("NavigationIcon"))
    window:SetSidebarSearch("settings")
    assert(not header.Visible and fallback.Button.Visible)
    window:SetSidebarSearch("")
    first:SetVisible(false)
    assert(window.Active == plain)
    production:SetVisible(false)
    assert(window.Active == fallback and not header.Visible)
    production:SetVisible(true)
    production:SetOrder(40)
    assert(header.LayoutOrder > fallback.Button.LayoutOrder)

    local disposed, painted = false, 0
    local custom = fallback:Content(function(parent, scope)
        assert(parent.BackgroundTransparency == 1)
        window:BindTheme(scope, function(colors)
            assert(typeof(colors.Accent) == "Color3")
            painted += 1
        end)
        return function()
            disposed = true
        end
    end)
    assert(custom.Parent and painted == 1)
    assert(window:SetTheme({ Text = Color3.fromRGB(212, 223, 232) }) and painted == 2)
    local section = fallback:Section({
        Header = false,
        Dividers = false,
        Appearance = { Typography = { Size = 21 }, Geometry = { Radius = 8 } },
    })
    local entry = section:Button({ Title = "Apply", Text = "Apply", ButtonIcon = "lucide:check" })
    assert(not section.Root:FindFirstChild("Header") and not entry.Root:FindFirstChild("Separator"))
    assert(entry.Root:FindFirstChild("ButtonLabel", true))
    assert(entry.Root:FindFirstChild("Title", true).TextSize == 21)
    local override = section:Button({ Title = "Reset", Appearance = { Typography = { Size = 17 } } })
    assert(override.Root:FindFirstChild("Title", true).TextSize == 17)
    assert(window:SetBranding({ Icon = "lucide:compass", Title = "Northline", Subtitle = false }))
    assert(window.Brand.Title.Text == "Northline" and not window.Brand.Subtitle.Visible)
    assert(window:SetBranding({ Enabled = false, Title = false, Subtitle = false }))
    assert(window.Nav.Position.Y.Offset <= 50 and not window.Brand.Parent.Visible)
    assert(window:SetBranding({ Title = "Northline" }) and window.Nav.Position.Y.Offset > 50)
    fallback:Destroy()
    assert(disposed and not custom.Parent)
    window:Destroy()
end

return function()
    local target = Instance.new("ScreenGui")
    verify(require(storage.Monolith), target)
    verify(require(storage.MonolithBundle), target)
    assert(#target:GetChildren() == 0)
    target:Destroy()
    print("NavigationGroupsPassed")
end
