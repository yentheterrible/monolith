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

return function()
    local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    for _, module in ipairs({ storage.Monolith, storage.MonolithBundle }) do
        check(require(module), gui)
    end
    print("WallpaperPassed")
end
