local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, {
        Title = "Monolith",
        Subtitle = "Mobile preferences",
        MobileLauncher = { Mode = "On" },
        CloseBehavior = "Hide",
    })
    local settings = window:CreateTab({ Title = "Appearance", Icon = "lucide:palette" }):Section({ Title = "Display" })
    settings:Toggle({ Title = "Keyboard hints", Default = true })
    settings:Button({
        Title = "Minimize window",
        Text = "Minimize",
        Callback = function()
            window:Minimize()
        end,
    })
    return function()
        window:Destroy()
    end
end
