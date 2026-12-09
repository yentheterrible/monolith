local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Workspace preferences" })
    local section = window:CreateTab({ Title = "Workspace" }):Section({ Title = "Display" })
    local feedback = section:Label({ Title = "Text size 20" })
    section:Slider({
        Title = "Text size",
        Min = 0,
        Max = 100,
        Step = 10,
        Default = 20,
        Callback = function(value)
            feedback:SetTitle("Text size " .. value)
        end,
    })
    return function()
        window:Destroy()
    end
end
