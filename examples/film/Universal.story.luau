local K = require(game:GetService("ReplicatedStorage").FilmKit)
local text, box = K.text, K.box
local ink, muted, blue = "1C2534", "555F72", "355CB6"
local button = K.buttons(blue)
local roster = {
    { "Rowan Bell", "rowan", "Host", "RB", "D6E6FF" },
    { "Mira Chen", "mirage", "Editor", "MC", "E7DBFF" },
    { "Jonas Li", "juniper", "Editor", "JL", "F6E1CB" },
    { "Ada Hayes", "aday", "Player", "AH", "D0EDE4" },
    { "Theo Reed", "reed", "Player", "TR", "F2D8DE" },
    { "Leah Cole", "leah", "Player", "LC", "DCE6F6" },
    { "Ezra Gray", "egray", "Guest", "EG", "E2E4EA" },
    { "Nina Ford", "nina", "Guest", "NF", "D5ECEF" },
}
return {
    controls = { Matte = "D1D5DE", Second = false, Detail = false, Applied = false, Isolate = false, Replay = false },
    story = function(props)
        local win, p = K.window(props, "Universal", 680, 480, "Light", "F4F5F8", blue, "FFFFFF", "E0E6F1", {
            WindowControls = { Style = "Minimal" },
            Theme = {
                Separator = Color3.fromHex("CBD1DD"),
                Control = Color3.fromHex("E9EDF4"),
                Border = Color3.fromHex("A3AFC1"),
                Inactive = Color3.fromHex("8893A4"),
                Selected = Color3.fromHex("D9E7FF"),
                Hover = Color3.fromHex("DCE6F7"),
                Pressed = Color3.fromHex("C7D7EE"),
            },
        })
        local tab = win:CreateTab({ Title = "Roster" })
        win.Title.Visible = false
        K.mark(p, "Universal", 18, 13, 31)
        text(p, "Universal", 57, 8, 118, 40, 21, ink, "Bold")
        local search = K.search(p, 184, 11, 234, 34, "Search players", "FFFFFF", ink, muted)
        K.light(win.Root, "FAFBFF", "EDF0F6", "E1E6F0", 112)
        K.icon(win, p, "search", 194, 20, 16, muted)
        local launch = button(p, "Commands", 431, 11, 136, 34, "DFE6F3", 8, function()
            win.CommandPalette:Open()
        end)
        K.icon(win, launch, "command", 11, 8, 18, blue)
        text(launch, "Commands", 37, 0, 106, 34, 16, blue, "Medium")
        local left = box(p, 17, 72, 351, 391, "FFFFFF", 12)
        K.stroke(left, "CBD2DF")
        K.light(left, "FFFFFF", "FFFFFF", "F4F6FB")
        K.light(launch, "E6EEFF", "D8E5FF", "D0DEF9")
        local quantity = text(left, "Players   /   8", 14, 0, 200, 40, 17, ink, "Bold")
        text(left, "Role", 220, 0, 112, 40, 14, muted, nil, "Right")
        box(left, 12, 40, 327, 1, "DFE4EF")
        local right = box(p, 385, 72, 278, 391)
        local selected = 2
        local title = text(right, "", 64, 1, 164, 28, 19, ink, "Bold")
        local handle = text(right, "", 64, 29, 164, 20, 14, muted)
        local portrait = box(right, 0, 0, 51, 51, "FFFFFF", 26)
        local initials = text(portrait, "", 0, 0, 51, 51, 20, ink, "Medium", "Center")
        local roles = {
            Host = { "674B94", "EDE6FB" },
            Editor = { "215993", "E2EFFC" },
            Player = { "26634C", "E0F3EB" },
            Guest = { "545C6A", "ECEFF3" },
        }
        local function avatar(player)
            local v = roster[player]
            title.Text = v[1]
            handle.Text = "@" .. v[2]
            initials.Text = v[4]
            portrait.BackgroundColor3 = Color3.fromHex(v[5])
        end
        local selection = Color3.fromHex("DCE8FF")
        local function selectionFill()
            -- Limit pigment under dark roster labels, including custom saved colors.
            return selection:Lerp(Color3.new(1, 1, 1), 0.48)
        end
        local names = true
        local rows = {}
        local function refresh()
            for _, row in rows do
                row:Destroy()
            end
            table.clear(rows)
            avatar(selected)
            handle.Visible = names
            for i, v in roster do
                if
                    not string.find(
                        string.lower(table.concat({ v[1], v[2], v[3] }, " ")),
                        string.lower(search.Text),
                        1,
                        true
                    )
                then
                    continue
                end
                local b = button(left, "Player" .. i, 6, 46 + #rows * 43, 339, 41, "DCE8FF", 8, function()
                    selected = i
                    refresh()
                end)
                table.insert(rows, b)
                b.BackgroundColor3 = selectionFill()
                b.BackgroundTransparency = if selected == i then 0 else 1
                local disc = box(b, 8, 5, 31, 31, v[5], 16)
                text(disc, v[4], 0, 0, 31, 31, 13, ink, "Medium", "Center")
                text(b, v[1], 51, 0, 172, 41, 16, if selected == i then blue else ink, "Medium")
                if selected == i then
                    box(b, 0, 9, 3, 23, blue, 2)
                end
                local role = roles[v[3]]
                local tag = box(b, 263, 9, 67, 23, role[2], 6)
                text(tag, v[3], 0, 0, 67, 23, 13, role[1], "Medium", "Center")
            end
            quantity.Text = "Players   /   " .. #rows
            if #rows == 0 then
                table.insert(rows, text(left, "No players found", 20, 54, 290, 32, 16, muted))
            end
        end
        refresh()
        search:GetPropertyChangedSignal("Text"):Connect(refresh)
        local function changeRole()
            local member = roster[selected]
            win:Dialog({
                Title = "Change access?",
                Description = "Change " .. member[1] .. " from " .. member[3] .. " to Player for this session?",
                Actions = {
                    { Id = "cancel", Title = "Cancel" },
                    {
                        Id = "ok",
                        Title = "Set player role",
                        Callback = function()
                            member[3] = "Player"
                            refresh()
                        end,
                    },
                },
            })
        end
        local menu
        menu = button(right, "More", 237, 7, 40, 36, "E5E9F1", 8, function()
            win:OpenContextMenu(menu, {
                Actions = {
                    {
                        Title = "Find by username",
                        Callback = function()
                            search.Text = roster[selected][2]
                        end,
                    },
                    {
                        Title = "Change role to Player",
                        Disabled = roster[selected][3] == "Player",
                        Callback = changeRole,
                    },
                    {
                        Title = "Clear search",
                        Callback = function()
                            search.Text = ""
                        end,
                    },
                },
            })
        end)
        K.icon(win, menu, "ellipsis", 10, 8, 20, ink)
        text(right, "Roster profile", 1, 68, 241, 25, 16, ink, "Medium")
        local profile = K.section(tab, right, 0, 146, 278)
        local current = "Studio"
        local label
        local function switch(name)
            assert(win.Profiles:Load(name))
            current = name
            label.Text = name
            win:Notify({
                Title = name .. " profile applied",
                Description = "Roster preferences updated",
                Kind = "Success",
                Duration = 2,
            })
        end
        local profileButton
        local function openProfiles()
            win:OpenContextMenu(profileButton, {
                Actions = {
                    {
                        Title = "Studio",
                        Selected = current == "Studio",
                        Disabled = current == "Studio",
                        Callback = function()
                            switch("Studio")
                        end,
                    },
                    {
                        Title = "Focus",
                        Selected = current == "Focus",
                        Disabled = current == "Focus",
                        Callback = function()
                            switch("Focus")
                        end,
                    },
                },
            })
        end
        profileButton = button(right, "Profile", 0, 99, 278, 39, "FFFFFF", 9, openProfiles)
        K.light(profileButton, "FFFFFF", "FCFDFF", "F1F4FC")
        label = text(profileButton, current, 14, 0, 210, 39, 16, blue, "Medium")
        K.icon(win, profileButton, "chevron-down", 246, 12, 16, muted)

        local toggle = profile:Toggle({ Title = "Activity alerts", Id = "alerts", Default = true })
        profile:Keybind({
            Title = "Commands",
            Id = "open",
            Persist = false,
            Default = Enum.KeyCode.K,
            OnPressed = function()
                win.CommandPalette:Open()
            end,
        })
        text(right, "Appearance", 1, 243, 238, 24, 16, ink, "Medium")
        local style = K.section(tab, right, 0, 275, 278)
        style:ColorPicker({
            Title = "Selection",
            Id = "tint",
            Persist = false,
            Default = Color3.fromHex("DCE8FF"),
            Callback = function(v)
                selection = v.Color
                for _, b in rows do
                    b.BackgroundColor3 = selectionFill()
                end
            end,
        })
        local compact = style:Toggle({
            Title = "Username in details",
            Id = "names",
            Default = false,
            Callback = function(value)
                names = value
                handle.Visible = value
            end,
        })
        compact:SetValue(true)
        assert(win.Profiles:Save("Studio"))
        toggle:SetValue(false)
        compact:SetValue(false)
        assert(win.Profiles:Save("Focus"))
        assert(win.Profiles:Load("Studio"))
        local palette = win.CommandPalette
        for _, name in { "Focus", "Studio" } do
            palette:Register({
                Id = "apply" .. name,
                Title = "Apply " .. name .. " profile",
                Category = "Profiles",
                Description = if name == "Focus"
                    then "Mute roster alerts and hide the detail username."
                    else "Show roster alerts and the detail username.",
                Callback = function()
                    switch(name)
                end,
            })
        end
        palette:Register({
            Id = "clear",
            Title = "Clear roster search",
            Category = "Roster",
            Description = "Show all players in this session.",
            Callback = function()
                search.Text = ""
            end,
        })
        palette:Register({
            Id = "access",
            Title = "Change player access",
            Category = "Roster",
            Description = "Review the selected player’s role.",
            Callback = changeRole,
        })
        if props.controls.Second then
            openProfiles()
        end
        if props.controls.Applied then
            switch("Focus")
        end
        if props.controls.Detail then
            assert(palette:Open())
            if K.plate(props) then
                -- Retain the dimming inside the composited window only.
                win.Overlay.CommandPaletteShield.BackgroundTransparency = 1
                local shade = box(win.Root, 0, 0, 680, 480, "000000", 10)
                shade.BackgroundTransparency = 0.55
                shade.ZIndex = 29
            end
        end
        K.isolate(props, win, left)
        return function()
            win:Destroy()
        end
    end,
}
