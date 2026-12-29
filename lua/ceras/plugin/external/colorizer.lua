local icons = require("ceras.core.icons")

require("colorizer").setup({
    filetypes = {
        "lua",
        "vim",
        "css",
        "scss",
        "html",
    },
    options = {
        parsers = {
            names = { enable = false },
            hex = {
                default = false,
                rrggbb = true,
            },
        },
        display = {
            mode = "virtualtext",
            virtualtext = {
                char = icons.editor.color,
                position = "before",
            },
        },
    },
})
