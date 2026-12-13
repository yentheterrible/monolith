--!strict

local aliases: { [string]: string } = require(script.Packs.Aliases)
local View = require(script.View)
local raster = require(script.Raster)
local drawSymbol = require(script.Parent.Runtime.Symbols)
local compactAliases: { [string]: string } = {}
for name, target in pairs(aliases) do
    compactAliases[(name:gsub("%.", ""))] = target
end

export type Entry = string | number | {
    Image: string | number,
    Rect: { number }?,
    Parts: { string }?,
}
export type Manifest = {
    Spritesheets: { [string]: string | number },
    Icons: {
        [string]: {
            Image: string | number,
            ImageRectPosition: Vector2,
            ImageRectSize: Vector2,
            Parts: { string }?,
        },
    },
}
export type Layer = { Image: string, Rect: { number }? }
export type Descriptor = { Id: string, Pack: string, Layers: { Layer } }
export type Style = View.Style

-- Catalogs are generated and validated by the data builder. A cast at this
-- boundary avoids inferring thousands of invariant singleton-field types.
local function asCatalog(generated: any): { [string]: Entry }
    return generated
end

local catalogLoaders: { [string]: () -> { [string]: Entry } } = {
    lucide = function()
        return asCatalog(require(script.Packs.lucide))
    end,
    solar = function()
        return asCatalog(require(script.Packs.solar))
    end,
    gravity = function()
        return asCatalog(require(script.Packs.gravity))
    end,
    craft = function()
        return asCatalog(require(script.Packs.craft))
    end,
}

local Registry = {}
Registry.__index = Registry
export type Handle = typeof(setmetatable(
    {} :: {
        _default: string,
        _packs: { [string]: { [string]: Entry } },
    },
    Registry
))

local function assetUri(value: unknown): string?
    local raw: string
    if type(value) == "number" then
        if value < 1 or value > 9007199254740991 or value % 1 ~= 0 then
            return nil
        end
        raw = string.format("%.0f", value)
    elseif type(value) == "string" then
        raw = value
    else
        return nil
    end
    local id = raw:match("^rbxassetid://([1-9]%d*)$") or raw:match("^([1-9]%d*)$")
    return if id then "rbxassetid://" .. id else nil
end

function Registry.new(defaultPack: string?): Handle
    return setmetatable({
        _default = (defaultPack or "lucide"):lower(),
        _packs = {} :: { [string]: { [string]: Entry } },
    }, Registry)
end

function Registry._pack(self: Handle, name: string): { [string]: Entry }?
    if not self._packs[name] and catalogLoaders[name] then
        self._packs[name] = catalogLoaders[name]()
    end
    return self._packs[name]
end

function Registry.Register(self: Handle, namespace: string, entries: { [string]: Entry })
    local name = namespace:lower()
    assert(name:match("^[a-z][a-z0-9_-]*$"), "Invalid icon namespace")
    assert(name ~= "sf" and name ~= "sfsymbols" and name ~= "asset", "Reserved icon namespace")
    assert(self._packs[name] == nil and catalogLoaders[name] == nil, "Icon namespace already registered")
    local candidate: { [string]: Entry } = {}
    for id, entry in pairs(entries) do
        assert(type(id) == "string" and id:match("^[%w_.-]+$"), "Invalid icon name")
        if type(entry) == "table" then
            local image = assert(assetUri(entry.Image), "Invalid image for " .. id)
            local rect = entry.Rect
            if rect then
                assert(#rect == 4, "Expected sprite rectangle {x, y, width, height}")
                for index, value in ipairs(rect) do
                    local minimum = if index < 3 then 0 else 1
                    assert(
                        value < math.huge and value >= minimum and value % 1 == 0,
                        "Invalid sprite rectangle for " .. id
                    )
                end
            end
            if entry.Parts then
                for _, part in ipairs(entry.Parts) do
                    assert(type(part) == "string" and part:match("^[%w_.-]+$"), "Invalid sprite part for " .. id)
                end
            end
            candidate[id] = {
                Image = image,
                Rect = if rect then table.clone(rect) else nil,
                Parts = if entry.Parts then table.clone(entry.Parts) else nil,
            }
        else
            candidate[id] = assert(assetUri(entry), "Invalid image for " .. id)
        end
    end
    for id, entry in pairs(candidate) do
        if type(entry) == "table" and entry.Parts then
            for _, part in ipairs(entry.Parts) do
                assert(candidate[part] ~= nil, "Missing sprite part " .. part .. " for " .. id)
            end
        end
    end
    self._packs[name] = candidate
end

function Registry.RegisterAtlas(self: Handle, namespace: string, manifest: Manifest)
    local entries: { [string]: Entry } = {}
    for name, record in pairs(manifest.Icons) do
        local image = manifest.Spritesheets[tostring(record.Image)] or record.Image
        entries[name] = {
            Image = image,
            Rect = if record.ImageRectSize == Vector2.zero
                then nil
                else {
                    record.ImageRectPosition.X,
                    record.ImageRectPosition.Y,
                    record.ImageRectSize.X,
                    record.ImageRectSize.Y,
                },
            Parts = record.Parts,
        }
    end
    self:Register(namespace, entries)
end

local function appendLayers(
    pack: { [string]: Entry },
    name: string,
    layers: { Layer },
    visiting: { [string]: boolean }
): string?
    if visiting[name] then
        return "Icon layer cycle at " .. name
    end
    if #layers >= 64 then
        return "Icon exceeds 64 layers"
    end
    local entry = pack[name]
    if not entry then
        return "Unknown icon " .. name
    end
    if type(entry) ~= "table" then
        local uri = assetUri(entry)
        if not uri then
            return "Invalid asset for " .. name
        end
        table.insert(layers, { Image = uri })
        return nil
    end
    local uri = assetUri(entry.Image)
    if not uri then
        return "Invalid asset for " .. name
    end
    table.insert(layers, { Image = uri, Rect = if entry.Rect then table.clone(entry.Rect) else nil })
    if entry.Parts then
        visiting[name] = true
        for _, part in ipairs(entry.Parts) do
            local reason = appendLayers(pack, part, layers, visiting)
            if reason then
                return reason
            end
        end
        visiting[name] = nil
    end
    return nil
end

function Registry.Resolve(self: Handle, identifier: string | number): (Descriptor?, string?)
    local direct = assetUri(identifier)
    if direct then
        return { Id = direct, Pack = "asset", Layers = { { Image = direct } } }, nil
    end
    if type(identifier) ~= "string" then
        return nil, "Invalid icon asset ID"
    end

    local prefix, suffix = identifier:match("^([^:]+):(.+)$")
    local namespace = (prefix or self._default):lower()
    local name = suffix or identifier

    if namespace == "sf" or namespace == "sfsymbols" then
        local normalized = name:lower()
        local target = aliases[normalized] or compactAliases[normalized]
        if not target then
            return nil, "Unknown SF-style alias " .. name
        end
        return self:Resolve(target)
    end
    local pack = self:_pack(namespace)
    if not pack then
        return nil, "Unknown icon namespace " .. namespace
    end

    local layers: { Layer } = {}
    local reason = appendLayers(pack, name, layers, {})
    if reason then
        return nil, reason
    end
    return { Id = namespace .. ":" .. name, Pack = namespace, Layers = layers }, nil
end

function Registry.List(self: Handle, query: string?, onlyPack: string?): { string }
    local needle = (query or ""):lower()
    local list: { string } = {}
    local namespaces: { [string]: boolean } = {}
    if onlyPack then
        namespaces[onlyPack:lower()] = true
    else
        for name in pairs(catalogLoaders) do
            namespaces[name] = true
        end
        for name in pairs(self._packs) do
            namespaces[name] = true
        end
        namespaces.sf = true
    end
    for namespace in pairs(namespaces) do
        local entries = if namespace == "sf" or namespace == "sfsymbols" then aliases else self:_pack(namespace)
        if entries then
            for name in pairs(entries) do
                local id = namespace .. ":" .. name
                if id:lower():find(needle, 1, true) then
                    table.insert(list, id)
                end
            end
        end
    end
    table.sort(list)
    return list
end

function Registry.Create(
    self: Handle,
    parent: Instance,
    identifier: string | number,
    style: View.Style?
): (View.Handle?, string?)
    local descriptor, reason = self:Resolve(identifier)
    if not descriptor then
        return nil, reason
    end
    return View.new(parent, descriptor.Layers, style), nil
end

function Registry.CreateInterface(
    self: Handle,
    parent: Instance,
    identifier: string | number,
    color: Color3,
    size: number?,
    pixelAligned: boolean?
): GuiObject?
    if type(identifier) ~= "string" and type(identifier) ~= "number" then
        return nil
    end
    local descriptor = self:Resolve(identifier)
    if not descriptor then
        return nil
    end
    if descriptor.Pack == "lucide" then
        local native = raster(parent, descriptor.Id, color, size or 16, pixelAligned)
        if native then
            return native
        end
    end
    local icon = View.new(parent, descriptor.Layers, { Size = size or 16, Color = color })
    -- Match the whole-pixel origin of raster icons in 25 px navigation tiles.
    local aligned = pixelAligned and (size or 16) == 16
    icon.Frame.AnchorPoint = if aligned then Vector2.zero else Vector2.new(0.5, 0.5)
    icon.Frame.Position = if aligned then UDim2.fromOffset(4, 4) else UDim2.fromScale(0.5, 0.5)
    local fallback = drawSymbol(icon.Frame, descriptor.Id, color, size)
        or drawSymbol(icon.Frame, "Placeholder", color, size)
    if fallback then
        local function loaded()
            local ready = true
            for _, child in ipairs(icon.Frame:GetChildren()) do
                if child:IsA("ImageLabel") and not child.IsLoaded then
                    ready = false
                    break
                end
            end
            fallback.Visible = not ready
            for _, child in ipairs(icon.Frame:GetChildren()) do
                if child:IsA("ImageLabel") then
                    child.Visible = ready
                end
            end
        end
        for _, child in ipairs(icon.Frame:GetChildren()) do
            if child:IsA("ImageLabel") then
                child:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
            end
        end
        loaded()
    end
    return icon.Frame
end

return Registry
