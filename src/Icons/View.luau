--!strict

type Layer = { Image: string, Rect: { number }? }
type Tint = Color3 | string
type Opacity = number | string
export type Theme = { [string]: Color3 | number }
export type Style = {
    Color: Tint?,
    Size: number?,
    Transparency: Opacity?,
    Background: Tint?,
    BackgroundTransparency: Opacity?,
    Padding: number?,
    CornerRadius: number?,
    LayerColors: { Tint }?,
    LayerTransparency: { Opacity }?,
    Theme: Theme?,
}

local View = {}
View.__index = View

local function tint(value: Tint?, theme: Theme, fallback: Color3): Color3
    local resolved = if type(value) == "string" then theme[value] else value
    return if typeof(resolved) == "Color3" then resolved else fallback
end

local function alpha(value: Opacity?, theme: Theme, fallback: number): number
    local resolved = if type(value) == "string" then theme[value] else value
    return if type(resolved) == "number" and resolved == resolved then math.clamp(resolved, 0, 1) else fallback
end

export type Handle = typeof(setmetatable(
    {} :: {
        Frame: Frame,
        _images: { ImageLabel },
        _style: Style,
        _destroyed: boolean,
    },
    View
))

function View.new(parent: Instance, layers: { Layer }, style: Style?): Handle
    local options: Style = style or {}
    local side = options.Size or 16
    local padding = options.Padding or 0
    local radius = options.CornerRadius or 0
    assert(
        side > 0 and side < math.huge and padding >= 0 and padding * 2 < side and radius >= 0 and radius < math.huge,
        "Invalid icon dimensions"
    )

    local frame = Instance.new("Frame")
    frame.Name = "Icon"
    frame.Size = UDim2.fromOffset(side, side)
    frame.BorderSizePixel = 0
    if radius > 0 then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = frame
    end
    local images: { ImageLabel } = {}
    for index, layer in ipairs(layers) do
        local image = Instance.new("ImageLabel")
        image.Name = "Layer " .. index
        image.BackgroundTransparency = 1
        image.Position = UDim2.fromOffset(padding, padding)
        image.Size = UDim2.new(1, -2 * padding, 1, -2 * padding)
        image.ScaleType = Enum.ScaleType.Fit
        image.ZIndex = index
        image.Image = layer.Image
        local rect = layer.Rect
        if rect then
            image.ImageRectOffset = Vector2.new(rect[1], rect[2])
            image.ImageRectSize = Vector2.new(rect[3], rect[4])
        end
        image.Parent = frame
        table.insert(images, image)
    end
    local handle = setmetatable({ Frame = frame, _images = images, _style = options, _destroyed = false }, View)
    handle:SetTheme(options.Theme or {})
    frame.Parent = parent
    return handle
end

function View.SetTheme(self: Handle, theme: Theme)
    if self._destroyed then
        return
    end
    local options = self._style
    local defaultTint = tint("Icon", theme, Color3.new(1, 1, 1))
    self.Frame.BackgroundColor3 = tint(options.Background, theme, Color3.new(0, 0, 0))
    self.Frame.BackgroundTransparency =
        alpha(options.BackgroundTransparency, theme, if options.Background then 0 else 1)
    for index, image in ipairs(self._images) do
        local colorOverride = if options.LayerColors then options.LayerColors[index] else nil
        local opacityOverride = if options.LayerTransparency then options.LayerTransparency[index] else nil
        image.ImageColor3 = tint(colorOverride or options.Color, theme, defaultTint)
        image.ImageTransparency = alpha(opacityOverride or options.Transparency, theme, 0)
    end
end

function View.Destroy(self: Handle)
    if self._destroyed then
        return
    end
    self._destroyed = true
    table.clear(self._images)
    self.Frame:Destroy()
end

return View
