local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local C = UI.Color

local Navigation = {}
Navigation.__index = Navigation
local Category = {}
Category.__index = Category

export type GroupOptions = {
    Title: string?,
    Label: boolean?,
    Divider: boolean?,
    Spacing: number?,
    Icon: (string | number)?,
    Order: number?,
    Hidden: boolean?,
    Description: string?,
}

local compactRow, compactGap = 36, 2
local railInset, bottomInset = 16, 8

function Navigation:LandscapeMetrics(height, search)
    local count = self.VisibleCount or 0
    local fullTop = if search then 148 else 122
    local compactTop = if search then 81 else 49
    local tabsTop = if search then 41 else 8
    local function listHeight(rows, itemHeight, gap)
        return rows * itemHeight + math.max(0, rows - 1) * gap
    end
    local fullHeight = fullTop + listHeight(count, 44, 4) + railInset + bottomInset
    local fittingHeight = listHeight(math.min(count, 5), compactRow, compactGap) + railInset + bottomInset
    local minimum = tabsTop + fittingHeight
    local condensed = height < fullHeight
    local tabsOnly = condensed and height < compactTop + fittingHeight
    local top = if tabsOnly then tabsTop elseif condensed then compactTop else fullTop
    return minimum, condensed, top, if condensed then compactGap else 4, tabsOnly
end

function Navigation:Reveal(tab)
    if not tab or not tab.Button.Visible then
        return
    end
    Navigation.RevealButton(self.Window, self.Window.Nav, tab.Button, self.Window.HorizontalNavigation)
end

function Navigation.RevealButton(window, list, button, horizontal)
    local axis = if horizontal then "X" else "Y"
    local view = list.AbsoluteWindowSize[axis]
    local maximum = list.AbsoluteCanvasSize[axis] - view
    if not list.Visible or view <= 0 or maximum <= 0 then
        return
    end
    local scale = window.Geometry and window.Geometry.Scale.Scale or 1
    local top = (button.AbsolutePosition[axis] - list.AbsolutePosition[axis]) / scale
    local bottom = top + button.AbsoluteSize[axis] / scale
    local offset = list.CanvasPosition
    if top < 0 or bottom > view then
        local delta = if top < 0 then top else bottom - view
        local nextOffset = math.clamp(offset[axis] + delta, 0, maximum)
        list.CanvasPosition = if horizontal then Vector2.new(nextOffset, 0) else Vector2.new(0, nextOffset)
    end
end

local function ordered(items)
    local result = table.clone(items)
    table.sort(result, function(a, b)
        if a.Pinned ~= b.Pinned then
            return a.Pinned == true
        end
        if a.Order ~= b.Order then
            return a.Order < b.Order
        end
        return a.Sequence < b.Sequence
    end)
    return result
end

function Navigation.new(window, options)
    local iconLayout = options.IconLayout or "Aligned"
    assert(
        iconLayout == "Aligned" or iconLayout == "Individual" or iconLayout == "None",
        "Invalid navigation IconLayout"
    )
    local groupSpacing = if options.GroupSpacing == nil then 9 else options.GroupSpacing
    assert(
        type(groupSpacing) == "number" and groupSpacing >= 0 and groupSpacing <= 48,
        "Invalid navigation GroupSpacing"
    )
    return setmetatable({
        Window = window,
        Entries = {},
        Sequence = 0,
        Query = "",
        IconLayout = iconLayout,
        GroupSpacing = groupSpacing,
    }, Navigation)
end

function Navigation:Validate(parent, options, group)
    assert(not self.Window.Scope.closed, "Window is destroyed")
    assert(parent == nil or (parent.Window == self.Window and not parent.Scope.closed), "Invalid navigation parent")
    assert(
        type(options) == "table"
            and ((group and options.Title == nil) or (type(options.Title) == "string" and options.Title ~= "")),
        "Expected navigation Title"
    )
    assert(
        options.Order == nil or (type(options.Order) == "number" and math.abs(options.Order) < math.huge),
        "Invalid navigation order"
    )
    assert(options.Description == nil or type(options.Description) == "string", "Expected navigation Description")
    assert(
        options.Icon == nil or type(options.Icon) == "string" or type(options.Icon) == "number",
        "Invalid navigation icon"
    )
end

function Navigation:Add(item, parent, options)
    self.Sequence += 1
    item.Sequence = self.Sequence
    item.Order = options.Order or self.Sequence
    item.Pinned = options.Pinned == true
    item.Hidden = options.Hidden == true
    item.Disabled = options.Disabled == true
    item.Description = options.Description
    item.ParentEntry = parent
    item.Children = {}
    local list = if parent then parent.Children else self.Entries
    table.insert(list, item)
    item.Scope:Give(function()
        local index = table.find(list, item)
        if index then
            table.remove(list, index)
        end
        if not self.Window.Scope.closed then
            self:Refresh()
        end
    end)
    self:Refresh()
end

function Navigation:Available(tab)
    if tab.Scope.closed then
        return false
    end
    local entry = tab
    while entry do
        if entry.Hidden or entry.Disabled then
            return false
        end
        entry = entry.ParentEntry
    end
    return true
end

function Navigation:Refresh()
    local order, visibleCount = 0, 0
    local first, visibleFirst
    local rows, hasIcons = {}, false
    local query = self.Query
    local function matches(item)
        return item.Title:lower():find(query, 1, true) ~= nil
            or (item.Description and item.Description:lower():find(query, 1, true) ~= nil)
    end
    local function visit(list, depth, hidden, disabled, folded, ancestorMatches)
        local found = false
        for _, item in ipairs(ordered(list)) do
            order += 1
            local index = order
            local unavailable = hidden or item.Hidden or item.Scope.closed
            local inactive = disabled or item.Disabled
            local match = query == "" or ancestorMatches or matches(item)
            local childMatch = visit(
                item.Children,
                depth + (if item.IsGroup then 0 else 1),
                unavailable,
                inactive,
                folded or item.Collapsed,
                match
            )
            local visible = not unavailable and (if query == "" then not folded else match or childMatch)
            local button = item.Button
            if item.IsGroup then
                item.Layout(
                    index,
                    visible and childMatch,
                    self.Window.HorizontalNavigation,
                    self.Window.CondensedSidebar
                )
                found = found or (visible and childMatch)
                continue
            end
            if visible then
                visibleCount += 1
                hasIcons = hasIcons or item.HasIcon == true
            end
            button.LayoutOrder = index
            button.Size = if self.Window.HorizontalNavigation
                then UDim2.fromOffset(
                    math.clamp(#item.Title * 9 + (if item.HasIcon or hasIcons then 61 else 36), 92, 210),
                    40
                )
                else UDim2.new(
                    1,
                    0,
                    0,
                    if self.Window.CondensedSidebar
                        then compactRow
                        elseif item.IsCategory then 32
                        elseif self.Window.LandscapeSidebar or self.Window.Geometry.Tablet then UI.Metrics.Touch
                        else 43
                )
            button.Visible = visible
            button.Interactable = not inactive
            button.Selectable = visible and not inactive
            table.insert(rows, { Item = item, Depth = depth })
            if item.Paint then
                item.Paint()
            end
            if not item.IsCategory and not unavailable and not inactive then
                if not first or index < first.Button.LayoutOrder then
                    first = item
                end
                if visible and (not visibleFirst or index < visibleFirst.Button.LayoutOrder) then
                    visibleFirst = item
                end
            end
            found = found or (not unavailable and (match or childMatch))
        end
        return found
    end
    visit(self.Entries, 0, false, false, false, false)
    local aligned = hasIcons and self.IconLayout == "Aligned"
    for _, row in ipairs(rows) do
        row.Item.UpdateIndent(if self.Window.HorizontalNavigation then 0 else math.min(row.Depth, 4) * 9, aligned)
    end
    -- Base the narrow rail on real entries, never on transient search results.
    local count = #self.Entries
    local narrow
    if count > 0 and count <= 3 then
        narrow = if count == 1 then 178 else 204
        for _, item in ipairs(self.Entries) do
            if
                item.IsCategory
                or item.IsGroup
                or #item.Children > 0
                or #item.Title > (if count == 1 then 10 else 12)
            then
                narrow = nil
                break
            end
        end
    end
    local widthChanged = narrow ~= self.NarrowWidth
    self.NarrowWidth = narrow
    if self.VisibleCount ~= visibleCount or widthChanged then
        self.VisibleCount = visibleCount
        if self.Window.LandscapeSidebar and self.Window.Geometry then
            self.Window.Geometry:Layout()
        elseif widthChanged and self.Window.Geometry then
            self.Window.Relayout(self.Window.Compact, false)
        end
    end
    if self.Window.Active and not self:Available(self.Window.Active) then
        self.Window:_show(nil)
    end
    if not self.Window.Active and (visibleFirst or first) then
        self.Window:SelectTab(visibleFirst or first)
    end
end

function Navigation:CreateGroup(parent, supplied: GroupOptions?)
    local options: GroupOptions = supplied or {}
    self:Validate(parent, options, true)
    local window, scope = self.Window, Scope.new()
    local group =
        setmetatable({ Window = window, Scope = scope, Title = options.Title or "", IsGroup = true }, Category)
    local label, divider, icon, frame
    local showLabel = options.Label ~= false and options.Title ~= nil
    local spacing = if options.Spacing == nil then self.GroupSpacing else options.Spacing
    assert(type(spacing) == "number" and spacing >= 0 and spacing <= 48, "Invalid group Spacing")
    assert(options.Label == nil or type(options.Label) == "boolean", "Invalid group Label")
    assert(options.Divider == nil or type(options.Divider) == "boolean", "Invalid group Divider")
    if showLabel or options.Divider or spacing > 0 or (options.Icon and self.IconLayout ~= "None") then
        frame = UI.Frame(window.Nav, 0, 0, 0, 0)
        frame.Name = if showLabel then group.Title .. " Group" else "NavigationGroup"
        if options.Divider then
            divider = UI.Frame(frame, 0, 0, 0, 1, C.Rule)
            divider.Name = "GroupDivider"
        end
        if showLabel then
            label = UI.Label(frame, group.Title, 0, 0, 0, 18, 13, C.Muted)
            label.FontFace = UI.Medium
            label.TextTruncate = Enum.TextTruncate.AtEnd
        end
        if options.Icon and self.IconLayout ~= "None" then
            icon = window.Icons:CreateInterface(frame, options.Icon, C.Muted, 14)
        end
        local function paint()
            if label then
                label.TextColor3 = window.Theme:Color("Muted", C.Muted)
            end
            if divider then
                divider.BackgroundColor3 = window.Theme:Color("Separator", C.Rule)
            end
            UI.TintIcon(icon, window.Theme:Color("MutedIcon", window.Theme:Color("Muted", C.Muted)))
        end
        window.Theme:BindColors(scope, { Muted = true, MutedIcon = true, Separator = true }, paint)
        paint()
        scope:Give(function()
            frame:Destroy()
        end)
    end
    function group.Layout(order, shown, horizontal, condensed)
        if not frame then
            return
        end
        local gap = if condensed then math.min(spacing, 4) else spacing
        local headerHeight = if label or icon then 18 else 0
        local offset = 8 + gap
        frame.LayoutOrder = order
        frame.Visible = shown and (label ~= nil or divider ~= nil or icon ~= nil or gap > 0)
        if horizontal then
            local width = offset
                + (if label then math.clamp(#group.Title * 7 + 12, 50, 128) else 0)
                + (if icon then 20 else 0)
            frame.Size = UDim2.fromOffset(width, 40)
            if divider then
                divider.Position = UDim2.fromOffset(gap, 8)
                divider.Size = UDim2.fromOffset(1, 24)
            end
            if label then
                label.Position = UDim2.fromOffset(offset + (if icon then 20 else 0), 11)
                label.Size = UDim2.new(1, -offset - (if icon then 20 else 0), 0, 18)
            end
            if icon then
                icon.Position = UDim2.fromOffset(offset + 7, 20)
            end
        else
            local y = gap + (if divider then 6 else 0)
            frame.Size = UDim2.new(1, 0, 0, y + headerHeight)
            if divider then
                divider.Position = UDim2.fromOffset(9, gap)
                divider.Size = UDim2.new(1, -18, 0, 1)
            end
            if label then
                local x = if icon then 29 else 11
                label.Position = UDim2.fromOffset(x, y)
                label.Size = UDim2.new(1, -x - 8, 0, 18)
            end
            if icon then
                icon.Position = UDim2.fromOffset(17, y + 9)
            end
        end
    end
    local owner = if parent then parent.Scope else window.Scope
    owner:Own(scope)
    self:Add(group, parent, options)
    return group
end

function Navigation:CreateCategory(parent, options)
    self:Validate(parent, options)
    local window = self.Window
    local category = setmetatable({
        Title = options.Title,
        IsCategory = true,
        Collapsed = options.Collapsed == true,
        Window = window,
        Scope = Scope.new(),
    }, Category)
    local button = UI.Button(category.Scope, window.Nav, "", function()
        category:SetCollapsed(not category.Collapsed)
    end, 1, 32)
    button.Name = options.Title
    button.Size = UDim2.new(1, 0, 0, 32)
    button.BackgroundTransparency = 1
    category.Button = button
    local label = UI.Label(button, options.Title, 12, 0, 1, 32, 14, C.Muted)
    label.FontFace = UI.Medium
    label.TextTruncate = Enum.TextTruncate.AtEnd
    local arrow = UI.Frame(button, 0, 0, 19, 19)
    arrow.Position = UDim2.new(1, -26, 0, 7)
    local glyph = window.Icons:CreateInterface(arrow, "lucide:chevron-down", C.Muted)
    local iconTile
    local icon
    if options.Icon and self.IconLayout ~= "None" then
        iconTile = UI.Frame(button, 12, 8, 16, 16)
        icon = window.Icons:CreateInterface(iconTile, options.Icon, C.Muted)
        if not icon then
            iconTile:Destroy()
            iconTile = nil
        end
    end
    category.HasIcon = icon ~= nil
    category.UpdateIndent = function(indent, aligned)
        local left = indent + (if iconTile or aligned then 42 else 12)
        if iconTile then
            iconTile.Position = UDim2.fromOffset(indent + 12, 8)
        end
        label.Position = UDim2.fromOffset(left, 0)
        label.Size = UDim2.new(1, -left - 30, 0, 32)
    end
    category.Paint = function()
        if glyph then
            glyph.Rotation = if category.Collapsed then -90 else 0
        end
        local color = window.Theme:Color("Muted", C.Muted)
        label.TextColor3 = color
        label.TextTransparency = if button.Interactable then 0 else 0.42
        local iconColor = window.Theme:Color("MutedIcon", color)
        UI.TintIcon(icon, iconColor, label.TextTransparency)
        UI.TintIcon(glyph, iconColor, label.TextTransparency)
    end
    window.Theme:BindColors(category.Scope, { Muted = true, MutedIcon = true }, category.Paint)
    category.Scope:Give(function()
        button:Destroy()
    end)
    local owner = if parent then parent.Scope else window.Scope
    owner:Own(category.Scope)
    self:Add(category, parent, options)
    return category
end

function Category:SetCollapsed(collapsed)
    assert(type(collapsed) == "boolean", "Expected collapsed state")
    if not self.Scope.closed and not self.IsGroup then
        self.Collapsed = collapsed
        self.Window.Navigation:Refresh()
    end
end

function Category:CreateCategory(options)
    return self.Window.Navigation:CreateCategory(self, options)
end

function Category:CreateTab(options)
    return self.Window:_createTab(options, self)
end

function Category:CreateGroup(options)
    return self.Window.Navigation:CreateGroup(self, options)
end

function Category:SetVisible(visible)
    assert(type(visible) == "boolean", "Expected visible state")
    if not self.Scope.closed then
        self.Hidden = not visible
        self.Window.Navigation:Refresh()
    end
end

function Category:SetOrder(order)
    assert(type(order) == "number" and math.abs(order) < math.huge, "Invalid navigation order")
    if not self.Scope.closed then
        self.Order = order
        self.Window.Navigation:Refresh()
    end
end

function Category:Destroy()
    self.Scope:Destroy()
end

return Navigation
