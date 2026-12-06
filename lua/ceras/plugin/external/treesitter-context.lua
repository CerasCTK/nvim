local context = require("treesitter-context")

context.setup({
    mode = "cursor",
    max_lines = 2,
})

vim.keymap.set("n", "[u", function()
    context.go_to_context(vim.v.count1)
end, { desc = "Jump upward to context" })
