local notify = require("notify") --[[@as notify]]
local compat = require("ceras.environment.compat")
local icons = require("ceras.core.icons")

local stages = require("notify.stages.fade_in_slide_out")("top_down")
local closing = {}

local function max_width()
    return math.max(1, math.min(60, vim.o.columns - 4))
end

local function max_height()
    return math.max(3, math.floor(vim.o.lines * 0.4))
end

local function fit_message(win)
    if not vim.api.nvim_win_is_valid(win) then return end

    -- Replacements can reset both dimensions to the unwrapped buffer size.
    local width = math.min(vim.api.nvim_win_get_width(win), max_width())
    compat.set_win_size(win, width)

    local height = vim.api.nvim_win_text_height(win, {}).all
    compat.set_win_size(win, nil, math.min(height, max_height()))
end

-- Keep vertical stacking, but fade out without shrinking the window.
for index = 2, #stages do
    local stage = stages[index]
    stages[index] = function(state, win)
        if closing[win] and index < #stages then return {} end
        local goals = stage(state, win)
        goals.width = nil
        return goals
    end
end

notify.setup({
    stages = stages,
    merge_duplicates = true,
    timeout = 2500,
    minimum_width = 32,
    max_width = max_width,
    max_height = max_height,
    icons = {
        INFO = icons.diagnostic.info,
        WARN = icons.diagnostic.warn,
        ERROR = icons.diagnostic.error,
    },
    on_open = function(win)
        vim.api.nvim_win_set_config(win, { zindex = 100 })
        -- A nonempty match outranks hlsearch without changing text or background
        -- colors. nvim-notify rewrites winhighlight on every animation frame.
        vim.api.nvim_set_hl(0, "NotifyIgnoreSearch", { sp = "fg", default = true })
        vim.fn.matchadd("NotifyIgnoreSearch", ".\\+", 1, -1, { window = win })

        -- Soft wrapping preserves the original text and Noice highlight ranges.
        vim.wo[win][0].wrap = true
        vim.wo[win][0].linebreak = true
        fit_message(win)

        local buf = vim.api.nvim_win_get_buf(win)
        local pending = false
        vim.api.nvim_buf_attach(buf, false, {
            on_lines = function()
                if pending then return end
                pending = true
                vim.schedule(function()
                    pending = false
                    fit_message(win)
                end)
            end,
        })

        vim.keymap.set("n", "q", function()
            -- nvim-notify pauses animation transitions while focused.
            vim.cmd.wincmd("p")
            closing[win] = true
        end, { buffer = buf, desc = "Dismiss notification" })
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
