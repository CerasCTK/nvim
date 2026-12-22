local icons = require("ceras.core.icons")

require("dropbar").setup({
    icons = {
        ui = {
            bar = { separator = " " .. icons.separator.arrow .. " " },
        },
    },
    sources = {
        path = { max_depth = 1 },
    },
    bar = {
        hover = false,
    },
})
