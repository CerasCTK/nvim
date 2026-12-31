local navigation = require("ceras.core.navigation")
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
    { key = "v", name = "parameter", move_scope = "inner" },
    { key = "k", name = "conditional", move_scope = "outer" },
    { key = "o", name = "loop", move_scope = "outer" },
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

local swap_parameter = function(bufnr, is_forward)
    local current_node, adjacent_node =
        treesitter.get_adjacent_captured_nodes(bufnr, query_type, "parameter.inner", is_forward)

    if not current_node or not adjacent_node then return end

    local is_swapped, swapped_positions

    if is_forward then
        is_swapped, swapped_positions = treesitter.swap_nodes(bufnr, current_node, adjacent_node)
    else
        is_swapped, swapped_positions = treesitter.swap_nodes(bufnr, adjacent_node, current_node)
    end

    if not is_swapped then return end

    local cursor_position = is_forward and swapped_positions.first_node or swapped_positions.second_node
    vim.api.nvim_win_set_cursor(0, cursor_position)
end

local make_swap_repeatable = function(is_forward)
    -- selene: allow(global_usage)
    _G.ceras_swap_parameter = function()
        swap_parameter(vim.api.nvim_get_current_buf(), is_forward)
    end

    -- Keep the operator function available for native dot-repeat.
    vim.go.operatorfunc = "v:lua.ceras_swap_parameter"

    -- Use a minimal motion to trigger the operator for native dot-repeat.
    -- Tree-sitter determines the actual range to swap.
    return "g@l"
end

local attach_keymaps = function(bufnr)
    local lang, reason = treesitter.get_supported_language(bufnr, query_type)
    if reason then return end

    local filetype = vim.bo[bufnr].filetype
    if filetype == "" then return end

    local query = lang and vim.treesitter.query.get(lang, query_type)
    local captures = query and query.captures or {}

    local cleanup_commands = {}

    vim.api.nvim_buf_call(bufnr, function()
        local set_keymaps = function(modes, key, rhs, opts, only_unmapped)
            opts.buffer = bufnr

            for _, mode in ipairs(modes) do
                local mapping = vim.fn.maparg(key, mode, false, true)

                if mapping.buffer ~= 1 and (not only_unmapped or next(mapping) == nil) then
                    vim.keymap.set(mode, key, rhs, opts)
                    table.insert(cleanup_commands, "silent! " .. mode .. "unmap <buffer> " .. key)
                end
            end
        end

        if vim.tbl_contains(captures, "parameter.inner") then
            set_keymaps({ "n" }, "<leader>an", function()
                return make_swap_repeatable(true)
            end, {
                expr = true,
                desc = "Swap with next parameter",
            }, true)

            set_keymaps({ "n" }, "<leader>ap", function()
                return make_swap_repeatable(false)
            end, {
                expr = true,
                desc = "Swap with previous parameter",
            }, true)
        end

        for _, object in ipairs(objects) do
            local move_capture = object.name .. "." .. object.move_scope

            if vim.tbl_contains(captures, move_capture) then
                for _, motion in ipairs(motions) do
                    local key = motion.prefix .. (motion.is_end and object.key:upper() or object.key)
                    local command = string.format(
                        "<cmd>lua require('nvim-treesitter-textobjects.move').%s(%q, %q)<cr>",
                        motion.method,
                        "@" .. move_capture,
                        query_type
                    )

                    local move = function()
                        if object.preserve_diff and vim.wo.diff then
                            return key
                        end

                        return command
                    end

                    set_keymaps(move_modes, key, navigation.motion(key, move), {
                        expr = true,
                        desc = "Jump to the " .. motion.desc .. " " .. object.name,
                    })
                end
            end

            for _, selection in ipairs(selections) do
                local capture = object.name .. "." .. selection.scope
                local key = selection.prefix .. object.key

                if vim.tbl_contains(captures, capture) then
                    set_keymaps(select_modes, key, function()
                        require("nvim-treesitter-textobjects.select").select_textobject("@" .. capture, query_type)
                    end, {
                        desc = "Select " .. selection.scope .. " " .. object.name,
                    })
                else
                    local message = "Textobjects are unavailable for " .. filetype .. "."

                    if query then
                        message = "Textobject @" .. capture .. " is unavailable for " .. filetype .. "."
                    end

                    for _, mode in ipairs(select_modes) do
                        set_keymaps({ mode }, key, function()
                            vim.schedule(function()
                                vim.notify(message, vim.log.levels.WARN, { title = "Tree-sitter textobjects" })
                            end)

                            return mode == "o" and "<Esc>" or ""
                        end, {
                            expr = true,
                            desc = "Textobject unavailable: @" .. capture,
                        }, true)
                    end
                end
            end
        end
    end)

    if #cleanup_commands == 0 then return end

    local cleanup = table.concat(cleanup_commands, "|")
    local previous_cleanup = vim.b[bufnr].undo_ftplugin

    -- Preserve existing filetype cleanup commands.
    if previous_cleanup and previous_cleanup ~= "" then
        cleanup = previous_cleanup .. "|" .. cleanup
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
