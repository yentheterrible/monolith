local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage:WaitForChild("Monolith"))
local Applications = require(storage:WaitForChild("MonolithApplications"))

local identities = {
    Axiom = { Theme = "Light", Accent = "266A55", Icon = "lucide:layout-grid", Chrome = "Minimal", Page = "Main" },
    Obsidian = {
        Theme = "OLED",
        Accent = "C5A4FF",
        Icon = "lucide:layers",
        Chrome = "TrafficLights",
        Page = "Data",
        App = "Components",
    },
    Horizon = {
        Theme = "Midnight",
        Accent = "78D9D2",
        Icon = "lucide:compass",
        Chrome = "TrafficLights",
        Page = "Main",
        App = "Mobile",
    },
    Solstice = {
        Theme = "Graphite",
        Accent = "EDB478",
        Icon = "lucide:sun",
        Chrome = "Windows",
        Page = "Configurations",
    },
}

return {
    controls = { Identity = { "Axiom", "Obsidian", "Horizon", "Solstice" } },
    story = function(props)
        local name = props.controls.Identity
        local identity = identities[name] or identities.Axiom
        local mount = Applications[identity.App or "Hub"]
        local window = mount(Monolith, props.target, { Page = identity.Page })
        assert(window:UseTheme(identity.Theme, { Accent = Color3.fromHex(identity.Accent) }))
        assert(window:SetBranding({ Title = name, Icon = identity.Icon, Subtitle = "Game tools" }))
        assert(window:SetWindowControls({ Style = identity.Chrome }))
        return function()
            window:Destroy()
        end
    end,
}
