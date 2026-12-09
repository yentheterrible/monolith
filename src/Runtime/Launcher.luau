local Input = game:GetService("UserInputService")
local Keybinds = require(script.Parent.Keybinds)
local Mobile = require(script.Parent.Mobile)
local Scope = require(script.Parent.Scope)
local Topbar = require(script.Parent.Topbar)

local Launcher = {}
Launcher.__index = Launcher

local function flag(value, default)
    assert(value == nil or type(value) == "boolean", "Launcher flags must be booleans")
    return if value == nil then default else value
end

local function device(raw, enabled)
    raw = raw or {}
    assert(type(raw) == "table", "Launcher device settings must be a table")
    local style = raw.Style or "Topbar"
    local fallback = raw.Fallback or "Floating"
    assert(style == "Topbar" or style == "Floating", "Launcher style must be Topbar or Floating")
    assert(fallback == "Floating" or fallback == "None", "Launcher fallback must be Floating or None")
    return { Enabled = flag(raw.Enabled, enabled), Style = style, Fallback = fallback }
end

local function number(options, key, default, minimum, maximum)
    local value = options[key] or default
    assert(type(value) == "number" and value >= minimum and value <= maximum, "Invalid launcher " .. key)
    return value
end

function Launcher.Validate(raw, legacy)
    raw = raw or {}
    assert(type(raw) == "table", "Launcher must be a table")
    local desktop = device(raw.Desktop, false)
    local mobile = device(raw.Mobile, true)
    local hybrid = raw.Hybrid and device(raw.Hybrid, true)
    local keybind = raw.Desktop and raw.Desktop.Keybind
    local key = if keybind == false
        then nil
        else assert(Keybinds.Normalize(keybind or "K"), "Invalid visibility shortcut")
    local bar = raw.Topbar or {}
    assert(type(bar) == "table", "Launcher.Topbar must be a table")
    local alignment = bar.Alignment or "Left"
    assert(alignment == "Left" or alignment == "Right", "Launcher alignment must be Left or Right")
    local size = number(bar, "Size", 44, 28, 64)
    local padding = number(bar, "Padding", 8, 2, 16)
    local settings = {
        Alignment = alignment,
        Order = number(bar, "Order", 0, -10000, 10000),
        Size = size,
        IconSize = number(bar, "IconSize", math.min(24, size - padding * 2), 8, 48),
        Padding = padding,
        Margin = number(bar, "Margin", 6, 0, 32),
        MarginY = number(bar, "MarginY", 2, 0, 12),
        RightReserve = number(bar, "RightReserve", 144, 0, 512),
        CornerRadius = number(bar, "CornerRadius", size / 2, 0, 32),
        BackgroundTransparency = number(bar, "BackgroundTransparency", 0.12, 0, 1),
        Icon = bar.Icon or "Monolith",
        IconColor = bar.IconColor,
        Label = bar.Label,
        Caption = bar.Caption,
        Tooltip = bar.Tooltip,
    }
    assert(type(settings.Icon) == "string" or type(settings.Icon) == "number", "Invalid topbar icon")
    assert(settings.IconColor == nil or typeof(settings.IconColor) == "Color3", "Invalid topbar icon color")
    for _, field in ipairs({ "Label", "Caption", "Tooltip" }) do
        assert(
            settings[field] == nil or (type(settings[field]) == "string" and #settings[field] <= 96),
            "Invalid topbar " .. field
        )
    end
    for name, hex in pairs({
        BackgroundColor = "191B20",
        HoverColor = "30343C",
        PressedColor = "434954",
        SelectedColor = "383E49",
    }) do
        local color = bar[name] or Color3.fromHex(hex)
        assert(typeof(color) == "Color3", "Invalid launcher " .. name)
        settings[name] = color
    end
    local floating = Mobile.Validate(raw.Floating)
    local floatingOptions = raw.Floating or {}
    floating.Position = floatingOptions.Position or UDim2.new(0.5, 0, 0, 10)
    floating.AnchorPoint = floatingOptions.AnchorPoint or Vector2.new(0.5, 0)
    floating.ShowWhenOpen = floatingOptions.ShowWhenOpen == true
    return {
        Desktop = desktop,
        Mobile = mobile,
        Hybrid = hybrid,
        Key = key,
        Topbar = settings,
        Legacy = if legacy then Mobile.Validate(legacy) else nil,
        Floating = floating,
    }
end

function Launcher.new(window, surface, parent, settings)
    local scope = Scope.new()
    window.Scope:Own(scope)
    local self = setmetatable({
        Window = window,
        Surface = surface,
        Parent = parent,
        Settings = settings,
        Scope = scope,
        Enabled = true,
    }, Launcher)
    for _, property in ipairs({ "TouchEnabled", "KeyboardEnabled", "PreferredInput" }) do
        local ok, signal = pcall(Input.GetPropertyChangedSignal, Input, property)
        if ok then
            scope:Connect(signal, function()
                self:Refresh()
            end)
        end
    end
    return self
end

function Launcher:CanRestore()
    if not self.Enabled then
        return false
    end
    return self.Placed == true or self.CanFloat == true
end

function Launcher:_fallback(wanted, index)
    local window = self.Window
    self.CanFloat = wanted
    if wanted and not self.Floating then
        local config = table.clone(self.Settings.Legacy or self.Settings.Floating)
        config.Managed = not self.Settings.Legacy
        config.Mode = "On"
        if not self.Settings.Legacy then
            config.Icon = config.Icon or self.Settings.Topbar.Icon
            config.IconColor = config.IconColor or self.Settings.Topbar.IconColor
        end
        local scope = self.Controls
        self.Floating = Mobile.new(window, self.Surface, config, scope)
        for _, property in ipairs({ "AbsolutePosition", "AbsoluteSize", "Visible" }) do
            scope:Connect(self.Floating.Button:GetPropertyChangedSignal(property), function()
                window.Notifications:_layout()
            end)
        end
    end
    if self.Floating then
        self.Floating.Mode = if wanted then "On" else "Off"
        if not self.Settings.Legacy and index and index ~= self.FloatIndex then
            self.FloatIndex = index
            self.Floating.Button.Position = self.Settings.Floating.Position
                + UDim2.fromOffset((math.max(1, index) - 1) * (self.Settings.Floating.Size + 6), 0)
        end
        self.Floating:Refresh()
    end
    self.Button = if self.Placed then self.Topbar.Button else self.Floating and self.Floating.Button
    if
        window.Launcher == self
        and not window:IsVisible()
        and not window.VisibilityKey
        and not self:CanRestore()
        and not self.Scope.closed
    then
        window:SetVisible(true)
    end
end

function Launcher:RefreshLogo()
    if self.Floating and self.Settings.Legacy then
        return self.Floating:RefreshLogo()
    end
    return true
end

function Launcher:Refresh()
    if self.Scope.closed then
        return
    end
    if not self.Controls then
        self.Controls = Scope.new()
        self.Scope:Own(self.Controls)
    end
    local settings = self.Settings
    local inputMode = if Input.TouchEnabled
            and Input.KeyboardEnabled
            and settings.Hybrid
        then settings.Hybrid
        elseif Mobile.IsTouch() then settings.Mobile
        else settings.Desktop
    self.Device = inputMode
    if settings.Legacy then
        local mode = settings.Legacy.Mode
        local enabled = self.Enabled and (mode == "On" or (mode == "Auto" and Mobile.IsTouch()))
        self:_fallback(enabled, 1)
        return
    end
    local wantsTopbar = self.Enabled and inputMode.Enabled and inputMode.Style == "Topbar"
    if wantsTopbar and not self.Topbar then
        local parent = if self.Parent:IsA("PlayerGui")
            then self.Parent
            else self.Parent:FindFirstAncestorWhichIsA("PlayerGui")
        if parent then
            self.Topbar = Topbar.new(self.Controls, self.Window, parent, settings.Topbar, function(placed, index)
                self.Placed = placed
                local deviceSettings = self.Device
                self:_fallback(
                    self.Enabled
                        and deviceSettings.Enabled
                        and not placed
                        and (deviceSettings.Style == "Floating" or deviceSettings.Fallback == "Floating"),
                    index
                )
            end)
        end
    end
    if self.Topbar then
        self.Topbar:Refresh(wantsTopbar)
    else
        self.Placed = false
        self:_fallback(
            self.Enabled and inputMode.Enabled and (inputMode.Style == "Floating" or inputMode.Fallback == "Floating"),
            1
        )
    end
end

function Launcher:Apply(settings)
    if self.Controls then
        self.Controls:Destroy()
    end
    self.Controls, self.Topbar, self.Floating, self.Button, self.FloatIndex, self.Placed =
        nil, nil, nil, nil, nil, false
    self.Settings = settings
    self:Refresh()
end

function Launcher:SetMode(mode)
    if self.Scope.closed or (mode ~= "Auto" and mode ~= "On" and mode ~= "Off") then
        return false, "Mobile launcher mode must be Auto, On or Off"
    end
    local settings = table.clone(self.Settings)
    local legacy = table.clone(settings.Legacy or settings.Floating)
    legacy.Mode = mode
    settings.Legacy = legacy
    self:Apply(settings)
    return true
end

return Launcher
