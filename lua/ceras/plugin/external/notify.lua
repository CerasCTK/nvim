local notify = require("notify") --[[@as notify]]
local icons = require("ceras.core.icons")

local stages = require("notify.stages.fade")("top_down")
local closing = {}

-- Skip any remaining fade-in and wait, preserving the built-in fade-out.
for index = 2, #stages - 1 do
    local stage = stages[index]
    stages[index] = function(_, win)
        if closing[win] then return {} end
        return stage()
    end
end

notify.setup({
    stages = stages,
    merge_duplicates = true,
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

        vim.keymap.set("n", "q", function()
            -- nvim-notify pauses animation transitions while focused.
            vim.cmd.wincmd("p")
            closing[win] = true
        end, { buffer = vim.api.nvim_win_get_buf(win), desc = "Dismiss notification" })
    end,
    on_close = function(win)
        closing[win] = nil
    end,
})

-- Route startup messages to nvim-notify before Noice takes over on VimEnter.
vim.notify = notify

vim.keymap.set("n", "<leader>nd", function()
    notify.dismiss({ silent = true, pending = true })
end, { desc = "Dismiss notifications" })

vim.keymap.set("n", "<leader>nh", function()
    for _, entry in ipairs(notify.history()) do
        local title = entry.title[1]
        vim.api.nvim_echo({
            { vim.fn.strftime("%FT%T", entry.time), "NotifyLogTime" },
            { " ", "MsgArea" },
            { title, "NotifyLogTitle" },
            { title ~= "" and " " or "", "MsgArea" },
            -- Wide Nerd Font icons can extend into the following space.
            { entry.icon .. " " .. entry.level, "Notify" .. entry.level .. "Title" },
            { " ", "MsgArea" },
            { table.concat(entry.message, "\n"), "MsgArea" },
        }, false, {})
    end
end, { desc = "Show notification history" })
