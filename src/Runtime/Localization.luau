local Localization = {}
Localization.__index = Localization

local function dictionary(value)
    assert(type(value) == "table", "Expected translation dictionary")
    local copy = {}
    for key, message in pairs(value) do
        assert(type(key) == "string" and type(message) == "string", "Translations must be strings")
        copy[key] = message
    end
    return copy
end

function Localization.new(options)
    options = options or {}
    local self = setmetatable({
        Language = options.Language or "en",
        Fallback = options.Fallback or "en",
        Dictionaries = {},
        Bindings = {},
    }, Localization)
    assert(type(self.Language) == "string" and type(self.Fallback) == "string", "Invalid language")
    for language, entries in pairs(options.Dictionaries or {}) do
        assert(type(language) == "string", "Invalid language")
        self.Dictionaries[language] = dictionary(entries)
    end
    return self
end

function Localization:Translate(key, fallback, parameters)
    if key == nil then
        return fallback
    end
    local selected = self.Dictionaries[self.Language] or {}
    local default = self.Dictionaries[self.Fallback] or {}
    local message = selected[key] or default[key] or fallback or key
    if parameters then
        message = message:gsub("{([%w_]+)}", function(name)
            local value = parameters[name]
            return if value == nil then "{" .. name .. "}" else tostring(value)
        end)
    end
    return message
end

function Localization:Bind(scope, paint)
    local token = {}
    self.Bindings[token] = paint
    scope:Give(function()
        self.Bindings[token] = nil
    end)
end

function Localization:_refresh()
    for token, paint in pairs(table.clone(self.Bindings)) do
        if self.Bindings[token] == paint then
            local ok, reason = pcall(paint)
            if not ok then
                warn("[Monolith] Localization: " .. tostring(reason))
            end
        end
    end
end

function Localization:Register(language, entries)
    assert(type(language) == "string" and language ~= "", "Invalid language")
    self.Dictionaries[language] = dictionary(entries)
    self:_refresh()
end

function Localization:SetLanguage(language)
    if type(language) ~= "string" or language == "" then
        return false, "Invalid language"
    end
    self.Language = language
    self:_refresh()
    return true
end

return Localization
