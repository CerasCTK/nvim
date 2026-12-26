local icons = require("ceras.core.icons")
local PREVIEW_LIMIT_MIB = 1

require("telescope").setup({
    defaults = {
        prompt_prefix = icons.dashboard.files .. "  ",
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
