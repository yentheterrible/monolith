local UI = require(script.Parent.UI)

local Viewport = {}

function Viewport.Create(scope, options)
    local height = options.Height or 180
    assert(type(height) == "number" and height >= 96 and height <= 360, "Viewport height must be 96–360 pixels")
    local panel = UI.Frame(nil, 0, 0, 0, height + 44)
    panel.Size = UDim2.new(1, 0, 0, height + 44)
    local canvas = UI.Round(
        UI.New("ViewportFrame", panel, {
            Name = "ModelViewport",
            Size = UDim2.new(1, 0, 0, height),
            Ambient = Color3.fromRGB(155, 155, 155),
            LightColor = Color3.fromRGB(245, 240, 230),
            BackgroundColor3 = UI.Color.Surface,
            BorderSizePixel = 0,
        }),
        8
    )
    local camera = UI.New("Camera", canvas, { FieldOfView = 42 })
    canvas.CurrentCamera = camera
    local center, radius = Vector3.zero, 1
    local yaw, pitch, zoom = math.rad(35), math.rad(22), 1
    local current
    local handle = { Disabled = false }

    local function update()
        local viewport = canvas.AbsoluteSize
        local aspect = if viewport.X > 0 and viewport.Y > 0 then math.min(viewport.X / viewport.Y, 1) else 1
        local distance = radius * zoom / math.max(0.12, math.sin(math.rad(camera.FieldOfView / 2)) * aspect)
        local direction = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
        camera.CFrame = CFrame.lookAt(center + direction * distance, center)
    end

    function handle:ResetView()
        if scope.closed then
            return false
        end
        yaw, pitch, zoom = math.rad(35), math.rad(22), 1
        update()
        return true
    end

    function handle:SetObject(object)
        if scope.closed then
            return false, "Component is destroyed"
        end
        local preview
        if object ~= nil then
            if typeof(object) ~= "Instance" or not (object:IsA("Model") or object:IsA("BasePart")) then
                return false, "Expected a Model or BasePart"
            end
            local ok, candidate = pcall(object.Clone, object)
            if not ok or not candidate then
                return false, "Could not clone the viewport object"
            end
            for _, child in ipairs(candidate:GetDescendants()) do
                if child:IsA("LuaSourceContainer") then
                    child:Destroy()
                end
            end
            local bounds, size
            if candidate:IsA("Model") then
                bounds, size = candidate:GetBoundingBox()
            else
                bounds, size = candidate.CFrame, candidate.Size
            end
            if size.Magnitude <= 0 then
                candidate:Destroy()
                return false, "Viewport objects must contain visible geometry"
            end
            center, radius = bounds.Position, math.max(0.05, size.Magnitude / 2)
            preview = candidate
            preview.Parent = canvas
        end
        if current then
            current:Destroy()
        end
        current = preview
        self:ResetView()
        return true
    end

    local function rotate(amount)
        yaw += amount
        update()
    end
    local function magnify(factor)
        zoom = math.clamp(zoom * factor, 0.6, 3)
        update()
    end
    local buttons = {
        {
            Title = "‹",
            Name = "OrbitLeft",
            Action = function()
                rotate(-math.pi / 8)
            end,
        },
        {
            Title = "›",
            Name = "OrbitRight",
            Action = function()
                rotate(math.pi / 8)
            end,
        },
        {
            Title = "−",
            Name = "ZoomOut",
            Action = function()
                magnify(1.25)
            end,
        },
        {
            Title = "+",
            Name = "ZoomIn",
            Action = function()
                magnify(0.8)
            end,
        },
        {
            Title = "Reset",
            Name = "ResetView",
            Action = function()
                handle:ResetView()
            end,
        },
    }
    for index, item in ipairs(buttons) do
        local button = UI.Button(scope, panel, item.Title, item.Action, 44, 36)
        button.Name = item.Name
        if item.Name ~= "ResetView" then
            button.TextSize = 24
        end
        button.Size = UDim2.new(0.2, -4, 0, 36)
        button.Position = UDim2.new((index - 1) * 0.2, 2, 0, height + 8)
    end
    UI.PointerGesture(scope, canvas, function()
        if handle.Disabled or not current then
            return nil
        end
        local startYaw, startPitch = yaw, pitch
        return function(delta)
            if not handle.Disabled then
                yaw = startYaw - delta.X * 0.012
                pitch = math.clamp(startPitch + delta.Y * 0.012, math.rad(-75), math.rad(75))
                update()
            end
        end
    end)
    scope:Connect(canvas:GetPropertyChangedSignal("AbsoluteSize"), update)
    scope:Give(function()
        current = nil
    end)
    local ok, reason = handle:SetObject(options.Object)
    if not ok then
        scope:Destroy()
        panel:Destroy()
        error(reason, 0)
    end
    return panel, handle
end

return Viewport
