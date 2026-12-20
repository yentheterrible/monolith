local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, { Motion = { WindowOpen = false } })
        local tab = window:CreateTab({ Title = "Preferences" })
        local section = tab:Section({ Title = "Playback" })
        local status = section:Label({ Title = "Paused" })
        local calls = 0
        local toast = assert(window:Notify({
            Title = "Upload paused",
            Duration = 0,
            Kind = "Warning",
            Action = {
                Text = "Resume",
                Callback = function()
                    calls += 1
                end,
            },
        }))
        local button = toast.Panel.Resume
        local start, urgent
        task.delay(0.4, function()
            start = button.AbsolutePosition
            assert(
                start.Y > status.Root.AbsolutePosition.Y + status.Root.AbsoluteSize.Y,
                "Notification obscures playback status"
            )
        end)
        task.delay(0.8, function()
            assert(toast.Pinned == button)
            urgent = assert(window:Notify({ Title = "Offline", Duration = 0, Kind = "Error" }))
        end)
        task.delay(1.2, function()
            assert(toast.Panel.Visible and button.AbsolutePosition == start and calls == 0)
        end)
        task.delay(1.95, function()
            assert(calls == 1 and toast.Scope.closed and urgent.Panel.Visible)
            status:SetTitle("Release verified")
        end)
        return function()
            window:Destroy()
        end
    end,
}
