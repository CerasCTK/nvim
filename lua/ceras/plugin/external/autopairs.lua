local autopairs = require("nvim-autopairs")

autopairs.setup({
    enabled = function(bufnr)
        return vim.bo[bufnr].buftype == ""
    end,
    disable_in_visualblock = true,
    map_cr = vim.fn.maparg("<CR>", "i") == "",
    map_bs = vim.fn.maparg("<BS>", "i") == "",
    break_undo = false,
})
