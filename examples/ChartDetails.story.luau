local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, {
        Title = "Drift",
        Subtitle = "Time trial",
        Branding = { Icon = "lucide:activity", IconColor = Color3.fromHex("F7C082") },
        Theme = { Accent = Color3.fromHex("F7C082") },
    })
    local section = window
        :CreateTab({ Title = "Lap timing", Icon = "lucide:activity" })
        :Section({ Title = "Harbor circuit", Description = "Practice session  ·  8 laps" })
    section:LineChart({
        Title = "Lap time",
        Unit = "s",
        Category = "Lap",
        Highlight = "Minimum",
        Gridlines = true,
        Default = { 74.1, 73.6, 74.3, 72.9, 73.1, 71.8, 72.6, 71.4 },
    })
    section:BarChart({
        Title = "Top speed",
        Unit = "km/h",
        Category = "Lap",
        Highlight = "Maximum",
        Default = { 128, 138, 135, 139, 132, 142, 140, 145 },
    })
    return function()
        window:Destroy()
    end
end
