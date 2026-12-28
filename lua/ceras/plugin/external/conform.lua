local conform = require("conform")

conform.setup({
    formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        lua = { "stylua" },
        python = { "ruff_organize_imports", "ruff_format" },
    },
})

local format = function()
    if vim.bo.buftype ~= "" or not vim.bo.modifiable then return end
    if vim.fn.mode() == "\22" then return end

    conform.format({ async = true })
end

vim.api.nvim_create_user_command("Format", format, { desc = "Format buffer" })

vim.keymap.set({ "n", "x" }, "<leader>cf", format, { desc = "Format buffer or selection" })
