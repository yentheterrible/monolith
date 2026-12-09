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
}

local presets = {
    Graphite = {},
    Midnight = { Accent = "83A8F6", Window = "111622", Sidebar = "202B42", Group = "1C2535", Popup = "20283A" },
    Slate = { Accent = "90C5D6", Window = "24292E", Sidebar = "343E48", Group = "30383F", Popup = "303A45" },
    OLED = { Accent = "84BDF6", Window = "000000", Sidebar = "111111", Group = "141414", Popup = "161616" },
    HighContrastDark = { Accent = "A9DAFF", Window = "080808", Sidebar = "181818", Group = "101010", Popup = "181818" },
}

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

local function validate(colors)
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
                if binding.Roles[role] then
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
