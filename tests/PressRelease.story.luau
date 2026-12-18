local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, { ThemePreset = "Midnight", ReducedMotion = true })
        local page = window:CreateTab({ Title = "Audio" })
        local other = window:CreateTab({ Title = "Video" })
        local section = page:Section({ Title = "Devices" })
        local calls = 0
        local action = section:Button({
            Title = "Apply changes",
            Text = "Apply",
            Callback = function()
                calls += 1
            end,
        })
        local button = action.Root:FindFirstChildWhichIsA("TextButton", true)
        local colors = window:GetTheme()
        local pressed, released, tabPressed
        task.delay(0.38, function()
            pressed = button.BackgroundColor3 == colors.Pressed
        end)
        task.delay(0.92, function()
            released = calls == 0 and button.BackgroundColor3 == colors.Control
        end)
        task.delay(1.21, function()
            tabPressed = other.Button.BackgroundColor3 == colors.Pressed and other.Button.BackgroundTransparency < 1
        end)
        task.delay(1.95, function()
            assert(pressed and released and tabPressed)
            assert(window.Active == page and other.Button.BackgroundColor3 == colors.Control)
            assert(other.Button.BackgroundTransparency == 1 and calls == 1)
            action:SetTitle("Release verified")
        end)
        return function()
            window:Destroy()
        end
    end,
}
