local M = {}

local MAX_FILE_SIZE = 1024 * 1024
local MAX_LINE_COUNT = 20000

M.is_large_buffer = function(bufnr)
    local lines = vim.api.nvim_buf_line_count(bufnr)

    if lines > MAX_LINE_COUNT then
        return true
    end

    local size = vim.api.nvim_buf_get_offset(bufnr, lines)

    return size > MAX_FILE_SIZE
end

return M
