local config = require("ceras.config")
local buffer = require("ceras.core.buffer")

local M = {}

local MIN_ANIMATION_STEPS = 2
local MAX_ANIMATION_STEPS = 7
local MAX_SPAN_IN_WINDOW_HEIGHTS = 2

local ANIMATION_BUDGET_MS = 75
local FRAME_DELAY_MS = 10
local INPUT_POLL_INTERVAL_MS = 3
local NS_PER_MS = 1000000

local GETCHAR_PEEK = 1
local NO_INPUT = 0
local NO_CLOSED_FOLD = -1

local animate = function(from, target)
    local distance = target.topline - from.topline
    local steps = math.min(MAX_ANIMATION_STEPS, math.abs(distance))
    local first = math.min(from.topline, target.topline)
    local last = math.max(from.lnum, target.lnum)

    if steps < MIN_ANIMATION_STEPS then return end
    if last - first > MAX_SPAN_IN_WINDOW_HEIGHTS * vim.fn.winheight(0) then return end

    if vim.wo.foldenable then
        for line = first, last do
            if vim.fn.foldclosed(line) ~= NO_CLOSED_FOLD then return end
        end
    end

    local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
    local tick = vim.b.changedtick

    local valid = function()
        return vim.api.nvim_get_current_win() == win
            and vim.api.nvim_get_current_buf() == buf
            and vim.b.changedtick == tick
    end

    local interrupted = function()
        return not valid() or vim.fn.getchar(GETCHAR_PEEK) ~= NO_INPUT
    end

    local start_ns = vim.uv.hrtime()

    for i = 1, steps - 1 do
        if interrupted() then break end

        local t = i / steps

        vim.fn.winrestview({
            topline = from.topline + vim.fn.round(distance * t),
            lnum = from.lnum + vim.fn.round((target.lnum - from.lnum) * t),
        })

        vim.cmd("redraw")

        local elapsed_ms = math.floor((vim.uv.hrtime() - start_ns) / NS_PER_MS)
        local remaining_ms = ANIMATION_BUDGET_MS - elapsed_ms
        if remaining_ms <= 0 then break end

        local delay_ms = math.min(FRAME_DELAY_MS, remaining_ms)
        if vim.wait(delay_ms, interrupted, INPUT_POLL_INTERVAL_MS) then break end
    end

    if valid() then vim.fn.winrestview(target) end
end

M.action = function(keys)
    if not config.editor.smooth_scroll then return keys end

    local motion = vim.keycode(keys)

    return function()
        local count = vim.v.count > 0 and tostring(vim.v.count) or ""
        local from = vim.fn.winsaveview()

        vim.cmd.normal({ args = { count .. motion }, bang = true })

        if
            vim.bo.buftype ~= ""
            or vim.wo.wrap
            or vim.wo.diff
            or vim.api.nvim_win_get_config(0).relative ~= ""
            or buffer.is_large_buffer(0)
            or vim.fn.reg_recording() ~= ""
            or vim.fn.reg_executing() ~= ""
        then
            return
        end

        animate(from, vim.fn.winsaveview())
    end
end

return M
