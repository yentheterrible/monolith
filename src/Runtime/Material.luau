--!strict

local Material = {}

export type Options = {
    Opacity: number?,
    SidebarOpacity: number?,
    GroupOpacity: number?,
    PopupOpacity: number?,
    Opaque: boolean?,
    Lighting: boolean?,
    SurfaceLighting: boolean?,
    Shadows: boolean?,
    Borders: boolean?,
    Tint: Color3?,
}

type BaseRole = "Window" | "Sidebar" | "Group" | "Popup"
export type Role = BaseRole | "Section" | "Palette" | "Dialog" | "Dropdown" | "Tooltip" | "Notification" | "ContextMenu"

type TargetEntries = { [GuiObject]: { Role: Role, CustomColor: Color3? } }
type Targets = typeof(setmetatable({} :: TargetEntries, { __mode = "k" }))

export type Settings = {
    Opacity: number,
    DefaultOpacity: boolean,
    SidebarOpacity: number?,
    GroupOpacity: number?,
    PopupOpacity: number?,
    Lighting: boolean,
    SurfaceLighting: boolean,
    Shadows: boolean,
    Borders: boolean,
    Tint: Color3?,
    Colors: { [string]: Color3 }?,
    Targets: Targets?,
}

-- Theme roles provide pigment. The material defines how light and edges
-- behave, so a Dropdown color override cannot turn a menu into a dialog.
type Kind = "Foundation" | "Surface" | "Glass" | "Elevated"
type Recipe = {
    Transmission: number,
    Angle: number,
    Highlight: number,
    Shade: number,
    Rim: number,
    Shadow: { number }?,
}

local recipes: { [Kind]: Recipe } = {
    Foundation = {
        Transmission = 1,
        Angle = 117,
        Highlight = 0.043,
        Shade = 0.105,
        Rim = 0.52,
        Shadow = { 38, 11, 0.49 },
    },
    Surface = { Transmission = 0.45, Angle = 112, Highlight = 0.034, Shade = 0.085, Rim = 0.78 },
    Glass = { Transmission = 1.35, Angle = 123, Highlight = 0.072, Shade = 0.098, Rim = 0.56, Shadow = { 19, 5, 0.55 } },
    Elevated = {
        Transmission = 0,
        Angle = 103,
        Highlight = 0.059,
        Shade = 0.084,
        Rim = 0.32,
        Shadow = { 30, 9, 0.42 },
    },
}
local kinds: { [Role]: Kind } = {
    Window = "Foundation",
    Group = "Surface",
    Section = "Surface",
    Sidebar = "Glass",
    Dropdown = "Glass",
    ContextMenu = "Glass",
    Popup = "Glass",
    Tooltip = "Glass",
    Dialog = "Elevated",
    Palette = "Elevated",
    Notification = "Elevated",
}
local pigments: { [string]: Color3 } = {
    Window = Color3.fromHex("181819"),
    Sidebar = Color3.fromHex("232832"),
    Group = Color3.fromHex("262629"),
    Popup = Color3.fromHex("242630"),
}
local baseRoles: { [Role]: BaseRole } = {
    Window = "Window",
    Sidebar = "Sidebar",
    Group = "Group",
    Section = "Group",
    Popup = "Popup",
    Dialog = "Popup",
    Palette = "Popup",
    Dropdown = "Popup",
    Tooltip = "Popup",
    Notification = "Popup",
    ContextMenu = "Popup",
}

function Material.new(options: Options?, colors: { [string]: Color3 }?): Settings
    local supplied: Options = options or {}
    for _, flag in pairs({
        supplied.Opaque,
        supplied.Lighting,
        supplied.SurfaceLighting,
        supplied.Shadows,
        supplied.Borders,
    }) do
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
        SurfaceLighting = supplied.SurfaceLighting ~= false,
        Shadows = supplied.Shadows ~= false,
        Borders = supplied.Borders ~= false,
        Tint = supplied.Tint,
        Colors = colors,
        Targets = if colors then setmetatable({} :: TargetEntries, { __mode = "k" }) else nil,
    })
end

Material.Default = Material.new()

local function shadow(target: GuiObject, settings: Settings, profile: { number }, bright: boolean)
    if not settings.Shadows then
        return
    end
    local supported, item = pcall(function()
        return (target:FindFirstChild("MaterialShadow") :: UIShadow?) or Instance.new("UIShadow")
    end)
    if supported then
        item.Name = "MaterialShadow"
        item.BlurRadius = UDim.new(0, profile[1])
        item.Color = (settings.Colors and settings.Colors.Shadow)
            or (if bright then Color3.fromHex("142335") else Color3.new())
        item.Offset = UDim2.fromOffset(0, profile[2])
        item.Transparency = if bright then 1 - (1 - profile[3]) * 0.34 else profile[3]
        item.ShowBehindParent = true
        item.Parent = target
    end
end

-- Preserve text and fill overrides. Only the focused entry needs a shadow.
local focusShadow = { 8, 2, 0.55 }
function Material.focus(target: TextBox, settings: Settings, focused: boolean)
    if focused then
        target:SetAttribute("MonolithMaterial", "Elevated")
        shadow(target, settings, focusShadow, target.BackgroundColor3.G > 0.85)
    elseif target:GetAttribute("MonolithMaterial") == "Elevated" then
        target:SetAttribute("MonolithMaterial", nil)
        local effect = target:FindFirstChild("MaterialShadow")
        if effect then
            effect:Destroy()
        end
    end
end

function Material.apply(target: GuiObject, role: Role, settings: Settings, customColor: Color3?)
    local baseRole = baseRoles[role]
    local kind: Kind = kinds[role]
    local recipe = recipes[kind]
    target:SetAttribute("MonolithMaterial", kind)
    if settings.Targets then
        local binding = settings.Targets[target]
        if binding then
            binding.Role, binding.CustomColor = role, customColor
        else
            settings.Targets[target] = { Role = role, CustomColor = customColor }
        end
    end
    local chosen = customColor or (settings.Colors and (settings.Colors[role] or settings.Colors[baseRole]))
    local base = chosen or pigments[baseRole]
    local transmission = (1 - settings.Opacity) * recipe.Transmission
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
    if settings.Lighting and (kind ~= "Surface" or settings.SurfaceLighting) then
        local light = (target:FindFirstChild("MaterialLight") :: UIGradient?) or Instance.new("UIGradient")
        light.Name = "MaterialLight"
        light.Rotation = recipe.Angle
        target.BackgroundColor3 = Color3.new(1, 1, 1)
        -- Shape the light within each material. Keep the middle stop tied
        -- to the exact theme pigment so live edits never compound a tint.
        local strength = if bright then (if kind == "Surface" then 0.016 else 0.032) else recipe.Shade
        -- Achromatic rails only catch a few levels of white. Reflect cool
        -- ambient light on dark pigments without tinting true black or greys.
        local achromatic = base.R == base.G and base.G == base.B
        local source = if bright or achromatic then Color3.new(1, 1, 1) else Color3.fromRGB(217, 231, 255)
        local gain = if black then 0 elseif bright then 0.52 elseif neutralRail then 0.019 else recipe.Highlight
        local highlight = base:Lerp(source, gain)
        local shade = base:Lerp(Color3.new(), strength)
        local stop = ColorSequenceKeypoint.new
        local stops
        if kind == "Foundation" then
            stops = { stop(0, base:Lerp(highlight, 0.75)), stop(0.11, highlight), stop(0.52, base), stop(1, shade) }
        elseif kind == "Glass" then
            stops = { stop(0, highlight), stop(0.42, base), stop(0.90, shade), stop(1, shade:Lerp(base, 0.36)) }
        elseif kind == "Elevated" then
            stops = { stop(0, highlight), stop(0.29, base), stop(0.72, base:Lerp(shade, 0.38)), stop(1, shade) }
        else
            stops = { stop(0, highlight), stop(0.49, base), stop(0.94, shade), stop(1, shade:Lerp(base, 0.32)) }
        end
        -- A local section override also serves as a readable background
        -- property for consumers. Modulate that authored pigment in place.
        if kind == "Surface" and (customColor or (settings.Colors and settings.Colors.Section)) then
            target.BackgroundColor3 = base
            local white = Color3.new(1, 1, 1)
            stops = {
                stop(0, white),
                stop(0.57, white:Lerp(Color3.new(), strength * 0.35)),
                stop(1, white:Lerp(Color3.new(), strength)),
            }
        end
        light.Color = ColorSequence.new(stops)
        light.Transparency = NumberSequence.new(0.04 * transmission, 0)
        light.Parent = target
    end

    if settings.Borders then
        local rim = (target:FindFirstChild("MaterialRim") :: UIStroke?) or Instance.new("UIStroke")
        rim.Name = "MaterialRim"
        rim.Color = (settings.Colors and settings.Colors.Border) or Color3.fromHex("B9C2D7")
        rim.Thickness = 1
        rim.Transparency = if baseRole == "Group" and not (settings.Colors and settings.Colors.Border)
            then 0.90
            else recipe.Rim
        -- Avoid a second bright outline parallel to the window edge.
        -- Keep strong user-supplied and high-contrast borders intact.
        if role == "Sidebar" and rim.Color.G < 0.65 then
            rim.Transparency = if bright then 0.55 else 0.74
        end
        if settings.Lighting then
            local falloff = rim:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
            falloff.Rotation = recipe.Angle
            -- A grazing reflection catches the upper edge and dies away
            -- towards the shadow. The lower return stays barely visible.
            local fade = NumberSequenceKeypoint.new
            if kind == "Surface" then
                -- Narrow reflection on the light-facing shoulder. Use the
                -- existing rim so nested groups don't acquire a second edge.
                if not bright and rim.Color.G < 0.65 then
                    rim.Transparency = 0.60
                end
                falloff.Transparency = NumberSequence.new({
                    fade(0, 0.52),
                    fade(0.13, 0),
                    fade(0.32, 0.61),
                    fade(0.65, 0.84),
                    fade(1, 0.68),
                })
            else
                falloff.Transparency = NumberSequence.new({
                    fade(0, 0.12),
                    fade(0.16, 0),
                    fade(0.49, 0.36),
                    fade(0.82, 0.62),
                    fade(1, 0.46),
                })
            end
            falloff.Parent = rim
        end
        rim.Parent = target
    end

    local shadowProfile = if role == "Sidebar" then nil else recipe.Shadow
    if shadowProfile then
        shadow(target, settings, shadowProfile, bright)
    end
end

function Material.defaultColors(): { [string]: Color3 }
    return table.clone(pigments)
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
