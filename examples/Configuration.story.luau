local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage.Monolith)
local Showcase = require(storage.MonolithShowcase)

return function(target)
    local window = Showcase.Mount(Monolith, target)
    assert(window:SelectTab(window.Tabs[2]))
    return function()
        window:Destroy()
    end
end
