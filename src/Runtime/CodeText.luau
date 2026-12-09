local CodeText = {}

local luauKeywords = {}
for word in
    string.gmatch(
        "and break continue do else elseif end export false for function if in local nil not or repeat return then true type until while",
        "%S+"
    )
do
    luauKeywords[word] = true
end

local function escape(text)
    return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function colored(text, color)
    return '<font color="#' .. color .. '">' .. escape(text) .. "</font>"
end

local function longStringEnd(text, start)
    local _, opening, equals = string.find(text, "^%[(=*)%[", start)
    if opening then
        local _, ending = string.find(text, "]" .. equals .. "]", opening + 1, true)
        return ending or #text
    end
    return nil
end

local function quotedEnd(text, from, quote)
    local index = from + 1
    while index <= #text do
        local char = text:sub(index, index)
        if char == quote then
            return index
        elseif char == "\\" then
            index += 1
        elseif char == "\n" and quote ~= "`" then
            return index - 1
        end
        index += 1
    end
    return #text
end

local function luau(text)
    local parts = {}
    local cursor, unstyled = 1, 1
    while cursor <= #text do
        local char = text:sub(cursor, cursor)
        local untilIndex, color
        if text:sub(cursor, cursor + 1) == "--" then
            local newline = text:find("\n", cursor, true)
            untilIndex = longStringEnd(text, cursor + 2) or (if newline then newline - 1 else #text)
            color = "9AAA93"
        elseif char == "'" or char == '"' or char == "`" then
            untilIndex, color = quotedEnd(text, cursor, char), "A9D0A0"
        elseif char == "[" then
            untilIndex, color = longStringEnd(text, cursor), "A9D0A0"
        elseif char:match("[%a_]") then
            local _, ending = text:find("^[%w_]+", cursor)
            untilIndex = ending
            if luauKeywords[text:sub(cursor, ending)] then
                color = "C6ACF1"
            end
        elseif char:match("%d") then
            local _, ending = text:find("^[%w_%.]+", cursor)
            untilIndex, color = ending, "F0BC93"
        end
        if color and untilIndex then
            table.insert(parts, escape(text:sub(unstyled, cursor - 1)))
            table.insert(parts, colored(text:sub(cursor, untilIndex), color))
            unstyled = untilIndex + 1
        end
        cursor = (untilIndex or cursor) + 1
    end
    table.insert(parts, escape(text:sub(unstyled)))
    return table.concat(parts)
end

function CodeText.Render(value, language, numbers)
    local text = if language == "luau" then luau(value) else escape(value)
    if not numbers then
        return text
    end
    local _, breaks = value:gsub("\n", "")
    local width = #tostring(breaks + 1)
    local format = "%" .. width .. "d  "
    local index = 1
    return colored(string.format(format, index), "9CA2AD")
        .. text:gsub("\n", function()
            index += 1
            return "\n" .. colored(string.format(format, index), "9CA2AD")
        end)
end

return CodeText
