# Selection, search and overlays

## Standard dropdown

`Dropdown` accepts an array of nonempty strings. Use `Labels = { HighContrastDark = "High Contrast Dark" }` to change displayed text while keeping option IDs, callback values and saved profiles unchanged. The menu draws a maximum of seven rows at a time and opens at the selected value. On short touch screens, it can open beside the field to fit more options. A scrollbar appears only when the choices overflow. Calling `SetValue` while the menu is open scrolls the new selection into view and moves the keyboard cursor to it. Repeated strings refer to the first matching option. Scroll to browse, use Up and Down to move the keyboard cursor, Enter to confirm, or Escape to close.

`dropdown:SetOptions(values, silent?)` validates the whole replacement before changing its state. It preserves the selected value and reset default if each remains available. A removed default becomes the first replacement value. A removed selection falls back to the new default and emits a change unless `silent` is true. An accepted update closes any open menu. Use `dropdown.Open()` and `dropdown:Close()` to control it explicitly.

[Example with 1,000 options](../examples/LargeDropdown.story.luau)

## SearchField

`SearchField` accepts the standard single-line input options, including `Default`, `Placeholder`, `MaxLength`, `Width`, and `Callback`. The callback receives valid edits as the user types. Use `field:Clear()` to clear the query and `field:Focus()` to focus the input.

## Tooltip and context menu

The anchor must be a GUI object inside the window. This example adds a tooltip and opens an action menu from the standard button.

```lua
local anchor
local Actions = Section:Button({
    Title = "Workspace",
    Text = "Actions",
    Callback = function()
        Window:OpenContextMenu(anchor, {
            Actions = {
                { Title = "Rename", Callback = RenameWorkspace },
                { Title = "Duplicate", Callback = DuplicateWorkspace },
            },
        })
    end,
})
anchor = Actions.Root:FindFirstChildWhichIsA("TextButton", true)
local tooltip = Window:AttachTooltip(anchor, {
    Text = "Manage the active workspace.",
    Delay = 0.4,
})
```

Tooltips show on hover or GUI selection. The handle exposes `Show`, `Hide` and `Destroy`. A context menu accepts up to twelve actions, each with a `Title`, `Callback` and optional `Disabled` flag. Arrow keys skip disabled actions. Enter activates the focused action and Escape dismisses the menu. `OpenContextMenu` returns a handle with `Close` and `IsOpen`, or `nil` and an error message. The host supplies the trigger, such as an Actions button or its own right-click handler.

[Tooltip example](../examples/Tooltip.story.luau) · [Context menu example](../examples/ContextMenu.story.luau)

## Data tables and charts

Set `VisibleRows` to an integer from 1 to 12. Each of the one to four columns can set a relative `Weight` from 0.5 to 4. Tables paginate results and support sorting and query filtering. Line and bar charts accept optional `Gridlines = true` and a `Unit` string for the range label.

For a labeled chart, pass `Category = "Lap"`. This adds vertical scale values, numbered categories under both chart types and numeric values above bars. Point labels hide when there are more than 16 values or less than 46 logical pixels per value. Set `Highlight = "Minimum"` or `"Maximum"` to identify the first matching sample and show its value in the footer. See [the lap timing example](../examples/ChartDetails.story.luau).

## Code viewer

Use `Language = "luau"` for lightweight syntax highlighting, `LineNumbers = true` for numbering, and `Wrap = false` for horizontal scrolling. The default language is `"text"`, and lines wrap by default. The stored value and `GetValue()` are always plain source. If the host supplies `OnCopy = function(source) … end`, call `viewer:Copy()` to pass the current source to the host's copy interface.

## Console and viewport

`Section:Console({ Title = "Activity", Capacity = 100 })` displays application messages supplied by the caller. Use `Append(level, message)`, `SetFilter(query, level?)`, and `Clear()`. Levels are `Debug`, `Info`, `Warning`, and `Error`. Capacity is 1–200 entries. The visible text is limited to the newest matching entries that fit within 20 KB.

`Section:Viewport({ Title = "Preview", Object = model })` displays a cloned `Model` or `BasePart` using a native `ViewportFrame`. Drag to orbit or use the orbit, zoom, and reset buttons. Call `SetObject(instance)` to replace the clone, `SetObject(nil)` to clear it, and `ResetView()` to restore the original view. The caller retains ownership of its original instance. Scripts are omitted from the preview clone. [Native example](../examples/Viewport.story.luau)
