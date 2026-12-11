local players = game:GetService("Players")
local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return {
    controls = { Desktop = false, Multiple = false, Minimized = false, Shortcut = "K", PreviewDropdown = false },
    story = function(props)
        local target = players.LocalPlayer:WaitForChild("PlayerGui")
        local windows = {}
        local count = if props.controls.Multiple then 3 else 1
        for index = 1, count do
            local title = ({ "Monolith", "Activity", "Preferences" })[index]
            local window = Monolith.CreateWindow(target, {
                Title = title,
                Subtitle = "Workspace preferences",
                Motion = { Enabled = false },
                Launcher = {
                    Desktop = {
                        Enabled = props.controls.Desktop,
                        Keybind = if index == 1 then props.controls.Shortcut or "K" else "L",
                    },
                    Topbar = {
                        Icon = "Monolith",
                        Order = index,
                        Alignment = if index == 1 then "Left" else "Right",
                    },
                    OnActivated = function(current, visible, source)
                        current.Surface:SetAttribute("LastLauncherActivation", source .. ":" .. tostring(visible))
                    end,
                },
            })
            window.Root.Name = title .. "Window"
            local workspace = window:CreateTab({ Title = "Workspace", Icon = "lucide:settings" })
            if props.controls.PreviewDropdown then
                local projects = workspace:Section({ Title = "Projects" })
                local options = {}
                for project = 1, 1000 do
                    options[project] = string.format("Project %04d", project)
                end
                local dropdown =
                    projects:Dropdown({ Title = "Active project", Options = options, Default = "Project 0985" })
                dropdown.Open()
            else
                workspace:Section({ Title = "General" }):Input({ Title = "Workspace name", Placeholder = "Name" })
            end
            if props.controls.Minimized then
                window:Minimize()
            end
            table.insert(windows, window)
        end
        return function()
            for _, window in ipairs(windows) do
                window:Destroy()
            end
        end
    end,
}
