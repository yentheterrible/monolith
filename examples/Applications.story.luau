local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage:WaitForChild("Monolith"))
local Applications = require(storage:WaitForChild("MonolithApplications"))

return {
    controls = {
        Application = { "Hub", "Compact", "Minimal", "Mobile", "Components" },
        Page = {
            "Main",
            "Visuals",
            "Players",
            "Utilities",
            "Themes",
            "Accessibility",
            "Configurations",
            "Settings",
            "Controls",
            "Inputs",
            "Selection",
            "Data",
            "Media",
            "Feedback",
            "Layout",
        },
        Overlay = { "None", "Dialog", "Notification", "Color" },
        NativeClient = false,
    },
    story = function(props)
        local target = props.target
        if props.controls.NativeClient then
            target = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        end
        local mount = Applications[props.controls.Application] or Applications.Hub
        local window = mount(Monolith, target, props.controls)
        return function()
            window:Destroy()
        end
    end,
}
