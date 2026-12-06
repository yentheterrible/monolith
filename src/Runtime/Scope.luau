local Scope = {}
Scope.__index = Scope

function Scope.new()
    return setmetatable({ items = {}, closed = false }, Scope)
end

function Scope:Give(cleanup)
    if self.closed then
        cleanup()
    else
        table.insert(self.items, cleanup)
    end
    return function()
        if not self.closed then
            local index = table.find(self.items, cleanup)
            if index then
                table.remove(self.items, index)
            end
        end
    end
end

function Scope:Own(child, cleanup)
    local detach = self:Give(cleanup or function()
        child:Destroy()
    end)
    child:Give(detach)
end

function Scope:Connect(signal, listener)
    local connection = signal:Connect(function(...)
        if not self.closed then
            listener(...)
        end
    end)
    self:Give(function()
        connection:Disconnect()
    end)
    return connection
end

function Scope:Destroy()
    if self.closed then
        return
    end
    self.closed = true
    for index = #self.items, 1, -1 do
        local ok, reason = pcall(self.items[index])
        if not ok then
            warn("[Monolith] Cleanup: " .. tostring(reason))
        end
    end
    table.clear(self.items)
end

return Scope
