require("grug-far").setup({
    debounceMs = 250,
})

vim.keymap.set({ "n", "x" }, "<leader>fr", ":GrugFar<cr>", {
    silent = true,
    desc = "Find and replace in project",
})

vim.keymap.set("x", "<leader>fR", ":GrugFarWithin<cr>", {
    silent = true,
    desc = "Find and replace within selection",
})
