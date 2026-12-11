local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Motion = { Enabled = false } })
    local hub = window:CreateTab({ Title = "Session", Icon = "lucide:house" })
    hub:Section({ Title = "Display" }):Toggle({ Title = "Remember display settings", Default = true })
    local description = table.concat({
        "The new display profile changes the interface scale, contrast, and camera controls. Other players are unaffected.",
        "You can restore the previous display profile from Configurations. Any unsaved display preferences will be replaced.",
        "On mobile, close the dialog to return to the settings page at the same scroll position. You can reopen this profile from the Session tab.",
        "Your keybinds and saved profiles stay available.",
    }, "\n\n")
    assert(window:Dialog({
        Title = "Apply display profile?",
        Description = description,
        Icon = "lucide:layout-grid",
        Actions = {
            { Id = "cancel", Title = "Cancel" },
            { Id = "ok", Title = "Apply", Icon = "lucide:check" },
        },
    }))
    task.delay(0.12, function()
        window:UseTheme("Light", { Accent = Color3.fromHex("186C53") })
    end)
    return function()
        window:Destroy()
    end
end
