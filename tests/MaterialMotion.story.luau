local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, { ThemePreset = "Midnight" })
        local tab = window:CreateTab({ Title = "Audio" })
        window:CreateTab({ Title = "Video" })
        local section = tab:Section({ Title = "Output" })
        local field = section:Input({ Title = "Device name", Default = "Studio" })
        local input = field.Root:FindFirstChildWhichIsA("TextBox", true)
        input.Name = "DeviceName"
        local moving = false
        task.delay(0.08, function()
            local offset = window.Root.Position.Y.Offset - window.Geometry.FramePosition.Y.Offset
            moving = offset > 0 and offset < window.Motion.Settings.WindowOffset
        end)
        task.delay(0.55, function()
            assert(moving and window.Root.Position == window.Geometry.FramePosition, "Opening motion was interrupted")
            assert(input:IsFocused() and input:GetAttribute("MonolithMaterial") == "Elevated")
            assert(window:UseTheme("Light"))
            assert(input.FocusRim.Color == window:GetTheme().Focus and input.FocusRim.Thickness == 2)
            section:Label({ Title = "Focus retained" })
        end)
        return function()
            window:Destroy()
        end
    end,
}
