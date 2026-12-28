require("toggleterm").setup({
    size = 15,
    direction = "horizontal",
    open_mapping = "<c-t>",
    insert_mappings = false,
    shade_terminals = false,

    on_create = function(term)
        local function opts(desc)
            return { buffer = term.bufnr, desc = desc }
        end

        vim.keymap.set("t", "<c-h>", "<cmd>wincmd h<cr>", opts("Focus the window to the left"))
        vim.keymap.set("t", "<c-j>", "<cmd>wincmd j<cr>", opts("Focus the window below"))
        vim.keymap.set("t", "<c-k>", "<cmd>wincmd k<cr>", opts("Focus the window above"))
        vim.keymap.set("t", "<c-l>", "<cmd>wincmd l<cr>", opts("Focus the window to the right"))
    end,
})
