local UI = require(script.Parent.UI)
local Branding = {}

function Branding.Stone(parent, size)
    local stone = UI.Frame(parent, 0, 0, math.round(size * 16 / 38), math.round(size * 26 / 38), Color3.new(1, 1, 1), 2)
    stone.AnchorPoint = Vector2.new(0.5, 0.5)
    stone.Position = UDim2.fromScale(0.5, 0.5)
    UI.Gradient(
        stone,
        ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHex("E0E9F4")),
            ColorSequenceKeypoint.new(0.62, Color3.fromHex("AABFD5")),
            ColorSequenceKeypoint.new(0.64, Color3.fromHex("738DA8")),
            ColorSequenceKeypoint.new(1, Color3.fromHex("526B85")),
        }),
        0
    )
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
        local ok, value, reason = pcall(function()
            return window.Icons:Create(target.Parent, identifier, {
                Size = target.Size,
                Color = color or Color3.new(1, 1, 1),
            })
        end)
        if not ok or not value then
            return false, tostring(if ok then reason else value)
        end
        icon = value
        icon.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
        icon.Frame.Position = UDim2.fromScale(0.5, 0.5)
    end
    if target.Icon then
        target.Icon:Destroy()
    end
    target.Icon = icon
    target.Stone.Visible = icon == nil
    return true
end

return Branding
