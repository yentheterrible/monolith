local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

local catalogs = {
    Lucide = { "lucide:house", "lucide:radio", "lucide:search", "lucide:compass" },
    Solar = { "solar:home-angle-outline", "solar:settings-outline", "solar:folder-open-outline", "solar:heart-outline" },
    Gravity = { "gravity:house", "gravity:sliders", "gravity:layers", "gravity:circle-check" },
    Craft = {
        "craft:2d-axis-stroke",
        "craft:accessibility-stroke",
        "craft:air-conditionar-ac-on-stroke",
        "craft:wallet-03-stroke",
    },
    Aliases = { "sf:magnifyingglass", "sf:house.fill", "sf:gearshape" },
}

return {
    controls = { Pack = { "Lucide", "Solar", "Gravity", "Craft", "Aliases" } },
    story = function(props)
        local pack = props.controls.Pack or "Lucide"
        local icons = Monolith.Icons.new()
        local window = Monolith.CreateWindow(props.target, {
            Title = "Icons",
            Icons = icons,
            Size = Vector2.new(560, 310),
            MinSize = Vector2.new(560, 300),
            Navigation = { Mode = "None" },
            WindowControls = { Style = "None" },
            Branding = { Enabled = false },
            ThemePreset = "Graphite",
        })
        local tab = window:CreateTab({ Title = pack })
        tab:Content(function(host)
            host.Name = "Interface symbols"
            host.AutomaticSize = Enum.AutomaticSize.None
            host.Size = UDim2.new(1, 0, 0, 168)
            local layout = Instance.new("UIGridLayout")
            layout.CellSize = UDim2.new(0.5, -5, 0, 76)
            layout.CellPadding = UDim2.fromOffset(10, 10)
            layout.SortOrder = Enum.SortOrder.LayoutOrder
            layout.Parent = host
            for order, identifier in ipairs(catalogs[pack]) do
                local sample = Instance.new("Frame")
                sample.Name = identifier
                sample.BackgroundColor3 = Color3.fromHex("232730")
                sample.LayoutOrder = order
                sample.Parent = host
                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(0, 7)
                corner.Parent = sample
                local icon = assert(icons:Create(sample, identifier, { Size = 26, Color = Color3.fromHex("DDE8FA") }))
                icon.Frame.Position = UDim2.fromOffset(14, 25)
                local label = Instance.new("TextLabel")
                label.AnchorPoint = Vector2.new(0, 0.5)
                label.Position = UDim2.new(0, 52, 0.5, 0)
                label.Size = UDim2.new(1, -62, 1, -14)
                label.BackgroundTransparency = 1
                label.TextXAlignment = Enum.TextXAlignment.Left
                label.TextWrapped = true
                label.TextColor3 = Color3.fromHex("E5EAF3")
                label.TextSize = 14
                label.Font = Enum.Font.BuilderSans
                label.Text = ((identifier:match(":(.*)") or identifier):gsub("%-", " "))
                label.Parent = sample
            end
        end)
        return function()
            window:Destroy()
        end
    end,
}
