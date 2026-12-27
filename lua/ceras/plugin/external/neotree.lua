local command = require("neo-tree.command")
local windows = require("neo-tree.ui.windows")
local rename = require("ceras.lsp.rename")
local icons = require("ceras.core.icons")

local open_tree = function(source)
    local tree = windows.get_location("left")
    local focused = tree.winid == vim.api.nvim_get_current_win()

    if tree.winid ~= 0 and not focused then
        vim.api.nvim_set_current_win(tree.winid)

        if tree.source == source then return end
    end

    command.execute({
        action = (focused and tree.source == source) and "close" or "focus",
        source = source,
    })
end

local copy_path = function(state)
    local node = state.tree:get_node()
    if not node or not node.path or node.path == "[No Name]" then return end

    if vim.fn.setreg("+", node.path, "c") == 0 then
        vim.notify("Copied path to clipboard", vim.log.levels.INFO, { title = "Neo-tree" })
    end
end

local open_with_system = function(state)
    local node = state.tree:get_node()
    if not node or not node.path or not vim.uv.fs_stat(node.path) then return end

    local _, err = vim.ui.open(node.path)

    if err then
        vim.notify(err, vim.log.levels.WARN, { title = "Neo-tree" })
    end
end

local open_filtered_file = function(state)
    -- Enter can arrive while the tree still shows the previous search.
    local root = state.tree:get_node(state.path)

    if state.search_pattern and (not root or root.search_pattern ~= state.search_pattern) then
        vim.b.ceras_filter_tick = vim.b.changedtick
        return
    end

    vim.b.ceras_filter_tick = nil

    local node = state.tree:get_node()

    if not state.search_pattern or not node or node.type ~= "file" then
        return vim.api.nvim_feedkeys(vim.keycode("<CR>"), "n", false)
    end

    vim.cmd.stopinsert()

    -- Register the selected file before NUI destroys the prompt buffer.
    local bufnr = vim.fn.bufadd(node.path)
    vim.bo[bufnr].buflisted = true

    vim.api.nvim_set_current_win(state.winid)

    -- Open the selected file without refreshing the tree.
    vim.schedule(function()
        require("neo-tree.sources.filesystem").reset_search(state, false, true)
    end)
end

require("neo-tree").setup({
    auto_clean_after_session_restore = true,
    close_if_last_window = true,
    popup_border_style = "rounded",

    open_files_do_not_replace_types = {
        "help",
        "checkhealth",
        "man",
        "terminal",
        "startuptime",
        "qf",
    },

    clipboard = {
        sync = "universal",
    },

    commands = {
        copy_path_to_clipboard = copy_path,
        open_with_system_application = open_with_system,
    },

    default_component_configs = {
        indent = { with_expanders = true },
        created = {
            enabled = true,
            format = "%Y-%m-%d %I:%M %p",
        },
        git_status = {
            symbols = {
                added = icons.git.added,
                modified = icons.git.changed,
                deleted = icons.git.removed,
                untracked = icons.git.untracked,
            },
        },
        symlink_target = { enabled = true },
    },

    event_handlers = {
        {
            event = "after_render",
            handler = function(state)
                if state.name ~= "filesystem" or not vim.b.ceras_filter_tick then return end

                -- Let Neo-tree select the first match, then retry only in the unchanged prompt.
                local prompt = vim.api.nvim_get_current_buf()

                vim.schedule(function()
                    if vim.api.nvim_get_current_buf() ~= prompt then return end
                    if vim.b.ceras_filter_tick == vim.b.changedtick then open_filtered_file(state) end
                end)
            end,
        },
        {
            event = "file_opened",
            handler = function()
                local cursor = vim.api.nvim_win_get_cursor(0)

                command.execute({ action = "close" })

                vim.api.nvim_win_set_cursor(0, cursor)
            end,
        },
        {
            event = "neo_tree_popup_buffer_enter",
            handler = function() vim.w.popup_last_buf = vim.fn.bufnr("$") end,
        },
        {
            event = "neo_tree_popup_buffer_leave",
            handler = function()
                local last = vim.w.popup_last_buf
                if not last or vim.api.nvim_get_current_buf() <= last then return end
                if vim.bo.buftype ~= "" or vim.bo.modified or vim.api.nvim_buf_get_name(0) ~= "" then return end

                -- NUI wipes the prompt before closing its window.
                vim.bo.bufhidden = "wipe"
            end,
        },
        {
            event = "neo_tree_popup_input_ready",
            handler = function(args)
                local opts = { buffer = args.bufnr }

                vim.keymap.set("i", "<esc>", vim.cmd.stopinsert, opts)
                vim.keymap.set("i", "jk", vim.cmd.stopinsert, opts)
            end,
        },
        {
            event = "before_file_rename",
            handler = rename.apply_edits_before_rename,
        },
        {
            event = "before_file_move",
            handler = rename.apply_edits_before_rename,
        },
        {
            event = "file_renamed",
            handler = rename.notify_rename_completed,
        },
        {
            event = "file_moved",
            handler = rename.notify_rename_completed,
        },
    },

    source_selector = {
        winbar = true,
        content_layout = "center",
        truncation_character = "...",
        separator = { left = "/", right = "\\", override = "active" },
    },

    window = {
        mappings = {
            ["<space>"] = "none",
            ["i"] = "open",
            ["I"] = "show_file_details",
            ["Z"] = "expand_all_nodes",
            ["<C-s>"] = "split_with_window_picker",
            ["Y"] = "copy_path_to_clipboard",
            ["O"] = "open_with_system_application",
            ["<Tab>"] = "next_source",
            ["<S-Tab>"] = "prev_source",
            ["<"] = "none",
            [">"] = "none",
        },
    },

    filesystem = {
        find_by_full_path_words = true,

        window = {
            fuzzy_finder_mappings = {
                ["<CR>"] = open_filtered_file,
                {
                    n = {
                        ["<CR>"] = open_filtered_file,
                    },
                },
            },

            mappings = {
                ["L"] = "focus_preview",
                ["F"] = "clear_filter",
            },
        },
        filtered_items = {
            hide_gitignored = false,
            hide_by_name = { "node_modules" },
            always_show_by_pattern = { ".env*" },
        },
        use_libuv_file_watcher = true,
        follow_current_file = {
            enabled = true,
            leave_dirs_open = true,
        },
    }
})

local sources = {
    { key = "<leader>ef", name = "filesystem" },
    { key = "<leader>eb", name = "buffers" },
    { key = "<leader>eg", name = "git_status" },
}

for _, source in ipairs(sources) do
    vim.keymap.set("n", source.key, function()
        open_tree(source.name)
    end, { desc = "Toggle Neo-tree " .. source.name })
end
