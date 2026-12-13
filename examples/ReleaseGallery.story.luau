local storage = game:GetService("ReplicatedStorage")
local Monolith = require(storage:WaitForChild("Monolith"))
local Applications = require(storage:WaitForChild("MonolithApplications"))

local identities = {
    Axiom = {
        Theme = "Light",
        Accent = "266A55",
        Icon = "lucide:layout-grid",
        Chrome = "Minimal",
        Page = "Inputs",
        App = "Components",
        Subtitle = "Party setup",
        Size = Vector2.new(826, 526),
    },
    Encore = {
        Theme = "Midnight",
        Accent = "90DACB",
        Icon = "lucide:radio",
        Chrome = "TrafficLights",
        Page = "Controls",
        App = "Components",
        Subtitle = "Game settings",
        Size = Vector2.new(816, 632),
    },
    Nexus = {
        Theme = "Graphite",
        Accent = "BFA7FC",
        Icon = "lucide:box",
        Chrome = "TrafficLights",
        Page = "Selection",
        App = "Components",
        Subtitle = "Lobby",
        Size = Vector2.new(820, 570),
    },
    Summit = {
        Theme = "Slate",
        Accent = "9DDAF2",
        Icon = "lucide:compass",
        Chrome = "Minimal",
        Page = "Selection",
        App = "Components",
        Subtitle = "Match finder",
        Overlay = "Region",
        Size = Vector2.new(830, 560),
    },
    Obsidian = {
        Theme = "OLED",
        Accent = "C5A4FF",
        Icon = "lucide:layers",
        Chrome = "TrafficLights",
        Page = "Data",
        Subtitle = "Equipment",
        Size = Vector2.new(804, 720),
        App = "Components",
    },
    Horizon = {
        Theme = "Midnight",
        Accent = "78D9D2",
        Icon = "lucide:compass",
        Chrome = "TrafficLights",
        Page = "Main",
        App = "Mobile",
        Subtitle = "Camera",
    },
    Solstice = {
        Theme = "Graphite",
        Accent = "EDB478",
        Icon = "lucide:sun",
        Chrome = "Windows",
        Page = "Configurations",
        Subtitle = "Player presets",
        Size = Vector2.new(826, 580),
    },
}

return {
    controls = {
        Identity = { "Axiom", "Obsidian", "Horizon", "Solstice", "Nexus", "Encore", "Summit" },
        NativeClient = false,
    },
    story = function(props)
        local name = props.controls.Identity
        local identity = identities[name] or identities.Axiom
        local mount = Applications[identity.App or "Hub"]
        local target = if props.controls.NativeClient
            then game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
            else props.target
        local window = mount(Monolith, target, identity)
        assert(window:UseTheme(identity.Theme, { Accent = Color3.fromHex(identity.Accent) }))
        assert(window:SetBranding({
            Title = name,
            Icon = identity.Icon,
            IconColor = Color3.fromHex(if name == "Axiom" then "A2EDCF" else identity.Accent),
            Subtitle = identity.Subtitle,
        }))
        assert(window:SetWindowControls({ Style = identity.Chrome }))
        return function()
            window:Destroy()
        end
    end,
}
