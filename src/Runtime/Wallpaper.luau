-- Host services are optional. Normal windows and pre-resolved images never use them.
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
            return hasData and length == 0 and pos + 11 == #data and data:sub(-4) == "\174\66\96\130"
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
    local sized = false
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
            sized = validSize(width, height)
        elseif marker == 0xDA then
            return sized and length >= 6 and pos + length + 4 <= #data
        end
        pos += 2 + length
    end
    return false
end

local function imageExtension(data)
    if type(data) ~= "string" or #data > maxBytes then
        return nil
    end
    if validPng(data) then
        return ".png"
    elseif data:sub(1, 2) == "\255\216" and data:sub(-2) == "\255\217" and validJpeg(data) then
        return ".jpg"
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
            if ok and imageExtension(bytes) == extension then
                return path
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
    local extension = imageExtension(bytes)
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
    return path
end

local function resolve(options)
    if options.Image ~= nil then
        if options.URL ~= nil or options.File ~= nil then
            return nil, "Choose one wallpaper source"
        end
        return options.Image
    end
    local host = options.Host
    if host == nil and (options.URL ~= nil or options.Resolve == nil) then
        host = getfenv()
    end
    local resolver = options.Resolve or host.getcustomasset
    if type(resolver) ~= "function" then
        return nil, "Wallpaper file resolver unavailable"
    end
    local path = options.File
    if options.URL ~= nil then
        if path ~= nil then
            return nil, "Choose one wallpaper source"
        end
        local file, reason = cachedFile(host, options.URL)
        if not file then
            return nil, reason
        end
        path = file
    end
    if type(path) ~= "string" or not path:match("%S") then
        return nil, "Expected a wallpaper file"
    end
    local uri = resolver(path)
    return uri
end

return resolve
