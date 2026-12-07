local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Searchable selection" })
    local section =
        window:CreateTab({ Title = "Selection", Icon = "lucide:sliders-horizontal" }):Section({ Title = "Workspace" })
    local dropdown = section:SearchableDropdown({
        Title = "Choose workspace",
        Description = "Select a workspace from the available profiles.",
        Options = { "Personal", "Team", "Archive", "Shared", "Development", "Production", "Sandbox" },
    })
    dropdown.Open()
    return function()
        window:Destroy()
    end
end
