local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Control library" })
    local session = window:CreateTab({ Title = "Standard controls", Icon = "lucide:sliders-horizontal" })
    local controls =
        session:Section({ Title = "Selection", Description = "Adjust the tracked state and select a mode." })
    controls:Checkbox({ Title = "Show output", Default = true, Id = "output" })
    controls:TriStateCheckbox({ Title = "Inherit preferences", Default = "mixed", Id = "inherit" })
    controls:SegmentedControl({ Title = "Display mode", Options = { "Auto", "Light", "Dark" }, Default = "Dark" })
    controls:RadioGroup({
        Title = "Processing",
        Description = "Choose how frequently data is refreshed.",
        Options = { "Manual", "Scheduled" },
        Default = "Scheduled",
    })
    local timing = session:Section({ Title = "Timing" })
    timing:Stepper({ Title = "Retry attempts", Id = "attempts", Min = 1, Max = 12, Default = 3 })
    timing:RangeSlider({
        Title = "Allowed delay",
        Min = 0,
        Max = 60,
        Default = { Min = 10, Max = 35 },
        Suffix = " s",
        Id = "delay",
    })
    local input = window:CreateTab({ Title = "Writing", Icon = "lucide:keyboard" }):Section({ Title = "Text entry" })
    input:Heading({ Title = "Project notes" })
    input:Paragraph({ Title = "Notes stay available while the window is open." })
    input:TextInput({ Title = "Title", Placeholder = "Untitled" })
    input:MultilineInput({ Title = "Notes", Placeholder = "Add a note", Width = 189 })
    return function()
        window:Destroy()
    end
end
