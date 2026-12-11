--!strict

return table.freeze({
    Version = "0.1.0-dev",
    Icons = require(script.Icons),
    Components = require(script.Components),
    CreateWindow = require(script.Runtime.Window).new,
    MemoryStorage = require(script.Runtime.Profiles).Memory,
    SetAppearanceDefaults = require(script.Runtime.Appearance).SetDefaults,
})
