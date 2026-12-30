local M = {}

local last

M.motion = function(key, action)
    local function run()
        if vim.api.nvim_get_mode().mode == "n" then
            last = {
                key = key,
                callback = run,
                win = vim.api.nvim_get_current_win(),
                buf = vim.api.nvim_get_current_buf(),
            }
        end

        return action()
    end

    return run
end

M.repeat_last = function()
    -- Keep explicit column motions and ignore mappings that have been detached or replaced.
    if not last or vim.v.count > 0 then return "|" end

    if last.win ~= vim.api.nvim_get_current_win() or last.buf ~= vim.api.nvim_get_current_buf() then return "|" end
    if vim.fn.maparg(last.key, "n", false, true).callback ~= last.callback then return "|" end

    -- Replay the mapping outside textlock so expression mappings also work in diff windows.
    return "<cmd>normal " .. last.key .. "<cr>"
end

return M
