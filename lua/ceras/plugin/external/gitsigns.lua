local icons = require("ceras.core.icons")
local treesitter = require("ceras.core.treesitter")
local gitsigns = require("gitsigns")

gitsigns.setup({
    signs = {
        add = { text = icons.git.gutter },
        change = { text = icons.git.gutter },
    },
    signs_staged_enable = false,
    attach_to_untracked = true,
    max_file_length = 20000,
    preview_config = {
        border = "rounded",
    },
    on_attach = function(bufnr)
        if treesitter.is_large_buffer(bufnr) then return false end

        local map = function(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, {
                buffer = bufnr,
                desc = desc,
            })
        end

        map("]h", function()
            gitsigns.nav_hunk("next")
        end, "Next Git hunk")

        map("[h", function()
            gitsigns.nav_hunk("prev")
        end, "Previous Git hunk")

        map("<leader>gp", gitsigns.preview_hunk, "Preview Git hunk")
    end,
})
