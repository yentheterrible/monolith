local UI = {}

function UI.Mount(Monolith, parent, showEditor)
    local window = Monolith.CreateWindow(parent, { Title = "Monolith", Subtitle = "Component library" })
    local components = window:CreateTab({ Title = "Components", Icon = "lucide:layout-grid" })
    local profiles = window:CreateTab({ Title = "Configuration", Icon = "lucide:folder-open" })
    local icons = window:CreateTab({ Title = "Icon catalog", Icon = "lucide:layers" })

    local appearance = components:Section({
        Title = "Appearance",
        Icon = "lucide:sun",
        Description = "Theme colors and interface settings.",
    })
    local accent = appearance:ColorPicker({
        Id = "accent",
        Title = "Accent color",
        Description = "Open the floating color editor.",
        Default = Color3.fromHex("72B4F1"),
        Presets = { "#72B4F1", "#78CDB3", "#E9EBF1", "#E3B882", "#A99BEB", "#EF98AA" },
        OnPreview = function(value)
            window.Title.TextColor3 = value.Color
        end,
        Callback = function(value)
            window.Title.TextColor3 = value.Color
        end,
    })
    local hints = appearance:Toggle({ Id = "hints", Title = "Keyboard hints", Default = true })
    local zoom = appearance:Slider({
        Id = "zoom",
        Title = "Text size",
        Description = "The page heading updates as you drag.",
        Min = 13,
        Max = 22,
        Default = 16,
        Callback = function(value)
            window.Title.TextSize = value
        end,
    })
    appearance:Dropdown({
        Id = "quality",
        Title = "Preview quality",
        Options = { "Draft", "Standard", "High" },
        Default = "Standard",
    })

    local input = components:Section({ Title = "Input & layout", Icon = "lucide:keyboard" })
    local shortcut = input:Keybind({
        Id = "shortcut",
        Title = "Open configuration",
        Default = "K",
        OnPressed = function()
            window:SelectTab(profiles)
        end,
    })
    local nested = input:Section({ Title = "Nested section", Description = "This group owns its own controls." })
    nested:NavigationRow({
        Title = "Browse icon catalogs",
        OnActivated = function()
            window:SelectTab(icons)
        end,
    })
    input:Container(function(parentFrame)
        local message = Instance.new("TextLabel")
        message.BackgroundTransparency = 1
        message.Size = UDim2.new(1, 0, 0, 24)
        message.Text = "Custom content can be any Roblox GUI object."
        message.TextSize = 14
        message.TextColor3 = Color3.fromHex("A9ADB6")
        message.TextXAlignment = Enum.TextXAlignment.Left
        message.Parent = parentFrame
    end)
    local stats = components:Section({ Title = "Statistics" })
    local metric =
        stats:Statistic({ Title = "Shortcuts", Value = shortcut:GetValue(), Description = "Current configuration key" })
    shortcut:OnChanged(function(value)
        metric.Value.Text = value
    end)
    hints:OnChanged(function(enabled)
        window.Forward.Symbol.Visible = enabled
    end)

    local settings = profiles:Section({
        Title = "Profiles",
        Icon = "lucide:folder-open",
        Description = "This showcase uses in-memory storage for this window.",
    })
    local name = settings:Input({ Title = "Profile name", Default = "My profile", MaxLength = 64 })
    local saved = settings:Dropdown({
        Title = "Saved profiles",
        Options = { "No saved profiles" },
        Disabled = true,
        Callback = function(selected)
            name:SetValue(selected)
        end,
    })
    local status
    local function announce(ok, reason, message)
        status.Value.Text = if ok then (message or "Done") else tostring(reason)
    end
    local function refreshProfiles()
        local names, reason = window.Profiles:List()
        if not names then
            announce(false, reason)
            return
        end
        local empty = #names == 0
        saved:SetOptions(if empty then { "No saved profiles" } else names, true)
        saved:SetDisabled(empty)
        if table.find(names, name:GetValue()) then
            saved:SetValue(name:GetValue(), true)
        end
    end
    local function updateProfiles(ok, reason)
        announce(ok, reason)
        if ok then
            refreshProfiles()
        end
    end
    settings:Button({
        Title = "Save current settings",
        Text = "Save",
        Callback = function()
            updateProfiles(window.Profiles:Save(name:GetValue()))
        end,
    })
    settings:Button({
        Title = "Load saved settings",
        Text = "Load",
        Callback = function()
            announce(window.Profiles:Load(name:GetValue()))
        end,
    })
    settings:Button({
        Title = "Delete saved profile",
        Text = "Delete",
        Callback = function()
            updateProfiles(window.Profiles:Delete(name:GetValue()))
        end,
    })
    local manage = profiles:Section({ Title = "Manage saved profiles" })
    local destination = manage:Input({ Title = "Destination name", Placeholder = "New profile name", MaxLength = 64 })
    manage:Button({
        Title = "Duplicate saved profile",
        Text = "Duplicate",
        Callback = function()
            updateProfiles(window.Profiles:Duplicate(name:GetValue(), destination:GetValue()))
        end,
    })
    manage:Button({
        Title = "Rename saved profile",
        Text = "Rename",
        Callback = function()
            local ok, reason = window.Profiles:Rename(name:GetValue(), destination:GetValue())
            if ok then
                name:SetValue(destination:GetValue())
            end
            updateProfiles(ok, reason)
        end,
    })
    manage:Button({
        Title = "Preview changes",
        Text = "Preview",
        Callback = function()
            local changes, reason = window.Profiles:Preview(name:GetValue())
            if not changes then
                announce(false, reason)
                return
            end
            local names = {}
            for index, change in ipairs(changes) do
                if index > 4 then
                    table.insert(names, "…")
                    break
                end
                table.insert(names, change.Id)
            end
            local content = if #changes == 0 then "No settings would change" else table.concat(names, ", ")
            window:Dialog({ Title = "Saved profile changes", Description = content })
        end,
    })
    local io = profiles:Section({
        Title = "Configuration JSON",
        Description = "Copy or paste using the system shortcuts in this field.",
    })
    local source = io:Input({ Title = "JSON", MaxLength = 262144, Width = 230 })
    io:Button({
        Title = "Export to field",
        Text = "Export",
        Callback = function()
            source:SetValue(window.Profiles:Export())
        end,
    })
    io:Button({
        Title = "Import from field",
        Text = "Import",
        Callback = function()
            announce(window.Profiles:Import(source:GetValue()))
        end,
    })
    status = profiles:Section({ Title = "Status" }):Statistic({ Title = "Operation result", Value = "Ready" })
    refreshProfiles()

    local catalog = icons:Section({
        Title = "Icon catalog",
        Icon = "lucide:layers",
        Description = "Search any registered name or namespace. Results are paged.",
    })
    local pack =
        catalog:Dropdown({ Title = "Catalog", Options = { "all", "lucide", "solar", "gravity", "craft", "sf" } })
    local query = catalog:Input({ Title = "Search names", Placeholder = "palette, search, craft: …", MaxLength = 90 })
    local result = catalog:Statistic({ Title = "Matches", Value = "0" })
    local output = icons:Section({ Title = "Results" })
    local rows = {}
    local currentPage = 1
    local function populate(reset, offset)
        if reset then
            currentPage = 1
        end
        local group = if pack:GetValue() == "all" then nil else pack:GetValue()
        local matches = window.Icons:List(query:GetValue(), group)
        local pages = math.max(1, math.ceil(#matches / 9))
        currentPage = math.clamp(currentPage + (offset or 0), 1, pages)
        result.Value.Text = tostring(#matches) .. "  ·  " .. currentPage .. "/" .. pages
        for _, old in ipairs(rows) do
            old.Root:Destroy()
        end
        table.clear(rows)
        for index = (currentPage - 1) * 9 + 1, math.min(currentPage * 9, #matches) do
            table.insert(rows, output:Row({ Title = matches[index], Icon = matches[index] }))
        end
    end
    pack:OnChanged(function()
        populate(true)
    end)
    query:OnChanged(function()
        populate(true)
    end)
    catalog:Button({
        Title = "Previous icon results",
        Text = "Previous",
        Callback = function()
            populate(false, -1)
        end,
    })
    catalog:Button({
        Title = "Next icon results",
        Text = "Next",
        Callback = function()
            populate(false, 1)
        end,
    })
    populate(true)

    if showEditor then
        accent:Open()
    end
    return window, { Color = accent, Slider = zoom, Keybind = shortcut }
end

return UI
