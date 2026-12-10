local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage:WaitForChild("Monolith"))
local Applications = require(storage:WaitForChild("MonolithApplications"))

return {
    controls = {
        Application = { "Relay", "Northline", "Notes" },
        Page = { "Overview", "Mixer", "Cues", "Profiles", "Themes" },
        Overlay = { "None", "Dialog", "Notification" },
        NativeClient = false,
    },
    story = function(props)
        local target = props.target
        if props.controls.NativeClient then
            target = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        end
        local mount = Applications[props.controls.Application] or Applications.Relay
        local window = mount(Monolith, target, props.controls)
        return function()
            window:Destroy()
        end
    end,
}
