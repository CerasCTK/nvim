local autopairs = require("nvim-autopairs")

autopairs.setup({
    enabled = function(bufnr)
        return vim.bo[bufnr].buftype == ""
    end,
    disable_in_visualblock = true,
})
