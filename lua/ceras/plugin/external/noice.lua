local icons = require("ceras.core.icons")

require("noice").setup({
    cmdline = {
        format = {
            filter = { icon = icons.cmdline.shell },
        },
    },
    popupmenu = { enabled = false },
    notify = { view = "notify" },
    lsp = {
        progress = {
            view = "mini",
            format_done = {
                { icons.progress.done .. " ", hl_group = "NoiceLspProgressSpinner" },
                { "{data.progress.title} ", hl_group = "NoiceLspProgressTitle" },
                { "{data.progress.client}", hl_group = "NoiceLspProgressClient" },
            },
        },
        hover = { enabled = false },
        signature = { enabled = false },
    },
    views = {
        cmdline_popup = {
            win_options = { winhighlight = { Normal = "NormalFloat" } },
            position = { row = 4, col = "50%" },
        },
    },
    routes = {
        {
            filter = {
                event = "msg_show",
                any = {
                    { find = "written$" },
                    { find = "%d+L, %d+B" },
                    { find = "; after #%d+" },
                    { find = "; before #%d+" },
                },
            },
            view = "mini",
        },
    },
})
