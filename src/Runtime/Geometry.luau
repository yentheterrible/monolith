local Geometry = {}
Geometry.__index = Geometry

local DEFAULT = Vector2.new(826, 510)
local MARGIN = 12
local touchProfiles = {
    Landscape = { Default = Vector2.new(0.83, 0.79), Minimum = Vector2.new(460, 200) },
    Portrait = { Default = Vector2.new(0.94, 0.87), Minimum = Vector2.new(246, 320) },
}
local marginPixels = Vector2.new(MARGIN, MARGIN)
local Http = game:GetService("HttpService")

local function valid(vector)
    return typeof(vector) == "Vector2" and math.abs(vector.X) < math.huge and math.abs(vector.Y) < math.huge
end

function Geometry.resolve(options)
    local minimum = options.MinSize or Vector2.new(680, 360)
    local maximum = options.MaxSize or Vector2.new(1920, 1080)
    local size = options.Size or DEFAULT
    local navigationMode = options.Navigation and options.Navigation.Mode
    local narrow = navigationMode == "None" or navigationMode == "Horizontal" or navigationMode == "Compact"
    assert(
        valid(minimum)
            and valid(maximum)
            and minimum.X >= (if narrow then 360 else 560)
            and minimum.Y >= (if narrow then 240 else 300),
        "Invalid minimum window size"
    )
    assert(maximum.X >= minimum.X and maximum.Y >= minimum.Y and valid(size), "Invalid window size or maximum size")
    assert(options.Position == nil or valid(options.Position), "Invalid window position")
    local snap = options.SnapDistance == nil and 14 or options.SnapDistance
    assert(type(snap) == "number" and snap >= 0 and snap < math.huge, "Invalid snap distance")
    assert(
        options.OnGeometryChanged == nil or type(options.OnGeometryChanged) == "function",
        "OnGeometryChanged must be a function"
    )
    local adapter = options.GeometryStorage
    local key = options.WindowKey
    local position = options.Position
    local maximized = false
    local touchSizes = {}
    if adapter then
        assert(
            type(adapter.Read) == "function" and type(adapter.Write) == "function",
            "GeometryStorage requires Read and Write"
        )
        assert(type(key) == "string" and key:match("^[%w_.-]+$"), "GeometryStorage requires an alphanumeric WindowKey")
        key = "window:" .. key
        local read, raw = pcall(adapter.Read, key)
        if read and type(raw) == "string" then
            local decoded, data = pcall(Http.JSONDecode, Http, raw)
            if decoded and type(data) == "table" and data.version == 1 then
                local function vector(x, y)
                    if type(x) == "number" and type(y) == "number" then
                        local candidate = Vector2.new(x, y)
                        return if valid(candidate) then candidate else nil
                    end
                    return nil
                end
                size = vector(data.width, data.height) or size
                position = vector(data.x, data.y) or position
                maximized = data.maximized == true
                if type(data.touch) == "table" then
                    for mode in pairs(touchProfiles) do
                        local value = data.touch[mode]
                        if type(value) == "table" then
                            touchSizes[mode] = vector(value.width, value.height)
                        end
                    end
                end
            end
        elseif not read then
            warn("[Monolith] Could not read window geometry")
        end
    end
    return {
        Min = minimum,
        Max = maximum,
        Size = Vector2.new(math.clamp(size.X, minimum.X, maximum.X), math.clamp(size.Y, minimum.Y, maximum.Y)),
        Position = position,
        TouchSizes = touchSizes,
        TouchCenters = {},
        Maximized = maximized,
        OnChanged = options.OnGeometryChanged,
        Snap = snap,
        Storage = adapter,
        StorageKey = key,
        Responsive = options.Responsive ~= false,
    }
end

function Geometry.new(scope, root, surface, scale, initial, layout)
    local self = setmetatable(initial, Geometry)
    self.Root = root
    self.FramePosition = root.Position
    self.FrameSize = root.Size
    self.Surface = surface
    self.Scale = scale
    self.OnLayout = layout
    scope:Connect(surface:GetPropertyChangedSignal("AbsoluteSize"), function()
        -- The initial size notification may arrive after the first layout.
        -- Replaying that layout would cancel an opening tween at frame zero.
        if self.Viewport ~= self.Surface.AbsoluteSize then
            self:Layout()
        end
    end)
    return self
end

function Geometry:Layout()
    local viewport = self.Surface.AbsoluteSize
    self.Viewport = viewport
    if viewport.X <= 2 * MARGIN or viewport.Y <= 2 * MARGIN then
        return
    end
    local compact, landscape, touch = false, false, false
    if self.Responsive then
        if self.CompactFor then
            compact, landscape, touch = self.CompactFor(viewport)
        else
            compact = viewport.X < 640
        end
    end
    local available = viewport - marginPixels * 2
    local touchMode = if touch then (if viewport.X > viewport.Y then "Landscape" else "Portrait") else nil
    self.TouchMode = touchMode
    self.Tablet = touchMode == "Landscape" and viewport.X >= 1024 and viewport.Y >= 560
    local profile = touchMode and touchProfiles[touchMode]
    local wanted = if self.Maximized or compact then available else self.Size
    local scaleLimit = self.InterfaceScale or 1
    local width, height
    if profile then
        -- Keep text and hit targets at their intended size as the window gets smaller.
        local maximum = available / scaleLimit
        local upper = Vector2.new(math.min(self.Max.X, maximum.X), math.min(self.Max.Y, maximum.Y))
        local minimumHeight = if landscape and self.LandscapeMinimum
            then math.max(profile.Minimum.Y, self.LandscapeMinimum())
            else profile.Minimum.Y
        local lower = Vector2.new(math.min(upper.X, profile.Minimum.X), math.min(upper.Y, minimumHeight))
        self.TouchMinimum, self.TouchMaximum = lower, upper
        if not self.Maximized then
            -- Use more of the taller landscape safe area without shrinking controls on short screens.
            local extraHeight = if landscape then math.max(0, viewport.Y - 340) * 0.75 else 0
            -- Keep compact utilities at their requested height on larger tablets.
            local preferred = if self.Tablet and self.Size.Y >= DEFAULT.Y
                then Vector2.new(
                    math.max(self.Size.X, math.round(maximum.X * 0.77)),
                    math.max(self.Size.Y, math.round(maximum.Y * 0.78))
                )
                elseif touchMode == "Portrait" then Vector2.new(self.Size.X, math.max(self.Size.Y, 448))
                else self.Size
            wanted = self.TouchSizes[touchMode]
                or Vector2.new(
                    math.min(preferred.X, math.round(viewport.X * profile.Default.X / scaleLimit)),
                    math.min(preferred.Y, math.round((viewport.Y * profile.Default.Y + extraHeight) / scaleLimit))
                )
        else
            wanted = maximum
        end
        width = math.clamp(wanted.X, lower.X, upper.X)
        height = math.clamp(wanted.Y, lower.Y, upper.Y)
    else
        width = math.clamp(wanted.X, if compact then 286 else self.Min.X, self.Max.X)
        height = math.clamp(wanted.Y, if compact then math.min(286, self.Max.Y) else self.Min.Y, self.Max.Y)
    end
    local scaling = math.min(scaleLimit, available.X / width, available.Y / height)
    if not self.Maximized and not compact and not profile then
        self.Size = Vector2.new(width, height)
    end
    self.Scale.Scale = scaling
    self.Root.Size = UDim2.fromOffset(width, height)
    local half = Vector2.new(width * scaling, height * scaling) / 2
    local position = if self.Maximized
        then nil
        elseif profile then self.TouchCenters[touchMode]
        elseif not compact then self.Position
        else nil
    local center = position or viewport / 2
    local x = math.clamp(center.X, MARGIN + half.X, math.max(MARGIN + half.X, viewport.X - MARGIN - half.X))
    local y = math.clamp(center.Y, MARGIN + half.Y, math.max(MARGIN + half.Y, viewport.Y - MARGIN - half.Y))
    self.Center = Vector2.new(x, y)
    self.Root.Position = if position then UDim2.fromOffset(x, y) else UDim2.fromScale(0.5, 0.5)
    self.Compact = compact
    self.FramePosition, self.FrameSize = self.Root.Position, self.Root.Size
    self.OnLayout(compact, landscape)
end

function Geometry:Get()
    return {
        Size = self.Size,
        Position = self.Position,
        Maximized = self.Maximized == true,
        TouchSize = self.TouchMode and self.TouchSizes[self.TouchMode],
    }
end

function Geometry:Commit()
    if self.Storage then
        local touch = {}
        for mode, size in pairs(self.TouchSizes) do
            touch[mode] = { width = size.X, height = size.Y }
        end
        local ok, result = pcall(function()
            return self.Storage.Write(
                self.StorageKey,
                Http:JSONEncode({
                    version = 1,
                    width = self.Size.X,
                    height = self.Size.Y,
                    x = self.Position and self.Position.X,
                    y = self.Position and self.Position.Y,
                    maximized = self.Maximized,
                    touch = next(touch) and touch,
                })
            )
        end)
        if not ok or result == false then
            warn("[Monolith] Could not save window geometry")
        end
    end
    if self.OnChanged then
        local ok, reason = pcall(self.OnChanged, self:Get())
        if not ok then
            warn("[Monolith] Window geometry: " .. tostring(reason))
        end
    end
end

function Geometry:Set(data)
    if
        type(data) ~= "table"
        or (data.Size ~= nil and not valid(data.Size))
        or (data.Position ~= nil and not valid(data.Position))
        or (data.TouchSize ~= nil and (not self.TouchMode or not valid(data.TouchSize) or data.TouchSize.X <= 0 or data.TouchSize.Y <= 0))
        or (data.Maximized ~= nil and type(data.Maximized) ~= "boolean")
    then
        return false, "Invalid window geometry"
    end
    local size = data.Size or self.Size
    self.Size = Vector2.new(math.clamp(size.X, self.Min.X, self.Max.X), math.clamp(size.Y, self.Min.Y, self.Max.Y))
    self.Position = data.Position
    if data.TouchSize then
        self.TouchSizes[self.TouchMode] = data.TouchSize
    end
    self.Maximized = data.Maximized == true
    self:Layout()
    self:Commit()
    return true
end

function Geometry:Move(from, delta, snap)
    if self.Maximized or self.Compact then
        return
    end
    local position = from + delta
    if snap and self.Snap > 0 then
        local half = self.Root.AbsoluteSize / 2
        local viewport = self.Surface.AbsoluteSize
        local function near(value, low, high)
            if math.abs(value - low) <= self.Snap then
                return low
            elseif math.abs(value - high) <= self.Snap then
                return high
            end
            return value
        end
        position = Vector2.new(
            near(position.X, MARGIN + half.X, viewport.X - MARGIN - half.X),
            near(position.Y, MARGIN + half.Y, viewport.Y - MARGIN - half.Y)
        )
    end
    -- Touch layouts use their own center. Never overwrite the desktop anchor.
    if self.TouchMode then
        self.TouchCenters[self.TouchMode] = position
    else
        self.Position = position
    end
    self:Layout()
    if self.TouchMode then
        self.TouchCenters[self.TouchMode] = self.Center
    else
        self.Position = self.Center
    end
end

function Geometry:CanResize()
    return not self.Maximized and (self.TouchMode ~= nil or (not self.Compact and self.Scale.Scale >= 1))
end

function Geometry:Resize(from, topLeft, delta, scale)
    if not self:CanResize() then
        return false
    end
    local touchMode = self.TouchMode
    local minimum = if touchMode then self.TouchMinimum else self.Min
    local maximum = if touchMode then self.TouchMaximum else self.Max
    local available = (self.Surface.AbsoluteSize - topLeft - marginPixels) / scale
    local wanted = from + delta / scale
    local size = Vector2.new(
        math.clamp(math.round(wanted.X), minimum.X, math.max(minimum.X, math.min(maximum.X, available.X))),
        math.clamp(math.round(wanted.Y), minimum.Y, math.max(minimum.Y, math.min(maximum.Y, available.Y)))
    )
    if self.Root.Size == UDim2.fromOffset(size.X, size.Y) then
        return false
    end
    local center = topLeft + size * scale / 2
    if touchMode then
        self.TouchSizes[touchMode] = size
        self.TouchCenters[touchMode] = center
    else
        self.Size = size
        self.Position = center
    end
    self:Layout()
    return true
end

return Geometry
