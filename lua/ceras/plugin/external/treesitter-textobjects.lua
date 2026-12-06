local treesitter = require("ceras.core.treesitter")

require("nvim-treesitter-textobjects").setup({
    move = { set_jumps = true },
})

local query_type = "textobjects"
local move_modes = { "n", "x", "o" }
local select_modes = { "x", "o" }

local objects = {
    { key = "f", name = "function", move_scope = "outer" },
    { key = "c", name = "class", move_scope = "outer", preserve_diff = true },
    { key = "a", name = "parameter", move_scope = "inner" },
}

local motions = {
    { prefix = "[", method = "goto_previous_start", desc = "start of previous" },
    { prefix = "]", method = "goto_next_start", desc = "start of next" },
    { prefix = "[", method = "goto_previous_end", desc = "end of previous", is_end = true },
    { prefix = "]", method = "goto_next_end", desc = "end of next", is_end = true },
}

local selections = {
    { prefix = "i", scope = "inner" },
    { prefix = "a", scope = "outer" },
}

local attach_keymaps = function(bufnr)
    local lang = treesitter.get_supported_language(bufnr, query_type)
    if not lang then return end

    local query = vim.treesitter.query.get(lang, query_type)
    if not query then return end

    local cleanup_commands = {}

    vim.api.nvim_buf_call(bufnr, function()
        local set_keymaps = function(modes, key, rhs, opts)
            opts.buffer = bufnr

            for _, mode in ipairs(modes) do
                if vim.fn.maparg(key, mode, false, true).buffer ~= 1 then
                    vim.keymap.set(mode, key, rhs, opts)
                    table.insert(cleanup_commands, "silent! " .. mode .. "unmap <buffer> " .. key)
                end
            end
        end

        for _, object in ipairs(objects) do
            local move_capture = object.name .. "." .. object.move_scope

            if vim.tbl_contains(query.captures, move_capture) then
                for _, motion in ipairs(motions) do
                    local key = motion.prefix .. (motion.is_end and object.key:upper() or object.key)
                    local command = string.format(
                        "<cmd>lua require('nvim-treesitter-textobjects.move').%s(%q, %q)<cr>",
                        motion.method, "@" .. move_capture, query_type
                    )

                    set_keymaps(move_modes, key, function()
                        if object.preserve_diff and vim.wo.diff then
                            return key
                        end

                        return command
                    end, {
                        expr = true,
                        desc = "Jump to the " .. motion.desc .. " " .. object.name,
                    })
                end
            end

            for _, selection in ipairs(selections) do
                local capture = object.name .. "." .. selection.scope

                if vim.tbl_contains(query.captures, capture) then
                    local key = selection.prefix .. object.key

                    set_keymaps(select_modes, key, function()
                        require("nvim-treesitter-textobjects.select").select_textobject("@" .. capture, query_type)
                    end, {
                        desc = "Select " .. selection.scope .. " " .. object.name,
                    })
                end
            end
        end
    end)

    if #cleanup_commands == 0 then return end

    local cleanup = table.concat(cleanup_commands, " | ")
    local previous_cleanup = vim.b[bufnr].undo_ftplugin

    -- Preserve existing filetype cleanup commands.
    if previous_cleanup and previous_cleanup ~= "" then
        cleanup = previous_cleanup .. " | " .. cleanup
    end

    vim.b[bufnr].undo_ftplugin = cleanup
end

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("TreesitterTextobjects", { clear = true }),
    desc = "Attach Tree-sitter textobject keymaps",
    callback = function(args)
        attach_keymaps(args.buf)
    end,
})

for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
        attach_keymaps(bufnr)
    end
end
