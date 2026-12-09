local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return {
    controls = { Preset = { "Graphite", "Light" } },
    story = function(props)
        local window = Monolith.CreateWindow(props.target, {
            Title = "Fieldwork",
            Subtitle = "Workspace preferences",
            ThemePreset = props.controls.Preset or "Graphite",
            Branding = { Enabled = false },
            WindowControls = { Style = "Minimal" },
            Launcher = {
                Desktop = { Keybind = "K" },
                Mobile = { Style = "Topbar", Fallback = "Floating" },
                Topbar = { Tooltip = "Fieldwork" },
            },
        })
        local display = window:CreateTab({ Title = "Display" })
        local section = display:Section({ Title = "Interface" })
        section:Toggle({ Title = "Show keyboard hints", Default = true })
        section:Slider({ Title = "Text size", Min = 12, Max = 24, Default = 16 })
        section:Dropdown({ Title = "Density", Options = { "Comfortable", "Compact" }, Default = "Comfortable" })
        section:Input({ Title = "Workspace name", Placeholder = "e.g. Field notes" })
        section:Button({
            Title = "Reset interface",
            Text = "Reset",
            Callback = function()
                window:Dialog({ Title = "Reset interface?", Message = "Restore the default display settings." })
            end,
        })
        for _, title in ipairs({ "Input", "Accessibility", "Notifications", "About" }) do
            local page = window:CreateTab({ Title = title }):Section({ Title = title })
            page:Toggle({ Title = "Enable " .. string.lower(title), Default = true })
        end
        return function()
            window:Destroy()
        end
    end,
}
