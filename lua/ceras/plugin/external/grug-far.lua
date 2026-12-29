local compat = require("ceras.environment.compat")
local grug_far = require("grug-far")

grug_far.setup({
    debounceMs = 250,
    hooks = compat.has("0.11") and {
        on_before_edit_file = function(finish, file)
            if file.isBufferRange then
                local buf = vim.fn.bufnr(file.path)
                if buf == -1 or not vim.api.nvim_buf_is_loaded(buf) then
                    return finish("error", "Source buffer is no longer loaded")
                end

                -- Start a separate undo block for each buffer edit.
                vim.api.nvim_buf_call(buf, function()
                    vim.cmd("let &l:undolevels = &l:undolevels")
                end)
            end

            finish("success")
        end,
    } or nil,
})

vim.keymap.set({ "n", "x" }, "<leader>sr", ":GrugFar<cr>", {
    silent = true,
    desc = "Find and replace in project",
})

vim.keymap.set("x", "<leader>sR", function()
    grug_far.open({
        minSearchChars = 1,
        visualSelectionUsage = "operate-within-range",
    })
end, {
    silent = true,
    desc = "Find and replace within selection",
})

vim.keymap.set("n", "<leader>sR", function()
    local filename = vim.api.nvim_buf_get_name(0)

    if filename == "" or vim.bo.buftype ~= "" then
        vim.notify("Find and replace requires a named file buffer", vim.log.levels.WARN, { title = "Grug Far" })
        return
    end

    -- Grug-far uses spaces to separate paths.
    local escaped_path = filename:gsub(" ", "\\ ")
    local last_line = vim.api.nvim_buf_line_count(0)

    grug_far.open({
        minSearchChars = 1,
        prefills = {
            paths = ("buffer-range=%s:1:0-%d:-1"):format(escaped_path, last_line),
        },
    })
end, { desc = "Find and replace in buffer" })
