local storage = game:GetService("ReplicatedStorage")
local http = game:GetService("HttpService")
local players = game:GetService("Players")
local noop = function() end

return function(context)
    local wind = context.Library == "WindUI"
    local module = storage:FindFirstChild(if wind then "WindUI" else "MonolithBundle")
    local target = players.LocalPlayer:WaitForChild("PlayerGui")
    local initial = #target:GetDescendants()

    local start = os.clock()
    local library = require(module)
    local cold = os.clock() - start
    start = os.clock()
    assert(require(module) == library)
    local warm = os.clock() - start
    if wind then
        library:SetParent(target)
    end

    start = os.clock()
    local window = if wind
        then library:CreateWindow({
            Title = "Benchmark",
            Size = UDim2.fromOffset(826, 510),
            Transparent = false,
            HideSearchBar = true,
            HideSideBar = false,
        })
        else library.CreateWindow(target, { Title = "Benchmark", ReducedMotion = true })
    assert(window, "Window creation failed")
    local windowTime = os.clock() - start
    local windowNodes = #target:GetDescendants() - initial
    local beforeControls
    local section = if wind
        then window:Tab({ Title = "Controls" })
        else window:CreateTab({ Title = "Controls" }):Section({ Title = "Settings" })
    beforeControls = #target:GetDescendants()

    start = os.clock()
    for index = 1, context.Controls do
        local title = "Control " .. index
        local kind = index % 3
        if kind == 1 then
            section:Button({ Title = title, Callback = noop })
        elseif kind == 2 then
            section:Toggle({ Title = title, Callback = noop })
        else
            section:Slider({
                Title = title,
                Min = 0,
                Max = 100,
                Step = 1,
                Default = 20,
                Value = { Min = 0, Max = 100, Default = 20 },
                Callback = noop,
            })
        end
    end
    local controlsTime = os.clock() - start
    local controlNodes = #target:GetDescendants() - beforeControls
    local dropdownTime, dropdownNodes, dropdownOpenNodes
    if context.Controls == 0 then
        local values = {}
        for index = 1, 1000 do
            values[index] = "Option " .. index
        end
        local dropdown = section:Dropdown({ Title = "Options", Options = values, Values = values, Callback = noop })
        local beforePopup = #target:GetDescendants()
        start = os.clock()
        if wind then
            dropdown:Open()
            assert(dropdown.UIElements.MenuCanvas.Visible, "WindUI dropdown failed to open")
        else
            assert(dropdown.Open())
        end
        dropdownTime = os.clock() - start
        local open = #target:GetDescendants()
        dropdownOpenNodes = open - beforePopup
        dropdownNodes = open - beforeControls
    end

    window:Destroy()
    task.wait(1)
    local remaining = #target:GetDescendants() - initial
    print(http:JSONEncode({
        coldMs = cold * 1000,
        warmMs = warm * 1000,
        windowMs = windowTime * 1000,
        controlsMs = controlsTime * 1000,
        dropdownMs = if dropdownTime then dropdownTime * 1000 else nil,
        windowNodes = windowNodes,
        controlNodes = controlNodes,
        dropdownNodes = dropdownNodes,
        dropdownOpenNodes = dropdownOpenNodes,
        remainingNodes = remaining,
    }))
end
