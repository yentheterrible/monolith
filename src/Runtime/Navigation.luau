local Scope = require(script.Parent.Scope)
local UI = require(script.Parent.UI)
local C = UI.Color

local Navigation = {}
Navigation.__index = Navigation
local Category = {}
Category.__index = Category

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
    local list, button = self.Window.Nav, tab.Button
    local view = list.AbsoluteWindowSize.Y
    local maximum = list.AbsoluteCanvasSize.Y - view
    if not list.Visible or view <= 0 or maximum <= 0 or self.Window.HorizontalNavigation then
        return
    end
    local scale = self.Window.Geometry and self.Window.Geometry.Scale.Scale or 1
    local top = (button.AbsolutePosition.Y - list.AbsolutePosition.Y) / scale
    local bottom = top + button.AbsoluteSize.Y / scale
    local offset = list.CanvasPosition
    if top < 0 or bottom > view then
        local delta = if top < 0 then top else bottom - view
        list.CanvasPosition = Vector2.new(offset.X, math.clamp(offset.Y + delta, 0, maximum))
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

function Navigation.new(window)
    return setmetatable({ Window = window, Entries = {}, Sequence = 0, Query = "" }, Navigation)
end

function Navigation:Validate(parent, options)
    assert(not self.Window.Scope.closed, "Window is destroyed")
    assert(parent == nil or (parent.Window == self.Window and not parent.Scope.closed), "Invalid navigation parent")
    assert(
        type(options) == "table" and type(options.Title) == "string" and options.Title ~= "",
        "Expected navigation Title"
    )
    assert(
        options.Order == nil or (type(options.Order) == "number" and math.abs(options.Order) < math.huge),
        "Invalid navigation order"
    )
    assert(options.Description == nil or type(options.Description) == "string", "Expected navigation Description")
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
            local childMatch = visit(item.Children, depth + 1, unavailable, inactive, folded or item.Collapsed, match)
            local visible = not unavailable and (if query == "" then not folded else match or childMatch)
            if visible then
                visibleCount += 1
            end
            local button = item.Button
            button.LayoutOrder = index
            button.Size = if self.Window.HorizontalNavigation
                then UDim2.fromOffset(math.clamp(#item.Title * 8 + 48, 92, 180), 40)
                else UDim2.new(
                    1,
                    0,
                    0,
                    if self.Window.CondensedSidebar
                        then compactRow
                        elseif item.IsCategory then 32
                        elseif self.Window.LandscapeSidebar then 44
                        else 38
                )
            button.Visible = visible
            button.Interactable = not inactive
            button.Selectable = visible and not inactive
            if item.UpdateIndent then
                item.UpdateIndent(if self.Window.HorizontalNavigation then 0 else math.min(depth, 4) * 9)
            end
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
    if self.VisibleCount ~= visibleCount then
        self.VisibleCount = visibleCount
        if self.Window.LandscapeSidebar and self.Window.Geometry then
            self.Window.Geometry:Layout()
        end
    end
    if self.Window.Active and not self:Available(self.Window.Active) then
        self.Window:_show(nil)
    end
    if not self.Window.Active and (visibleFirst or first) then
        self.Window:SelectTab(visibleFirst or first)
    end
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
    if options.Icon then
        iconTile = UI.Frame(button, 12, 8, 16, 16)
        window.Icons:CreateInterface(iconTile, options.Icon, C.Muted)
    end
    category.UpdateIndent = function(indent)
        local left = indent + (if iconTile then 36 else 12)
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
    end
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
    if not self.Scope.closed then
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

function Category:Destroy()
    self.Scope:Destroy()
end

return Navigation
