local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Content components" })
    local section = window:CreateTab({ Title = "Content" }):Section({ Title = "Results" })
    section:EmptyState({ Title = "Search results", Text = "No projects match this filter" })
    section:ErrorState({ Title = "Import", Text = "Check the file and retry" })
    section:Spinner({ Title = "Index library" })
    section:IconButton({ Title = "Refresh workspace", ButtonIcon = "lucide:refresh-cw" })
    local log = section:Console({ Title = "Activity log", Height = 75 })
    log:Append("Info", "Loaded workspace preferences")
    log:Append("Warning", "Thumbnail needs a refresh")
    section:CodeViewer({
        Title = "Example",
        Default = "-- Update the workspace\nlocal enabled = true\nreturn enabled",
        Language = "luau",
        LineNumbers = true,
        Wrap = false,
    })
    section:Image({ Title = "Preview", Image = "rbxassetid://70631241282259" })
    section:ImageGallery({
        Title = "Thumbnails",
        Images = { "rbxassetid://70631241282259", "rbxassetid://75916995561639" },
    })
    return function()
        window:Destroy()
    end
end
