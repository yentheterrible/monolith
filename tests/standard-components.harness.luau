local storage = game:GetService("ReplicatedStorage")

local function check(library)
    local target = Instance.new("ScreenGui")
    local window = library.CreateWindow(target)
    local section = window:CreateTab({ Title = "Standard" }):Section({ Title = "Regression" })
    local tri = section:TriStateCheckbox({ Title = "Inherit", Id = "inherited" })
    assert(tri:SetValue("mixed"))
    assert(not tri:SetValue("other"))
    assert(tri:SetTitle("Inheritance"))
    assert(tri:SetDescription("Automatic from window"))
    assert(tri:SetIcon("lucide:check"))
    assert(not tri:SetIcon("lucide:invalid-icon-never-found"))
    assert(tri:SetDisabled(true))
    assert(tri:SetDisabled(false))
    assert(tri:SetVisible(false))
    assert(not tri.Root.Visible)
    local choices = section:SegmentedControl({
        Title = "Choices",
        Options = { "First", { Id = "locked", Title = "Locked", Disabled = true } },
    })
    assert(choices:GetValue() == "First")
    assert(not choices:SetValue("locked"))
    local stepper = section:Stepper({ Title = "Count", Id = "count", Min = 0, Max = 12, Step = 2 })
    assert(stepper:SetValue(5) and stepper:GetValue() == 6)
    local changes = 0
    local range = section:RangeSlider({
        Title = "Range",
        Id = "range",
        Min = 0,
        Max = 12,
        Callback = function()
            changes += 1
        end,
    })
    assert(range:SetValue({ Min = 3, Max = 8 }))
    assert(range:SetValue({ Min = 3, Max = 8 }) and changes == 1)
    assert(not range:SetValue({ Min = 8, Max = 3 }))
    assert(window.Profiles:Save("controls"))
    assert(range:Reset() and range:GetValue().Max == 12)
    assert(window.Profiles:Load("controls") and range:GetValue().Max == 8)
    local notes = section:MultilineInput({ Title = "Notes", MaxLength = 12 })
    assert(notes:SetValue("One\nTwo") and not notes:SetValue(string.rep("x", 20)))
    local text = section:Heading({ Title = "Summary" })
    assert(text:SetTitle("Review"))
    text:Destroy()
    assert(text.Root.Parent == nil)
    window:Destroy()
    assert(#target:GetDescendants() == 0)
    assert(not tri:SetVisible(true) and not range:SetValue({ Min = 1, Max = 3 }))
    target:Destroy()
end

return function()
    check(require(storage.Monolith))
    check(require(storage.MonolithBundle))
    print("StandardComponentsPassed")
end
