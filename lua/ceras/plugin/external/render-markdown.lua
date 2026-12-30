local markdown = require("render-markdown")

markdown.setup({
    max_file_size = 2,
    latex = {
        enabled = false,
    },
    on = {
        attach = function(ctx)
            if vim.bo[ctx.buf].buftype ~= "" then return end

            vim.keymap.set("n", "<leader>tm", markdown.buf_toggle, {
                buffer = ctx.buf,
                desc = "Toggle Markdown rendering in current buffer",
            })

            vim.keymap.set("n", "<leader>tp", markdown.preview, {
                buffer = ctx.buf,
                desc = "Toggle Markdown preview in a split",
            })
        end,
    },
})
