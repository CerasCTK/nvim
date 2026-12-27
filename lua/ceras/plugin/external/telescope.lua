local icons = require("ceras.core.icons")
local PREVIEW_LIMIT_MIB = 1
local NON_BREAKING_SPACE = vim.fn.nr2char(0x00A0)

require("telescope").setup({
    defaults = {
        -- Keep the icon's overhang visible in blended floating windows.
        prompt_prefix = icons.dashboard.files .. NON_BREAKING_SPACE .. " ",
        selection_caret = icons.separator.arrow .. " ",
        sorting_strategy = "ascending",
        layout_config = {
            horizontal = {
                prompt_position = "top",
                preview_cutoff = 100,
            },
        },
        preview = { filesize_limit = PREVIEW_LIMIT_MIB },
    },
})

local pick = require("ceras.core.picker").open

local map = function(key, name, desc)
    vim.keymap.set("n", "<leader>" .. key, function()
        pick(name)
    end, { desc = desc })
end

map("ff", "find_files", "Find workspace files")
map("fF", "all_files", "Find workspace files including ignored files")
map("fg", "live_grep", "Search workspace text")
map("fw", "grep_string", "Find word under cursor in workspace")
map("fb", "buffers", "Find open buffers")
map("fr", "oldfiles", "Find recent files")
map("fh", "help_tags", "Find help tags")
map("fd", "diagnostics", "Find diagnostics in open buffers")
map("fk", "keymaps", "Find keymaps")
map("/", "current_buffer_fuzzy_find", "Search current buffer")
