local command = require("neo-tree.command")
local windows = require("neo-tree.ui.windows")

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

require("neo-tree").setup({
    auto_clean_after_session_restore = true,
    close_if_last_window = true,
    popup_border_style = "rounded",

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
            ["<tab>"] = "next_source",
            ["<s-tab>"] = "prev_source",
            ["<"] = "none",
            [">"] = "none",
        },
    },

    filesystem = {
        window = {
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
