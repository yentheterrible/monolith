--!strict
-- Shared, lazily decoded Lucide masks. A client without editable-image permission
-- or memory falls through to the catalog without starting any network probes.
local masks: { [string]: string } = require(script.Parent.Masks)
local cache = setmetatable({} :: { [string]: Content }, { __mode = "v" })
local unavailable = false

local function texture(name: string): Content?
    local mask = masks[name]
    if cache[name] then
        return cache[name]
    end
    local side = if mask:sub(1, 1) == "S" then 32 else 64
    local size = Vector2.new(side, side)
    local image = game:GetService("AssetService"):CreateEditableImage({ Size = size })
    if not image then
        return nil
    end
    local pixels = buffer.create(side * side * 4)
    local offset = 0
    for i = 2, #mask do
        local code = string.byte(mask, i)
        if code < 65 then
            offset += (code - 33) * 4
        else
            local count = if code > 80 then code - 91 else 1
            local alpha = if code > 80 then 255 else (code - 65) * 17
            for _ = 1, count do
                buffer.writeu32(pixels, offset, 0xFFFFFF + alpha * 0x1000000)
                offset += 4
            end
        end
    end
    assert(offset == buffer.len(pixels), "Malformed interface icon mask")
    image:WritePixelsBuffer(Vector2.zero, size, pixels)
    local content = Content.fromObject(image)
    cache[name] = content
    return content
end

local function raster(parent: Instance, name: string, color: Color3, side: number, align: boolean?): Frame?
    if not masks[name] or unavailable then
        return nil
    end
    local ok, content = pcall(texture, name)
    if not ok then
        unavailable = true
        return nil
    end
    if not content then
        return nil
    end
    local frame = Instance.new("Frame")
    frame.Name = "Symbol"
    frame.BackgroundTransparency = 1
    frame.Size = UDim2.fromOffset(side, side)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    if align and side == 16 then
        frame.AnchorPoint = Vector2.zero
        frame.Position = UDim2.fromOffset(4, 4)
    end
    local label = Instance.new("ImageLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.ImageColor3 = color
    label.ImageContent = content
    label.Parent = frame
    frame.Parent = parent
    return frame
end

return raster
