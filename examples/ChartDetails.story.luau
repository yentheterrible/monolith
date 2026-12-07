local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Chart layout" })
    local section = window:CreateTab({ Title = "Charts", Icon = "lucide:activity" }):Section({ Title = "Statistics" })
    section:LineChart({
        Title = "Activity",
        Description = "Recent activity across the current workspace.",
        Default = { 1, 4, 3, 7, 5, 8 },
    })
    section:BarChart({ Title = "Usage", Default = { 3, 1, 6, 4, 2 } })
    return function()
        window:Destroy()
    end
end
