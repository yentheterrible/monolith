-- Host services are optional. Normal windows and pre-resolved images never use them.
local Material = require(script.Parent.Material)

local Wallpaper = {}
local defaultSidebar = Material.defaultColors().Sidebar
local folder = "MonolithWallpapers"
local maxBytes = 8 * 1024 * 1024

local function cacheKey(url)
    -- Keep paths, query parameters and host-provided filenames out of the filesystem.
    local a, b = 5381, 0
    for i = 1, #url do
        local byte = string.byte(url, i)
        a = (a * 33 + byte) % 4294967296
        b = (b * 65599 + byte) % 4294967296
    end
    return string.format("%s/%08x%08x", folder, a, b)
end

local function validSize(width, height)
    return width > 0 and height > 0 and width <= 8192 and height <= 8192 and width * height <= 16777216
end

local function validPng(data)
    if #data < 58 or data:sub(1, 16) ~= "\137PNG\r\n\26\n\0\0\0\13IHDR" then
        return false
    end
    local width, height = string.unpack(">I4I4", data, 17)
    if not validSize(width, height) then
        return false
    end
    -- Check chunk boundaries without decoding pixel data on every cache hit.
    local pos, hasData = 34, false
    while pos + 11 <= #data do
        local length = string.unpack(">I4", data, pos)
        local kind = data:sub(pos + 4, pos + 7)
        if kind == "IEND" then
            if hasData and length == 0 and pos + 11 == #data and data:sub(-4) == "\174\66\96\130" then
                return Vector2.new(width, height)
            end
            return nil
        elseif kind == "IDAT" and length > 0 then
            hasData = true
        end
        pos += 12 + length
    end
    return false
end

local function validJpeg(data)
    -- Walk length-prefixed segments up to the first scan. Skip EXIF and thumbnail data.
    local pos = 3
    local size
    while pos + 3 <= #data and data:byte(pos) == 255 do
        local marker = data:byte(pos + 1)
        local length = string.unpack(">I2", data, pos + 2)
        if length < 2 or pos + length + 1 > #data then
            return false
        end
        if marker == 0xC0 or marker == 0xC1 or marker == 0xC2 then
            if length < 8 then
                return false
            end
            local height, width = string.unpack(">I2I2", data, pos + 5)
            size = validSize(width, height) and Vector2.new(width, height)
        elseif marker == 0xDA then
            return length >= 6 and pos + length + 4 <= #data and size
        end
        pos += 2 + length
    end
    return false
end

local function imageInfo(data)
    if type(data) ~= "string" or #data > maxBytes then
        return nil
    end
    local png = validPng(data)
    if png then
        return ".png", png
    elseif data:sub(1, 2) == "\255\216" and data:sub(-2) == "\255\217" then
        local jpeg = validJpeg(data)
        if jpeg then
            return ".jpg", jpeg
        end
    end
    return nil
end

local function download(host, url)
    local request = host.request or host.http_request
    if type(request) == "function" then
        local response = request({ Url = url, Method = "GET" })
        if type(response) == "table" and response.StatusCode == 200 and response.Success ~= false then
            return response.Body
        end
    elseif host.game then
        return host.game:HttpGet(url)
    end
    return nil
end

local function cachedFile(host, url)
    if type(url) ~= "string" or #url > 4096 or not url:match("^https://[%w%.%-]+/") or url:find("[%s%c\\]") then
        return nil, "Expected a direct HTTPS wallpaper URL"
    end
    if type(host.readfile) ~= "function" or type(host.isfolder) ~= "function" then
        return nil, "Wallpaper cache unavailable"
    end
    local key = cacheKey(url)
    if host.isfolder(folder) then
        for _, extension in ipairs({ ".png", ".jpg" }) do
            local path = key .. extension
            local ok, bytes = pcall(host.readfile, path)
            local format, size = imageInfo(ok and bytes)
            if format == extension then
                return path, nil, size
            end
        end
    elseif type(host.makefolder) ~= "function" then
        return nil, "Wallpaper folder unavailable"
    end
    if type(host.writefile) ~= "function" then
        return nil, "Wallpaper cache is read-only"
    end
    local ok, bytes = pcall(download, host, url)
    if not ok or not bytes then
        return nil, "Wallpaper download failed"
    end
    local extension, size = imageInfo(bytes)
    if not extension then
        return nil, "Expected a valid PNG or JPEG within wallpaper size limits"
    end
    if not host.isfolder(folder) then
        host.makefolder(folder)
    end
    local path = key .. extension
    if host.writefile(path, bytes) == false or host.readfile(path) ~= bytes then
        return nil, "Could not save wallpaper"
    end
    return path, nil, size
end

function Wallpaper.resolve(options)
    if options.Image ~= nil then
        if options.URL ~= nil or options.File ~= nil then
            return nil, "Choose one wallpaper source"
        end
        return options.Image
    end
    local host = options.Host
    if host == nil then
        host = getfenv()
    end
    local resolver = options.Resolve or host.getcustomasset
    if type(resolver) ~= "function" then
        return nil, "Wallpaper file resolver unavailable"
    end
    local size
    local path = options.File
    if options.URL ~= nil then
        if path ~= nil then
            return nil, "Choose one wallpaper source"
        end
        local file, reason, dimensions = cachedFile(host, options.URL)
        if not file then
            return nil, reason
        end
        path, size = file, dimensions
    end
    if type(path) ~= "string" or not path:match("%S") then
        return nil, "Expected a wallpaper file"
    end
    local uri = resolver(path)
    if not size and not options.ImageSize and host and type(host.readfile) == "function" then
        local ok, data = pcall(host.readfile, path)
        local _, dimensions = imageInfo(ok and data)
        size = dimensions
    end
    return uri, nil, size
end

local center = Vector2.new(0.5, 0.5)

function Wallpaper.validSize(size)
    return typeof(size) == "Vector2" and size.X % 1 == 0 and size.Y % 1 == 0 and validSize(size.X, size.Y)
end

function Wallpaper.validPosition(position, zoom)
    return typeof(position) == "Vector2"
        and position.X >= 0
        and position.X <= 1
        and position.Y >= 0
        and position.Y <= 1
        and type(zoom) == "number"
        and zoom >= 1
        and zoom <= 8
end

function Wallpaper.crop(layer, style)
    -- Crop the source rectangle so the rounded label never extends outside its surface.
    if style.Scale ~= Enum.ScaleType.Crop or (style.Position == center and style.Zoom == 1) then
        layer.ImageRectOffset = Vector2.zero
        layer.ImageRectSize = Vector2.zero
        layer.ScaleType = style.Scale
        return
    end
    local size = style.Size
    if not size then
        local ok, loaded = pcall(function()
            return layer.ContentImageSize
        end)
        if ok and loaded and loaded.X > 0 and loaded.Y > 0 then
            size = loaded
        end
    end
    local box = layer.AbsoluteSize
    if not size or box.X <= 0 or box.Y <= 0 then
        layer.ImageRectOffset = Vector2.zero
        layer.ImageRectSize = Vector2.zero
        layer.ScaleType = Enum.ScaleType.Crop
        return
    end
    local factor = math.min(size.X / box.X, size.Y / box.Y) / style.Zoom
    local width = math.max(1, math.round(box.X * factor))
    local height = math.max(1, math.round(box.Y * factor))
    layer.ImageRectSize = Vector2.new(width, height)
    layer.ImageRectOffset =
        Vector2.new(math.round((size.X - width) * style.Position.X), math.round((size.Y - height) * style.Position.Y))
    layer.ScaleType = Enum.ScaleType.Stretch
end

-- Read a small grid once, never during resize or theme changes. Weight visible, colorful pixels.
local function sample(bitmap)
    local size = bitmap.Size
    local total, weight = Vector3.zero, 0
    for y = 0, 4 do
        for x = 0, 4 do
            local point = Vector2.new(math.floor((x + 0.5) * size.X / 5), math.floor((y + 0.5) * size.Y / 5))
            local pixel = bitmap:ReadPixelsBuffer(point, Vector2.new(1, 1))
            local r, g, b, a =
                buffer.readu8(pixel, 0), buffer.readu8(pixel, 1), buffer.readu8(pixel, 2), buffer.readu8(pixel, 3)
            local peak = math.max(r, g, b)
            local chroma = peak - math.min(r, g, b)
            local w = (a / 255) * chroma * chroma / math.max(1, peak)
            total += Vector3.new(r, g, b) * w
            weight += w
        end
    end
    if weight > 0 then
        local rgb = total / (weight * 255)
        return Color3.new(rgb.X, rgb.Y, rgb.Z)
    end
    return nil
end

function Wallpaper.sample(image, host)
    local bitmap
    local ok, color = pcall(function()
        if host and host.OpenImage then
            bitmap = host.OpenImage(image)
        else
            bitmap = game:GetService("AssetService"):CreateEditableImageAsync(Content.fromUri(image))
        end
        return sample(bitmap)
    end)
    if bitmap then
        pcall(function()
            bitmap:Destroy()
        end)
    end
    return if ok then color else nil
end

function Wallpaper.palette(layer, style)
    local colors = table.clone(style.Base)
    local text = colors.Text or Color3.new(1, 1, 1)
    local dark = text.R * 0.2126 + text.G * 0.7152 + text.B * 0.0722 > 0.5
    -- Protect light text on dark themes and let the light surface show through behind dark text.
    local brightness = 1 - math.max(style.Dim, if dark then 0.42 else 0)
    layer.ImageColor3 = Color3.new(brightness, brightness, brightness)
    layer.ImageTransparency = math.max(style.Alpha, if dark then 0.28 else 0.72)
    if style.Sample then
        local hue, saturation = style.Sample:ToHSV()
        if saturation >= 0.08 then
            local accent = Color3.fromHSV(hue, math.clamp(saturation, 0.38, 0.72), if dark then 1 else 0.48)
            -- Keep blue accents legible against dark controls.
            if dark and accent.G < 0.65 then
                accent = accent:Lerp(Color3.new(1, 1, 1), (0.65 - accent.G) / (1 - accent.G))
            end
            -- Keep the preset's sidebar brightness, especially for OLED and Light.
            local _, _, value = (colors.Sidebar or defaultSidebar):ToHSV()
            local tint = if dark then math.clamp(saturation, 0.48, 0.7) else math.clamp(saturation * 0.4, 0.16, 0.26)
            colors.Sidebar = Color3.fromHSV(hue, tint, value)
            colors.Accent, colors.Focus, colors.Icon = accent, accent, accent
            colors.MutedIcon = accent:Lerp(colors.Muted or colors.Sidebar, 0.3)
        end
    end
    return colors
end

return Wallpaper
