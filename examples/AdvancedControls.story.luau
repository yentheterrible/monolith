local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Advanced controls" })
    local tab = window:CreateTab({ Title = "Controls", Icon = "lucide:sliders-horizontal" })
    local group = tab:Section({ Title = "Status" })
    group:Progress({ Title = "Progress", Default = 0.64 })
    group:Badge({ Title = "Connection", Default = "Connected" })
    local choices = tab:Section({ Title = "Selection" })
    choices:SearchableDropdown({ Title = "Workspace", Options = { "Personal", "Team", "Archive" } })
    choices:MultiSelect({
        Title = "Categories",
        Options = { "Display", "Keyboard", "Profiles" },
        Default = { "Display", "Profiles" },
    })
    choices:GradientEditor({ Title = "Gradient" })
    local charts = window:CreateTab({ Title = "Charts", Icon = "lucide:activity" }):Section({ Title = "Statistics" })
    charts:LineChart({ Title = "Activity", Default = { 1, 4, 3, 7, 5, 8 } })
    charts:BarChart({ Title = "Usage", Default = { 3, 1, 6, 4, 2 } })
    return function()
        window:Destroy()
    end
end
