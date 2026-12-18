local M = require(game:GetService("ReplicatedStorage").Monolith)
local function new(kind, parent, props)
    local obj = Instance.new(kind)
    for k, v in pairs(props) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end
return {
    controls = { Concept = "Spectre", Page = 1, Animate = false },
    story = function(props)
        local name = props.controls.Concept
        local shooter = name == "Spectre"
        local rpg = name == "Ascend"
        local accent = Color3.fromHex(if shooter then "82B4FF" elseif rpg then "BBA0E5" else "F2AA70")
        local theme = if shooter then "OLED" elseif rpg then "Midnight" else "Graphite"
        local w = M.CreateWindow(props.target, {
            Title = name,
            Subtitle = if shooter then "Range laboratory" elseif rpg then "Aster Vale / IV" else "Coastal circuit",
            ThemePreset = theme,
            Theme = { Accent = accent },
            Size = Vector2.new(1010, 650),
        })
        local titles = if shooter
            then { "Visuals", "Aim", "Camera", "Settings" }
            elseif rpg then { "Character", "Combat", "Inventory", "World" }
            else { "Vehicle", "Visuals", "Telemetry", "Settings" }
        local tabs = {}
        for _, title in ipairs(titles) do
            table.insert(tabs, w:CreateTab({ Title = title, Icon = "lucide:activity" }))
        end
        local s = tabs[1]:Section({
            Title = if shooter then "Read the field" elseif rpg then "The wayfarer" else "Built for the apex",
            Description = if shooter
                then "Training actors / sector 07"
                elseif rpg then "Level 42 · Ranger · Moonlight covenant"
                else "V12 Touring · Practice session 08",
        })
        local canvas = s:Container(function(c)
            for _, child in ipairs(c:GetChildren()) do
                child:Destroy()
            end
            c.AutomaticSize = Enum.AutomaticSize.None
            c.Size = UDim2.new(1, 0, 0, 174)
            c.BackgroundColor3 = Color3.fromHex(if shooter then "0D131D" elseif rpg then "1C2035" else "23252B")
            local function rect(x, y, ww, hh, color)
                return new("Frame", c, {
                    Position = UDim2.new(x, 0, 0, y),
                    Size = UDim2.new(ww, 0, 0, hh),
                    BackgroundColor3 = color,
                    BorderSizePixel = 0,
                })
            end
            local function label(text, x, y, ww, size, color)
                return new("TextLabel", c, {
                    Text = text,
                    Position = UDim2.new(x, 0, 0, y),
                    Size = UDim2.new(ww, 0, 0, 24),
                    BackgroundTransparency = 1,
                    TextSize = size,
                    TextColor3 = color or Color3.fromHex("E6ECF7"),
                    Font = Enum.Font.GothamMedium,
                    TextXAlignment = Enum.TextXAlignment.Left,
                })
            end
            if shooter then
                for i = 1, 3 do
                    local x = 0.09 + (i - 1) * 0.29
                    local box = rect(x, 34, 0.13, 102, Color3.fromHex("101D2D"))
                    new("UIStroke", box, { Color = accent, Thickness = 1, Transparency = 0.25 })
                    rect(x + 0.046, 47, 0.035, 21, Color3.fromHex("8B9CB3"))
                    rect(x + 0.03, 71, 0.067, 35, Color3.fromHex("536B87"))
                    rect(x + 0.03, 108, 0.025, 24, Color3.fromHex("536B87"))
                    rect(x + 0.071, 108, 0.025, 24, Color3.fromHex("536B87"))
                    rect(x - 0.012, 34, 0.004, 102, Color3.fromHex("71B7A2"))
                    label("ACTOR 0" .. i, x, 5, 0.25, 12, accent)
                    label(tostring(18 + i * 9) .. " m  ·  100 HP", x, 143, 0.27, 12)
                end
            elseif rpg then
                label("42", 0.05, 25, 0.2, 44, accent)
                label("RANGER", 0.05, 75, 0.25, 13, accent)
                label("2,480 / 3,200 XP", 0.05, 115, 0.38, 14)
                for i, v in ipairs({ 0.82, 0.65, 0.92, 0.57 }) do
                    local x = 0.42 + (i - 1) * 0.13
                    rect(x, 140 - v * 100, 0.055, v * 100, accent)
                    label(({ "DEX", "VIT", "AGI", "INT" })[i], x, 143, 0.15, 12)
                end
            else
                label("218", 0.05, 25, 0.36, 48, accent)
                label("KM/H    /    GEAR 05", 0.05, 86, 0.5, 14)
                label("BEST   01:11.400", 0.05, 126, 0.5, 15)
                for i = 1, 12 do
                    rect(0.48 + (i - 1) * 0.034, 40, 0.023, 80, if i < 10 then accent else Color3.fromHex("41434A"))
                end
                label("7,450 RPM", 0.48, 130, 0.5, 14, accent)
            end
        end)
        canvas.Name = "GenrePreview"
        local toggle = s:Toggle({
            Title = if shooter then "Actor outlines" elseif rpg then "Ally highlights" else "Track markers",
            Default = true,
        })
        local dropdown = s:Dropdown({
            Title = if shooter then "Visualization preset" elseif rpg then "Combat stance" else "Drive profile",
            Options = if rpg
                then { "Wayfarer", "Sentinel", "Hunter", "Mystic" }
                else { "Balanced", "Precision", "Touring", "Custom" },
            Default = if rpg then "Wayfarer" else "Balanced",
        })
        s:ColorPicker({
            Title = if shooter then "Outline color" elseif rpg then "Party color" else "Livery color",
            Default = accent,
        })
        local footer = tabs[1]:Section({
            Title = if shooter then "View composition" elseif rpg then "Next milestone" else "Sector consistency",
        })
        local progress = footer:Progress({
            Title = if shooter then "Field coverage" elseif rpg then "Moonlight covenant" else "Lap completion",
            Default = 0.68,
        })
        local chart = tabs[3]:Section({
            Title = if shooter then "Camera response" elseif rpg then "Equipment inventory" else "Lap telemetry",
            Description = if shooter
                then "Preview values · no game connection"
                elseif rpg then "Loadout 03 · Expedition ready"
                else "Coastal circuit · eight timed laps",
        })
        if rpg then
            chart:ListBox({
                Title = "Equipped weapons",
                Options = {
                    "Moonsteel longbow",
                    "Ashwood dagger",
                    "Warden staff",
                },
            })
            chart:DataTable({
                Title = "Expedition pack",
                Columns = { { Id = "Item", Title = "Item" }, { Id = "Count", Title = "Count" } },
                Rows = {
                    { Item = "Starlight flask", Count = 8 },
                    { Item = "Waystone", Count = 3 },
                    {
                        Item = "Moonleaf",
                        Count = 24,
                    },
                },
            })
        else
            chart:LineChart({
                Title = if shooter then "Field of view" else "Lap time",
                Category = "Lap",
                Unit = if shooter then "°" else "s",
                Highlight = "Minimum",
                Gridlines = true,
                Default = { 74.1, 73.6, 74.3, 72.9, 73.1, 71.8, 72.6, 71.4 },
            })
            chart:BarChart({
                Title = if shooter then "Target distance" else "Top speed",
                Category = "Lap",
                Unit = if shooter then "m" else "km/h",
                Highlight = "Maximum",
                Default = { 128, 138, 135, 139, 132, 142, 140, 145 },
            })
        end
        for _, i in ipairs({ 2, 4 }) do
            local settings = tabs[i]:Section({ Title = if i == 2 then "Response tuning" else "Session loadout" })
            settings:Slider({ Title = "Sensitivity", Min = 0, Max = 100, Default = 56 })
            settings:Toggle({ Title = "Preview enabled", Default = true })
            settings:Button({
                Title = "Apply to preview",
                Text = "Apply",
                Variant = "Primary",
                Callback = function() end,
            })
        end
        if props.controls.Page == 2 then
            w:SelectTab(tabs[3])
        end
        if props.controls.Animate then
            task.delay(0.65, function()
                toggle:SetValue(false)
            end)
            task.delay(1.1, function()
                dropdown:Open()
            end)
            task.delay(1.8, function()
                dropdown:Close()
                dropdown:SetValue(if rpg then "Hunter" else "Precision")
            end)
            task.delay(2.2, function()
                progress:SetValue(0.94)
            end)
        end
        return function()
            w:Destroy()
        end
    end,
}
