local UI = require(script.Parent.UI)

-- Lucide's 24-unit outlines, sampled into line segments for offline drawing.
-- Sources: icons/{copy,clipboard,check,chevron-down}.svg in lucide-icons/lucide.
local lucide = {
    copy = {
        { 8, 10, 10, 8, 20, 8, 22, 10, 22, 20, 20, 22, 10, 22, 8, 20, 8, 10 },
        { 4, 16, 2, 14, 2, 4, 4, 2, 14, 2, 16, 4 },
    },
    clipboard = {
        { 8, 3, 9, 2, 15, 2, 16, 3, 16, 5, 15, 6, 9, 6, 8, 5, 8, 3 },
        { 16, 4, 18, 4, 20, 6, 20, 20, 18, 22, 6, 22, 4, 20, 4, 6, 6, 4, 8, 4 },
    },
    check = { { 20, 6, 9, 17, 4, 12 } },
    ["chevron-down"] = { { 6, 9, 12, 15, 18, 9 } },
    radio = {
        { 7, 5, 4, 8, 3, 12, 4, 16, 7, 19 },
        { 17, 5, 20, 8, 21, 12, 20, 16, 17, 19 },
        { 10, 8, 8, 10, 8, 14, 10, 16 },
        { 14, 8, 16, 10, 16, 14, 14, 16 },
        { 12, 11, 13, 12, 12, 13, 11, 12, 12, 11 },
    },
    search = { { 16, 16, 21, 21 }, { 18, 11, 17, 8, 14, 5, 10, 5, 6, 8, 5, 11, 6, 15, 9, 18, 13, 18, 16, 16, 18, 11 } },
    house = { { 3, 11, 12, 3, 21, 11 }, { 5, 10, 5, 21, 19, 21, 19, 10 }, { 10, 21, 10, 15, 14, 15, 14, 21 } },
    list = { { 9, 6, 21, 6 }, { 9, 12, 21, 12 }, { 9, 18, 21, 18 }, { 3, 6, 4, 6 }, { 3, 12, 4, 12 }, { 3, 18, 4, 18 } },
    compass = {
        { 21, 12, 19, 7, 15, 3, 9, 3, 5, 7, 3, 12, 5, 17, 9, 21, 15, 21, 19, 17, 21, 12 },
        { 16, 8, 14, 14, 8, 16, 10, 10, 16, 8 },
    },
    bell = { { 5, 17, 7, 13, 7, 9, 9, 5, 12, 4, 15, 5, 17, 9, 17, 13, 19, 17, 5, 17 }, { 10, 20, 12, 21, 14, 20 } },
}

-- Native linework for the window chrome and fallback navigation marks.
local paths = {
    Placeholder = { { 8, 2, 14, 8 }, { 14, 8, 8, 14 }, { 8, 14, 2, 8 }, { 2, 8, 8, 2 } },
    ["lucide:sliders-horizontal"] = {
        { 1, 4, 6, 4 },
        { 10, 4, 15, 4 },
        { 6, 2, 10, 2 },
        { 10, 2, 10, 6 },
        { 10, 6, 6, 6 },
        { 6, 6, 6, 2 },
        { 1, 12, 10, 12 },
        { 14, 12, 15, 12 },
        { 10, 10, 14, 10 },
        { 14, 10, 14, 14 },
        { 14, 14, 10, 14 },
        { 10, 14, 10, 10 },
    },
    ["lucide:settings"] = {
        { 6, 1, 10, 1 },
        { 10, 1, 11, 4 },
        { 11, 4, 14, 5 },
        { 14, 5, 15, 9 },
        { 15, 9, 12, 11 },
        { 12, 11, 10, 15 },
        { 10, 15, 6, 15 },
        { 6, 15, 5, 12 },
        { 5, 12, 2, 11 },
        { 2, 11, 1, 7 },
        { 1, 7, 4, 5 },
        { 4, 5, 6, 1 },
    },
    ["lucide:palette"] = {
        { 8, 1, 12, 2 },
        { 12, 2, 15, 5 },
        { 15, 5, 15, 9 },
        { 15, 9, 12, 11 },
        { 12, 11, 9, 10 },
        { 9, 10, 8, 12 },
        { 8, 12, 9, 14 },
        { 9, 14, 6, 15 },
        { 6, 15, 3, 13 },
        { 3, 13, 1, 9 },
        { 1, 9, 2, 5 },
        { 2, 5, 5, 2 },
        { 5, 2, 8, 1 },
        { 5, 5, 6, 5 },
        { 9, 4, 10, 4 },
        { 12, 6, 13, 6 },
        { 4, 9, 5, 9 },
    },
    ["lucide:activity"] = { { 0, 8, 3, 8 }, { 3, 8, 6, 2 }, { 6, 2, 10, 14 }, { 10, 14, 13, 8 }, { 13, 8, 16, 8 } },
    Warning = { { 8, 1, 15, 14 }, { 15, 14, 1, 14 }, { 1, 14, 8, 1 }, { 8, 6, 8, 9 }, { 8, 11.5, 8, 11.6 } },
    Error = { { 8, 4, 8, 8.5 }, { 8, 11.2, 8, 11.4 } },
    Close = { { 4, 4, 12, 12 }, { 12, 4, 4, 12 } },
    Minimize = { { 3, 8, 13, 8 } },
    Resize = { { 5, 12, 12, 5 }, { 9, 12, 12, 9 } },
    Menu = { { 2, 4, 14, 4 }, { 2, 8, 14, 8 }, { 2, 12, 10, 12 } },
    Maximize = { { 3, 3, 13, 3 }, { 13, 3, 13, 13 }, { 13, 13, 3, 13 }, { 3, 13, 3, 3 } },
    Restore = {
        { 3, 6, 10, 6 },
        { 10, 6, 10, 13 },
        { 10, 13, 3, 13 },
        { 3, 13, 3, 6 },
        { 6, 3, 13, 3 },
        { 13, 3, 13, 10 },
    },
    Back = { { 10, 3, 5, 8 }, { 5, 8, 10, 13 } },
    Forward = { { 6, 3, 11, 8 }, { 11, 8, 6, 13 } },
    ["lucide:sun"] = {
        { 8, 1, 8, 2.5 },
        { 8, 13.5, 8, 15 },
        { 1, 8, 2.5, 8 },
        { 13.5, 8, 15, 8 },
        { 3, 3, 4, 4 },
        { 12, 12, 13, 13 },
        { 3, 13, 4, 12 },
        { 12, 4, 13, 3 },
    },
    ["lucide:keyboard"] = {
        { 1, 4, 15, 4 },
        { 15, 4, 15, 12 },
        { 15, 12, 1, 12 },
        { 1, 12, 1, 4 },
        { 4, 7, 5, 7 },
        { 7, 7, 9, 7 },
        { 11, 7, 12, 7 },
        { 5, 9.5, 11, 9.5 },
    },
    ["lucide:layout-grid"] = {
        { 2, 2, 14, 2 },
        { 14, 2, 14, 14 },
        { 14, 14, 2, 14 },
        { 2, 14, 2, 2 },
        { 8, 2, 8, 14 },
        { 2, 8, 14, 8 },
    },
    ["lucide:folder-open"] = {
        { 1, 13, 1, 3 },
        { 1, 3, 6, 3 },
        { 6, 3, 8, 5 },
        { 8, 5, 13, 5 },
        { 13, 5, 13, 7 },
        { 1, 13, 13, 13 },
        { 13, 13, 16, 7 },
        { 16, 7, 4, 7 },
        { 4, 7, 1, 13 },
    },
    ["lucide:layers"] = {
        { 1, 6, 8, 2 },
        { 8, 2, 15, 6 },
        { 15, 6, 8, 10 },
        { 8, 10, 1, 6 },
        { 1, 10, 8, 14 },
        { 8, 14, 15, 10 },
    },
}

local refined = {
    ["lucide:activity"] = true,
    ["lucide:folder-open"] = true,
    ["lucide:house"] = true,
    ["lucide:keyboard"] = true,
    ["lucide:list"] = true,
    ["lucide:palette"] = true,
    ["lucide:settings"] = true,
    ["lucide:sliders-horizontal"] = true,
    ["lucide:sun"] = true,
}
local rings = { Error = 13, ["lucide:settings"] = 4.5, ["lucide:sun"] = 6 }

for name, outlines in pairs(lucide) do
    local segments = {}
    for _, outline in ipairs(outlines) do
        for index = 1, #outline - 3, 2 do
            table.insert(segments, {
                outline[index] * 2 / 3,
                outline[index + 1] * 2 / 3,
                outline[index + 2] * 2 / 3,
                outline[index + 3] * 2 / 3,
            })
        end
    end
    paths["lucide:" .. name] = segments
end

-- Defer legacy geometry until a glyph actually needs a non-image fallback.
local glyphs = {}
local function geometry(name)
    local path = paths[name]
    if not path then
        return nil
    end
    local segments = {}
    local overlap = if refined[name] then 0.7 else 1
    for _, line in ipairs(path) do
        local x1, y1, x2, y2 = table.unpack(line)
        local dx, dy = x2 - x1, y2 - y1
        table.insert(segments, {
            X = (x1 + x2) / 2,
            Y = (y1 + y2) / 2,
            Length = math.sqrt(dx * dx + dy * dy) + overlap,
            Rotation = math.deg(math.atan2(dy, dx)),
            Horizontal = dy == 0,
            Vertical = dx == 0,
        })
    end
    glyphs[name] = segments
    return segments
end

return function(parent, name, color, size, pixelAligned)
    local path = glyphs[name] or geometry(name)
    if not path then
        return nil
    end
    local side = size or 16
    local factor = side / 16
    local symbol = UI.Frame(parent, 0, 0, side, side)
    symbol.Name = "Symbol"
    local align = pixelAligned and side == 16 and refined[name]
    -- Center the 16 px glyph within the 25 px tile using whole-pixel offsets.
    symbol.AnchorPoint = if align then Vector2.zero else Vector2.new(0.5, 0.5)
    symbol.Position = if align then UDim2.fromOffset(4, 4) else UDim2.fromScale(0.5, 0.5)
    local weight = math.max(1, factor * (if refined[name] then 1.3 else 1.7))
    local ring = rings[name]
    if ring then
        local diameter = ring * factor
        local center = (side - diameter) / 2
        local outline = UI.Frame(symbol, center, center, diameter, diameter, nil, diameter / 2)
        UI.New("UIStroke", outline, {
            Name = "SymbolOutline",
            Color = color,
            Thickness = weight,
        })
    end
    for _, segment in ipairs(path) do
        if align and (segment.Horizontal or segment.Vertical) then
            local center = if segment.Horizontal then segment.X else segment.Y
            local first = math.round(center - segment.Length / 2)
            local length = math.max(1, math.round(center + segment.Length / 2) - first)
            if segment.Horizontal then
                UI.Frame(symbol, first, math.floor(segment.Y), length, 1, color)
            else
                UI.Frame(symbol, math.floor(segment.X), first, 1, length, color)
            end
        else
            local stroke =
                UI.Frame(symbol, segment.X * factor, segment.Y * factor, segment.Length * factor, weight, color)
            stroke.AnchorPoint = Vector2.new(0.5, 0.5)
            stroke.Rotation = segment.Rotation
        end
    end
    return symbol
end
