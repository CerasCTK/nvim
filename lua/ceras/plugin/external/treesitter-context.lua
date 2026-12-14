local treesitter = require("ceras.core.treesitter")
local context = require("treesitter-context")

context.setup({
    mode = "cursor",
    max_lines = 2,
    on_attach = function(bufnr)
        return vim.bo[bufnr].buftype == "" and not treesitter.is_large_buffer(bufnr)
    end,
})

vim.keymap.set("n", "[u", function()
    context.go_to_context(vim.v.count1)
end, { desc = "Jump upward to context" })
