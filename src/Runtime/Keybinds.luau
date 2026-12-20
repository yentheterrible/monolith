local Input = game:GetService("UserInputService")
local Scope = require(script.Parent.Scope)
local Keybinds = {}
Keybinds.__index = Keybinds

local modifiers = {
    { "Ctrl", Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl },
    { "Alt", Enum.KeyCode.LeftAlt, Enum.KeyCode.RightAlt },
    { "Shift", Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift },
}
local managers = {}
local inputScope
local down = {}

function Keybinds.Normalize(value)
    if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then
        value = value.Name
    end
    if type(value) ~= "string" or value == "" then
        return nil
    end
    local parts = value:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s*%+%s*", " + "):split(" + ")
    local base = table.remove(parts)
    local ok, key = pcall(function()
        return Enum.KeyCode[base]
    end)
    if not ok or not key or (base == "Unknown" or base == "None") then
        return nil
    end
    local ordered = {}
    for _, item in ipairs(modifiers) do
        if key == item[2] or key == item[3] then
            return nil
        end
        local index = table.find(parts, item[1])
        if index then
            table.insert(ordered, item[1])
            table.remove(parts, index)
        end
    end
    if #parts > 0 then
        return nil
    end
    table.insert(ordered, base)
    return table.concat(ordered, " + ")
end

local function chord(input)
    if not Keybinds.Normalize(input.KeyCode) then
        return nil
    end
    local parts = {}
    for _, item in ipairs(modifiers) do
        if Input:IsKeyDown(item[2]) or Input:IsKeyDown(item[3]) then
            table.insert(parts, item[1])
        end
    end
    table.insert(parts, input.KeyCode.Name)
    return table.concat(parts, " + ")
end

local function invoke(entry, state)
    local ok, reason = pcall(entry.Callback, state)
    if not ok then
        warn("[Monolith] Keybind: " .. tostring(reason))
    end
end

function Keybinds.new(window)
    local self = setmetatable({ Window = window, Entries = {}, ById = {}, Down = {} }, Keybinds)
    table.insert(managers, self)
    if not inputScope then
        inputScope = Scope.new()
        inputScope:Connect(Input.InputBegan, function(input, consumed)
            if input.KeyCode.Name == "Unknown" or input.KeyCode.Name == "None" then
                if input.UserInputType == Enum.UserInputType.Keyboard then
                    for i = #managers, 1, -1 do
                        local recording = managers[i].Recording
                        if recording then
                            if recording.Hint then
                                recording.Hint("Unsupported")
                            end
                            break
                        end
                    end
                end
                return
            end
            if down[input.KeyCode] then
                return
            end
            down[input.KeyCode] = true
            local ordered = table.clone(managers)
            for index = #ordered, 1, -1 do
                local manager = ordered[index]
                if manager.Recording then
                    manager:_began(input, consumed)
                    return
                end
            end
            if consumed or Input:GetFocusedTextBox() then
                return
            end
            local key = chord(input)
            if not key then
                return
            end
            for index = #ordered, 1, -1 do
                local target = ordered[index].Window
                if not target.Scope.closed and target.VisibilityKey == key and not target.Modal then
                    target:SetVisible(not target:IsVisible())
                    return
                end
            end
            for index = #ordered, 1, -1 do
                if ordered[index]:_began(input, consumed) then
                    return
                end
            end
        end)
        inputScope:Connect(Input.InputEnded, function(input)
            down[input.KeyCode] = nil
            for _, manager in ipairs(table.clone(managers)) do
                manager:_ended(input)
            end
        end)
        local function cancel()
            table.clear(down)
            for _, manager in ipairs(table.clone(managers)) do
                manager:Cancel()
                table.clear(manager.Down)
            end
        end
        inputScope:Connect(Input.WindowFocusReleased, cancel)
        inputScope:Connect(Input.TextBoxFocused, cancel)
    end
    window.Scope:Give(function()
        self:Cancel()
        table.clear(self.Entries)
        table.clear(self.ById)
        table.clear(self.Down)
        local index = table.find(managers, self)
        if index then
            table.remove(managers, index)
        end
        if #managers == 0 and inputScope then
            inputScope:Destroy()
            inputScope = nil
            table.clear(down)
        end
    end)
    return self
end

function Keybinds:Promote()
    local index = table.find(managers, self)
    if index and index ~= #managers then
        table.remove(managers, index)
        table.insert(managers, self)
    end
end

function Keybinds:Available(entry)
    local window = self.Window
    if window.Scope.closed or window.Destroying or not window:IsVisible() or not window:IsFocused() or window.Modal then
        return false
    end
    if entry.Available then
        local ok, available = pcall(entry.Available)
        return ok and available == true
    end
    return true
end

function Keybinds:Register(options, scope)
    assert(not self.Window.Scope.closed, "Window is destroyed")
    assert(type(options) == "table" and type(options.Callback) == "function", "Keybind requires Callback")
    assert(options.Id == nil or (type(options.Id) == "string" and not self.ById[options.Id]), "Duplicate keybind ID")
    local mode = options.Mode or "Press"
    assert(mode == "Press" or mode == "Hold" or mode == "Toggle", "Invalid keybind mode")
    local get = options.GetChord
    if not get then
        local normalized = assert(Keybinds.Normalize(options.Key), "Invalid keybind")
        get = function()
            return normalized
        end
    end
    assert(type(get) == "function", "GetChord must be a function")
    assert(options.Available == nil or type(options.Available) == "function", "Available must be a function")
    local entry = {
        Id = options.Id,
        Title = options.Title or options.Id or "Shortcut",
        GetChord = get,
        Tab = options.Tab,
        Callback = options.Callback,
        Available = options.Available,
        Mode = mode,
        Active = false,
    }
    table.insert(self.Entries, entry)
    if entry.Id then
        self.ById[entry.Id] = entry
    end
    local manager = self
    function entry.Destroy(binding)
        local index = table.find(manager.Entries, binding)
        if not index then
            return
        end
        table.remove(manager.Entries, index)
        if binding.Id then
            manager.ById[binding.Id] = nil
        end
        manager:RefreshConflicts()
        if manager.Recording and manager.Recording.Entry == binding then
            manager:CancelCapture()
        end
        if binding.Active and binding.Mode == "Hold" then
            binding.Active = false
            invoke(binding, false)
        end
    end
    if scope then
        scope:Give(function()
            entry:Destroy()
        end)
    end
    self:RefreshConflicts()
    return entry
end

function Keybinds:CancelCapture()
    local previous = self.Recording
    self.Recording = nil
    if previous then
        previous.Finish(nil)
    end
end

function Keybinds:Capture(entry, finish, hint)
    assert(type(finish) == "function", "Capture requires a callback")
    self:CancelCapture()
    if not self:Available(entry) then
        return false
    end
    self.Recording = { Entry = entry, Finish = finish, Hint = hint }
    return true
end

function Keybinds:Cancel()
    self:CancelCapture()
    for _, entry in ipairs(table.clone(self.Entries)) do
        if entry.Mode == "Hold" and entry.Active then
            entry.Active = false
            entry.HeldChord = nil
            invoke(entry, false)
        end
    end
end

function Keybinds:_began(input, consumed)
    if (input.KeyCode.Name == "Unknown" or input.KeyCode.Name == "None") or self.Down[input.KeyCode] then
        return
    end
    self.Down[input.KeyCode] = true
    local recording = self.Recording
    if recording then
        if not self:Available(recording.Entry) or Input:GetFocusedTextBox() then
            self:CancelCapture()
            return
        end
        local key = chord(input)
        if key then
            self.Recording = nil
            recording.Finish(if input.KeyCode == Enum.KeyCode.Escape then nil else key)
        elseif recording.Hint then
            recording.Hint("Add a key")
        end
        return
    end
    if consumed or Input:GetFocusedTextBox() then
        return
    end
    local key = chord(input)
    if not key then
        return
    end
    for _, entry in ipairs(table.clone(self.Entries)) do
        local ok, value = pcall(entry.GetChord)
        if table.find(self.Entries, entry) and self:Available(entry) and ok and Keybinds.Normalize(value) == key then
            if entry.Mode == "Hold" then
                entry.Active = true
                entry.HeldChord = key
                invoke(entry, true)
            elseif entry.Mode == "Toggle" then
                entry.Active = not entry.Active
                invoke(entry, entry.Active)
            else
                invoke(entry, true)
            end
            return true
        end
    end
    return false
end

function Keybinds:_ended(input)
    self.Down[input.KeyCode] = nil
    for _, entry in ipairs(table.clone(self.Entries)) do
        if entry.Mode == "Hold" and entry.Active then
            local parts = entry.HeldChord:split(" + ")
            local release = parts[#parts] == input.KeyCode.Name
            for _, item in ipairs(modifiers) do
                if
                    table.find(parts, item[1])
                    and (input.KeyCode == item[2] or input.KeyCode == item[3])
                    and not Input:IsKeyDown(item[2])
                    and not Input:IsKeyDown(item[3])
                then
                    release = true
                end
            end
            if release then
                entry.Active = false
                entry.HeldChord = nil
                invoke(entry, false)
            end
        end
    end
end

-- Local shortcuts on mutually exclusive tabs cannot fire together.
local function resolve(entries, update)
    local groups = {}
    for _, entry in entries do
        local ok, value = pcall(entry.GetChord)
        local key = if ok then Keybinds.Normalize(value) else nil
        entry.CurrentKey = key
        if key then
            local group = groups[key] or { Total = 0 }
            local tab = entry.Tab or "Global"
            group[tab] = (group[tab] or 0) + 1
            group.Total += 1
            groups[key] = group
        end
    end
    for _, entry in entries do
        local group = groups[entry.CurrentKey]
        entry.Conflict = group ~= nil
            and (if entry.Tab then group.Global ~= nil or group[entry.Tab] > 1 else group.Total > 1)
        if update and entry.ShowConflict then
            entry.ShowConflict(entry.Conflict)
        end
    end
end

function Keybinds:RefreshConflicts()
    resolve(self.Entries, true)
end

function Keybinds:List()
    resolve(self.Entries, false)
    local result = {}
    for _, entry in ipairs(self.Entries) do
        if entry.CurrentKey then
            table.insert(result, {
                Id = entry.Id,
                Title = entry.Title,
                Key = entry.CurrentKey,
                Mode = entry.Mode,
                Active = entry.Active,
                Conflict = entry.Conflict,
            })
        end
    end
    return result
end

return Keybinds
