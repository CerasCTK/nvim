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

M.enable_legacy = function(name, overrides)
    local config = M.get_legacy_config(name, overrides)
    if not config then return end

    config.name = name

    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("CerasLegacyLsp_" .. name, { clear = true }),
        pattern = config.filetypes or "*",
        desc = "Enable legacy LSP for " .. name,
        callback = function(args)
            if vim.bo[args.buf].buftype ~= "" then return end
            if vim.api.nvim_buf_get_name(args.buf) == "" then return end

            if type(config.cmd) == "table" then
                if vim.fn.executable(config.cmd[1]) ~= 1 then return end
            end

            local client_config = vim.deepcopy(config)

            if type(client_config.root_dir) == "function" then return end

            client_config.root_dir = client_config.root_dir or
                M.get_legacy_root(args.buf, client_config.root_markers)

            local opts = { bufnr = args.buf }

            if not client_config.root_dir then
                if client_config.workspace_required then return end
                if client_config.workspace_folders then return end

                opts.reuse_client = function(client, conf)
                    return client.name == conf.name
                        and not client.is_stopped()
                        and not client.config.root_dir
                        and not client.config.workspace_folders
                        and not next(client.workspace_folders or {})
                end
            end

            vim.lsp.start(client_config, opts)
        end,
    })
end

return M
