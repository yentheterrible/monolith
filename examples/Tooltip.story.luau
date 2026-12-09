local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Workspace preferences" })
    local section = window:CreateTab({ Title = "Workspace", Icon = "lucide:settings" }):Section({ Title = "Projects" })
    section:SearchField({ Title = "Filter projects", Placeholder = "Search projects" })
    local dropdown = section:Dropdown({ Title = "Active project", Options = { "Main workspace", "Testing workspace" } })
    local anchor = dropdown.Root:FindFirstChildWhichIsA("TextButton", true)
    local tooltip = assert(window:AttachTooltip(anchor, "Controls which project opens by default."))
    tooltip:Show()
    return function()
        window:Destroy()
    end
end
