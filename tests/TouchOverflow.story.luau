local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, { ThemePreset = "Midnight" })
        local page = window:CreateTab({ Title = "Mix" })
        local section = page:Section({ Title = "Channels" })
        local toggle = section:Toggle({ Title = "Monitor" })
        local target = toggle.Root:FindFirstChildWhichIsA("TextButton", true)
        for i = 1, 14 do
            section:Toggle({ Title = "Track " .. i })
        end
        local picker = section:Dropdown({
            Title = "Output",
            Options = { "Auto", "Speakers", "Studio", "Monitor", "Headset", "Bus", "Master" },
            Default = "Master",
        })
        task.delay(0.24, function()
            local thumb = window.Root.PageScrollIndicator.ScrollThumb
            assert(thumb.Visible and thumb.Position.Y.Scale == 0 and thumb.Size.Y.Scale < 1)
            if window.Geometry.Tablet then
                assert(target.AbsoluteSize.X >= 44 and target.AbsoluteSize.Y >= 44)
            end
            page.Page.CanvasPosition = Vector2.new(0, page.Page.AbsoluteCanvasSize.Y - page.Page.AbsoluteWindowSize.Y)
        end)
        task.delay(0.46, function()
            local thumb = window.Root.PageScrollIndicator.ScrollThumb
            assert(thumb.Position.Y.Scale > 0 and math.abs(thumb.Position.Y.Scale + thumb.Size.Y.Scale - 1) < 0.01)
            assert(picker:Open())
            assert(window:UseTheme("Light"))
        end)
        task.delay(0.80, function()
            local list = window.Overlay:FindFirstChild("DropdownOptions", true)
            local panel = list.Parent
            local pos = panel.AbsolutePosition - window.Overlay.AbsolutePosition
            local edge = pos + panel.AbsoluteSize
            local bounds = window.Overlay.AbsoluteSize
            assert(pos.X >= 7 and pos.Y >= 7 and edge.X <= bounds.X - 7 and edge.Y <= bounds.Y - 7)
            local mark = list:FindFirstChild("SelectionMark", true)
            assert(mark.Visible and mark.Parent.Text == "Master" and mark.Parent.AbsoluteSize.Y >= 43)
            assert(mark.AbsolutePosition.Y + mark.AbsoluteSize.Y <= list.AbsolutePosition.Y + list.AbsoluteSize.Y + 1)
            picker:Close()
            picker:SetTitle("Overflow verified")
        end)
        return function()
            window:Destroy()
        end
    end,
}
