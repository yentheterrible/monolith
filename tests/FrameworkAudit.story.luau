-- Offline layout and material regression fixtures. All measurements are sample data.
local storage = game:GetService("ReplicatedStorage")

local function panel(library, target)
    local window = library.CreateWindow(target, {
        ThemePreset = "OLED",
        Navigation = { Mode = "None" },
        WindowControls = { Style = "Minimal" },
        Size = Vector2.new(432, 322),
        MinSize = Vector2.new(360, 240),
        Appearance = { Density = "Compact" },
        ReducedMotion = true,
    })
    local section = window:CreateTab({ Title = "Monitor mix" }):Section({})
    local box = section:TabBox({ Gap = 4 })
    for index, bus in { "Voice", "Game", "Music", "Effects", "Return" } do
        local tab = box:CreateTab({ Title = bus, Header = false, TabWidth = 92 })
        tab:Slider({ Title = "Gain", Min = 0, Max = 100, Default = 72 })
        tab:Dropdown({ Title = "Input", Options = { "USB mic", "Line in" } })
        tab:Toggle({ Title = "Noise gate", Default = true })
        tab:Keybind({ Title = "Push to talk", Default = ({ "V", "G", "M", "E", "R" })[index] })
    end
    return window
end

local function dashboard(library, target, narrow)
    local window = library.CreateWindow(target, {
        ThemePreset = "Light",
        Theme = { Accent = Color3.fromHex("A9C9FC") },
        MaxContentWidth = 980,
        Size = if narrow then Vector2.new(700, 720) else Vector2.new(960, 438),
        Navigation = { Mode = "Horizontal", History = false },
        WindowControls = { Style = "Minimal" },
        Branding = { Icon = "lucide:activity", Title = "Frame lab" },
        Appearance = { Density = "Compact" },
        ReducedMotion = true,
    })
    local tab = window:CreateTab({ Title = "Frame budget" })
    window:CreateTab({ Title = "Samples" }):Section({}):Statistic({ Title = "Slowest sample", Value = "22 ms" })
    window:CreateTab({ Title = "Reports" }):Section({}):EmptyState({ Title = "No saved reports" })
    local row = tab:Section({
        Appearance = {
            Colors = { Section = Color3.fromHex("F0F5FD"), Primary = Color3.fromHex("172D55") },
        },
    })
    local group = row:Group({ ColumnWeights = { 2, 1 }, MinColumnWidth = 254, Gap = 10 })
    local plot = group:Section({ Title = "Frame time", Icon = "lucide:activity" })
    plot:LineChart({
        Title = "Last 12 samples",
        Default = { 12, 13, 12, 14, 15, 13, 18, 22, 16, 14, 15, 13 },
        Unit = "ms",
        Gridlines = true,
        Highlight = "Maximum",
    })
    plot:Progress({ Title = "Within budget", Default = 10 / 12 })
    plot:Label({ Title = "Peak at sample 8", Icon = "lucide:activity" })
    local stats = group:Section({ Title = "Capture", Appearance = { Colors = { Section = Color3.fromHex("FFFFFF") } } })
    stats:Statistic({ Title = "Budget", Value = "16.7 ms" })
    stats:Statistic({ Title = "Missed", Value = "2 / 12" })
    stats:Toggle({ Title = "Log spikes", Default = true })
    stats:Button({
        Title = "Report",
        Text = "Save",
        Variant = "Primary",
    })
    return window
end

return {
    controls = { Small = false, Bundle = false, Narrow = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = if props.controls.Small
            then panel(library, props.target)
            else dashboard(library, props.target, props.controls.Narrow)
        return function()
            window:Destroy()
        end
    end,
}
