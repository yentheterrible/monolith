local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window =
        Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Preferences", CommandPalette = true })
    local section = window:CreateTab({ Title = "Appearance", Icon = "lucide:palette" }):Section({ Title = "Display" })
    section:Toggle({ Title = "Keyboard hints", Id = "hints", Description = "Show available shortcuts." })
    section:Slider({ Title = "Text size", Id = "size", Min = 12, Max = 22, Default = 16 })
    section:ColorPicker({ Title = "Accent color", Id = "accent", Default = Color3.fromHex("72B4F1") })
    window.CommandPalette:Register({
        Id = "reset",
        Title = "Reset preferences",
        Category = "Actions",
        Description = "Restore default values.",
        Callback = function()
            window.Profiles:Reset()
        end,
    })
    window.CommandPalette:Register({
        Id = "about",
        Title = "About Monolith",
        Category = "Actions",
        Description = "Display library information.",
        Callback = function()
            window:Notify({ Title = "Monolith", Kind = "Info", Description = "Native Luau UI framework." })
        end,
    })
    assert(window.CommandPalette:Open())
    return function()
        window:Destroy()
    end
end
