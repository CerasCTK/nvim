---@type Snacks
local snacks = require("snacks")

snacks.setup({
    explorer = { replace_netrw = false },
})

local sources = {
    { name = "explorer", label = "Files", key = "<leader>ef" },
    { name = "buffers", label = "Buffers", key = "<leader>eb" },
    { name = "git_status", label = "Git", key = "<leader>eg" },
}

local winbar = function(index)
    local labels = {}

    for i, source in ipairs(sources) do
        local hl = i == index and "Title" or "Comment"
        labels[i] = "%#" .. hl .. "#" .. source.label .. "%*"
    end

    return "%=" .. table.concat(labels, " / ") .. "%="
end

local get_explorer = function()
    for _, picker in ipairs(snacks.picker.get()) do
        if picker.opts.actions.next_explorer_source then return picker end
    end
end

local format_buffer = function(item, picker)
    local name = item.name ~= "" and item.name or "[No Name]"
    local row = snacks.picker.format.filename({ file = name, buf = item.buf }, picker)

    if item.info.changed == 1 then
        table.insert(row, { "●", "DiagnosticWarn" })
    end

    return row
end

local function toggle_explorer(index, step)
    if step then index = (index - 1 + step) % #sources + 1 end

    local source = sources[index].name
    local picker = get_explorer()

    if picker and picker.opts.source == source then
        if picker:is_focused() then
            picker:close()
        else
            picker:focus()
        end

        return
    end

    local cwd = vim.fn.getcwd()

    if picker and picker:is_focused() then
        cwd = vim.fn.getcwd(vim.fn.win_id2win(picker.main))
    end

    if source == "git_status" and (vim.fn.executable("git") == 0 or not snacks.git.get_root(cwd)) then
        if step then return toggle_explorer(index, step) end

        vim.notify("Git status unavailable for this directory", vim.log.levels.INFO)
        return
    end

    if picker then
        -- Avoid triggering editor focus events while switching sources.
        if picker:is_focused() then
            vim.cmd("noautocmd call win_gotoid(" .. picker.main .. ")")
        end

        picker:close()
    end

    local opts = {
        cwd = cwd,
        focus = "list",
        auto_close = false,
        show_empty = true,
        git_status = false,
        jump = { close = true },
        layout = {
            preset = "sidebar",
            hidden = { "input" },
            preview = false,
            layout = { width = 35, min_width = 35 },
        },
        actions = {
            next_explorer_source = function() toggle_explorer(index, 1) end,
            prev_explorer_source = function() toggle_explorer(index, -1) end,
        },
        win = {
            list = {
                wo = { winbar = winbar(index) },
                keys = {
                    ["i"] = "confirm",
                    ["<c-c>"] = false,
                    ["d"] = false,
                    ["dd"] = false,
                    ["<Tab>"] = "next_explorer_source",
                    ["<S-Tab>"] = "prev_explorer_source",
                },
            },
        },
    }

    if source == "buffers" then
        opts.format = format_buffer
        opts.formatters = { file = { filename_only = true } }
    end

    -- Let Snacks dispose of the previous layout before opening another source.
    vim.schedule(function()
        local next_picker = snacks.picker.pick(source, opts)

        if picker and next_picker then
            next_picker:show()
        end
    end)
end

for index, source in ipairs(sources) do
    vim.keymap.set("n", source.key, function()
        toggle_explorer(index)
    end, { desc = "Toggle explorer: " .. source.label })
end
