local library = require(game:GetService("ReplicatedStorage").Monolith)

return function(target)
    local window = library.CreateWindow(target, { Title = "Sessions", ThemePreset = "Light", CommandPalette = true })
    local section = window:CreateTab({ Title = "Preferences" }):Section({ Title = "Playback" })
    section:Label({ Title = "Ready" })
    local dropdown = section:Dropdown({
        Title = "Playback mode",
        Description = "Choose whether to restore the previous session after a restart.",
        Default = "Studio",
        Options = { "Studio", "Last session", "Ask each time" },
    })
    section:Toggle({ Title = "Restore volume", Default = true })
    task.delay(0.24, function()
        assert(dropdown:Open())
    end)
    task.delay(0.7, function()
        local panel = assert(window.Overlay:FindFirstChild("DropdownOptions", true)).Parent
        local field = assert(dropdown.Root:FindFirstChildWhichIsA("TextButton", true))
        local bottom = window.Root.AbsolutePosition.Y + window.Root.AbsoluteSize.Y
        assert(panel.AbsolutePosition.Y >= field.AbsolutePosition.Y + field.AbsoluteSize.Y + 7)
        assert(panel.AbsolutePosition.Y + panel.AbsoluteSize.Y <= bottom - 12)
    end)
    return function()
        window:Destroy()
    end
end
