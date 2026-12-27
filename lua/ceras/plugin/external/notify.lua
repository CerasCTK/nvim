local notify = require("notify")
local icons = require("ceras.core.icons")

notify.setup({
    stages = "fade",
    timeout = 2500,
    minimum_width = 32,
    max_width = function()
        return math.max(1, math.min(60, vim.o.columns - 4))
    end,
    max_height = function()
        return math.max(3, math.floor(vim.o.lines * 0.4))
    end,
    icons = {
        INFO = icons.diagnostic.info,
        WARN = icons.diagnostic.warn,
        ERROR = icons.diagnostic.error,
    },
    on_open = function(win)
        vim.api.nvim_win_set_config(win, { zindex = 100 })
    end,
})

-- Route startup messages to nvim-notify before Noice takes over on VimEnter.
vim.notify = notify

vim.keymap.set("n", "<leader>nd", function()
    notify.dismiss({ silent = true, pending = true })
end, { desc = "Dismiss notifications" })

vim.keymap.set("n", "<leader>nh", "<cmd>Notifications<cr>", {
    desc = "Show notification history",
})
