local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return {
    controls = { Maximized = false, SecondWindow = false },
    story = function(props)
        local target = props.target
        local window = Monolith.CreateWindow(target, {
            Title = "Vanta",
            Subtitle = "Window layout",
            Branding = { Icon = "lucide:layers" },
            SidebarSearch = true,
            Size = Vector2.new(878, 510),
        })
        local workspace = window:CreateCategory({ Title = "Game interface" })
        local display = workspace:CreateTab({ Title = "Display", Icon = "lucide:sun", Pinned = true })
        local input = workspace:CreateCategory({ Title = "Input" })
        input
            :CreateTab({ Title = "Keyboard", Icon = "lucide:keyboard" })
            :Section({ Title = "Shortcuts" })
            :Keybind({ Title = "Open settings", Default = "Ctrl + K" })
        local panel = display:Section({ Title = "Appearance", Collapsible = true })
        local automatic = panel:Toggle({ Title = "Automatic", Default = true })
        local settings = panel:Group({ Title = "Display settings", Columns = 2, MinColumnWidth = 215 })
        settings:Section({ Title = "Contrast" }):Toggle({ Title = "Dividers", Default = true })
        settings:Section({ Title = "Density" }):Toggle({ Title = "Compact", Default = false })
        local extras = display:Section({ Title = "More settings" })
        extras:DependsOn(automatic)
        local box = extras:TabBox({ Title = "Display modes" })
        box:CreateTab({ Title = "Desktop" }):Toggle({ Title = "Use system accent", Default = true })
        box:CreateTab({ Title = "Portable" }):Toggle({ Title = "Keep window visible", Default = true })
        if props.controls.Maximized then
            window:SetMaximized(true)
        end
        local second
        if props.controls.SecondWindow then
            second = Monolith.CreateWindow(target, {
                Title = "Tools",
                Subtitle = "Independent window",
                Size = Vector2.new(680, 360),
                Position = Vector2.new(790, 450),
            })
            second:CreateTab({ Title = "Utilities" }):Section({ Title = "Actions" }):Button({
                Title = "Focus settings",
                Text = "Focus",
                Callback = function()
                    window:Focus()
                end,
            })
        end
        return function()
            if second then
                second:Destroy()
            end
            window:Destroy()
        end
    end,
}
