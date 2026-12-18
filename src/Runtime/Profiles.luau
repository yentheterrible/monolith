local Http = game:GetService("HttpService")
local Scope = require(script.Parent.Scope)
local Profiles = {}
Profiles.__index = Profiles

function Profiles.Memory()
    local values = {}
    return {
        Read = function(name)
            return values[name]
        end,
        Write = function(name, data)
            values[name] = data
        end,
        Delete = function(name)
            values[name] = nil
        end,
        List = function()
            local names = {}
            for name in pairs(values) do
                table.insert(names, name)
            end
            table.sort(names)
            return names
        end,
    }
end

local function nameValid(name)
    return type(name) == "string" and #name <= 64 and name:match("%S") ~= nil and not name:find("[%c:]")
end

function Profiles.new(values, storage, namespace, options)
    assert(
        namespace == nil or (type(namespace) == "string" and #namespace <= 64 and namespace:match("^[%w_.-]+$")),
        "ProfileNamespace must contain 1–64 letters, digits, dots, underscores or hyphens"
    )
    options = options or {}
    local version = options.Version or 1
    assert(
        type(version) == "number" and version % 1 == 0 and version >= 1 and version <= 1000,
        "Invalid profile schema version"
    )
    local migrations = table.clone(options.Migrations or {})
    for from, migrate in pairs(migrations) do
        assert(
            type(from) == "number" and from % 1 == 0 and from >= 1 and from < version and type(migrate) == "function",
            "Migrations must map prior schema versions to functions"
        )
    end
    assert(options.DefaultProfile == nil or nameValid(options.DefaultProfile), "Invalid default profile name")
    return setmetatable({
        values = values,
        Storage = storage or Profiles.Memory(),
        prefix = if namespace then namespace .. ":" else "",
        Version = version,
        Migrations = migrations,
        DefaultProfile = options.DefaultProfile,
        Scope = Scope.new(),
        subscriptions = {},
        profileMutations = 0,
    }, Profiles)
end

local function encode(value, codec)
    if codec then
        local encoded = codec.Encode(value)
        assert(encoded ~= nil, "Serializer must return a JSON value")
        return encoded
    end
    if type(value) == "table" and typeof(value.Color) == "Color3" then
        return { rgb = { value.Color.R, value.Color.G, value.Color.B }, transparency = value.Transparency }
    end
    return value
end

local function decode(value, codec)
    if codec then
        return codec.Decode(value)
    end
    if type(value) ~= "table" then
        return value
    end
    if value.rgb == nil then
        return value
    end
    if type(value.rgb) ~= "table" or #value.rgb ~= 3 then
        return nil
    end
    for _, channel in ipairs(value.rgb) do
        if type(channel) ~= "number" or not (channel >= 0 and channel <= 1) then
            return nil
        end
    end
    return { Color = Color3.new(value.rgb[1], value.rgb[2], value.rgb[3]), Transparency = value.transparency }
end

function Profiles:_snapshot()
    local snapshot = {}
    for id, value in pairs(self.values) do
        if value.Persist then
            snapshot[id] = encode(value:GetValue(), value.Serializer)
        end
    end
    return { version = self.Version, values = snapshot }
end

function Profiles:Export()
    return Http:JSONEncode(self:_snapshot())
end

function Profiles:_parse(raw)
    if type(raw) ~= "string" or #raw > 262144 then
        return nil, "Expected configuration JSON under 256 KB"
    end
    local ok, data = pcall(Http.JSONDecode, Http, raw)
    if
        not ok
        or type(data) ~= "table"
        or type(data.version) ~= "number"
        or data.version % 1 ~= 0
        or data.version < 1
        or data.version > self.Version
        or type(data.values) ~= "table"
    then
        return nil, "Unsupported or malformed configuration"
    end
    for version = data.version, self.Version - 1 do
        local migrate = self.Migrations[version]
        if not migrate then
            return nil, "No migration from schema " .. version
        end
        local migrated, values = pcall(migrate, data.values)
        if not migrated or type(values) ~= "table" then
            return nil, "Migration failed from schema " .. version
        end
        data.values = values
        data.version = version + 1
    end
    return data
end

function Profiles:_prepare(values)
    local pending = {}
    for id, value in pairs(values) do
        local control = self.values[id]
        if control and control.Persist then
            local checked, normalized = pcall(function()
                return control.Normalize(decode(value, control.Serializer))
            end)
            if not checked or normalized == nil or control.Scope.closed then
                return nil, "Invalid value for " .. id
            end
            if not control.Equal(control:GetValue(), normalized) then
                table.insert(pending, { id = id, control = control, value = normalized, old = control:GetValue() })
            end
        end
    end
    table.sort(pending, function(a, b)
        return a.id < b.id
    end)
    return pending
end

function Profiles:_apply(values)
    local pending, reason = self:_prepare(values)
    if not pending then
        return false, reason
    end
    for index, item in ipairs(pending) do
        local ran, result = pcall(item.control.SetValue, item.control, item.value, true)
        if not ran or not result then
            for rollback = index, 1, -1 do
                local prior = pending[rollback]
                local restored, accepted = pcall(prior.control.SetValue, prior.control, prior.old, true)
                if not restored or not accepted then
                    warn("[Monolith] Rollback failed for " .. prior.id)
                end
            end
            return false, "Could not apply " .. item.id
        end
    end
    for _, item in ipairs(pending) do
        if not item.control.Scope.closed and item.control.Equal(item.control:GetValue(), item.value) then
            item.control:Emit(item.value)
        end
    end
    return true
end

function Profiles:Import(raw)
    if self.Scope.closed or self.applying then
        return false, "Profile manager is closed or a transaction is in progress"
    end
    local data, reason = self:_parse(raw)
    if not data then
        return false, reason
    end
    self.applying = true
    local ran, result, detail = pcall(self._apply, self, data.values)
    self.applying = false
    if not ran then
        return false, "Could not process configuration"
    end
    return result, detail
end

function Profiles:Reset()
    local ok, raw = pcall(function()
        local values = {}
        for id, control in pairs(self.values) do
            if control.Persist then
                values[id] = encode(control.Default, control.Serializer)
            end
        end
        return Http:JSONEncode({ version = self.Version, values = values })
    end)
    if not ok then
        return false, "Could not encode default values"
    end
    return self:Import(raw)
end

function Profiles:_read(name, backup)
    if not nameValid(name) then
        return nil, "Invalid profile name"
    end
    if self.Scope.closed then
        return nil, "Profile manager is closed"
    end
    local key = self.prefix .. name .. (if backup then ":backup" else "")
    local ok, data = pcall(self.Storage.Read, key)
    if not ok or (data ~= nil and type(data) ~= "string") then
        return nil, "Storage read failed"
    end
    return data
end

function Profiles:_write(name, raw, backup)
    if #raw > 262144 then
        return false, "Configuration exceeds 256 KB"
    end
    if self.Scope.closed then
        return false, "Profile manager is closed"
    end
    local key = self.prefix .. name .. (if backup then ":backup" else "")
    local ok, result = pcall(self.Storage.Write, key, raw)
    if not ok or result == false then
        return false, "Storage write failed"
    end
    return true
end

function Profiles:Save(name, description)
    if description ~= nil and (type(description) ~= "string" or #description > 256) then
        return false, "Profile description must be at most 256 bytes"
    end
    local previous, reason = self:_read(name)
    if reason then
        return false, reason
    end
    local old = previous and self:_parse(previous)
    local meta = old and type(old.metadata) == "table" and old.metadata or {}
    local now = os.time()
    local ok, raw = pcall(function()
        local snapshot = self:_snapshot()
        snapshot.metadata = {
            description = description or (type(meta.description) == "string" and meta.description or ""),
            createdAt = type(meta.createdAt) == "number" and meta.createdAt or now,
            updatedAt = now,
        }
        return Http:JSONEncode(snapshot)
    end)
    if not ok then
        return false, "Could not encode configuration"
    end
    if old then
        local backedUp, backupError = self:_write(name, previous, true)
        if not backedUp then
            return false, backupError
        end
    end
    return self:_write(name, raw)
end

function Profiles:Load(name)
    local raw, reason = self:_read(name)
    if not raw then
        return false, reason or "Profile not found"
    end
    return self:Import(raw)
end

function Profiles:Inspect(name)
    local raw, reason = self:_read(name)
    if not raw then
        return nil, reason or "Profile not found"
    end
    return self:_parse(raw)
end

function Profiles:Preview(name)
    local data, reason = self:Inspect(name)
    if not data then
        return nil, reason
    end
    local ok, pending, validation = pcall(self._prepare, self, data.values)
    if not ok or not pending then
        return nil, validation or "Could not validate configuration"
    end
    local changes = {}
    for _, item in ipairs(pending) do
        table.insert(changes, { Id = item.id, Current = item.old, Saved = item.value })
    end
    return changes
end

function Profiles:Recover(name)
    local raw, reason = self:_read(name, true)
    if not raw then
        return false, reason or "No profile backup"
    end
    local data, parseError = self:_parse(raw)
    if not data then
        return false, parseError
    end
    local valid, pending, invalid = pcall(self._prepare, self, data.values)
    if not valid or not pending then
        return false, invalid or "Invalid profile backup"
    end
    return self:_write(name, raw)
end

function Profiles:LoadDefault()
    if not self.DefaultProfile then
        return false, "No default profile configured"
    end
    return self:Load(self.DefaultProfile)
end

function Profiles:_watch(control)
    if not control.Persist or not control.Id then
        return
    end
    local stop = control:OnChanged(function()
        if self.applying or not self.autosaveName or self.Scope.closed then
            return
        end
        if self.pendingSave then
            task.cancel(self.pendingSave)
        end
        self.pendingSave = task.delay(self.autosaveDelay, function()
            -- A storage adapter may yield past the debounce deadline.
            while self.profileMutations > 0 do
                task.wait()
            end
            self.pendingSave = nil
            if self.autosaveName and not self.Scope.closed then
                local saved, reason = self:Save(self.autosaveName)
                if not saved then
                    warn("[Monolith] Autosave: " .. tostring(reason))
                end
            end
        end)
    end)
    self.subscriptions[control] = stop
    control.Scope:Give(function()
        if self.subscriptions[control] then
            stop()
            self.subscriptions[control] = nil
        end
    end)
end

function Profiles:StartAutosave(options)
    options = options or {}
    local name = options.Name or self.DefaultProfile
    local interval = options.Delay or 0.5
    if
        self.Scope.closed
        or not nameValid(name)
        or type(interval) ~= "number"
        or interval < 0.05
        or interval > 60
        or interval ~= interval
    then
        return false, "Invalid autosave settings or profile manager closed"
    end
    if options.Load then
        local raw, reason = self:_read(name)
        if reason then
            return false, reason
        end
        if raw then
            local loaded, failure = self:Import(raw)
            if not loaded then
                return false, failure
            end
        end
    end
    if self.Scope.closed then
        return false, "Profile manager is closed"
    end
    self:StopAutosave()
    self.autosaveName = name
    self.autosaveDelay = interval
    return true
end

function Profiles:StopAutosave()
    self.autosaveName = nil
    if self.pendingSave then
        task.cancel(self.pendingSave)
        self.pendingSave = nil
    end
end

function Profiles:Destroy()
    self:StopAutosave()
    for _, stop in pairs(self.subscriptions) do
        stop()
    end
    table.clear(self.subscriptions)
    self.Scope:Destroy()
end

function Profiles:Duplicate(source, destination)
    local raw, reason = self:_read(source)
    if not raw then
        return false, reason or "Profile not found"
    end
    local existing, conflict = self:_read(destination)
    if existing or conflict then
        return false, conflict or "Destination already exists"
    end
    local data, parseError = self:_parse(raw)
    if not data then
        return false, parseError
    end
    local meta = type(data.metadata) == "table" and data.metadata or {}
    local now = os.time()
    data.metadata = {
        description = type(meta.description) == "string" and meta.description or "",
        createdAt = now,
        updatedAt = now,
    }
    local ok, copy = pcall(Http.JSONEncode, Http, data)
    if not ok then
        return false, "Could not encode configuration"
    end
    return self:_write(destination, copy)
end

function Profiles:_renameStored(source, destination)
    local raw, reason = self:_read(source)
    if not raw then
        return false, reason or "Profile not found"
    end
    local existing, conflict = self:_read(destination)
    if existing or conflict then
        return false, conflict or "Destination already exists"
    end
    local backup, backupReadError = self:_read(source, true)
    if backupReadError then
        return false, backupReadError
    end
    local ok, writeError = self:_write(destination, raw)
    if not ok then
        return false, writeError
    end
    if backup then
        local saved, backupError = self:_write(destination, backup, true)
        if not saved then
            self:_deleteKey(destination, false)
            return false, backupError
        end
    end
    local removed, removeError = self:_deleteStored(source)
    if not removed then
        if not self:_deleteStored(destination) then
            return false, "Rename failed and destination cleanup failed"
        end
        return false, removeError
    end
    return true
end

function Profiles:_deleteKey(name, backup)
    local key = self.prefix .. name .. (if backup then ":backup" else "")
    local ok, result = pcall(self.Storage.Delete, key)
    if not ok or result == false then
        return false, "Storage delete failed"
    end
    return true
end

function Profiles:_deleteStored(name)
    if self.Scope.closed or not nameValid(name) then
        return false, "Invalid profile name"
    end
    local backup, reason = self:_read(name, true)
    if reason then
        return false, reason
    end
    if backup then
        local removed, failure = self:_deleteKey(name, true)
        if not removed then
            return false, failure
        end
    end
    local ok, failure = self:_deleteKey(name, false)
    if not ok and backup then
        if not self:_write(name, backup, true) then
            return false, "Storage delete failed and backup could not be restored"
        end
    end
    return ok, failure
end

function Profiles:Rename(source, destination)
    self.profileMutations += 1
    local ok, reason = self:_renameStored(source, destination)
    self.profileMutations -= 1
    if ok and self.autosaveName == source then
        self.autosaveName = destination
    end
    return ok, reason
end

function Profiles:Delete(name)
    self.profileMutations += 1
    local ok, reason = self:_deleteStored(name)
    self.profileMutations -= 1
    if ok and self.autosaveName == name then
        self:StopAutosave()
    end
    return ok, reason
end

function Profiles:List()
    if self.Scope.closed then
        return nil, "Profile manager is closed"
    end
    local ok, names = pcall(self.Storage.List)
    if not ok or type(names) ~= "table" then
        return nil, "Storage list failed"
    end
    local visible = {}
    for _, key in ipairs(names) do
        if type(key) == "string" and key:sub(1, #self.prefix) == self.prefix then
            local name = key:sub(#self.prefix + 1)
            if nameValid(name) then
                table.insert(visible, name)
            end
        end
    end
    table.sort(visible)
    return visible
end

return Profiles
