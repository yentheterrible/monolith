local storage = game:GetService("ReplicatedStorage")

return {
    controls = { Bundle = false },
    story = function(props)
        local library = require(if props.controls.Bundle then storage.MonolithBundle else storage.Monolith)
        local window = library.CreateWindow(props.target, {
            ThemePreset = "Midnight",
            Branding = { Enabled = false },
            Title = false,
            Subtitle = false,
        })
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
            assert(thumb.AbsoluteSize.X <= 3 and thumb.BackgroundTransparency >= 0.45)
            local grip = window.Root.WindowResizeGrip
            if grip.Visible then
                assert(grip.TouchResizeHandle.Visible and grip.AbsoluteSize.X >= 43)
            end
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
        local function checkMenu(overflow)
            local menu = window.Overlay:FindFirstChild("DropdownOptions", true)
            local chrome = window.Root:FindFirstChild("WindowControls", true)
            local panel = menu.Parent
            local start = panel.AbsolutePosition
            local edge = start + panel.AbsoluteSize
            local controls = chrome.AbsolutePosition
            local far = controls + chrome.AbsoluteSize
            assert(
                edge.X <= controls.X or edge.Y <= controls.Y or start.X >= far.X or start.Y >= far.Y,
                "Menu covers window controls"
            )
            assert(menu.ScrollingEnabled == overflow and menu.ScrollBarThickness == (if overflow then 2 else 0))
            if not overflow then
                assert(menu.CanvasPosition.Y == 0 and menu.AbsoluteCanvasSize.Y <= menu.AbsoluteWindowSize.Y + 1)
            end
        end
        task.delay(0.70, function()
            checkMenu(true)
            local list = window.Overlay:FindFirstChild("DropdownOptions", true)
            local panel = list.Parent
            local pos = panel.AbsolutePosition - window.Overlay.AbsolutePosition
            local edge = pos + panel.AbsoluteSize
            local bounds = window.Overlay.AbsoluteSize
            assert(pos.X >= 7 and pos.Y >= 7 and edge.X <= bounds.X - 7 and edge.Y <= bounds.Y - 7)
            local mark = list:FindFirstChild("SelectionMark", true)
            assert(mark.Visible and mark.Parent.Text == "Master" and mark.Parent.AbsoluteSize.Y >= 43)
            assert(mark.AbsolutePosition.Y + mark.AbsoluteSize.Y <= list.AbsolutePosition.Y + list.AbsoluteSize.Y + 1)
            assert(picker:SetOptions({ "Automatic", "Speakers", "Studio", "Monitor", "Master" }))
            assert(picker:Open())
        end)
        task.delay(0.94, function()
            checkMenu(false)
            assert(picker:SetOptions({ "Speakers", "Studio", "Monitor", "Master" }))
            assert(picker:Open())
        end)
        task.delay(1.20, function()
            checkMenu(false)
            picker:Close()
            picker:SetTitle("Overflow verified")
        end)
        return function()
            window:Destroy()
        end
    end,
}
