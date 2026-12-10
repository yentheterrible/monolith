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
            Title = "Icon specimen",
            Subtitle = "Catalog mappings",
            Icons = icons,
            Navigation = { Mode = "None" },
            WindowControls = { Style = "None" },
            Branding = { Enabled = false },
            ThemePreset = "Graphite",
        })
        local tab = window:CreateTab({ Title = pack })
        local list = tab:Section({
            Title = "Interface symbols",
            Description = "Named icon mappings available to any Monolith window.",
        })
        for _, identifier in ipairs(catalogs[pack]) do
            local descriptor = assert(icons:Resolve(identifier))
            list:Row({
                Title = identifier:match(":(.*)") or identifier,
                Description = if descriptor.Layers[1].Rect then "Atlas crop" else "Image mapping",
                Icon = identifier,
                IconStyle = { Size = 30, Padding = 3, Color = Color3.fromHex("DDE8FA") },
            })
        end
        return function()
            window:Destroy()
        end
    end,
}
