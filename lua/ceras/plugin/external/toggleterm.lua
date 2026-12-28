require("toggleterm").setup({
    size = 15,
    direction = "horizontal",
    open_mapping = "<c-t>",
    insert_mappings = false,
    shade_terminals = false,

    on_create = function(term)
        local opts = { buffer = term.bufnr }

        vim.keymap.set("t", "<c-h>", "<cmd>wincmd h<cr>", opts)
        vim.keymap.set("t", "<c-j>", "<cmd>wincmd j<cr>", opts)
        vim.keymap.set("t", "<c-k>", "<cmd>wincmd k<cr>", opts)
        vim.keymap.set("t", "<c-l>", "<cmd>wincmd l<cr>", opts)
    end,
})
