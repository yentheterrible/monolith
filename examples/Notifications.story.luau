local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Preferences" })
    local section =
        window:CreateTab({ Title = "General", Icon = "lucide:settings" }):Section({ Title = "Notifications" })
    section:Toggle({ Title = "Show notifications", Default = true })
    assert(window:Notify({
        Title = "Profile saved",
        Description = "Your current settings have been saved.",
        Kind = "Success",
        Duration = 0,
    }))
    local loading = assert(window:Notify({
        Title = "Loading",
        Description = "Preparing the component catalog.",
        Duration = 0,
    }))
    assert(loading:SetProgress(0.65))
    assert(window:Notify({
        Title = "Connection unavailable",
        Description = "Some assets could not be loaded.",
        Kind = "Warning",
        Duration = 0,
        Action = {
            Text = "Dismiss",
            Callback = function() end,
        },
    }))
    return function()
        window:Destroy()
    end
end
