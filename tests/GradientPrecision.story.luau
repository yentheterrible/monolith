local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local w = library.CreateWindow(props.target, { ThemePreset = "Midnight", ReducedMotion = true })
        local s = w:CreateTab({ Title = "Color stops" }):Section({ Title = "Ramp" })
        local gradient = s:GradientEditor({
            Title = "Horizon",
            Default = {
                Rotation = 10 / 3,
                Stops = {
                    { Position = 0, Color = "#0056B3" },
                    { Position = 1 / 3, Color = "#A8DADC", Transparency = 1 / 7 },
                    { Position = 1, Color = "#FDE2B4" },
                },
            },
        })
        gradient.Open()
        local panel = assert(w.Overlay:FindFirstChild("GradientEditor", true))
        local compact = false
        for _, field in ipairs(panel:GetDescendants()) do
            if field:IsA("TextBox") and field.Text == "0.3333" then
                compact = true
            end
        end
        assert(compact, "Repeating stop position exceeds its input")
        task.delay(0.8, function()
            local v = gradient:GetValue()
            assert(
                not w.Popup
                    and v.Rotation == 10 / 3
                    and v.Stops[2].Position == 1 / 3
                    and v.Stops[2].Transparency == 1 / 7,
                "Applying gradient changed precision"
            )
            s:Label({ Title = "Exact values retained" })
        end)
        return function()
            w:Destroy()
        end
    end,
}
