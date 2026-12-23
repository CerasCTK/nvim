local PREVIEW_HEIGHT = 7

-- Prevent the plugin from overriding our configuration during startup.
vim.g.loaded_numb = 1

require("numb").setup({
    show_numbers = true,
    show_cursorline = true,
    hide_relativenumbers = true,
    number_only = true,
    centered_peeking = true,
    range_peek = true,
    peek_style = "float",

    float = {
        height = PREVIEW_HEIGHT,
        position = "bottom",
    },

    disable_for_buftype = {
        "nofile",
        "prompt",
        "terminal",
        "quickfix",
    },

    disable_for_filetype = {
        "neo-tree",
        "neo-tree-popup",
        "help",
        "checkhealth",
    },
})
