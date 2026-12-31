---@diagnostic disable: deprecated
local M = {}

M.highlight = vim.hl or vim.highlight
M.highlight_yank = M.highlight.hl_op or M.highlight.on_yank

M.uri_from_fname = vim.uri and vim.uri.from_fname or vim.uri_from_fname

M.set_win_size = function(win, width, height)
    if vim.api.nvim_win_resize then
        vim.api.nvim_win_resize(win, width or -1, height or -1, {})
    else
        if width then vim.api.nvim_win_set_width(win, width) end
        if height then vim.api.nvim_win_set_height(win, height) end
    end
end

M.has = function(version)
    return vim.fn.has("nvim-" .. version) == 1
end

return M
