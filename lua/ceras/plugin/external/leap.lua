local leap = require("leap")

leap.opts.safe_labels = ""
leap.opts.preview = false
leap.opts.equivalence_classes = { " \t\r\n" }

vim.keymap.set({ "n", "x", "o" }, "gs", "<Plug>(leap)", { desc = "Jump in current window" })
vim.keymap.set("n", "gS", "<Plug>(leap-from-window)", { desc = "Jump to another window" })

local setup_backdrop = function()
    require("leap.user").set_backdrop_highlight("Comment")
end

vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("LeapBackdrop", { clear = true }),
    desc = "Restore Leap backdrop after changing colorschemes",
    callback = setup_backdrop,
})

setup_backdrop()
