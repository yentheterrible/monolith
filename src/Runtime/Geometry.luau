local Geometry = {}
Geometry.__index = Geometry

local DEFAULT = Vector2.new(826, 510)
local MARGIN = 12
local Http = game:GetService("HttpService")

local function valid(vector)
    return typeof(vector) == "Vector2" and math.abs(vector.X) < math.huge and math.abs(vector.Y) < math.huge
end

function Geometry.resolve(options)
    local minimum = options.MinSize or Vector2.new(680, 360)
    local maximum = options.MaxSize or Vector2.new(1920, 1080)
    local size = options.Size or DEFAULT
    assert(valid(minimum) and valid(maximum) and minimum.X >= 560 and minimum.Y >= 300, "Invalid minimum window size")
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
        self:Layout()
    end)
    self:Layout()
    return self
end

function Geometry:Layout()
    local viewport = self.Surface.AbsoluteSize
    if viewport.X <= 2 * MARGIN or viewport.Y <= 2 * MARGIN then
        return
    end
    local compact, landscape = false, false
    if self.Responsive then
        if self.CompactFor then
            compact, landscape = self.CompactFor(viewport)
        else
            compact = viewport.X < 640
        end
    end
    local margin = if landscape and not self.Maximized
        then Vector2.new(
            math.clamp(math.round(viewport.X * 0.046), 26, 42),
            math.clamp(math.round(viewport.Y * 0.065), 18, 26)
        )
        else Vector2.new(MARGIN, MARGIN)
    local available = viewport - margin * 2
    local wanted = if self.Maximized or compact then available else self.Size
    if landscape and not self.Maximized then
        wanted = Vector2.new(math.min(self.Size.X, available.X), math.min(self.Size.Y, available.Y))
    end
    local width = math.clamp(wanted.X, if landscape then 490 elseif compact then 286 else self.Min.X, self.Max.X)
    local height = math.clamp(wanted.Y, if landscape then 244 elseif compact then 286 else self.Min.Y, self.Max.Y)
    local scaling = math.min(self.InterfaceScale or 1, available.X / width, available.Y / height)
    if not self.Maximized and not compact then
        self.Size = Vector2.new(width, height)
    end
    self.Scale.Scale = scaling
    self.Root.Size = UDim2.fromOffset(width, height)
    local half = Vector2.new(width * scaling, height * scaling) / 2
    local center = if self.Maximized or compact then viewport / 2 else self.Position or viewport / 2
    local x = math.clamp(center.X, margin.X + half.X, math.max(margin.X + half.X, viewport.X - margin.X - half.X))
    local y = math.clamp(center.Y, margin.Y + half.Y, math.max(margin.Y + half.Y, viewport.Y - margin.Y - half.Y))
    self.Center = Vector2.new(x, y)
    self.Root.Position = if not self.Position
            or self.Maximized
            or compact
        then UDim2.fromScale(0.5, 0.5)
        else UDim2.fromOffset(x, y)
    self.Compact = compact
    self.FramePosition, self.FrameSize = self.Root.Position, self.Root.Size
    self.OnLayout(compact, landscape)
end

function Geometry:Get()
    return { Size = self.Size, Position = self.Position, Maximized = self.Maximized == true }
end

function Geometry:Commit()
    if self.Storage then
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
        or (data.Maximized ~= nil and type(data.Maximized) ~= "boolean")
    then
        return false, "Invalid window geometry"
    end
    local size = data.Size or self.Size
    self.Size = Vector2.new(math.clamp(size.X, self.Min.X, self.Max.X), math.clamp(size.Y, self.Min.Y, self.Max.Y))
    self.Position = data.Position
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
    self.Position = position
    self:Layout()
    self.Position = self.Center
end

function Geometry:Resize(from, center, delta)
    if self.Maximized or self.Compact then
        return
    end
    local topLeft = center - from / 2
    local viewport = self.Surface.AbsoluteSize
    local available = viewport - topLeft - Vector2.new(MARGIN, MARGIN)
    local wanted = from + delta
    local size = Vector2.new(
        math.clamp(wanted.X, self.Min.X, math.max(self.Min.X, math.min(self.Max.X, available.X))),
        math.clamp(wanted.Y, self.Min.Y, math.max(self.Min.Y, math.min(self.Max.Y, available.Y)))
    )
    self.Size = size
    self.Position = topLeft + size / 2
    self:Layout()
    self.Position = self.Center
end

return Geometry
