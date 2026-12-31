local icons = require("ceras.core.icons")
local groups = require("bufferline.groups")

require("bufferline").setup({
    options = {
        indicator = { style = "underline" },
        separator_style = "slant",

        modified_icon = icons.buffer.modified,
        buffer_close_icon = icons.buffer.close,
        show_close_icon = false,

        close_command = "bdelete %d",
        middle_mouse_command = "bdelete %d",
        right_mouse_command = function() end,

        groups = {
            items = {
                groups.builtin.pinned:with({ icon = icons.buffer.pinned }),
            },
        },

        offsets = {
            {
                filetype = "neo-tree",
                text = "Explorer",
                padding = 1,
            },
        },
    },
})

vim.keymap.set("n", "<tab>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" })

vim.keymap.set("n", "<s-tab>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Previous buffer" })

vim.keymap.set("n", "<c-i>", "<c-i>", { desc = "Jump forward in the jump list" })

vim.keymap.set("n", "<leader>bp", "<cmd>BufferLineTogglePin<cr>", { desc = "Toggle buffer pin" })
