-- Common native fixture for palette, keyboard, pointer and touch checks.
local M = require(game:GetService("ReplicatedStorage").Monolith)
return {
    controls = { Preset = "Graphite", Focus = false, Locked = false },
    story = function(props)
        local options = props.controls
        local win = M.CreateWindow(props.target, {
            Title = "Session",
            Size = Vector2.new(720, 600),
            ThemePreset = options.Preset,
            Navigation = { Mode = "None", History = false },
            Material = { Opaque = true, Lighting = true, SurfaceLighting = true },
            Motion = { WindowOpen = false },
        })
        local tab = win:CreateTab({ Title = "Session settings" })
        local s = tab:Section({ Title = "Driving aids" })
        s:SegmentedControl({
            Title = "Handling",
            Width = 258,
            Options = { "Road", "Sport", { Id = "Pro", Title = "Pro", Disabled = true } },
            Default = "Sport",
            Disabled = options.Locked,
        })
        local entry = s:Input({ Title = "Setup name", Default = "North loop" })
        s:Dropdown({ Title = "Tire compound", Options = { "Soft", "Medium", "Hard" }, Default = "Medium" })
        s:Slider({ Title = "Brake bias", Suffix = "%", Min = 0, Max = 100, Default = 62 })
        s:Progress({ Title = "Session progress", Default = 0.75 })
        s:LineChart({
            Title = "Lap time",
            Default = { 84, 83, 85, 82, 81 },
            Category = "Lap",
            Unit = "s",
            Highlight = "Minimum",
            Gridlines = true,
        })
        if options.Focus then
            entry:Focus()
        end
        return function()
            win:Destroy()
        end
    end,
}
