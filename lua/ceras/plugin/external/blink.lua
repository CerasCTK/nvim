require("blink.cmp").setup({
    fuzzy = { implementation = "lua" },
    cmdline = { enabled = false },
    completion = {
        list = {
            selection = { preselect = false, auto_insert = false },
        },
    },
})
