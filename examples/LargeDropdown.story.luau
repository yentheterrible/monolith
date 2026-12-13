local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Workspace preferences" })
    local section = window:CreateTab({ Title = "Workspace", Icon = "lucide:settings" }):Section({ Title = "Projects" })
    local options = {}
    for index = 1, 1000 do
        options[index] = string.format("Project %04d", index)
    end
    local dropdown = section:Dropdown({ Title = "Active project", Options = options })
    dropdown.Open()
    assert(dropdown:SetValue("Project 0985"))
    return function()
        window:Destroy()
    end
end
