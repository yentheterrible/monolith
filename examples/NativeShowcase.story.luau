local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage.Monolith)
local Showcase = require(storage.MonolithShowcase)

return {
    controls = { ColorEditor = false },
    story = function(props)
        local window = Showcase.Mount(Monolith, props.target, props.controls.ColorEditor)
        return function()
            window:Destroy()
        end
    end,
}
