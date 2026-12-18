local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, { Title = "Shortcut restored", Motion = { Enabled = false } })
        local second, replacement
        local attempted = false
        local first = assert(window:Dialog({
            Title = "First",
            OnClose = function()
                second = window:Dialog({
                    Title = "Second",
                    OnClose = function()
                        attempted = true
                        replacement = window:Dialog({ Title = "Unexpected" })
                    end,
                })
            end,
        }))
        assert(first:Close() and second, "Normal dialog close must allow a follow-up dialog")
        assert(window:Minimize() and not window:IsVisible())
        assert(attempted and not replacement and not window.Modal, "Minimize left a hidden modal active")
        assert(not window.Overlay:FindFirstChild("DialogShield"))
        -- The replay presses the default visibility shortcut and checks for the window title.
        return function()
            window:Destroy()
        end
    end,
}
