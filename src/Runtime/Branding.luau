local UI = require(script.Parent.UI)
local Branding = {}

function Branding.Validate(options)
    options = options or {}
    assert(type(options) == "table", "Branding must be a table")
    assert(options.Enabled == nil or type(options.Enabled) == "boolean", "Branding.Enabled must be a boolean")
    local size = options.Size or 38
    assert(type(size) == "number" and size >= 20 and size <= 54, "Branding.Size must be 20–54")
    local iconSize = options.IconSize or math.min(26, size - 8)
    assert(type(iconSize) == "number" and iconSize >= 8 and iconSize <= size, "Invalid branding icon size")
    assert(
        options.Icon == nil or type(options.Icon) == "string" or type(options.Icon) == "number",
        "Invalid branding icon"
    )
    assert(options.IconColor == nil or typeof(options.IconColor) == "Color3", "Invalid branding icon color")
    assert(options.BackgroundColor == nil or typeof(options.BackgroundColor) == "Color3", "Invalid branding background")
    for _, property in ipairs({ "Title", "Subtitle" }) do
        local value = options[property]
        assert(value == nil or value == false or type(value) == "string", "Invalid branding " .. property)
    end
    local alpha = options.BackgroundTransparency or 0
    assert(type(alpha) == "number" and alpha >= 0 and alpha <= 1, "Invalid branding transparency")
    return {
        Enabled = options.Enabled ~= false,
        Size = size,
        IconSize = iconSize,
        Icon = options.Icon,
        Title = options.Title,
        Subtitle = options.Subtitle,
        IconColor = options.IconColor,
        BackgroundColor = options.BackgroundColor or Color3.fromHex("27323F"),
        BackgroundTransparency = alpha,
    }
end

function Branding.Stone(parent, size)
    local stone = UI.Frame(parent, 0, 0, math.round(size * 22 / 38), math.round(size * 26 / 38))
    stone.AnchorPoint = Vector2.new(0.5, 0.5)
    stone.Position = UDim2.fromScale(0.5, 0.5)
    -- A single stone portal with a recessed opening and a shaded return.
    local function facet(x, y, w, h, color)
        local part = UI.Frame(stone, 0, 0, 0, 0, Color3.fromHex(color))
        part.Size = UDim2.fromScale(w, h)
        part.Position = UDim2.fromScale(x, y)
    end
    facet(0.07, 0, 0.67, 0.40, "E1EEFF")
    facet(0.07, 0.38, 0.20, 0.62, "E1EEFF")
    facet(0.54, 0.38, 0.20, 0.62, "E1EEFF")
    facet(0.74, 0, 0.19, 1, "86A9CE")
    facet(0.27, 0.40, 0.10, 0.60, "577799")
    return stone
end

function Branding.Set(window, target, identifier, color)
    if identifier ~= nil and type(identifier) ~= "number" and type(identifier) ~= "string" then
        return false, "Logo must be an icon identifier or image asset ID"
    end
    if color ~= nil and typeof(color) ~= "Color3" then
        return false, "LogoColor must be a Color3"
    end
    local icon
    if identifier ~= nil then
        icon = window.Icons:CreateInterface(target.Parent, identifier, color or Color3.new(1, 1, 1), target.Size)
        if not icon then
            return false, "Unknown branding icon"
        end
    end
    if target.Icon then
        target.Icon:Destroy()
    end
    target.Icon = icon
    target.Stone.Visible = icon == nil
    return true
end

return Branding
