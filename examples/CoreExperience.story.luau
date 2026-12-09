local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return {
    controls = {
        Preset = { "Graphite", "Light" },
        Chrome = { "TrafficLights", "Minimal", "Windows", "Custom", "None" },
        Brand = { "Default", "None", "Custom" },
        Variant = { "Default", "Violet", "Copper" },
        Density = { "Default", "Compact", "Comfortable" },
        ExtraTabs = false,
        NativeClient = false,
    },
    story = function(props)
        local variant = props.controls.Variant
        local theme = if variant == "Violet"
            then {
                Accent = Color3.fromHex("C0AEF1"),
                Window = Color3.fromHex("222032"),
                Sidebar = Color3.fromHex("302C47"),
            }
            elseif variant == "Copper" then {
                Accent = Color3.fromHex("E6A77F"),
                Window = Color3.fromHex("29201F"),
                Sidebar = Color3.fromHex("322921"),
            }
            else nil
        local style = props.controls.Chrome or "TrafficLights"
        local branding = props.controls.Brand
        local density = props.controls.Density
        local target = props.target
        if props.controls.NativeClient then
            target = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        end
        local window = Monolith.CreateWindow(target, {
            Title = "Monolith",
            Subtitle = "Workspace preferences",
            ThemePreset = props.controls.Preset or "Graphite",
            Theme = theme,
            Branding = {
                Enabled = branding ~= "None",
                Icon = if branding == "Custom" then "lucide:layers" else nil,
                BackgroundColor = if branding == "Custom" then Color3.fromHex("574838") else nil,
            },
            WindowControls = if style == "Custom"
                then {
                    Style = style,
                    IconPack = "lucide",
                    Size = 34,
                    CornerRadius = 12,
                    Close = { Icon = "x", BackgroundColor = Color3.fromHex("783D48") },
                    Minimize = { Icon = "minus", BackgroundColor = Color3.fromHex("343047") },
                    Maximize = { Enabled = false },
                }
                else { Style = style },
            Appearance = {
                Density = if density ~= "Default" then density else nil,
                Typography = if variant == "Copper" then { Font = "GothamSSm", Size = 15, DetailSize = 13 } else nil,
            },
            Launcher = {
                Desktop = { Keybind = "K" },
                Mobile = { Style = "Topbar", Fallback = "Floating" },
                Topbar = { Tooltip = "Monolith" },
            },
        })
        local display = window:CreateTab({ Title = "Display" })
        local section = display:Section({ Title = "Interface" })
        section:Toggle({ Title = "Show keyboard hints", Default = true })
        section:Slider({ Title = "Text size", Min = 12, Max = 24, Default = 16 })
        section:Dropdown({ Title = "Density", Options = { "Comfortable", "Compact" }, Default = "Comfortable" })
        section:Input({ Title = "Workspace name", Placeholder = "e.g. Field notes" })
        section:Button({
            Title = "Reset interface",
            Text = "Reset",
            Callback = function()
                window:Dialog({ Title = "Reset interface?", Description = "Restore the default display settings." })
            end,
        })
        local tabs = { "Input", "Accessibility", "Notifications", "About" }
        if props.controls.ExtraTabs then
            for _, title in ipairs({ "Storage", "Profiles", "Shortcuts", "Advanced" }) do
                table.insert(tabs, title)
            end
        end
        for _, title in ipairs(tabs) do
            local page = window:CreateTab({ Title = title }):Section({ Title = title })
            page:Toggle({ Title = "Enable " .. string.lower(title), Default = true })
        end
        return function()
            window:Destroy()
        end
    end,
}
