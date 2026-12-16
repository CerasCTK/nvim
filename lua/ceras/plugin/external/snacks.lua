local snacks = require("snacks")

snacks.setup({
    explorer = { replace_netrw = false },
})

local toggle_explorer = function()
    local picker = snacks.picker.get({ source = "explorer" })[1]

    if picker then
        if picker:is_focused() then
            picker:close()
        else
            picker:focus()
        end

        return
    end

    snacks.explorer({
        cwd = vim.fn.getcwd(),
        git_status = false,
        jump = { close = true },
        layout = {
            hidden = { "input" },
            layout = { width = 35, min_width = 35 },
        },
        win = {
            list = {
                wo = { winbar = "%=Files%=" },
                keys = {
                    ["i"] = "confirm",
                    ["<c-c>"] = false,
                    ["d"] = false,
                },
            },
        },
    })
end

vim.keymap.set("n", "<leader>ef", toggle_explorer, { desc = "Toggle file explorer" })
