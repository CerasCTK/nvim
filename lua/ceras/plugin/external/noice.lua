local icons = require("ceras.core.icons")

require("noice").setup({
    cmdline = {
        format = {
            cmdline = { icon = icons.ui.command },
            search_down = { icon = icons.ui.search_down },
            search_up = { icon = icons.ui.search_up },
            lua = { icon = icons.ui.lua },
            help = { icon = icons.ui.help },
            calculator = { icon = icons.ui.calculator },
            filter = { icon = icons.ui.shell },
            input = { icon = icons.ui.input },
        },
    },
    popupmenu = { enabled = false },
    notify = { view = "notify" },
    lsp = {
        progress = {
            view = "mini",
            format_done = {
                { icons.ui.done .. " ", hl_group = "NoiceLspProgressSpinner" },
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
