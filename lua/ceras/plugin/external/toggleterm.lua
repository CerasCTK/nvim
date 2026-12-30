require("toggleterm").setup({
    size = 15,
    direction = "horizontal",
    open_mapping = "<a-t>",
    insert_mappings = false,
    shade_terminals = false,

    on_create = function(term)
        vim.keymap.set("t", "<a-;>", "<c-\\><c-n>", {
            buffer = term.bufnr,
            desc = "Enter Terminal-Normal mode",
        })
    end,
})
