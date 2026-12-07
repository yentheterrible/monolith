local storage = game:GetService("ReplicatedStorage")

local function measure(library, windows, perWindow, iterations)
    local first = Instance.new("ScreenGui")
    local instances = 0
    for _ = 1, iterations do
        local live = {}
        for index = 1, windows do
            local window = library.CreateWindow(first, { Title = "Benchmark " .. index })
            table.insert(live, window)
            local section = window:CreateTab({ Title = "Controls" }):Section({ Title = "Settings" })
            for row = 1, perWindow do
                section:Toggle({ Title = "Setting " .. row, Id = tostring(row) })
            end
        end
        instances = #first:GetDescendants()
        task.wait()
        for _, window in ipairs(live) do
            window:Destroy()
        end
        assert(#first:GetDescendants() == 0, "Window instances retained after destruction")
        task.wait()
    end
    first:Destroy()
    return {
        windows = windows,
        controlsPerWindow = perWindow,
        iterations = iterations,
        peakInstances = instances,
        remainingInstances = 0,
    }
end

return function()
    local http = game:GetService("HttpService")
    for _, module in ipairs({ storage.Monolith, storage.MonolithBundle }) do
        local library = require(module)
        measure(library, 1, 8, 2)
        print(http:JSONEncode({
            implementation = module.Name,
            results = {
                measure(library, 1, 20, 10),
                measure(library, 1, 300, 5),
                measure(library, 4, 75, 5),
            },
        }))
    end
    print("PerformancePassed")
end
