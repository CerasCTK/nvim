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

return M
