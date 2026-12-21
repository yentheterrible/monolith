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
    Graphite = {
        Sidebar = "242830",
        Group = "282B31",
        Popup = "292D35",
        Border = "626977",
        Muted = "C2C8D1",
        Placeholder = "AAB4C3",
        Input = "1E2127",
        Selected = "364A60",
        Separator = "565D69",
        Hover = "444C58",
        Pressed = "292F3A",
        Focus = "86C3FF",
        Icon = "C5D2E0",
    },
    Midnight = {
        Accent = "83A8F6",
        Window = "0E1422",
        Sidebar = "192640",
        Group = "18243A",
        Popup = "1A2841",
        Control = "303F5B",
        Input = "121D30",
        Hover = "405375",
        Pressed = "50678B",
        Selected = "304F80",
        Inactive = "4C6081",
        Border = "506583",
        Separator = "4A5974",
        Muted = "BDCBE0",
        Placeholder = "A6B7D5",
        Icon = "C6DBFF",
        Text = "F1F5FE",
        Focus = "83A8F6",
        DisabledText = "A6B7D5",
    },
    Slate = {
        Accent = "A1BCED",
        Window = "202633",
        Sidebar = "30394A",
        Group = "323B4B",
        Popup = "353F52",
        Control = "465267",
        Input = "252D3A",
        Hover = "56657A",
        Pressed = "657792",
        Selected = "435C82",
        Inactive = "647187",
        Border = "72819A",
        Separator = "60718D",
        Muted = "D0D8E6",
        Placeholder = "BCC9DB",
        Icon = "DCE7FA",
        Text = "F3F7FA",
        Focus = "A1BCED",
        DisabledText = "BCC9DB",
    },
    OLED = {
        Accent = "84BDF6",
        Window = "000000",
        Sidebar = "101010",
        Group = "161616",
        Popup = "1A1D23",
        Control = "22262E",
        Input = "1D2026",
        Hover = "303943",
        Pressed = "404958",
        Selected = "243549",
        Inactive = "424A57",
        Border = "424953",
        Separator = "525C69",
        Muted = "BCC5D3",
        Placeholder = "A0AABA",
        Icon = "C8DEF7",
        Text = "F2F5FA",
        Focus = "84BDF6",
        DisabledText = "A0AABA",
    },
    HighContrastDark = {
        Accent = "A9DAFF",
        Window = "080808",
        Sidebar = "181818",
        Group = "101010",
        Popup = "181818",
        Control = "30343A",
        Input = "202328",
        Hover = "465260",
        Pressed = "59697C",
        Selected = "264360",
        Inactive = "838D9A",
        Border = "B1BDCC",
        Separator = "C2CEDC",
        Muted = "EDF3FC",
        Placeholder = "D4DEED",
        Icon = "E2F0FF",
        Text = "FFFFFF",
        Focus = "A9DAFF",
        DisabledText = "D4DEED",
        Unchecked = "30343A",
        Success = "8CF5B5",
        Warning = "FFE59D",
        Error = "FFB3B9",
    },
    Light = {
        Accent = "285FAD",
        Window = "EFF2F6",
        Sidebar = "E3E9F1",
        Group = "FFFFFF",
        Popup = "FFFFFF",
        Control = "E5EAF1",
        Input = "F5F7FA",
        Hover = "E1E6EF",
        Pressed = "C1D0E5",
        Selected = "C5DCF8",
        Inactive = "77797F",
        Border = "94A3B6",
        Separator = "ABB7C6",
        Muted = "414B5B",
        Placeholder = "475971",
        Icon = "233C5C",
        Text = "1C2635",
        Focus = "285FAD",
        DisabledText = "475971",
        Success = "236846",
        Warning = "805409",
        Error = "A32C42",
        Info = "285FAD",
        SelectedText = "102F56",
        Unchecked = "AEC0D6",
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

function Theme:Color(role, fallback, accentOverride)
    local colors = self.Colors
    if colors[role] then
        return colors[role]
    end
    local accent = accentOverride or colors.Accent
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

function Theme.Selection(name, accent, sidebar)
    local surface = sidebar or Color3.fromHex("232832")
    return surface:Lerp(accent, if name == "Light" then 0.18 else 0.26)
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
    if
        preset
        and overrides
        and typeof(overrides.Accent) == "Color3"
        and overrides.Selected == nil
        and name ~= "HighContrastDark"
    then
        if result.Sidebar == nil or typeof(result.Sidebar) == "Color3" then
            result.Selected = Theme.Selection(name, overrides.Accent, result.Sidebar)
        end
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
        -- Keep the colors table shared by materials, but only invalidate changed roles.
        for role in pairs(self.Colors) do
            if colors[role] == nil and role ~= "Accent" then
                self.Colors[role] = nil
                changed[role] = true
            end
        end
        if not colors.Accent and self.Colors.Accent ~= self.DefaultAccent then
            self.Colors.Accent = self.DefaultAccent
            changed.Accent = true
        end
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
