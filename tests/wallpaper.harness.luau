local storage = game:GetService("ReplicatedStorage")

-- Small PNG and JPEG marker fixture. The offline host never needs an internet connection.
local png = "\137PNG\r\n\26\n\0\0\0\13IHDR\0\0\0\1\0\0\0\1\8\4\0\0\0\181\28\12\2"
    .. "\0\0\0\11IDAT\120\218\99\100\248\15\0\1\5\1\1\39\24\227\102\0\0\0\0IEND\174\66\96\130"
local jpeg = "\255\216\255\224\0\4JF\255\192\0\11\8\0\1\0\1\1\1\17\0\255\218\0\8\1\1\0\0\63\0\127\255\217"
local url = "https://images.example.org/wall?version=1"

local function check(library, gui)
    local files = {}
    local folder
    local downloads, writes = 0, 0
    local response = { StatusCode = 200, Body = png }
    local host = {
        request = function(request)
            assert(request.Method == "GET")
            downloads += 1
            return response
        end,
        isfolder = function(path)
            return folder == path
        end,
        makefolder = function(path)
            assert(not folder and path == "MonolithWallpapers")
            folder = path
        end,
        readfile = function(path)
            return assert(files[path], "Missing file")
        end,
        writefile = function(path, bytes)
            assert(folder and path:match("^MonolithWallpapers/%x+%.%a+$"))
            writes += 1
            files[path] = bytes
        end,
        getcustomasset = function(path)
            assert(files[path])
            return "rbxasset://" .. path
        end,
    }
    local window = library.CreateWindow(gui)
    local function set(link)
        return window:SetBackground({ URL = link, Host = host })
    end

    assert(not window:SetBackground({ URL = url, Host = {} }))
    assert(not window:SetBackground({ URL = url, Host = host, File = "ignored" }))
    assert(not set("file:///tmp/a.png") and not set("https://example.org/\nx"))
    assert(not window.Wallpaper and not folder and downloads == 0)
    assert(set(url))
    assert(window.wallpaperStyle.Size == Vector2.new(1, 1))
    local first = window.Wallpaper.Image
    assert(first:sub(-4) == ".png" and downloads == 1 and writes == 1)
    window:Destroy()

    -- Only the filesystem persists across launches. A cache hit works offline.
    window = library.CreateWindow(gui)
    local request = host.request
    host.request = nil
    assert(set(url) and window.Wallpaper.Image == first and writes == 1)
    host.request = request
    assert(set(url .. "2") and window.Wallpaper.Image ~= first and downloads == 2)
    files[first:sub(#"rbxasset://" + 1)] = "truncated"
    assert(set(url) and window.Wallpaper.Image == first and downloads == 3 and writes == 3)

    response.Body = jpeg
    assert(set(url .. "3") and window.Wallpaper.Image:sub(-4) == ".jpg")
    assert(window.wallpaperStyle.Size == Vector2.new(1, 1))
    local previous = window.Wallpaper.Image
    response.StatusCode = 404
    assert(not set(url .. "4"))
    response.StatusCode = 200
    for _, bytes in ipairs({
        "",
        "<html>error</html>",
        png:sub(1, -3),
        png:sub(1, 33) .. "\0\0\255\255" .. png:sub(38),
        jpeg:sub(1, -3),
        png:sub(1, 16) .. "\0\1\0\0" .. png:sub(21),
    }) do
        response.Body = bytes
        assert(not set(url .. "4"))
    end
    assert(writes == 4 and window.Wallpaper.Image == previous)
    response.Body = png
    host.writefile = function(path, bytes)
        files[path] = bytes:sub(1, 10)
    end
    assert(not set(url .. "4") and window.Wallpaper.Image == previous)
    host.request = function()
        error("Offline")
    end
    assert(not set(url .. "4") and window.Wallpaper.Image == previous)

    -- A resolver can yield while another call removes the wallpaper.
    host.getcustomasset = function()
        task.wait()
        return "rbxasset://late.png"
    end
    local applied
    task.spawn(function()
        applied = set(url)
    end)
    assert(window:SetBackground(false))
    task.wait(0.05)
    assert(applied == false and not window.Wallpaper)
    window:Destroy()
end

local function checkStyle(library, gui)
    local window = library.CreateWindow(gui, { Title = false, Subtitle = false, Branding = { Enabled = false } })
    window.Relayout(false, false)
    assert(not window.Brand.Title.Visible and window.Brand.Title.Text == "")
    assert(not window.Brand.Subtitle.Visible and window.Nav.Position.Y.Offset <= 50)
    assert(window:SetBranding({ Title = "Lakeside", Enabled = false }))
    assert(window.Brand.Title.Visible and window.Brand.Title.Text == "Lakeside")
    assert(window:SetBranding({ Enabled = false }) and not window.Brand.Title.Visible)
    local reads, released = 0, 0
    local host = {
        OpenImage = function()
            return {
                Size = Vector2.new(20, 10),
                ReadPixelsBuffer = function(_, point, size)
                    assert(point.X < 20 and point.Y < 10 and size == Vector2.new(1, 1))
                    reads += 1
                    return buffer.fromstring("\20\190\120\255")
                end,
                Destroy = function()
                    released += 1
                end,
            }
        end,
    }
    local uri = "rbxassetid://12345"
    -- Brightness is independent of accent extraction, including grayscale images.
    local base = window:GetTheme()
    local tone = 0
    local probeReads, releases = 0, 0
    local probe = {
        OpenImage = function()
            return {
                Size = Vector2.new(5, 5),
                ReadPixelsBuffer = function()
                    probeReads += 1
                    return buffer.fromstring(string.char(tone, tone, tone, 255))
                end,
                Destroy = function()
                    releases += 1
                end,
            }
        end,
    }
    assert(window:SetBackground({ Image = uri, Host = probe }))
    local dark = window.Wallpaper.ImageColor3.R
    tone = 255
    assert(window:SetBackground({ Image = uri, Host = probe, AutoColors = false }))
    assert(window.Wallpaper.ImageColor3.R < dark - 0.19)
    assert(window:GetTheme().Accent == base.Accent and window.wallpaperStyle.Sample == nil)
    assert(window:SetBackgroundPosition(Vector2.zero, 2))
    assert(probeReads == 50 and releases == 2)
    local category = window:CreateCategory({ Title = "Settings" })
    local arrow = category.Button:FindFirstChild("lucide:chevron-down", true)
    local tab = category:CreateTab({ Title = "Display", Icon = "lucide:house" })
    local glyph = tab.Button.NavigationIcon:FindFirstChild("lucide:house", true)
    assert(window:SetBackground({
        Image = uri,
        Host = host,
        AutoColors = true,
        Transparency = 0.1,
        Position = Vector2.new(0, 0),
        Zoom = 2,
        ImageSize = Vector2.new(1600, 900),
    }))
    local layer = window.Wallpaper
    local accent = window:GetTheme().Accent
    assert(reads == 25 and released == 1 and accent ~= base.Accent and accent.G > accent.B, "Wallpaper sampling")
    assert(window:GetTheme().Focus == accent and layer.ImageColor3.R < 0.6)
    assert(window:SetBackgroundPosition(Vector2.new(1, 1)))
    assert(window.wallpaperStyle.Position == Vector2.new(1, 1) and window.wallpaperStyle.Zoom == 2)
    assert(not window:SetBackgroundPosition(Vector2.new(-1, 1)))
    assert(not window:SetBackgroundPosition(Vector2.zero, 0))
    assert(not window:SetBackground({ Image = uri, ScaleType = "Fit", Zoom = 2 }))
    assert(not window:SetBackground({ Image = uri, AutoColors = 1 }))
    assert(window:SetBackgroundPosition(Vector2.new(0.5, 0.5), 1))
    assert(layer.ImageRectSize == Vector2.zero and layer.ScaleType == Enum.ScaleType.Crop)
    for _, preset in ipairs(window:GetThemePresets()) do
        assert(window:UseTheme(preset))
        local colors = window:GetTheme()
        assert(tab.Button.NavigationIcon.BackgroundTransparency == 1)
        assert(glyph.ImageColor3 == colors.Accent, "Selected icon: " .. preset)
        if preset == "HighContrastDark" then
            assert(layer.ImageTransparency == 1 and colors.Accent == Color3.fromHex("A9DAFF"))
            continue
        end
        assert(layer.ImageTransparency < 1 and colors.Icon ~= colors.Accent)
        assert(colors.Selected and colors.Icon.G > colors.Icon.B)
        if preset ~= "Light" then
            assert(layer.ImageColor3.R <= 0.37)
        end
        assert(colors.MutedIcon ~= colors.Icon and colors.MutedIcon.G > colors.MutedIcon.B)
        assert(arrow.ImageColor3 == colors.MutedIcon)
        assert(colors.Sidebar.G > colors.Sidebar.B and colors.Sidebar.B > colors.Sidebar.R)
        assert(window.Rail.MaterialLight.Color.Keypoints[2].Value == colors.Sidebar, "Wallpaper sidebar: " .. preset)
        if preset == "OLED" then
            assert(colors.Sidebar.G < 0.1)
        elseif preset == "Light" then
            assert(colors.Sidebar.G > 0.8)
        end
    end
    assert(window:UseTheme("Light") and window:GetTheme().Accent.G < accent.G)
    assert(layer.ImageTransparency >= 0.71 and reads == 25)
    local custom = Color3.fromHex("884433")
    assert(window:SetTheme({ Accent = custom, Icon = custom, MutedIcon = custom, Sidebar = custom }))
    assert(glyph.ImageColor3 ~= custom and window:GetTheme().Sidebar ~= custom)
    assert(window:SetBackground(false))
    assert(window:GetTheme().Accent == custom and window:GetTheme().Text == Color3.fromHex("1C2635"))
    assert(glyph.ImageColor3 == custom and window:GetTheme().MutedIcon == custom)
    assert(window.Rail.MaterialLight.Color.Keypoints[2].Value == custom)
    assert(window:SetBackground({ Image = uri, Host = host, Target = "Sidebar", AutoColors = true }))
    assert(glyph.ImageColor3 ~= custom and window:GetTheme().Sidebar ~= custom)
    assert(window:SetBackground({ Image = uri, Host = host, Target = "Sidebar", AutoColors = false }))
    assert(glyph.ImageColor3 == custom and arrow.ImageColor3 == custom and window:GetTheme().Sidebar == custom)
    assert(reads == 75 and released == 3)
    host.OpenImage = function()
        error("No pixel access")
    end
    assert(window:SetBackground({ Image = uri, AutoColors = true, Host = host, Transparency = 0.1 }))
    assert(window:GetTheme().Accent == custom and window.Wallpaper.ImageTransparency >= 0.71)
    assert(window:GetTheme().Sidebar == custom and glyph.ImageColor3 == custom)
    host.OpenImage = function()
        return {
            Size = Vector2.new(1, 1),
            ReadPixelsBuffer = function()
                error("Unavailable")
            end,
            Destroy = function()
                released += 1
            end,
        }
    end
    assert(window:SetBackground({ Image = uri, AutoColors = true, Host = host }))
    assert(released == 4 and window:GetTheme().Accent == custom)
    assert(window:SetBackground({ Image = uri, ScaleType = "Fit", Transparency = 0 }))
    assert(not window:SetBackgroundPosition(Vector2.zero) and window.Wallpaper.ImageTransparency >= 0.85)
    assert(window:UseTheme("Graphite") and window.Wallpaper.ImageTransparency == 0)
    assert(window:UseTheme("HighContrastDark") and window.Wallpaper.ImageTransparency == 1)
    assert(window:SetTheme({}, true) and window.Wallpaper.ImageTransparency == 0)
    assert(window:UseTheme("OLED") and window.Wallpaper.ImageColor3.R < 0.17)
    assert(window.Root.BackgroundTransparency == 0)
    for _, stop in ipairs(window.Rail.MaterialLight.Color.Keypoints) do
        local c = stop.Value
        assert(c.R == c.G and c.G == c.B and c.R < 0.09, "Neutral OLED rail")
    end
    for _, stop in ipairs(window.Root.MaterialLight.Color.Keypoints) do
        assert(stop.Value == Color3.new())
    end
    assert(not window:SetBackground({ Image = uri, Blur = 1 }))
    assert(not window:SetBackground({ Image = uri, Host = true, Blur = true }))
    host.BlurImage = function(source)
        assert(source == uri)
        return "rbxasset://blurred.jpg"
    end
    assert(
        window:SetBackground({ Image = uri, Host = host, Blur = true })
            and window.Wallpaper.Image == "rbxasset://blurred.jpg"
    )
    host.BlurImage = function()
        error("unsupported")
    end
    assert(window:SetBackground({ Image = uri, Host = host, Blur = true }) and window.Wallpaper.Image == uri)
    window:Destroy()
    assert(not window:SetBackgroundPosition(Vector2.zero))
    local alternate = library.CreateWindow(gui, { Title = "Pine", Subtitle = false })
    assert(alternate.Brand.Title.Text == "Pine")
    assert(alternate:SetBranding({ Title = false }) and alternate.Brand.Title.Text == "")
    assert(alternate:SetBranding({}) and alternate.Brand.Title.Text == "Pine")
    alternate:Destroy()
end

local function checkCrop()
    -- The emulator has no layout pass. Supply the measured label bounds explicitly.
    local Wallpaper = require(storage.Monolith.Runtime.Wallpaper)
    local layer = { AbsoluteSize = Vector2.new(800, 450) }
    local style = { Scale = Enum.ScaleType.Crop, Size = Vector2.new(1600, 900), Position = Vector2.zero, Zoom = 2 }
    Wallpaper.crop(layer, style)
    assert(layer.ImageRectOffset == Vector2.zero and layer.ImageRectSize == Vector2.new(800, 450))
    style.Position = Vector2.new(1, 1)
    Wallpaper.crop(layer, style)
    assert(layer.ImageRectSize + layer.ImageRectOffset == style.Size)
    layer.AbsoluteSize = Vector2.new(400, 450)
    Wallpaper.crop(layer, style)
    assert(layer.ImageRectSize == Vector2.new(400, 450) and layer.ImageRectSize + layer.ImageRectOffset == style.Size)
    layer.IsLoaded, layer.ContentImageSize = true, Vector2.new(800, 450)
    Wallpaper.crop(layer, style)
    assert(
        layer.ImageRectSize == Vector2.new(200, 225)
            and layer.ImageRectSize + layer.ImageRectOffset == layer.ContentImageSize
    )
    style.ExplicitSize, style.CheckedTexture, style.Size = true, nil, Vector2.new(1600, 900)
    Wallpaper.crop(layer, style)
    assert(layer.ImageRectSize == Vector2.new(400, 450))
    style.Alpha, style.Dim, style.Zoom = 0, 0, 1
    layer.AbsoluteSize = Vector2.new(800, 450)
    Wallpaper.contrast(layer, style, {}, "Graphite")
    local normal = layer.ImageColor3.R
    style.Zoom = 2
    Wallpaper.contrast(layer, style, {}, "Graphite")
    assert(layer.ImageColor3.R < normal)
    style.Grid, style.Exposure = table.create(25, 0), 0.7
    for i = 1, 25 do
        if (i - 1) % 5 >= 3 then
            style.Grid[i] = 1
        end
    end
    style.Position, style.Zoom = Vector2.zero, 3
    Wallpaper.contrast(layer, style, {}, "Graphite")
    local left = layer.ImageColor3.R
    style.Position = Vector2.new(1, 0)
    Wallpaper.contrast(layer, style, {}, "Graphite")
    assert(layer.ImageColor3.R < left - 0.05)
    style.Sidebar, style.Exposure = true, 0.75
    Wallpaper.contrast(layer, style, { Text = Color3.new() }, "Light")
    assert(layer.ImageTransparency < 0.86 and layer.ImageTransparency >= 0.82)
    style.Exposure = 1
    Wallpaper.contrast(layer, style, { Text = Color3.new() }, "Light")
    assert(layer.ImageTransparency >= 0.82)
    style.Alpha = 0.95
    Wallpaper.contrast(layer, style, { Text = Color3.new() }, "Light")
    assert(layer.ImageTransparency >= 0.95)
end

return function()
    checkCrop()
    local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    for _, module in ipairs({ storage.Monolith, storage.MonolithBundle }) do
        check(require(module), gui)
        checkStyle(require(module), gui)
    end
    print("WallpaperPassed")
end
