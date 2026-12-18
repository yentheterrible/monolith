local Monolith = require(game:GetService("ReplicatedStorage").Monolith)

local function makeBackdrop(target, controls)
    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = Color3.new(1, 1, 1)
    backdrop.BorderSizePixel = 0
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 123
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("090B10")),
        ColorSequenceKeypoint.new(0.2, Color3.fromHex("151922")),
        ColorSequenceKeypoint.new(0.34, Color3.fromHex("414752")),
        ColorSequenceKeypoint.new(0.41, Color3.fromHex("262B35")),
        ColorSequenceKeypoint.new(0.53, Color3.fromHex("0E1015")),
        ColorSequenceKeypoint.new(0.68, Color3.fromHex("13151B")),
        ColorSequenceKeypoint.new(0.83, Color3.fromHex("343A45")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("111419")),
    })
    if controls.Bright then
        gradient.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("CBCFD9"))
    end
    if controls.Plain then
        gradient.Color = ColorSequence.new(Color3.fromHex("24262C"))
    end
    gradient.Parent = backdrop
    backdrop.Parent = target

    if controls.Busy then
        local colors = { "E6DCBC", "263B67", "385D57", "BD7559", "101D2C", "B1CADD" }
        for row = 0, 6 do
            for column = 0, 8 do
                local tile = Instance.new("Frame")
                tile.BorderSizePixel = 0
                tile.Size = UDim2.fromScale(1 / 9, 1 / 7)
                tile.Position = UDim2.fromScale(column / 9, row / 7)
                tile.BackgroundColor3 = Color3.fromHex(colors[(column + row * 2) % #colors + 1])
                tile.Parent = backdrop
                local contrastLine = Instance.new("Frame")
                contrastLine.BorderSizePixel = 0
                contrastLine.Size = UDim2.new(0.68, 0, 0, 2)
                contrastLine.Position = UDim2.fromScale(0.12, 0.65)
                contrastLine.BackgroundColor3 = Color3.fromHex("EFF3FA")
                contrastLine.BackgroundTransparency = 0.3
                contrastLine.Parent = tile
            end
        end
    end
    return backdrop
end

local function mount(props)
    local target = props.target
    local controls = props.controls
    local backdrop = makeBackdrop(target, controls)
    local window = Monolith.CreateWindow(target, {
        Title = "Monolith",
        Subtitle = "Preferences",
        ThemePreset = controls.Preset or "Graphite",
        Material = { Opaque = controls.Opaque, Lighting = controls.Effects, Shadows = controls.Effects },
    })
    local touch = game:GetService("UserInputService").TouchEnabled
    local appearance = window:CreateTab({ Title = "Appearance", Icon = "lucide:sun" })
    local keyboard = window:CreateTab(
        if touch
            then { Title = "Navigation", Icon = "lucide:compass" }
            else { Title = "Keyboard", Icon = "lucide:keyboard" }
    )
    local profiles = window:CreateTab({ Title = "Profiles", Icon = "lucide:folder-open" })

    local display = appearance:Section({
        Title = "Display",
        Description = if touch then nil else "Choose how the window looks while you work.",
    })
    display:Dropdown({
        Id = "theme",
        Title = "Theme",
        Description = if touch then nil else "The palette used by this workspace.",
        Options = window:GetThemePresets(),
        Labels = { HighContrastDark = "High Contrast Dark" },
        Default = controls.Preset or "Graphite",
        Callback = function(value)
            window:UseTheme(value)
        end,
    })
    display:ColorPicker({ Id = "accent", Title = "Accent color", Default = window:GetTheme().Accent })
    display:Slider({ Id = "textSize", Title = "Text size", Min = 13, Max = 22, Default = 16 })

    if touch then
        local navigation = keyboard:Section({ Title = "Navigation" })
        navigation:Toggle({ Title = "Open on the last page", Default = true })
        navigation:Toggle({
            Title = "Reduce motion",
            Default = false,
            Callback = function(enabled)
                window:SetReducedMotion(enabled)
            end,
        })
    else
        local navigation = appearance:Section({ Title = "Navigation" })
        navigation:Toggle({ Id = "hints", Title = "Show keyboard hints", Default = true })
        navigation:Toggle({ Id = "rememberPage", Title = "Open on the last page", Default = false })
        navigation:Keybind({
            Title = "Open keyboard settings",
            Default = "Ctrl + K",
            OnPressed = function()
                window:SelectTab(keyboard)
            end,
        })

        local shortcuts = keyboard:Section({ Title = "Shortcuts" })
        shortcuts:Keybind({ Title = "Open preferences", Default = "Ctrl + K" })
    end
    local saved = profiles:Section({ Title = "Saved settings" })
    local status = saved:Statistic({ Title = "Profile status", Value = "No profile saved" })
    saved:Button({
        Title = "Save current settings",
        Text = "Save",
        Callback = function()
            local ok = window.Profiles:Save("Showcase")
            status.Value.Text = if ok then "Settings saved" else "Save failed"
        end,
    })
    saved:Button({
        Title = "Restore saved settings",
        Text = "Restore",
        Callback = function()
            local ok = window.Profiles:Load("Showcase")
            status.Value.Text = if ok then "Settings restored" else "No profile saved"
        end,
    })

    return function()
        window:Destroy()
        backdrop:Destroy()
    end
end

return {
    controls = {
        Preset = { "Graphite", "Midnight", "Slate", "OLED", "HighContrastDark", "Light" },
        Bright = false,
        Busy = false,
        Plain = false,
        Opaque = false,
        Effects = true,
    },
    story = mount,
}
