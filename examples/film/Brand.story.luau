local K = require(game:GetService("ReplicatedStorage").FilmKit)
return {
    controls = { Name = "Monolith", Matte = "none" },
    story = function(props)
        local color = if props.controls.Matte == "none" then nil else props.controls.Matte
        local layer = K.box(props.target, 0, 0, 360, 360, color)
        local size = if props.controls.Name == "Monolith" then 418 else 290
        local inset = (360 - size) / 2
        K.mark(layer, props.controls.Name, inset, inset, size)
        return function()
            layer:Destroy()
        end
    end,
}
