--!strict

local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target: Instance)
    local icons = Monolith.Icons.new()
    local craft = assert(icons:Resolve("craft:2d-axis-stroke"))
    local base = assert(icons:Resolve("lucide:palette"))
    local alias = assert(icons:Resolve("sf:magnifyingglass"))
    assert(alias.Id == "lucide:search")
    assert(assert(icons:Resolve("sfsymbols:HouseFill")).Id == "solar:home-2-bold")
    assert(icons:Resolve("lucide:unlisted-example") == nil)

    local atlas = craft.Layers[1]
    local rect = assert(atlas.Rect)
    icons:RegisterAtlas("example", {
        Spritesheets = { ["1"] = atlas.Image },
        Icons = {
            layered = {
                Image = 1,
                ImageRectPosition = Vector2.new(rect[1], rect[2]),
                ImageRectSize = Vector2.new(rect[3], rect[4]),
                Parts = { "second" },
            },
            second = {
                Image = base.Layers[1].Image,
                ImageRectPosition = Vector2.zero,
                ImageRectSize = Vector2.zero,
            },
        },
    })
    local descriptor = assert(icons:Resolve("example:layered"))
    assert(#descriptor.Layers == 2 and assert(descriptor.Layers[1].Rect)[3] == rect[3])

    local root = Instance.new("Frame")
    root.Name = "CompositionExample"
    root.Size = UDim2.fromScale(1, 1)
    root.BackgroundColor3 = Color3.fromHex("17181B")
    root.BorderSizePixel = 0
    root.Parent = target
    local insets = Instance.new("UIPadding")
    insets.PaddingLeft = UDim.new(0, 24)
    insets.PaddingRight = UDim.new(0, 24)
    insets.PaddingTop = UDim.new(0, 24)
    insets.Parent = root
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 12)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = root

    local function demoButton(caption: string, width: number): TextButton
        local button = Instance.new("TextButton")
        button.Size = UDim2.fromOffset(width, 30)
        button.Text = caption
        button.TextColor3 = Color3.fromHex("EDEEF0")
        button.TextSize = 14
        button.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json")
        button.BackgroundColor3 = Color3.fromHex("383B44")
        button.BorderSizePixel = 0
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 7)
        corner.Parent = button
        return button
    end

    local actions: { GuiObject } = { demoButton("Reset", 64) }
    local controls: { GuiObject } = { demoButton("#72B4F1", 88), demoButton("On", 40) }
    local heading = Monolith.Components.Section(root, {
        Title = "Appearance",
        Description = "Theme and density settings.",
        Icon = "lucide:palette",
        Icons = icons,
        Actions = actions,
    })
    Monolith.Components.Row(heading.Body, {
        Title = "Accent color",
        Description = "This row owns two inline controls.",
        Icon = "lucide:settings",
        Icons = icons,
        Controls = controls,
    })
    Monolith.Components.NavigationRow(heading.Body, {
        Title = "Open icon catalog",
        Description = "Navigate to a related page.",
        LayoutOrder = 1,
        OnActivated = function()
            heading.Root:SetAttribute("NavigationRequested", true)
        end,
    })
    local metrics = Monolith.Components.Container(root)
    metrics.LayoutOrder = 1
    Monolith.Components.Statistic(metrics, {
        Title = "Craft mapping",
        Value = "96 px",
        Description = "Native texture crop",
        Icon = "craft:2d-axis-stroke",
        Icons = icons,
    })
    local theme: { [string]: Color3 | number } = {
        Surface = Color3.fromHex("292B31"),
        Icon = Color3.fromHex("EDF1F7"),
        Accent = Color3.fromHex("72B4F1"),
    }
    local layered = assert(icons:Create(metrics, "example:layered", {
        Size = 36,
        Padding = 3,
        CornerRadius = 8,
        Background = "Surface",
        LayerColors = { "Icon", "Accent" },
        LayerTransparency = { 0, 0.4 },
        Theme = theme,
    }))
    assert(layered.Frame:FindFirstChild("Layer 2"))

    return function()
        root:Destroy()
    end
end
