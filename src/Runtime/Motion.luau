local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local Motion = {}
Motion.__index = Motion

local durations = {
    Window = 0.20,
    WindowOpen = 0.28,
    Navigation = 0.20,
    Controls = 0.11,
    Hover = 0.11,
    Press = 0.09,
    Toggle = 0.18,
    Overlay = 0.18,
    Dropdown = 0.18,
    Dialog = 0.24,
    Launcher = 0.11,
}
-- Existing category overrides also govern their more specific transitions.
local parents = {
    WindowOpen = "Window",
    Hover = "Controls",
    Press = "Controls",
    Toggle = "Controls",
    Dropdown = "Overlay",
    Dialog = "Overlay",
}

function Motion.Validate(options)
    options = options or {}
    assert(type(options) == "table", "Motion must be a table")
    assert(options.Enabled == nil or type(options.Enabled) == "boolean", "Motion.Enabled must be a boolean")
    assert(
        options.ReducedMotion == nil or type(options.ReducedMotion) == "boolean",
        "Motion.ReducedMotion must be a boolean"
    )
    local speed = options.Speed or 1
    assert(type(speed) == "number" and speed >= 0.1 and speed <= 8, "Motion.Speed must be 0.1–8")
    local settings = { Enabled = options.Enabled ~= false, ReducedMotion = options.ReducedMotion == true }
    for name, default in pairs(durations) do
        local spec = options[name]
        assert(spec == nil or spec == false or type(spec) == "table", "Invalid motion category " .. name)
        local parent = options[parents[name]]
        local inherited = if type(parent) == "table" then parent else {}
        local config = if type(spec) == "table" then spec else {}
        local duration = if spec == false or parent == false
            then 0
            else config.Duration or inherited.Duration or default
        local settle = name == "WindowOpen"
            or name == "Navigation"
            or name == "Dropdown"
            or name == "Dialog"
            or name == "Toggle"
        local style = config.EasingStyle
            or inherited.EasingStyle
            or (if settle then Enum.EasingStyle.Cubic else Enum.EasingStyle.Quad)
        local direction = config.EasingDirection or inherited.EasingDirection or Enum.EasingDirection.Out
        assert(type(duration) == "number" and duration >= 0 and duration <= 2, "Invalid motion duration for " .. name)
        assert(typeof(style) == "EnumItem" and style.EnumType == Enum.EasingStyle, "Invalid motion easing style")
        assert(
            typeof(direction) == "EnumItem" and direction.EnumType == Enum.EasingDirection,
            "Invalid motion easing direction"
        )
        settings[name] = TweenInfo.new(duration / speed, style :: Enum.EasingStyle, direction :: Enum.EasingDirection)
    end
    local windowStyle = options.WindowStyle or "Slide"
    local navigationStyle = options.NavigationStyle or "Slide"
    assert(windowStyle == "Slide" or windowStyle == "None", "Motion.WindowStyle must be Slide or None")
    assert(navigationStyle == "Slide" or navigationStyle == "None", "Motion.NavigationStyle must be Slide or None")
    settings.WindowOffset = if windowStyle == "Slide" then 7 else 0
    settings.NavigationOffset = if navigationStyle == "Slide" then 6 else 0
    return settings
end

function Motion.new(scope, settings)
    local self = setmetatable({ Settings = settings, Jobs = {} }, Motion)
    scope:Give(function()
        for key in pairs(self.Jobs) do
            self:Cancel(key)
        end
    end)
    return self
end

function Motion:Cancel(key)
    local job = self.Jobs[key]
    if job then
        self.Jobs[key] = nil
        job.Detach()
        job.Connection:Disconnect()
        job.Tween:Cancel()
        job.Tween:Destroy()
    end
end

function Motion:FinishAll()
    for key, job in pairs(table.clone(self.Jobs)) do
        if self.Jobs[key] == job then
            self:Cancel(key)
            job.Apply()
        end
    end
end

function Motion:Enabled(category)
    return self.Settings.Enabled
        and not self.Reduced
        and not self.Settings.ReducedMotion
        and self.Settings[category].Time > 0
end

function Motion:Enter(scope, category, target, offset)
    if self:Enabled(category) then
        local position = target.Position
        target.Position += offset
        self:Play(scope, category, target, { Position = position })
    end
end

function Motion:Play(scope, category, target, goals, done, key)
    key = key or target
    self:Cancel(key)
    if scope.closed then
        return
    end
    local function apply()
        for property, value in pairs(goals) do
            target[property] = value
        end
        if done then
            done()
        end
    end
    local changed = false
    for property, value in pairs(goals) do
        if target[property] ~= value then
            changed = true
            break
        end
    end
    if not changed or not self:Enabled(category) then
        apply()
        return
    end
    local tween = TweenService:Create(target, self.Settings[category], goals)
    local job = { Tween = tween, Apply = apply }
    job.Detach = scope:Give(function()
        self:Cancel(key)
    end)
    job.Connection = tween.Completed:Connect(function(state)
        if self.Jobs[key] == job then
            self:Cancel(key)
            if state == Enum.PlaybackState.Completed and done and not scope.closed then
                done()
            end
        end
    end)
    self.Jobs[key] = job
    tween:Play()
end

function Motion.SystemReduced()
    local available, reduced = pcall(function()
        return GuiService.ReducedMotionEnabled
    end)
    return available and reduced == true
end

return Motion
