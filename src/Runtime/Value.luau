local Scope = require(script.Parent.Scope)
local Value = {}
Value.__index = Value

function Value.new(options, normalize, equal)
    local initial = normalize(options.Default)
    assert(initial ~= nil, "Invalid default for " .. options.Title)
    local serializer = options.Serializer
    if serializer ~= nil then
        assert(
            type(serializer) == "table"
                and type(serializer.Encode) == "function"
                and type(serializer.Decode) == "function",
            "Serializer requires Encode and Decode functions"
        )
        serializer = table.freeze(table.clone(serializer))
    end
    return setmetatable({
        Id = options.Id,
        Persist = options.Persist ~= false,
        Serializer = serializer,
        Callback = options.Callback,
        Default = initial,
        Current = initial,
        Normalize = normalize,
        Equal = equal or function(a, b)
            return a == b
        end,
        Scope = Scope.new(),
        subscribers = {},
        queue = {},
    }, Value)
end

function Value:GetValue()
    return self.Current
end

function Value:Emit(value)
    if self.Scope.closed then
        return
    end
    table.insert(self.queue, value)
    if self.dispatching then
        return
    end
    self.dispatching = true
    local index = 1
    while index <= #self.queue and index <= 128 and not self.Scope.closed do
        local nextValue = self.queue[index]
        local function invoke(listener)
            if not listener then
                return
            end
            local ok, reason = pcall(listener, nextValue)
            if not ok then
                warn("[Monolith] Callback " .. tostring(self.Id) .. ": " .. tostring(reason))
            end
        end
        invoke(self.Callback)
        for _, entry in ipairs(table.clone(self.subscribers)) do
            if entry.active and not self.Scope.closed then
                invoke(entry.listener)
            end
        end
        index += 1
    end
    if index <= #self.queue and not self.Scope.closed then
        warn("[Monolith] Callback update limit reached")
    end
    table.clear(self.queue)
    self.dispatching = false
end

function Value:SetValue(value, silent)
    if self.Scope.closed then
        return false, "Component is destroyed"
    end
    local checked, nextValue = pcall(self.Normalize, value)
    if not checked or nextValue == nil then
        return false, "Invalid component value"
    end
    if self.Equal(self.Current, nextValue) then
        return true
    end
    local previous = self.Current
    self.Current = nextValue
    if self.Paint then
        local painted, detail = pcall(self.Paint, nextValue)
        if not painted then
            self.Current = previous
            local restored = pcall(self.Paint, previous)
            warn("[Monolith] Update " .. tostring(self.Id) .. ": " .. tostring(detail))
            return false, if restored then "Could not update component" else "Could not restore component appearance"
        end
    end
    if not silent and self.Equal(self.Current, nextValue) then
        self:Emit(nextValue)
    end
    return true
end

function Value:FireChanged()
    if self.Scope.closed then
        return false, "Component is destroyed"
    end
    self:Emit(self.Current)
    return true
end

function Value:Reset(silent)
    return self:SetValue(self.Default, silent)
end

function Value:OnChanged(listener)
    assert(not self.Scope.closed, "Component is destroyed")
    assert(type(listener) == "function", "OnChanged requires a function")
    local entry = { listener = listener, active = true }
    table.insert(self.subscribers, entry)
    return function()
        entry.active = false
        local index = table.find(self.subscribers, entry)
        if index then
            table.remove(self.subscribers, index)
        end
    end
end

function Value:Destroy()
    self.Scope:Destroy()
    table.clear(self.subscribers)
    table.clear(self.queue)
end

return Value
