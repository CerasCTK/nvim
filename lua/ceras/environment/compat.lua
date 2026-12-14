local M = {}

M.highlight = vim.hl or vim.highlight

M.has = function(version)
    return vim.fn.has("nvim-" .. version) == 1
end

return M
