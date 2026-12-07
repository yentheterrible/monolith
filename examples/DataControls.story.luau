local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Data components" })
    local section = window:CreateTab({ Title = "Data", Icon = "lucide:layers" }):Section({ Title = "Collections" })
    section:ListBox({ Title = "Workspace", Options = { "Personal", "Team", "Archive", "Shared" } })
    section:DataTable({
        Title = "Statistics",
        Columns = { { Id = "name", Title = "Name" }, { Id = "count", Title = "Count" } },
        Rows = { { name = "Profiles", count = 12 }, { name = "Themes", count = 5 }, { name = "Controls", count = 24 } },
    })
    section
        :TreeView({
            Title = "Files",
            Nodes = {
                {
                    Id = "src",
                    Title = "Source",
                    Children = { { Id = "ui", Title = "UI" }, { Id = "config", Title = "Config" } },
                },
            },
        })
        :SetExpanded("src", true)
    local content = window:CreateTab({ Title = "Content" }):Section({ Title = "Content" })
    content:CodeViewer({ Title = "Example", Default = "local value = 1\nreturn value" })
    content:Spinner({ Title = "Loading" })
    content:EmptyState({ Title = "Results" })
    return function()
        window:Destroy()
    end
end
