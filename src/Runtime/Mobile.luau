local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local UI = require(script.Parent.UI)
local Material = require(script.Parent.Material)
local Branding = require(script.Parent.Branding)

local Mobile = {}
Mobile.__index = Mobile

local function validMode(mode)
    return mode == "Auto" or mode == "On" or mode == "Off"
end

function Mobile.IsTouch()
    if not Input.TouchEnabled then
        return false
    end
    if not Input.KeyboardEnabled then
        return true
    end
    local ok, preferred = pcall(function()
        return Input.PreferredInput
    end)
    if ok and preferred ~= nil then
        return preferred.Name == "Touch"
    end
    return not Input.KeyboardEnabled
end

function Mobile.FitTouchSurface(surface, owner, screen)
    local position, size = UDim2.fromScale(0, 0), UDim2.fromScale(1, 1)
    local screenSize = screen.AbsoluteSize
    local ownerSize = owner.AbsoluteSize
    if
        Mobile.IsTouch()
        and screenSize.X > 0
        and screenSize.Y > 0
        and ownerSize.X > 0
        and ownerSize.Y > 0
        and screen.ScreenInsets ~= Enum.ScreenInsets.CoreUISafeInsets
    then
        local ok, hostArea, safeArea = pcall(function()
            return Gui:GetInsetArea(screen.ScreenInsets), Gui:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
        end)
        if ok and typeof(hostArea) == "Rect" and typeof(safeArea) == "Rect" then
            local origin = hostArea.Min + (owner.AbsolutePosition - screen.AbsolutePosition)
            local start = safeArea.Min - origin
            local finish = safeArea.Max - origin
            local left, top = math.max(0, start.X), math.max(0, start.Y)
            local right, bottom = math.min(ownerSize.X, finish.X), math.min(ownerSize.Y, finish.Y)
            if right > left and bottom > top then
                position = UDim2.fromScale(left / ownerSize.X, top / ownerSize.Y)
                size = UDim2.fromScale((right - left) / ownerSize.X, (bottom - top) / ownerSize.Y)
            end
        end
    end
    surface.Position = position
    surface.Size = size
end

function Mobile.Validate(settings)
    settings = settings or {}
    assert(type(settings) == "table", "MobileLauncher must be a table")
    local mode = settings.Mode or "Auto"
    local size = settings.Size or 48
    assert(validMode(mode), "MobileLauncher.Mode must be Auto, On or Off")
    assert(type(size) == "number" and size >= 40 and size <= 80, "MobileLauncher.Size must be 40–80")
    assert(settings.Position == nil or typeof(settings.Position) == "UDim2", "Invalid launcher position")
    assert(settings.AnchorPoint == nil or typeof(settings.AnchorPoint) == "Vector2", "Invalid launcher anchor")
    assert(settings.ShowWhenOpen == nil or type(settings.ShowWhenOpen) == "boolean", "Invalid launcher visibility")
    assert(settings.Draggable == nil or type(settings.Draggable) == "boolean", "Invalid launcher drag setting")
    assert(
        settings.Icon == nil or type(settings.Icon) == "string" or type(settings.Icon) == "number",
        "Invalid launcher icon"
    )
    assert(settings.IconColor == nil or typeof(settings.IconColor) == "Color3", "Invalid launcher icon color")
    return {
        Mode = mode,
        Size = size,
        Position = settings.Position or UDim2.new(1, -16, 1, -16),
        AnchorPoint = settings.AnchorPoint or Vector2.new(1, 1),
        Draggable = settings.Draggable == true,
        ShowWhenOpen = settings.ShowWhenOpen ~= false,
        Icon = settings.Icon,
        IconColor = settings.IconColor,
    }
end

function Mobile.new(window, surface, settings, ownerScope, activate)
    local self = setmetatable({ Window = window, Settings = settings, Mode = settings.Mode }, Mobile)
    local scope = ownerScope or window.Scope
    local button = UI.New("TextButton", surface, {
        Name = "MobileLauncher",
        Text = "",
        AutoButtonColor = false,
        Size = UDim2.fromOffset(settings.Size, settings.Size),
        Position = settings.Position,
        AnchorPoint = settings.AnchorPoint,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 8,
    })
    self.Button = button
    UI.Round(button, math.round(settings.Size * 0.27))
    Material.apply(button, "Popup", window.Material)
    self.Brand = {
        Parent = button,
        Size = math.round(settings.Size * 0.58),
        Stone = Branding.Stone(button, settings.Size),
    }
    local ok, reason = self:RefreshLogo()
    if not ok then
        warn("[Monolith] Mobile launcher: " .. tostring(reason))
    end
    if settings.Draggable then
        UI.PointerGesture(scope, button, function()
            self.SuppressActivation = false
            local start = button.AbsolutePosition - surface.AbsolutePosition + button.AbsoluteSize * button.AnchorPoint
            return function(delta)
                if not self.SuppressActivation and delta.Magnitude < 6 then
                    return
                end
                self.SuppressActivation = true
                local viewport = surface.AbsoluteSize
                if viewport.X <= 0 or viewport.Y <= 0 then
                    return
                end
                local anchor = button.AnchorPoint
                local size = button.AbsoluteSize
                local minX = 8 + size.X * anchor.X
                local minY = 8 + size.Y * anchor.Y
                local maxX = math.max(minX, viewport.X - 8 - size.X * (1 - anchor.X))
                local maxY = math.max(minY, viewport.Y - 8 - size.Y * (1 - anchor.Y))
                local x = math.clamp(start.X + delta.X, minX, maxX)
                local y = math.clamp(start.Y + delta.Y, minY, maxY)
                button.Position = UDim2.fromScale(x / viewport.X, y / viewport.Y)
            end
        end)
    end
    scope:Connect(button.Activated, function(input)
        local pointer = input
            and (
                input.UserInputType == Enum.UserInputType.Touch
                or input.UserInputType == Enum.UserInputType.MouseButton1
            )
        if pointer and self.SuppressActivation then
            self.SuppressActivation = false
            return
        end
        activate(input)
    end)
    for _, property in ipairs(if settings.Managed then {} else { "TouchEnabled", "KeyboardEnabled", "PreferredInput" }) do
        local available, signal = pcall(function()
            return Input:GetPropertyChangedSignal(property)
        end)
        if available and signal then
            scope:Connect(signal, function()
                self:Refresh()
            end)
        end
    end
    scope:Give(function()
        if self.Brand.Icon then
            self.Brand.Icon:Destroy()
            self.Brand.Icon = nil
        end
        button:Destroy()
    end)
    return self
end

function Mobile:RefreshLogo()
    local settings = self.Settings
    local identifier = settings.Icon
    if identifier == "Monolith" then
        identifier = nil
    elseif identifier == nil and not settings.Managed then
        identifier = self.Window.LogoIdentifier
    end
    return Branding.Set(self.Window, self.Brand, identifier, settings.IconColor or self.Window.LogoColor)
end

function Mobile:IsEnabled()
    return self.Mode == "On" or (self.Mode == "Auto" and Mobile.IsTouch())
end

function Mobile:Refresh()
    if self.Window.Scope.closed then
        return
    end
    local enabled = self:IsEnabled()
    local open = self.Window:IsVisible()
    self.Button.Visible = enabled and (not open or self.Settings.ShowWhenOpen)
end

function Mobile:SetMode(mode)
    if not validMode(mode) or self.Window.Scope.closed then
        return false, "Mobile launcher mode must be Auto, On or Off"
    end
    self.Mode = mode
    self:Refresh()
    return true
end

return Mobile
