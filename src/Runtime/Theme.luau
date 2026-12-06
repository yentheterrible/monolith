local Theme = {}
Theme.__index = Theme

local allowed = {
    Accent = true,
    Window = true,
    Sidebar = true,
    Group = true,
    Popup = true,
}

local presets = {
    Graphite = {},
    Midnight = { Accent = "83A8F6", Window = "111622", Sidebar = "202B42", Group = "1C2535", Popup = "20283A" },
    Slate = { Accent = "90C5D6", Window = "24292E", Sidebar = "343E48", Group = "30383F", Popup = "303A45" },
    OLED = { Accent = "84BDF6", Window = "000000", Sidebar = "111111", Group = "141414", Popup = "161616" },
    HighContrastDark = { Accent = "A9DAFF", Window = "080808", Sidebar = "181818", Group = "101010", Popup = "181818" },
}

function Theme.Presets()
    local names = {}
    for name in pairs(presets) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function Theme.Resolve(name, overrides)
    local preset = presets[name]
    if not preset then
        return nil, "Unknown theme preset"
    end
    if overrides ~= nil and type(overrides) ~= "table" then
        return nil, "Theme overrides must be a table"
    end
    local result = {}
    for role, hex in pairs(preset) do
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
    }, Theme)
end

function Theme:Get()
    return table.clone(self.Colors)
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
    if scope.closed then
        return
    end
    local key = {}
    self.Bindings[key] = paint
    scope:Give(function()
        self.Bindings[key] = nil
    end)
end

function Theme:Refresh(changed)
    if not changed.Accent then
        return
    end
    for key, paint in pairs(table.clone(self.Bindings)) do
        if self.Bindings[key] == paint then
            local ok, reason = pcall(paint, self.Colors.Accent)
            if not ok then
                warn("[Monolith] Theme update: " .. tostring(reason))
            end
        end
    end
end

return Theme
