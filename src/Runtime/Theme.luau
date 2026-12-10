local HttpService = game:GetService("HttpService")
local Theme = {}
Theme.__index = Theme

local allowed = {
    Accent = true,
    Window = true,
    Sidebar = true,
    Group = true,
    Popup = true,
    Text = true,
    Muted = true,
    Input = true,
    Placeholder = true,
    Focus = true,
    Content = true,
    Section = true,
    Dialog = true,
    Dropdown = true,
    Control = true,
    Titlebar = true,
    Tooltip = true,
    Notification = true,
    Topbar = true,
    Secondary = true,
    DisabledText = true,
    SelectedText = true,
    Icon = true,
    MutedIcon = true,
    AccentForeground = true,
    Inverted = true,
    Hover = true,
    Pressed = true,
    Selected = true,
    Disabled = true,
    Active = true,
    Inactive = true,
    Checked = true,
    Unchecked = true,
    Primary = true,
    Destructive = true,
    AccentHover = true,
    AccentPressed = true,
    MutedAccent = true,
    AccentSurface = true,
    AccentBorder = true,
    Border = true,
    Separator = true,
    Shadow = true,
    Success = true,
    Warning = true,
    Error = true,
    Info = true,
    ContextMenu = true,
}

local presets = {
    Graphite = { Placeholder = "A1A9BA", Input = "292D35", Inactive = "3A424F", Border = "6A7486" },
    Midnight = {
        Accent = "83A8F6",
        Window = "151B29",
        Sidebar = "1C2435",
        Group = "20293D",
        Popup = "272F44",
        Input = "29334A",
        Control = "303C55",
        Muted = "B2BED9",
        Placeholder = "A6B4D0",
        Hover = "394761",
        Pressed = "465576",
        Border = "7582A0",
        Separator = "485671",
        Inactive = "414F6A",
    },
    Slate = {
        Accent = "A1D9DE",
        Window = "1D2429",
        Sidebar = "252E35",
        Group = "29353E",
        Popup = "303E48",
        Input = "32404A",
        Control = "364550",
        Muted = "B7C6CF",
        Placeholder = "ACBEC9",
        Hover = "435563",
        Pressed = "4E6270",
        Border = "768A99",
        Separator = "4D6370",
        Inactive = "465C68",
    },
    OLED = {
        Accent = "A4C7FF",
        Window = "000000",
        Sidebar = "0E0E0E",
        Group = "121212",
        Popup = "171717",
        Input = "1E1E1E",
        Control = "232323",
        Muted = "BDBDBD",
        Placeholder = "ABABAB",
        Hover = "323232",
        Pressed = "3E3E3E",
        Border = "777777",
        Separator = "444444",
        Inactive = "383838",
    },
    HighContrastDark = {
        Accent = "ADD8FF",
        Window = "080808",
        Sidebar = "131313",
        Group = "1A1A1A",
        Popup = "1F1F1F",
        Text = "FFFFFF",
        Muted = "E3E3E3",
        Secondary = "E3E3E3",
        Input = "242424",
        Control = "303030",
        Placeholder = "D3D3D3",
        Hover = "454545",
        Pressed = "555555",
        Selected = "263D58",
        SelectedText = "FFFFFF",
        Border = "CACACA",
        Separator = "949494",
        Focus = "C1DFFF",
        Inactive = "5A5A5A",
        Unchecked = "262626",
    },
    Light = {
        Accent = "285FAD",
        Window = "F1F3F7",
        Sidebar = "E7EBF2",
        Group = "F9FAFC",
        Popup = "F7F9FC",
        Text = "1C2635",
        Muted = "4B5565",
        Secondary = "3D495B",
        Input = "E4EAF3",
        Control = "E5EAF1",
        Placeholder = "515D70",
        Hover = "D5DFED",
        Pressed = "C5D5EC",
        Focus = "285FAD",
        Icon = "233C5C",
        Border = "A6B3C5",
        Separator = "ADB9C9",
        Inactive = "69788D",
        Checked = "285FAD",
        Unchecked = "68788D",
        Success = "236846",
        Warning = "805409",
        Error = "A32C42",
        Info = "285FAD",
    },
}

Theme.Validate = function(colors)
    if type(colors) ~= "table" then
        return false, "Theme must be a table of Color3 values"
    end
    for role, color in pairs(colors) do
        if not allowed[role] or typeof(color) ~= "Color3" then
            return false, "Invalid theme color: " .. tostring(role)
        end
    end
    return true
end

local function linear(channel)
    return if channel <= 0.04045 then channel / 12.92 else ((channel + 0.055) / 1.055) ^ 2.4
end

function Theme.Foreground(color)
    local luminance = linear(color.R) * 0.2126 + linear(color.G) * 0.7152 + linear(color.B) * 0.0722
    return if luminance > 0.179 then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
end

function Theme:Color(role, fallback)
    local colors = self.Colors
    if colors[role] then
        return colors[role]
    end
    local accent = colors.Accent
    if role == "AccentForeground" then
        return Theme.Foreground(accent)
    elseif role == "AccentHover" then
        return accent:Lerp(Color3.new(1, 1, 1), 0.14)
    elseif role == "AccentPressed" then
        return accent:Lerp(Color3.new(), 0.16)
    elseif role == "AccentBorder" then
        return accent:Lerp(colors.Border or fallback or accent, 0.18)
    elseif role == "AccentSurface" or role == "MutedAccent" then
        local surface = colors.Group or colors.Window or fallback or Color3.fromHex("292B33")
        return surface:Lerp(accent, if role == "AccentSurface" then 0.22 else 0.42)
    end
    return fallback
end

function Theme.Presets(custom)
    local names = {}
    for name in pairs(presets) do
        table.insert(names, name)
    end
    for name in pairs(custom or {}) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function Theme.Resolve(name, overrides, custom)
    local preset = presets[name]
    local registered = custom and custom[name]
    if not preset and not registered then
        return nil, "Unknown theme preset"
    end
    if overrides ~= nil and type(overrides) ~= "table" then
        return nil, "Theme overrides must be a table"
    end
    local result = if registered then table.clone(registered) else {}
    for role, hex in pairs(preset or {}) do
        result[role] = Color3.fromHex(hex)
    end
    for role, color in pairs(overrides or {}) do
        result[role] = color
    end
    return result
end

local validate = Theme.Validate

function Theme.new(colors, defaultAccent)
    colors = colors or {}
    local valid, reason = validate(colors)
    assert(valid, reason)
    local values = table.clone(colors)
    values.Accent = values.Accent or defaultAccent
    return setmetatable({
        Colors = values,
        DefaultAccent = defaultAccent,
        Bindings = {},
        Custom = {},
    }, Theme)
end

function Theme:Get()
    return table.clone(self.Colors)
end

function Theme:Register(name, colors)
    if type(name) ~= "string" or #name > 64 or not string.find(name, "%S") or presets[name] then
        return false, "Expected a custom theme name of 1–64 bytes"
    end
    local valid, reason = validate(colors)
    if not valid then
        return false, reason
    end
    self.Custom[name] = table.freeze(table.clone(colors))
    return true
end

function Theme.Export(colors)
    local encoded = {}
    for role, color in pairs(colors) do
        encoded[role] = { color.R, color.G, color.B }
    end
    return HttpService:JSONEncode({ Version = 1, Colors = encoded })
end

function Theme.Import(json)
    if type(json) ~= "string" or #json > 16384 then
        return nil, "Expected a theme JSON string up to 16 KiB"
    end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
    if not ok or type(data) ~= "table" or data.Version ~= 1 or type(data.Colors) ~= "table" then
        return nil, "Invalid theme document"
    end
    local colors = {}
    for role, channels in pairs(data.Colors) do
        if not allowed[role] or type(channels) ~= "table" or #channels ~= 3 then
            return nil, "Invalid theme color: " .. tostring(role)
        end
        for index = 1, 3 do
            local value = channels[index]
            if type(value) ~= "number" or not (value >= 0 and value <= 1) then
                return nil, "Invalid theme color: " .. role
            end
        end
        colors[role] = Color3.new(channels[1], channels[2], channels[3])
    end
    return colors
end

function Theme:Update(colors, reset)
    local valid, reason = validate(colors)
    if not valid then
        return false, reason
    end
    local changed = {}
    if reset then
        for role in pairs(self.Colors) do
            changed[role] = true
        end
        table.clear(self.Colors)
        self.Colors.Accent = self.DefaultAccent
    end
    for role, color in pairs(colors) do
        if self.Colors[role] ~= color then
            self.Colors[role] = color
            changed[role] = true
        end
    end
    return true, changed
end

function Theme:Bind(scope, paint)
    self:BindColors(scope, { Accent = true }, function(colors)
        paint(colors.Accent)
    end)
end

function Theme:BindColors(scope, roles, paint)
    if scope.closed then
        return
    end
    local key = {}
    self.Bindings[key] = { Roles = roles, Paint = paint }
    scope:Give(function()
        self.Bindings[key] = nil
    end)
end

function Theme:Refresh(changed)
    if next(changed) == nil then
        return
    end
    for key, binding in pairs(table.clone(self.Bindings)) do
        if self.Bindings[key] == binding then
            for role in pairs(changed) do
                if not binding.Roles or binding.Roles[role] then
                    local ok, reason = pcall(binding.Paint, self.Colors)
                    if not ok then
                        warn("[Monolith] Theme update: " .. tostring(reason))
                    end
                    break
                end
            end
        end
    end
end

return Theme
