--!strict

return table.freeze({
    Icons = require(script.Icons),
    Components = require(script.Components),
    CreateWindow = require(script.Runtime.Window).new,
    MemoryStorage = require(script.Runtime.Profiles).Memory,
})
