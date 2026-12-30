local navigation = require("ceras.core.navigation")
local icons = require("ceras.core.icons")
local todo = require("todo-comments")

todo.setup({
    signs = false,
    keywords = {
        FIX = { icon = icons.diagnostic.error },
        TODO = { icon = icons.progress.done },
        WARN = { icon = icons.diagnostic.warn },
        NOTE = { icon = icons.diagnostic.info },
    },
    highlight = {
        multiline = false,
        after = "",
        exclude = {
            "alpha",
            "neo-tree",
            "neo-tree-popup",
            "TelescopePrompt",
            "TelescopeResults",
            "TelescopePreview",
        },
    },
    search = {
        pattern = [[\b(KEYWORDS)\s*:]],
    },
})

vim.keymap.set("n", "]x", navigation.motion("]x", todo.jump_next), { desc = "Next TODO comment" })
vim.keymap.set("n", "[x", navigation.motion("[x", todo.jump_prev), { desc = "Previous TODO comment" })

vim.keymap.set("n", "<leader>ft", function()
    if vim.fn.executable("rg") == 0 then
        vim.notify("Workspace search requires ripgrep (rg)", vim.log.levels.WARN, { title = "TODO comments" })
        return
    end

    require("telescope").extensions["todo-comments"].todo({
        cwd = vim.fn.getcwd(),
        -- Keep Telescope's grep arguments dense on Neovim 0.10.
        word_match = {},
        additional_args = { "--hidden", "--glob", "!.git" },
    })
end, { desc = "Find TODO comments in workspace" })
