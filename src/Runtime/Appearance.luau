local Theme = require(script.Parent.Theme)
local Appearance = {}
Appearance.__index = Appearance

local defaults = { Components = {} }
local typography = { Size = { 10, 30 }, DetailSize = { 9, 26 }, HeadingSize = { 11, 34 } }
local geometry = {
    Radius = { 0, 24 },
    Padding = { 0, 28 },
    Gap = { 0, 22 },
    ControlHeight = { 20, 56 },
    BorderThickness = { 0, 5 },
    BorderTransparency = { 0, 1 },
    SidebarWidth = { 148, 300 },
    Scale = { 0.7, 1.4 },
    SurfaceTransparency = { 0, 1 },
}
local density = {
    Compact = { Padding = 11, Gap = 5 },
    Comfortable = { Padding = 16, Gap = 10 },
}

local function patch(base, replacement)
    local result = table.clone(base or {})
    for key, value in pairs(replacement or {}) do
        result[key] = value
    end
    return result
end

local function metrics(raw, limits)
    raw = raw or {}
    assert(type(raw) == "table", "Appearance styles must be tables")
    local result = {}
    for key, value in pairs(raw) do
        if limits == typography and key == "Font" then
            assert(
                typeof(value) == "Font" or (type(value) == "string" and value:match("^[%w%-]+$")),
                "Invalid font family"
            )
        elseif limits == typography and key == "Weight" then
            assert(typeof(value) == "EnumItem" and value.EnumType == Enum.FontWeight, "Invalid font weight")
        else
            local range = limits[key]
            assert(
                range and type(value) == "number" and value >= range[1] and value <= range[2],
                "Invalid appearance " .. tostring(key)
            )
        end
        result[key] = value
    end
    return result
end

function Appearance.Style(raw)
    raw = raw or {}
    assert(type(raw) == "table", "Expected appearance settings")
    assert(raw.Density == nil or density[raw.Density], "Density must be Compact or Comfortable")
    assert(raw.InheritAccent == nil or type(raw.InheritAccent) == "boolean", "InheritAccent must be a boolean")
    local geometryValues = metrics(raw.Geometry, geometry)
    local typographyValues = metrics(raw.Typography, typography)
    local colors = {}
    for _, map in ipairs({ raw.Surfaces or {}, raw.Colors or {} }) do
        assert(type(map) == "table", "Appearance colors must be tables")
        for key, color in pairs(map) do
            assert(type(key) == "string" and typeof(color) == "Color3", "Expected appearance Color3")
            colors[key] = color
        end
    end
    if raw.Accent then
        assert(typeof(raw.Accent) == "Color3", "Accent must be a Color3")
        colors.Accent = raw.Accent
    end
    assert(Theme.Validate(colors))
    return {
        Colors = colors,
        Density = raw.Density,
        InheritAccent = raw.InheritAccent,
        Geometry = geometryValues,
        Typography = typographyValues,
    }
end

local function merge(base, override)
    local computedDensity = override.Density or base.Density
    local inherit = override.InheritAccent
    if inherit == nil then
        inherit = base.InheritAccent
    end
    return {
        Density = computedDensity,
        InheritAccent = inherit,
        Colors = patch(base.Colors, override.Colors),
        Geometry = patch(
            patch(patch(density[computedDensity], base.Geometry), density[override.Density]),
            override.Geometry
        ),
        Typography = patch(base.Typography, override.Typography),
    }
end

local function parse(raw)
    local style = Appearance.Style(raw)
    local families = {}
    for name, config in pairs(raw.Components or {}) do
        assert(type(name) == "string", "Invalid component family")
        families[name] = Appearance.Style(config)
    end
    style.Components = families
    return style
end

function Appearance.Combine(base, override)
    if not base or not override then
        return override or base
    end
    return merge(base, override)
end

function Appearance.SetDefaults(raw)
    local ok, settings = pcall(parse, raw or {})
    if not ok then
        return false, tostring(settings)
    end
    defaults = settings
    return true
end

function Appearance.new(raw)
    local options = parse(raw or {})
    local style = merge(defaults, options)
    local components = table.clone(defaults.Components or {})
    for family, override in pairs(options.Components) do
        components[family] = merge(components[family] or {}, override)
    end
    style.Components = components
    return setmetatable({ Settings = style, Bindings = {} }, Appearance)
end

function Appearance:Get(family, individual)
    local style = self.Settings
    local variant = style.Components[family]
    if variant then
        style = merge(style, variant)
    end
    if individual then
        style = merge(style, individual)
    end
    return style
end

function Appearance:Overrides(family, individual)
    local style = self.Settings.Components[family]
    return merge(style or {}, individual or {})
end

function Appearance:Bind(scope, paint)
    self.Bindings[paint] = true
    scope:Give(function()
        self.Bindings[paint] = nil
    end)
    paint()
end

function Appearance:Prepare(raw)
    local style = parse(raw)
    local nextSettings = merge(self.Settings, style)
    nextSettings.Components = table.clone(self.Settings.Components)
    for name, override in pairs(style.Components) do
        nextSettings.Components[name] = merge(nextSettings.Components[name] or {}, override)
    end
    return nextSettings
end

function Appearance:Apply(settings)
    self.Settings = settings
    for paint in pairs(table.clone(self.Bindings)) do
        if self.Bindings[paint] then
            paint()
        end
    end
end

function Appearance.Font(settings, fallback)
    local font = settings.Font
    local weight = settings.Weight
    if type(font) == "string" then
        return Font.new("rbxasset://fonts/families/" .. font .. ".json", weight or fallback.Weight)
    elseif font or weight then
        local base = font or fallback
        return Font.new(base.Family, weight or base.Weight, base.Style)
    end
    return fallback
end

return Appearance
