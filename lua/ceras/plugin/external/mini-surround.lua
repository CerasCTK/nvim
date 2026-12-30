require("mini.surround").setup({
    mappings = {
        add = "<leader>wa",
        delete = "<leader>wd",
        replace = "<leader>wr",
        find = "<leader>wf",
        find_left = "<leader>wF",
        highlight = "<leader>wh",

        -- Avoid overlapping mappings and timeout delays.
        suffix_last = "",
        suffix_next = "",
    },
})
