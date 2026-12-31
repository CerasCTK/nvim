if vim.fn.executable("git") == 0 then return end

local navigation = require("ceras.core.navigation")
local icons = require("ceras.core.icons")
local buffer = require("ceras.core.buffer")
local gitsigns = require("gitsigns")

local MAX_FILE_LENGTH = 20000

gitsigns.setup({
    diff_opts = {
        internal = true,
        linematch = 60,
        algorithm = "histogram",
        indent_heuristic = true,
    },
    current_line_blame_opts = { delay = 500 },
    signs = {
        add = { text = icons.git.gutter },
        change = { text = icons.git.gutter },
        delete = { text = icons.git.gutter },
        topdelete = { text = icons.git.gutter },
        changedelete = { text = icons.git.gutter },
        untracked = { text = icons.git.gutter },
    },
    -- Gitsigns needs staged hunks to unstage changes at the cursor.
    signs_staged_enable = true,
    signs_staged = {
        add = { text = icons.git.gutter },
        change = { text = icons.git.gutter },
        delete = { text = icons.git.gutter },
        topdelete = { text = icons.git.gutter },
        changedelete = { text = icons.git.gutter },
    },
    attach_to_untracked = true,
    max_file_length = MAX_FILE_LENGTH,
    preview_config = {
        border = "rounded",
    },
    on_attach = function(bufnr)
        if buffer.is_large_buffer(bufnr) then return false end

        local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, {
                buffer = bufnr,
                desc = desc,
            })
        end

        local map_hunk = function(key, direction, target, desc)
            local move = navigation.motion(key, function()
                gitsigns.nav_hunk(direction, { target = target })
            end)

            map("n", key, move, desc)
        end

        local confirm_buffer = function(prompt, action)
            return function()
                local file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":~:.")
                local choice = vim.fn.confirm(prompt .. "\n" .. file, "&Yes\n&No", 2)

                if choice == 1 and vim.api.nvim_get_current_buf() == bufnr then
                    action()
                end
            end
        end

        map_hunk("]h", "next", "unstaged", "Next unstaged Git hunk")
        map_hunk("[h", "prev", "unstaged", "Previous unstaged Git hunk")
        map_hunk("]H", "next", "staged", "Next staged Git hunk")
        map_hunk("[H", "prev", "staged", "Previous staged Git hunk")

        map("n", "<leader>gp", gitsigns.preview_hunk, "Preview Git hunk")
        map("n", "<leader>gi", gitsigns.preview_hunk_inline, "Preview Git hunk inline")

        map({ "o", "x" }, "ih", gitsigns.select_hunk, "Select Git hunk")

        map("n", "<leader>gs", gitsigns.stage_hunk, "Stage or unstage Git hunk")
        map("n", "<leader>gr", gitsigns.reset_hunk, "Reset unstaged Git hunk")

        map("x", "<leader>gs", ":Gitsigns stage_hunk<cr>", "Stage or unstage selected lines")
        map("x", "<leader>gr", ":Gitsigns reset_hunk<cr>", "Reset selected lines")

        map(
            "n",
            "<leader>gS",
            confirm_buffer("Stage all changes in this buffer?", gitsigns.stage_buffer),
            "Stage Git buffer"
        )
        map(
            "n",
            "<leader>gR",
            confirm_buffer("Discard all unstaged changes in this buffer?", gitsigns.reset_buffer),
            "Reset unstaged buffer changes"
        )

        map("n", "<leader>gq", function()
            gitsigns.setqflist("all")
        end, "List Git hunks in Quickfix")

        map("n", "<leader>tl", gitsigns.toggle_current_line_blame, "Toggle Git line blame")

        map("n", "<leader>gl", gitsigns.blame_line, "Blame current line")
        map("n", "<leader>gL", gitsigns.blame, "Blame current file")

        map("n", "<leader>gw", gitsigns.toggle_word_diff, "Toggle Git word diff")

        map("n", "<leader>gd", function()
            gitsigns.diffthis("HEAD", { vertical = true })
        end, "Diff buffer against HEAD")

        map("n", "<leader>gD", function()
            gitsigns.diffthis(nil, { vertical = true })
        end, "Diff buffer against index")
    end,
})

if vim._with and vim.fn.exists("+pumborder") == 1 then
    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("GitsignsBlameMenu", { clear = true }),
        desc = "Configure the Gitsigns blame context menu",
        pattern = "gitsigns-blame",
        callback = vim.schedule_wrap(function(ev)
            if not vim.api.nvim_buf_is_valid(ev.buf) then return end

            vim.keymap.set("n", "<cr>", function()
                vim._with({ go = { pumborder = "rounded", pumblend = 0 } }, function()
                    vim.cmd.popup("]GitsignsBlame")
                end)
            end, { buffer = ev.buf, desc = "Open blame context menu" })
        end),
    })
end
