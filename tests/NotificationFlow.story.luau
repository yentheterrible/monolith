local storage = game:GetService("ReplicatedStorage")
return {
    controls = { Bundle = false, Reduced = false, Light = false },
    story = function(props)
        local options = props.controls
        local library = require(if options.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, {
            Title = "Workspace",
            ThemePreset = if options.Light then "Light" else "Graphite",
            ReducedMotion = options.Reduced,
            Motion = { WindowOpen = false },
        })
        local section = window:CreateTab({ Title = "Session" }):Section({ Title = "Profiles" })
        section:Toggle({ Title = "Activity alerts", Default = true })
        local function later(at, callback)
            task.delay(at, function()
                if not window.Scope.closed then
                    callback()
                end
            end)
        end
        local first, second
        later(0.10, function()
            first = assert(window:Notify({
                Title = "Profile saved",
                Description = "Workspace settings updated.",
                Kind = "Success",
                Duration = 0,
            }))
        end)
        later(0.40, function()
            second = assert(window:Notify({ Title = "Syncing", Progress = 0.22, Duration = 0 }))
            assert(window:Notify({ Title = "Connection restored", Duration = 0, Icon = "lucide:check" }))
            assert(window:Notify({ Title = "Sync complete", Kind = "Success", Duration = 0.65 }))
        end)
        later(0.67, function()
            second:SetProgress(0.94)
        end)
        later(0.90, function()
            first:Dismiss()
        end)
        later(1.35, function()
            local active = window.Notifications.Active
            local previous
            for _, notice in active do
                assert(not notice.Group and notice.Position == notice.Panel.Position, "Unsettled notification")
                if previous then
                    assert(
                        notice.Panel.AbsolutePosition.Y + notice.Panel.AbsoluteSize.Y <= previous.AbsolutePosition.Y,
                        "Queue handoff overlapped a visible notification"
                    )
                end
                previous = notice.Panel
            end
            assert(first.Scope.closed and active[1] == second)
        end)
        later(1.50, function()
            second:Dismiss()
        end)
        later(2.80, function()
            window.Notifications:Clear()
        end)
        return function()
            window:Destroy()
        end
    end,
}
