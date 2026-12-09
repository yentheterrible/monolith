local Monolith = require(game:GetService("ReplicatedStorage"):WaitForChild("Monolith"))

return function(target)
    local window = Monolith.CreateWindow(target, { Title = "Monolith", Subtitle = "Asset library" })
    local section = window:CreateTab({ Title = "Asset preview", Icon = "lucide:box" }):Section({ Title = "Model" })
    local model = Instance.new("Model")
    local function part(size, position, color)
        local piece = Instance.new("Part")
        piece.Size = size
        piece.Position = position
        piece.Color = color
        piece.Material = Enum.Material.SmoothPlastic
        piece.Anchored = true
        piece.Parent = model
    end
    part(Vector3.new(6, 0.8, 5), Vector3.new(0, -0.4, 0), Color3.fromHex("697F96"))
    part(Vector3.new(3, 2.5, 3), Vector3.new(-0.75, 1.25, 0), Color3.fromHex("77AEDD"))
    part(Vector3.new(1.3, 1.3, 1.3), Vector3.new(1.65, 0.65, -0.8), Color3.fromHex("D5A978"))
    section:Viewport({
        Title = "Calibration model",
        Description = "Drag to orbit. Use the buttons to zoom.",
        Object = model,
    })
    model:Destroy()
    return function()
        window:Destroy()
    end
end
