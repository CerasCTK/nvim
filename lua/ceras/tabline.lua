local M = {}
local api = vim.api
local file_icon = require("ceras.core.icons").file
local group = api.nvim_create_augroup("CerasTabline", { clear = true })

local tab_buffers = require("ceras.core.tab_buffers")

function M.select(buf, _, button)
    if button == "l" and tab_buffers.contains(buf) and not vim.wo.winfixbuf then
        api.nvim_set_current_buf(buf)
    end
end

function M.click(buf, clicks, button)
    if button == "m" then
        tab_buffers.close(buf)
    else
        M.select(buf, clicks, button)
    end
end

function M.close(buf, _, button)
    if button == "l" or button == "m" then tab_buffers.close(buf) end
end

local function literal(text)
    return (text:gsub("%%", "%%%%"))
end

local function fit(text, limit)
    if vim.fn.strdisplaywidth(text) <= limit then return text end
    local tail = vim.fn.strcharpart(text, math.max(0, vim.fn.strchars(text) - limit + 1))
    while vim.fn.strdisplaywidth(tail) >= limit do
        tail = vim.fn.strcharpart(tail, 1)
    end
    return "…" .. tail
end

local function buffers()
    local items, names = {}, {}
    local active = 1
    local current = api.nvim_get_current_buf()
    for _, buf in ipairs(tab_buffers.list()) do
        local path = api.nvim_buf_get_name(buf)
        local name = path == "" and "[No Name]" or vim.fn.fnamemodify(path, ":t")
        names[name] = (names[name] or 0) + 1
        items[#items + 1] = { buf = buf, path = path, name = name }
        if buf == current then active = #items end
    end
    -- Only ambiguous names need a directory prefix.
    local seen = {}
    for _, item in ipairs(items) do
        if names[item.name] > 1 then
            local parent = vim.fn.fnamemodify(item.path, ":h:t")
            if item.path ~= "" and parent ~= "" then item.name = parent .. "/" .. item.name end
            if seen[item.name] then item.name = item.name .. " #" .. item.buf end
            seen[item.name] = true
        end
    end
    return items, active
end

local parts, ranges, hovered, cached, mouse_col
local callback = "@v:lua.require'ceras.tabline'."

-- Native %NT labels open a new tab on double-click.
function M.select_page(index, _, button)
    if button ~= "l" or index == vim.fn.tabpagenr() then return end
    local tab = api.nvim_list_tabpages()[index]
    if tab then api.nvim_set_current_tabpage(tab) end
end

-- Keep the active tab in view and reserve only the visible button widths.
local page_count, page_slots, current_page
local function page_buttons(current)
    local first = math.max(1, math.min(current - math.floor(page_slots / 2), page_count - page_slots + 1))
    local buttons = {}
    for index = first, first + page_slots - 1 do
        local hl = index == current and "%#TabLineAccent#" or "%#TabLine#"
        buttons[#buttons + 1] = hl .. "%" .. index .. callback .. "select_page@ " .. index .. " %T"
    end
    current_page = current
    return table.concat(buttons)
end

local function set_hover(col)
    mouse_col = col
    local target
    if col then
        for _, range in ipairs(ranges) do
            if col >= range.first and col <= range.last then
                target = range
                break
            end
        end
    end
    if target == hovered then return false end
    if hovered then parts[hovered.slot] = hovered.normal end
    if target then parts[target.slot] = target.close end
    hovered, cached = target, nil
    return true
end

local function sidebar_width()
    local picker = package.loaded["snacks.picker"]
    if not picker then return end

    for _, p in ipairs(picker.get()) do
        if p.opts.source == "explorer" or (p.opts.actions and p.opts.actions.next_explorer_source) then
            local win = p.layout and p.layout.root and p.layout.root.win
            if win and api.nvim_win_is_valid(win) and api.nvim_win_get_config(win).relative == ""
                and api.nvim_win_get_position(win)[2] == 0
            then
                return api.nvim_win_get_width(win)
            end
        end
    end
end

local function layout()
    parts, ranges, hovered, cached = {}, {}, nil, nil
    local width = vim.o.columns
    local items, active = buffers()
    local current = api.nvim_get_current_buf()
    local visible = {}
    for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
        visible[api.nvim_win_get_buf(win)] = true
    end

    local col = 0
    local sidebar = sidebar_width()
    local title = "Explorer"
    if sidebar and sidebar >= #title and width - sidebar >= 16 then
        local padding = sidebar - #title
        local left = math.floor(padding / 2)
        parts[1] = "%#TabLineAccent#" .. string.rep(" ", left) .. title
            .. string.rep(" ", padding - left) .. "%#TabLineSeparator#│"
        col = sidebar + 1
    elseif width >= 55 then
        local project = "  󰉋 " .. fit(vim.fn.fnamemodify(vim.fn.getcwd(), ":t"), 16) .. "  "
        col = vim.fn.strdisplaywidth(project)
        parts[1] = "%#TabLineFill#" .. literal(project)
    end
    page_count = vim.fn.tabpagenr("$")
    local button_width = #tostring(page_count) + 2
    page_slots = page_count == 1 and 0 or math.min(page_count, math.max(1, math.floor(width / 3 / button_width)))

    -- Reserve room for overflow markers and grow outwards from the active file.
    local room = width - col - page_slots * button_width - 5
    local function measure(i)
        local item = items[i]
        if item.width then return item.width end
        local ft = vim.bo[item.buf].filetype
        item.icon = file_icon(ft ~= "" and ft or vim.fn.fnamemodify(item.path, ":e"))
        item.name = fit(item.name, math.max(1, math.min(26, room - 7)))
        item.width = vim.fn.strdisplaywidth(item.icon .. item.name) + 5
        return item.width
    end

    local first, last = active, active
    if items[active] then
        local free = room - measure(active)
        while first > 1 or last < #items do
            local before = first
            local after = last
            if first > 1 and measure(first - 1) <= free then
                first = first - 1
                free = free - items[first].width
            end
            if last < #items and measure(last + 1) <= free then
                last = last + 1
                free = free - items[last].width
            end
            if before == first and after == last then break end
        end
    end

    if first > 1 then
        parts[#parts + 1] = "%" .. items[first - 1].buf .. callback .. "select@%#TabLine#‹ %T"
        col = col + 2
    end
    for i = first, math.min(last, #items) do
        local item = items[i]
        local buf = item.buf
        local selected = buf == current
        local label = selected and "%#TabLineSel#" or visible[buf] and "%#TabLineVisible#" or "%#TabLine#"
        local accent = selected and "%#TabLineAccentSel#" or "%#TabLineAccent#"
        local divider = i > first and not selected and items[i - 1].buf ~= current
        local click = "%" .. buf .. callback
        parts[#parts + 1] = click .. "click@" .. (divider and "%#TabLineSeparator#│" or label .. " ")
            .. (selected and accent or label) .. item.icon .. " " .. label .. literal(item.name) .. " "
        local mark = vim.bo[buf].modified and accent .. "●" or label .. (vim.bo[buf].readonly and "" or " ")
        parts[#parts + 1] = mark .. " %T"
        col = col + item.width
        ranges[#ranges + 1] = {
            first = col - item.width + 1, last = col, slot = #parts, normal = parts[#parts],
            close = click .. "close@" .. accent .. "× %T",
        }
    end
    if last < #items then
        parts[#parts + 1] = "%" .. items[last + 1].buf .. callback .. "select@%#TabLine# ›%T"
    end
    parts[#parts + 1] = "%#TabLineFill#%="
    parts[#parts + 1] = page_buttons(vim.fn.tabpagenr())
    set_hover(mouse_col)
end

function M.render()
    -- :tabmove can change the current number without firing TabEnter.
    if page_slots > 0 then
        local current = vim.fn.tabpagenr()
        if current ~= current_page then
            parts[#parts] = page_buttons(current)
            cached = nil
        end
    end
    cached = cached or table.concat(parts)
    return cached
end

local function hover()
    local pos = vim.fn.getmousepos()
    if set_hover(pos.screenrow == 1 and pos.screencol or nil) then
        vim.cmd.redrawtabline()
    end
end

-- BufDelete and WinClosed run before the list changes. Coalesce event bursts.
local pending = false
local function invalidate()
    if pending then return end
    pending = true
    vim.schedule(function()
        pending = false
        layout()
        vim.cmd.redrawtabline()
    end)
end

api.nvim_create_autocmd({
    "BufAdd", "BufDelete", "BufEnter", "BufFilePost", "BufModifiedSet", "FileType",
    "WinEnter", "WinClosed", "WinResized", "TabEnter", "TabNewEntered", "TabClosed", "DirChanged", "VimResized", "VimEnter",
}, {
    group = group,
    callback = invalidate,
})

api.nvim_create_autocmd("User", {
    group = group,
    pattern = "CerasTabBuffersChanged",
    callback = invalidate,
})

api.nvim_create_autocmd("OptionSet", {
    group = group,
    pattern = { "readonly", "buflisted", "buftype", "modified" },
    callback = invalidate,
})

layout()
vim.o.showtabline = 2
vim.o.tabline = "%!v:lua.require'ceras.tabline'.render()"
for _, mode in ipairs({ "n", "i", "x" }) do
    if vim.fn.maparg("<MouseMove>", mode) == "" then
        vim.o.mousemoveevent = true
        vim.keymap.set(mode, "<MouseMove>", hover, { desc = "Reveal buffer close button" })
    end
end

return M
