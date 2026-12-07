local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, {
        Title = "Monolith",
        Subtitle = "Overlay coexistence",
        MobileLauncher = { Mode = "On", Draggable = true },
        CloseBehavior = "Hide",
    })
    local section = window:CreateTab({ Title = "General", Icon = "lucide:settings" }):Section({ Title = "Workspace" })
    section:Toggle({ Title = "Enable notifications", Default = true })
    assert(window:Notify({
        Title = "Profile saved",
        Description = "Your settings were saved.",
        Kind = "Success",
        Duration = 0,
    }))
    assert(window:Notify({ Title = "Loading", Description = "Preparing the catalog.", Progress = 0.65, Duration = 0 }))
    return function()
        window:Destroy()
    end
end
