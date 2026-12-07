local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, {
        Title = "Monolith",
        Subtitle = "Mobile preferences",
        MobileLauncher = { Mode = "On", Draggable = true },
        CloseBehavior = "Hide",
        Theme = { Accent = Color3.fromHex("A99BEB") },
    })
    local settings = window:CreateTab({ Title = "Appearance", Icon = "lucide:palette" }):Section({ Title = "Display" })
    settings:Toggle({ Title = "Keyboard hints", Default = true })
    settings:ColorPicker({
        Title = "Accent",
        Default = window:GetTheme().Accent,
        Callback = function(value)
            window:SetTheme({ Accent = value.Color })
        end,
    })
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
