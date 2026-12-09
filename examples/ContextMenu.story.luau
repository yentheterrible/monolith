local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage.Monolith)

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Workspace preferences" })
    local section = window:CreateTab({ Title = "Workspace", Icon = "lucide:settings" }):Section({ Title = "Projects" })
    local command = section:Button({ Title = "Active project", Text = "Actions", Callback = function() end })
    local feedback = section:Label({ Title = "Ready" })
    local anchor = command.Root:FindFirstChildWhichIsA("TextButton", true)
    assert(window:OpenContextMenu(anchor, {
        Actions = {
            {
                Title = "Rename project",
                Callback = function()
                    feedback:SetTitle("Rename selected")
                end,
            },
            {
                Title = "Archive project",
                Disabled = true,
                Callback = function()
                    feedback:SetTitle("Archive selected")
                end,
            },
            {
                Title = "Duplicate project",
                Callback = function()
                    feedback:SetTitle("Duplicate selected")
                end,
            },
        },
    }))
    return function()
        window:Destroy()
    end
end
