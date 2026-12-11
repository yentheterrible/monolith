local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local host = Instance.new("Frame")
    host.AnchorPoint = Vector2.new(0.5, 0.5)
    host.Position = UDim2.fromScale(0.5, 0.5)
    host.Size = UDim2.fromOffset(840, 460)
    host.BackgroundTransparency = 1
    host.Parent = target

    local window = Monolith.CreateWindow(host, {
        Title = "Monolith",
        Motion = { Enabled = false },
    })
    window
        :CreateTab({ Title = "Session", Icon = "lucide:house" })
        :Section({ Title = "Display" })
        :Toggle({ Title = "Show notifications", Default = true })

    local first = assert(window:Notify({ Title = "Server joined", Duration = 0 }))
    assert(window:Notify({ Title = "Settings loaded", Duration = 0 }))
    assert(window:Notify({ Title = "Profile ready", Duration = 0.6, Kind = "Success" }))
    task.delay(0.1, function()
        host.Size = UDim2.fromOffset(570, 460)
    end)
    task.delay(0.85, function()
        first:Dismiss()
    end)
    return function()
        window:Destroy()
        host:Destroy()
    end
end
