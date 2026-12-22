local icons = require("ceras.core.icons")

require("fidget").setup({
    progress = {
        display = {
            render_limit = 3,
            done_ttl = 1.5,
            done_icon = icons.ui.done,
            group_style = "FidgetTitle",
            icon_style = "DiagnosticInfo",
            progress_style = "FidgetTask",
            done_style = "FidgetTask",
        },
    },
    notification = {
        override_vim_notify = false,
        window = {
            y_padding = vim.o.cmdheight == 0 and 1 or 0,
        },
    },
})
