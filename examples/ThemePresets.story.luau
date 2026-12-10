local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return {
    controls = { Preset = { "Graphite", "Midnight", "Slate", "OLED", "HighContrastDark", "Light" } },
    story = function(props)
        local window = Monolith.CreateWindow(props.target, { Title = "Monolith", Subtitle = "Appearance" })
        local section =
            window:CreateTab({ Title = "Appearance", Icon = "lucide:palette" }):Section({ Title = "Display" })
        local preset = props.controls.Preset
        assert(window:UseTheme(preset))
        section:Label({ Title = "Appearance", Description = preset })
        section:Toggle({ Title = "Show keyboard hints", Default = true })
        section:Slider({ Title = "Field of view", Min = 55, Max = 100, Default = 75 })
        section:Input({ Title = "Preset", Placeholder = "Preset name" })
        return function()
            window:Destroy()
        end
    end,
}
