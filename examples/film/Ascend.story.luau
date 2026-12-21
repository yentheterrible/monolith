local K = require(game:GetService("ReplicatedStorage").FilmKit)
local box, text = K.box, K.text
local gold, ink, muted = "EDCE90", "F6F4FA", "C5C1D1"
local button = K.buttons(gold)
local tiers = { Legendary = gold, Epic = "CBA7FF", Rare = "89BFFB", Uncommon = "81D7B5" }
local inventory = {
    {
        "Blades",
        "sword",
        "Longsword",
        {
            { "Vesper Edge", "Epic", 86, 24, 16 },
            { "Dawnbringer", "Legendary", 104, 30, 12 },
            { "Rimefang", "Rare", 78, 18, 19 },
            { "Keeper’s Oath", "Epic", 93, 27, 14 },
            { "Bramblethorn", "Uncommon", 65, 14, 23 },
            { "Hollow Star", "Rare", 72, 19, 18 },
        },
    },
    {
        "Armor",
        "shield",
        "Chestplate",
        {
            { "Frostweave", "Rare", 68, 32, 15 },
            { "Violet Mantle", "Epic", 74, 48, 12 },
            { "Sunward Plate", "Legendary", 92, 56, 9 },
            { "Nightguard", "Epic", 78, 43, 13 },
            { "Wildwood Mail", "Uncommon", 57, 34, 20 },
            { "Ivory Vest", "Rare", 64, 38, 18 },
        },
    },
    {
        "Charms",
        "gem",
        "Talisman",
        {
            { "River Pearl", "Rare", 14, 28, 22 },
            { "Ember Seal", "Epic", 28, 36, 24 },
            { "Starfall", "Legendary", 41, 38, 21 },
            { "Moss Agate", "Uncommon", 12, 20, 27 },
            { "Moon Shard", "Epic", 18, 32, 30 },
            { "Frost Prism", "Rare", 19, 29, 25 },
        },
    },
}
return {
    controls = { Matte = "1B1B21", Second = false, Detail = false, Isolate = false, Replay = false },
    story = function(props)
        local win, p = K.window(props, "Ascend", 900, 560, "Midnight", "181324", gold, "292137", "383048", {
            Navigation = { Mode = "Sidebar", SidebarWidth = 186, GroupSpacing = 12 },
            Branding = { Title = "Ascend", Subtitle = "Season IV", BackgroundColor = Color3.fromHex("47354A") },
            Theme = {
                Window = Color3.fromHex("181820"),
                Sidebar = Color3.fromHex("262430"),
                Accent = Color3.fromHex(gold),
                Group = Color3.fromHex("2B2935"),
                Control = Color3.fromHex("393745"),
                Selected = Color3.fromHex("494154"),
                SelectedText = Color3.fromHex("FFF0CE"),
                Input = Color3.fromHex("2C2B38"),
                Inactive = Color3.fromHex("635F72"),
                Border = Color3.fromHex("554E66"),
                Separator = Color3.fromHex("484352"),
                Focus = Color3.fromHex(gold),
                Popup = Color3.fromHex("2F2C3A"),
                Hover = Color3.fromHex("494357"),
                Pressed = Color3.fromHex("585268"),
                Placeholder = Color3.fromHex("CDC7D9"),
                Muted = Color3.fromHex(muted),
                Icon = Color3.fromHex("DED7ED"),
            },
        })
        win.Brand.Title.FontFace = K.font("Regular", "AccanthisADFStd")
        win.Brand.Title.TextSize = 24
        local tabs, pages = {}, {}
        local group = win:CreateGroup({ Title = "Adventure" })
        for i, v in
            {
                { "Character", "house" },
                { "Inventory", "box" },
                { "Quests", "clipboard" },
                { "Travel", "compass" },
                { "Settings", "settings" },
            }
        do
            if i == 5 then
                group = win:CreateGroup({ Title = "System" })
            end
            local tab = group:CreateTab({ Title = v[1], Icon = "lucide:" .. v[2] })
            tabs[i] = tab
            pages[i] = K.page(win, p, tab, 214, 169, 664, 370)
        end
        local function icon(parent, id, x, y, s, color)
            return K.icon(win, parent, id, x, y, s, color or gold)
        end
        local header = box(p, 214, 72, 664, 79, "2B223B", 12)
        K.light(header, "41384D", "2E2B3B", "24232F")
        K.stroke(header, "53485F")
        K.light(win.Rail, "373344", "292633", "201F29")
        text(header, "42", 16, 11, 56, 37, 35, gold, "Bold", "Center")
        text(header, "LEVEL", 15, 48, 59, 18, 11, gold, "Bold", "Center")
        box(header, 86, 15, 1, 49, "51485A")
        text(header, "Elara", 105, 9, 160, 24, 19, ink, "Bold")
        text(header, "Ranger", 245, 10, 124, 24, 14, muted, "Medium", "Right")
        box(header, 105, 40, 264, 6, "50485A", 3)
        box(header, 105, 40, 198, 6, gold, 3)
        text(header, "9,450 / 12,600 XP", 105, 49, 264, 21, 15, ink)
        box(header, 396, 15, 1, 49, "51485A")
        for i, v in { { "Gold", "coins", "18,420" }, { "Session", "clock", "01:38:24" } } do
            local x = 420 + (i - 1) * 125
            icon(header, v[2], x, 16, 16)
            text(header, v[1], x + 23, 12, 87, 22, 14, muted, "Medium")
            text(header, v[3], x, 35, 104, 30, 21, ink, "Medium")
        end
        local page = pages[2]
        local search = K.search(page, 0, 0, 356, 34, "Search inventory", win.Theme:Color("Input"):ToHex(), ink, muted)
        icon(page, "search", 11, 9, 16, muted)
        local category, selected = 1, 2
        local equipped = { 1, 1, 1 }
        local buttons, rows = {}, {}
        local inspect = box(page, 374, 0, 290, 370, "2B233A", 12)
        K.stroke(inspect, "494355")
        K.light(inspect, "35303F", "2A2834", "23222D")
        local loadout = {}
        local function updateLoadout()
            for i, slot in loadout do
                local entry = inventory[i][4][equipped[i]]
                slot.name.Text = entry[1]
                slot.grade.Text = entry[2]
                slot.grade.TextColor3 = Color3.fromHex(tiers[entry[2]])
            end
        end
        local function draw()
            local data = inventory[category]
            local items = data[4]
            local item, previous = items[selected], items[equipped[category]]
            for i, b in buttons do
                b.BackgroundTransparency = if i == category then 0 else 1
                b.Caption.TextColor3 = Color3.fromHex(if i == category then "25192C" else muted)
                b.Caption.FontFace = K.font(if i == category then "Bold" else "Medium")
            end
            for _, row in rows do
                row:Destroy()
            end
            table.clear(rows)
            for i, v in items do
                if not string.find(string.lower(v[1]), string.lower(search.Text), 1, true) then
                    continue
                end
                local row = button(page, "Item" .. i, 0, 83 + #rows * 48, 356, 45, "3D364C", 9, function()
                    selected = i
                    draw()
                end)
                table.insert(rows, row)
                row.BackgroundTransparency = if selected == i then 0 else 1
                if selected == i then
                    box(row, 1, 9, 3, 27, gold, 2)
                end
                icon(row, data[2], 10, 12, 20, tiers[v[2]])
                text(row, v[1], 43, 2, 138, 23, 16, ink, "Medium")
                text(row, v[2], 43, 23, 158, 19, 13, tiers[v[2]])
                if equipped[category] == i then
                    icon(row, "check", 182, 13, 18, gold)
                    text(row, "Equipped", 204, 0, 70, 45, 14, gold, "Bold")
                end
                local stat = ({ "ATK", "DEF", "SPI" })[category]
                text(row, v[3] .. " " .. stat, 275, 0, 71, 45, 13, ink, "Medium", "Right")
            end
            if #rows == 0 then
                table.insert(rows, text(page, "No matching items", 6, 92, 340, 34, 16, muted))
            end
            for _, child in inspect:GetChildren() do
                if child:IsA("GuiObject") then
                    child:Destroy()
                end
            end
            text(inspect, item[2] .. "  •  " .. data[3], 18, 14, 254, 21, 14, tiers[item[2]], "Medium")
            text(inspect, item[1], 17, 34, 257, 41, 27, ink, "Regular", nil, "AccanthisADFStd")
            box(inspect, 18, 88, 254, 1, "484352")
            text(inspect, "Attributes", 18, 99, 141, 26, 16, ink, "Medium")
            text(inspect, "vs. equipped", 155, 100, 117, 24, 13, muted, nil, "Right")
            for i, title in
                ({
                    { "Attack", "Critical rate", "Agility" },
                    { "Defense", "Vitality", "Agility" },
                    {
                        "Spirit",
                        "Focus",
                        "Fortune",
                    },
                })[category]
            do
                local j = i + 2
                local delta = item[j] - previous[j]
                local suffix = if category == 1 and i == 2 then "%" else ""
                local y = 132 + (i - 1) * 41
                text(inspect, title, 18, y, 123, 32, 15, muted)
                text(inspect, item[j] .. suffix, 136, y, 68, 32, 16, ink, "Medium", "Right")
                text(
                    inspect,
                    if delta == 0 then "—" else string.format("%+d", delta) .. (if suffix == "%" then " pp" else ""),
                    205,
                    y,
                    67,
                    32,
                    15,
                    if delta > 0 then "8BE4C2" elseif delta < 0 then "FBA8AC" else muted,
                    "Medium",
                    "Right"
                )
                box(inspect, 18, y + 36, 254, 1, "403C4B")
            end
            local active = selected == equipped[category]
            text(
                inspect,
                if active then "Equipped in loadout 1" else "Replaces " .. previous[1],
                18,
                267,
                254,
                30,
                14,
                muted
            )
            local equip = button(inspect, "Equip", 18, 309, 254, 42, if active then "463853" else gold, 9, function()
                if equipped[category] == selected then
                    return
                end
                equipped[category] = selected
                updateLoadout()
                draw()
                win:Notify({
                    Title = item[1] .. " equipped",
                    Avoid = inspect:FindFirstChild("Equip"),
                    Description = "Loadout 1 updated",
                    Kind = "Success",
                    Duration = 2,
                })
            end)
            equip.Interactable = not active
            equip.Selectable = not active
            text(
                equip,
                if active then "Equipped" else "Equip " .. item[1],
                0,
                0,
                254,
                42,
                16,
                if active then ink else "2A1B25",
                "Bold",
                "Center"
            )
        end
        for i, v in inventory do
            local b = button(page, v[1], (i - 1) * 120, 42, 116, 32, gold, 7, function()
                category = i
                selected = 1
                search.Text = ""
                draw()
            end)
            text(b, v[1], 0, 0, 116, 32, 15, ink, "Medium", "Center")
            buttons[i] = b
        end
        search:GetPropertyChangedSignal("Text"):Connect(draw)
        draw()
        local quests = K.section(tabs[3], pages[3], 0, 0, 356)
        local tree = quests:TreeView({
            Title = "Quest journal",
            Current = "vault",
            Nodes = {
                {
                    Id = "main",
                    Title = "Story • The sunken city",
                    Children = {
                        { Id = "gate", Title = "✓  Open the eastern gate" },
                        { Id = "shards", Title = "✓  Collect three sigil shards" },
                        { Id = "vault", Title = "Next  ·  Return to the vault" },
                    },
                },
                {
                    Id = "hunt",
                    Title = "Bounties",
                    Children = { { Id = "wolves", Title = "Clear the mountain pass" } },
                },
                { Id = "daily", Title = "Daily requests", Children = { { Id = "ore", Title = "Deliver iron ore" } } },
            },
        })
        tree:SetExpanded("main", true)
        local tracker = K.section(tabs[3], pages[3], 374, 0, 290)
        tracker:Progress({ Title = "Story · 2 of 3 complete", Default = 2 / 3 })
        tracker:Progress({ Title = "Bounties", Default = 0.4 })
        tracker:Progress({ Title = "Daily requests", Default = 0.75 })
        local goal = pages[3]
        text(goal, "Return to the vault", 377, 191, 284, 32, 21, ink, "Medium")
        text(goal, "Take the sigils to the eastern gate.", 377, 225, 284, 26, 15, muted)
        icon(goal, "coins", 377, 265, 17)
        text(goal, "600 gold    •    1,250 XP", 404, 260, 245, 26, 15, gold, "Medium")
        local track = K.section(tabs[3], goal, 374, 300, 290)
        local tracking = track:Toggle({ Title = "Track story quest", Default = true })
        local travel = K.section(tabs[4], pages[4], 0, 0, 664)
        travel:ListBox({ Title = "Waypoints", Options = { "Moonfall", "Sunken city", "Eastern gate", "Old port" } })
        local dashboard = pages[1]
        local character = K.section(tabs[1], dashboard, 0, 119, 356)
        local equipment = box(dashboard, 0, 0, 356, 105, "2F2B39", 10)
        K.light(equipment, "393342", "2F2B39", "272531")
        text(equipment, "Loadout 1", 15, 10, 178, 26, 18, ink, "Bold")
        local change = button(equipment, "ChangeLoadout", 242, 9, 103, 29, "4B4359", 7, function()
            win:SelectTab(tabs[2])
        end)
        text(change, "Inventory", 0, 0, 103, 29, 14, gold, "Medium", "Center")
        local categoryLabel = text(equipment, "", 16, 49, 171, 34, 22, ink, "Bold")
        local gradeLabel = text(equipment, "", 181, 50, 158, 32, 15, gold, "Medium", "Right")
        local panel = box(dashboard, 374, 0, 290, 370, "2F2C3A", 11)
        K.light(panel, "383342", "2A2835", "23222C")
        icon(panel, "shield", 16, 15, 17)
        text(panel, "Equipped", 43, 9, 210, 30, 18, ink, "Bold")
        for i, data in inventory do
            local y = 42 + (i - 1) * 52
            local slot = button(panel, "Slot" .. i, 9, y, 272, 50, nil, 7, function()
                category = i
                selected = equipped[i]
                search.Text = ""
                draw()
                win:SelectTab(tabs[2])
            end)
            icon(slot, data[2], 8, 15, 19)
            loadout[i] = {
                name = text(slot, "", 39, 1, 221, 26, 16, ink, "Medium"),
                grade = text(slot, "", 39, 23, 180, 22, 14, muted),
            }
            icon(slot, "chevron-right", 246, 17, 14, muted)
        end
        box(panel, 15, 207, 260, 1, "4A4255")
        local questTitle = text(panel, "Tracked quest", 16, 219, 215, 24, 14, muted, "Medium")
        text(panel, "The sunken city", 16, 244, 260, 29, 20, ink, "Bold")
        local questLink = button(panel, "QuestLink", 15, 311, 260, 42, "423B50", 8, function()
            win:SelectTab(tabs[3])
        end)
        text(questLink, "Return to the vault", 13, 0, 220, 42, 15, gold, "Medium")
        icon(questLink, "chevron-right", 231, 14, 14, gold)
        box(panel, 16, 284, 212, 6, "565061", 3)
        box(panel, 16, 284, 141, 6, gold, 3)
        text(panel, "2/3", 229, 273, 43, 26, 14, gold, "Medium", "Right")
        updateLoadout()
        local function updateStats()
            questTitle.Text = if tracking:GetValue() then "Tracked quest" else "Story quest"
            local power = 0
            for i, data in inventory do
                power += data[4][equipped[i]][3]
            end
            categoryLabel.Text = power .. " power"
            gradeLabel.Text = "3 of 3 slots"
        end
        updateStats()
        win.Scope:Connect(dashboard:GetPropertyChangedSignal("Visible"), updateStats)
        character:DataTable({
            Title = "Ranger skills",
            Columns = { { Id = "name", Title = "Skill" }, { Id = "rank", Title = "Rank" } },
            Rows = { { name = "Tracking", rank = 8 }, { name = "Archery", rank = 12 }, { name = "Alchemy", rank = 4 } },
        })
        local settings = K.section(tabs[5], pages[5], 0, 0, 664):TabBox({ Title = "Preferences" })
        settings:CreateTab({ Title = "Journal" }):Toggle({ Title = "Track new quests", Default = true })
        settings:CreateTab({ Title = "Inventory" }):Toggle({ Title = "Compare equipment", Default = true })
        win:SelectTab(tabs[2])
        if props.controls.Second then
            win:SelectTab(tabs[1])
        end
        if props.controls.Detail then
            win:SelectTab(tabs[3])
        end
        K.isolate(props, win, inspect)
        return function()
            win:Destroy()
        end
    end,
}
