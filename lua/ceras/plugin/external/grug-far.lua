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

vim.keymap.set("n", "<leader>fR", function()
    local filename = vim.api.nvim_buf_get_name(0)

    if filename == "" or vim.bo.buftype ~= "" then
        vim.notify("Find and replace requires a named file buffer", vim.log.levels.WARN, { title = "Grug Far" })
        return
    end

    -- Grug-far uses spaces to separate paths.
    local escaped_path = filename:gsub(" ", "\\ ")
    local last_line = vim.api.nvim_buf_line_count(0)

    require("grug-far").open({
        prefills = {
            paths = ("buffer-range=%s:1:0-%d:-1"):format(escaped_path, last_line),
        },
    })
end, { desc = "Find and replace in buffer" })
