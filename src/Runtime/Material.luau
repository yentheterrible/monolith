--!strict

local Material = {}

export type Options = {
    Opacity: number?,
    SidebarOpacity: number?,
    GroupOpacity: number?,
    PopupOpacity: number?,
    Opaque: boolean?,
    Lighting: boolean?,
    Shadows: boolean?,
    Borders: boolean?,
    Tint: Color3?,
}

type BaseRole = "Window" | "Sidebar" | "Group" | "Popup"
export type Role = BaseRole | "Dialog" | "Dropdown" | "Tooltip" | "Notification" | "ContextMenu"

type TargetEntries = { [GuiObject]: { Role: Role, CustomColor: Color3? } }
type Targets = typeof(setmetatable({} :: TargetEntries, { __mode = "k" }))

export type Settings = {
    Opacity: number,
    DefaultOpacity: boolean,
    SidebarOpacity: number?,
    GroupOpacity: number?,
    PopupOpacity: number?,
    Lighting: boolean,
    Shadows: boolean,
    Borders: boolean,
    Tint: Color3?,
    Colors: { [string]: Color3 }?,
    Targets: Targets?,
}

type Profile = {
    Base: Color3,
    Highlight: Color3,
    Shade: Color3,
    Transmission: number,
    Angle: number,
    HighlightAt: number?,
    Rim: number?,
    Shadow: { number }?,
}

-- Transmission is relative to the window. Child fills transmit the window
-- tint as well as the surroundings, while popups have less bleed-through.
local profiles: { [string]: Profile } = {
    Window = {
        Base = Color3.fromHex("181819"),
        Highlight = Color3.fromHex("242426"),
        Shade = Color3.fromHex("131314"),
        Transmission = 1,
        Angle = 112,
        HighlightAt = 0.16,
        Rim = 0.58,
        Shadow = { 44, 18, 0.29 },
    },
    Sidebar = {
        Base = Color3.fromHex("232832"),
        Highlight = Color3.fromHex("333B49"),
        Shade = Color3.fromHex("1E222B"),
        Transmission = 1.85,
        Angle = 112,
        Rim = 0.83,
    },
    Group = {
        Base = Color3.fromHex("262629"),
        Highlight = Color3.fromHex("2E2E31"),
        Shade = Color3.fromHex("222225"),
        Transmission = 0.88,
        Rim = 0.80,
        Angle = 105,
    },
    Popup = {
        Base = Color3.fromHex("242630"),
        Highlight = Color3.fromHex("323641"),
        Shade = Color3.fromHex("1D2029"),
        Transmission = 0.17,
        Angle = 122,
        Rim = 0.62,
        Shadow = { 24, 10, 0.35 },
    },
}
local baseRoles: { [Role]: BaseRole } = {
    Window = "Window",
    Sidebar = "Sidebar",
    Group = "Group",
    Popup = "Popup",
    Dialog = "Popup",
    Dropdown = "Popup",
    Tooltip = "Popup",
    Notification = "Popup",
    ContextMenu = "Popup",
}

function Material.new(options: Options?, colors: { [string]: Color3 }?): Settings
    local supplied: Options = options or {}
    for _, flag in pairs({ supplied.Opaque, supplied.Lighting, supplied.Shadows, supplied.Borders }) do
        assert(type(flag) == "boolean", "Expected boolean material switches")
    end
    local opacity = if supplied.Opacity == nil then 0.87 else supplied.Opacity
    assert(type(opacity) == "number" and opacity == opacity, "Material.Opacity must be a number")
    local function surfaceOpacity(value: number?, minimum: number): number?
        if supplied.Opaque then
            return 1
        end
        if value == nil then
            return nil
        end
        assert(type(value) == "number" and value == value, "Invalid material surface opacity")
        return math.clamp(value, minimum, 1)
    end
    assert(supplied.Tint == nil or typeof(supplied.Tint) == "Color3", "Material.Tint must be a Color3")
    return table.freeze({
        Opacity = if supplied.Opaque then 1 else math.clamp(opacity, 0.80, 1),
        DefaultOpacity = supplied.Opacity == nil and not supplied.Opaque,
        SidebarOpacity = surfaceOpacity(supplied.SidebarOpacity, 0.55),
        GroupOpacity = surfaceOpacity(supplied.GroupOpacity, 0.55),
        PopupOpacity = surfaceOpacity(supplied.PopupOpacity, 0.90) or 1,
        Lighting = supplied.Lighting ~= false,
        Shadows = supplied.Shadows ~= false,
        Borders = supplied.Borders ~= false,
        Tint = supplied.Tint,
        Colors = colors,
        Targets = if colors then setmetatable({} :: TargetEntries, { __mode = "k" }) else nil,
    })
end

Material.Default = Material.new()

function Material.apply(target: GuiObject, role: Role, settings: Settings, customColor: Color3?)
    local baseRole = baseRoles[role]
    local profile = profiles[baseRole]
    if settings.Targets and not settings.Targets[target] then
        settings.Targets[target] = { Role = role, CustomColor = customColor }
    end
    local chosen = customColor or (settings.Colors and (settings.Colors[role] or settings.Colors[baseRole]))
    if customColor == nil and chosen == profile.Base then
        chosen = nil
    end
    local base = chosen or profile.Base
    local transmission = (1 - settings.Opacity) * profile.Transmission
    local override = if baseRole == "Sidebar"
        then settings.SidebarOpacity
        elseif baseRole == "Group" then settings.GroupOpacity
        elseif baseRole == "Popup" then settings.PopupOpacity
        else nil
    if override then
        transmission = 1 - override
    end
    local function tint(color: Color3): Color3
        return if settings.Tint then color:Lerp(settings.Tint, 0.12) else color
    end
    local black = baseRole == "Window" and base == Color3.new() and not settings.Tint
    if black then
        transmission = 0
    end
    base = tint(base)
    local neutralRail = baseRole == "Sidebar" and base.R == base.G and base.G == base.B
    local bright = base.R > 0.85 and base.G > 0.85 and base.B > 0.85
    if bright and baseRole == "Window" and settings.DefaultOpacity then
        transmission = 0.04
    end
    target.BackgroundColor3 = base
    target.BackgroundTransparency = transmission
    if settings.Lighting then
        local light = (target:FindFirstChild("MaterialLight") :: UIGradient?) or Instance.new("UIGradient")
        light.Name = "MaterialLight"
        light.Rotation = profile.Angle
        target.BackgroundColor3 = Color3.new(1, 1, 1)
        local highlight = if black
            then base
            elseif neutralRail then base
            elseif chosen then base:Lerp(Color3.new(1, 1, 1), 0.07)
            else tint(profile.Highlight)
        local shade = if neutralRail
            then base
            elseif chosen then base:Lerp(Color3.new(), if bright then 0.028 else 0.12)
            else tint(profile.Shade)
        local stops = {
            ColorSequenceKeypoint.new(0, if profile.HighlightAt then base:Lerp(highlight, 0.45) else highlight),
            ColorSequenceKeypoint.new(0.39, base),
            ColorSequenceKeypoint.new(0.74, base:Lerp(shade, 0.65)),
            ColorSequenceKeypoint.new(1, shade),
        }
        if profile.HighlightAt then
            table.insert(stops, 2, ColorSequenceKeypoint.new(profile.HighlightAt, highlight))
        end
        light.Color = ColorSequence.new(stops)
        light.Transparency = NumberSequence.new(0.04 * transmission, 0)
        light.Parent = target
    end

    if profile.Rim and settings.Borders then
        local rim = (target:FindFirstChild("MaterialRim") :: UIStroke?) or Instance.new("UIStroke")
        rim.Name = "MaterialRim"
        rim.Color = (settings.Colors and settings.Colors.Border) or Color3.fromHex("B9C2D7")
        rim.Thickness = 1
        rim.Transparency = if baseRole == "Group" and not (settings.Colors and settings.Colors.Border)
            then 0.92
            else profile.Rim
        if settings.Lighting and not rim:FindFirstChildOfClass("UIGradient") then
            local falloff = Instance.new("UIGradient")
            falloff.Rotation = profile.Angle
            falloff.Transparency = NumberSequence.new(0.05, 0.6)
            falloff.Parent = rim
        end
        rim.Parent = target
    end

    local shadowProfile = profile.Shadow
    if settings.Shadows and shadowProfile then
        local supported, shadow = pcall(function()
            return (target:FindFirstChild("MaterialShadow") :: UIShadow?) or Instance.new("UIShadow")
        end)
        if supported then
            shadow.BlurRadius = UDim.new(0, shadowProfile[1])
            shadow.Name = "MaterialShadow"
            shadow.Color = (settings.Colors and settings.Colors.Shadow) or Color3.new()
            shadow.Offset = UDim2.fromOffset(0, shadowProfile[2])
            shadow.Transparency = if bright then 0.77 else shadowProfile[3]
            shadow.ShowBehindParent = true
            shadow.Parent = target
        end
    end
end

function Material.defaultColors(): { [string]: Color3 }
    local colors: { [string]: Color3 } = {}
    for role, profile in pairs(profiles) do
        colors[role] = profile.Base
    end
    return colors
end

function Material.refresh(settings: Settings, changed: { [string]: boolean })
    local targets = settings.Targets
    if not targets then
        return
    end
    if not (changed.Border or changed.Shadow) then
        local relevant = false
        for role in pairs(baseRoles) do
            if changed[role] then
                relevant = true
                break
            end
        end
        if not relevant then
            return
        end
    end
    for target, binding in pairs(targets) do
        if target.Parent == nil then
            targets[target] = nil
        elseif
            changed.Border
            or changed.Shadow
            or (not binding.CustomColor and (changed[binding.Role] or changed[baseRoles[binding.Role]]))
        then
            Material.apply(target, binding.Role, settings, binding.CustomColor)
        end
    end
end

return Material
