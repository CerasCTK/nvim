local M = {}

M.get_legacy_config = function(name, overrides)
    local paths = vim.api.nvim_get_runtime_file("lsp/" .. name .. ".lua", true)
    if #paths == 0 then return end

    local config = {}

    for _, path in ipairs(paths) do
        config = vim.tbl_deep_extend("force", config, dofile(path))
    end

    return vim.tbl_deep_extend("force", config, overrides or {})
end

M.get_legacy_root = function(bufnr, root_markers)
    if vim.bo[bufnr].buftype ~= "" then return end

    local filename = vim.api.nvim_buf_get_name(bufnr)
    if filename == "" then return end

    for _, marker in ipairs(root_markers or {}) do
        local matches = vim.fs.find(marker, {
            path = vim.fs.dirname(filename),
            upward = true,
        })

        if #matches > 0 then
            return vim.fs.dirname(matches[1])
        end
    end
end

return M
