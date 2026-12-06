local storage = game:GetService("ReplicatedStorage")

local function checkProfileAutomation(Monolith, target)
    local adapter = Monolith.MemoryStorage()
    adapter.Write("settings", '{"version":1,"values":{"old":3}}')
    local window = Monolith.CreateWindow(target, {
        Storage = adapter,
        ProfileSettings = {
            Version = 2,
            DefaultProfile = "settings",
            Migrations = {
                [1] = function(values)
                    return { size = values.old and tostring(values.old) }
                end,
            },
        },
    })
    local section = window:CreateTab({ Title = "Profiles" }):Section({ Title = "Settings" })
    local size = section:Slider({
        Title = "Size",
        Id = "size",
        Max = 20,
        Serializer = { Encode = tostring, Decode = tonumber },
    })
    assert(window.Profiles:StartAutosave({ Load = true, Delay = 0.05 }))
    assert(size:GetValue() == 3 and window.Profiles:Inspect("settings").version == 2)
    assert(size:SetValue(12) and size:SetValue(16))
    local changes = assert(window.Profiles:Preview("settings"))
    assert(#changes == 1 and changes[1].Current == 16 and changes[1].Saved == 3)
    task.wait(0.1)
    assert(window.Profiles:Inspect("settings").values.size == "16")
    adapter.Write("settings", "broken JSON")
    assert(not window.Profiles:LoadDefault() and size:GetValue() == 16)
    assert(window.Profiles:Recover("settings") and window.Profiles:LoadDefault() and size:GetValue() == 3)
    size:SetValue(13)
    window:Destroy()
    task.wait(0.1)
    assert(adapter.Read("settings"):find('"version":1', 1, true))
end

local function check(Monolith, target)
    local storageAdapter = Monolith.MemoryStorage()
    local first = Monolith.CreateWindow(target, { Storage = storageAdapter, ProfileNamespace = "first" })
    local second = Monolith.CreateWindow(target, { Storage = storageAdapter, ProfileNamespace = "second" })
    local firstTab = first:CreateTab({ Title = "First" })
    local secondTab = second:CreateTab({ Title = "Second" })
    assert(not pcall(first.SelectTab, first, secondTab))
    local ignored =
        firstTab:Section({ Title = "Ignored" }):Toggle({ Title = "Transient", Id = "transient", Persist = false })
    assert(first.Profiles:Save("Shared") and #second.Profiles:List() == 0)
    assert(first.Profiles:Inspect("Shared").values.transient == nil)
    assert(first.Profiles:Import('{"version":1,"values":{"transient":true}}') and not ignored:GetValue())
    first:Destroy()
    assert(second.Root.Parent ~= nil)
    second:Destroy()
    local opaque = Monolith.CreateWindow(target, {
        Material = { Opaque = true, Lighting = false, Shadows = false },
    })
    local opaqueSection = opaque:CreateTab({ Title = "Opaque" }):Section({ Title = "Preferences" })
    assert(opaque.Root.BackgroundTransparency == 0 and opaqueSection.Body.BackgroundTransparency == 0)
    assert(not opaque.Root:FindFirstChild("MaterialLight") and not opaque.Root:FindFirstChildOfClass("UIShadow"))
    local opaquePicker = opaqueSection:ColorPicker({ Title = "Accent" })
    opaquePicker:Open()
    local opaquePopup = opaque.Overlay:FindFirstChild("ColorEditor", true)
    assert(opaquePopup.BackgroundTransparency == 0 and not opaquePopup:FindFirstChild("MaterialLight"))
    opaque:Destroy()

    local window = Monolith.CreateWindow(target, { Storage = Monolith.MemoryStorage() })
    local tab = window:CreateTab({ Title = "Test" })
    local section = tab:Section({ Title = "Tests" })
    local events = {}
    local toggle = section:Toggle({
        Title = "Toggle",
        Id = "toggle",
        Callback = function(v)
            table.insert(events, v)
        end,
    })
    local slider = section:Slider({ Title = "Slider", Id = "slider", Default = 3, Max = 10 })
    local key = section:Keybind({ Title = "Keybind", Id = "key", Default = "Shift + Ctrl + K" })
    assert(key:GetValue() == "Ctrl + Shift + K")
    local color = section:ColorPicker({ Title = "Color", Id = "color", Default = Color3.fromRGB(30, 40, 50) })
    assert(toggle:GetValue() == false and slider:GetValue() == 3)
    assert(toggle:SetValue(true) and toggle:SetValue(true) and #events == 1)
    assert(toggle:Reset(true) and #events == 1 and toggle:GetValue() == false)
    assert(window.Profiles:Save("example", "Runtime profile"))
    local snapshot = assert(window.Profiles:Inspect("example"))
    assert(snapshot.metadata.description == "Runtime profile" and snapshot.values.slider == 3)
    assert(window.Profiles:Duplicate("example", "copy") and not window.Profiles:Duplicate("example", "copy"))
    assert(window.Profiles:Rename("copy", "renamed") and window.Profiles:Inspect("copy") == nil)
    assert(window.Profiles:Delete("renamed"))
    local manager = window.Profiles
    local remove = manager.Storage.Delete
    manager.Storage.Delete = function(name)
        if name == "example" then
            return false
        end
        return remove(name)
    end
    assert(not manager:Rename("example", "rollback") and manager:Inspect("rollback") == nil)
    manager.Storage.Delete = remove
    assert(slider:SetValue(8) and color:SetValue({ Color = Color3.new(1, 0, 0), Transparency = 0.45 }))
    assert(not window.Profiles:Import('{"version":1,"values":{"slider":4,"toggle":"oops"}}'))
    assert(slider:GetValue() == 8)
    local normalize = slider.Normalize
    slider.Normalize = function()
        error("Mock normalizer failure")
    end
    assert(not manager:Import('{"version":1,"values":{"slider":4}}') and slider:GetValue() == 8)
    slider.Normalize = normalize
    assert(slider.Root:FindFirstChild("SliderValue", true).Text == "8")
    assert(window.Profiles:Load("example") and slider:GetValue() == 3)
    assert(color:GetValue().Color:ToHex():lower() == "1e2832" and color:GetValue().Transparency == 0)
    assert(window.Profiles:List()[1] == "example" and window.Profiles:Delete("example"))
    assert(not window.Profiles:Load("example"))
    assert(slider:SetValue(6) and manager:Reset() and slider:GetValue() == 3)
    local unsub = toggle:OnChanged(function(value)
        if value then
            toggle:SetValue(false)
        end
    end)
    toggle:SetValue(true)
    assert(#events == 3 and events[2] == true and events[3] == false)
    unsub()
    assert(not pcall(function()
        section:Toggle({ Title = "Duplicate", Id = "toggle" })
    end))
    assert(not pcall(function()
        section:Toggle({ Title = "Invalid", Id = "retry", LabelFraction = 0 })
    end))
    local dynamic = section:Toggle({ Title = "Dynamic", Id = "retry" })
    local retained = #section.Scope.items
    dynamic:Destroy()
    assert(window:GetComponent("retry") == nil and #section.Scope.items == retained - 1)
    local sprite = assert(window.Icons:Create(window.Root, "craft:2d-axis-stroke", { Size = 24 }))
    assert(sprite.Frame["Layer 1"].ImageRectSize == Vector2.new(96, 96))
    local image = sprite.Frame["Layer 1"].Image
    window.Icons:Register("example", { symbol = image })
    local custom = window:CreateTab({ Title = "Custom", Icon = "example:symbol" })
    local customSection = custom:Section({ Title = "Custom section", Icon = "example:symbol" })
    local sample = customSection:Toggle({ Title = "Custom toggle", Icon = "example:symbol" })
    for _, root in ipairs({ custom.Button, customSection.Root.Header, sample.Root }) do
        local layer = assert(root:FindFirstChildWhichIsA("ImageLabel", true), "Custom icon must use an ImageLabel")
        assert(layer.Image == image, "Custom icon must preserve the registered asset")
    end
    local disabled = section:Dropdown({ Title = "Disabled", Options = { "First" }, Disabled = true })
    assert(not disabled.Root:FindFirstChildWhichIsA("TextButton", true).Interactable)
    local icon = assert(window.Icons:Resolve("sf:magnifyingglass"))
    assert(icon.Id == "lucide:search")
    color:Open()
    assert(window.Overlay:FindFirstChild("PopupShield"))
    assert(window.Overlay:FindFirstChild("ColorEditor", true):FindFirstChild("MaterialLight"))
    color:Open()
    assert(not window.Popup and not window.Overlay:FindFirstChild("PopupShield"))
    color:Open()
    window:Destroy()
    window:Destroy()
    assert(window.Root.Parent == nil and window:GetComponent("toggle") == nil)
    assert(not toggle:SetValue(true) and not color:SetValue(Color3.new(0, 0, 0)))
end

return function(target)
    checkProfileAutomation(require(storage.Monolith), target)
    checkProfileAutomation(require(storage.MonolithBundle), target)
    check(require(storage.Monolith), target)
    check(require(storage.MonolithBundle), target)
    local label = Instance.new("TextLabel")
    label.Name = "SourceAndBundlePassed"
    label.Text = "Native source and standalone bundle passed"
    label.Size = UDim2.fromOffset(480, 40)
    label.Parent = target
end
