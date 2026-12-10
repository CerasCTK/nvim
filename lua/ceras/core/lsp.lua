local compat = require("ceras.environment.compat")

local M = {}

local is_file_buffer = function(bufnr)
    return vim.api.nvim_buf_is_valid(bufnr)
        and vim.bo[bufnr].buftype == ""
        and vim.api.nvim_buf_get_name(bufnr) ~= ""
end

local can_start_cmd = function(config)
    if type(config.cmd) == "function" then return true end

    if type(config.cmd) ~= "table"
        or type(config.cmd[1]) ~= "string"
        or config.cmd[1] == ""
    then
        vim.notify("Invalid command for " .. config.name, vim.log.levels.WARN, { title = "LSP" })
        return false
    end

    return vim.fn.executable(config.cmd[1]) == 1
end

local get_legacy_start_opts = function(bufnr, config)
    local opts = {
        bufnr = bufnr,
        reuse_client = config.reuse_client,
    }

    if not config.root_dir then
        if config.workspace_required then return end
        if config.workspace_folders then return end

        opts.reuse_client = opts.reuse_client or function(client, conf)
            return client.name == conf.name
                and not client.is_stopped()
                and not client.config.root_dir
                and not client.config.workspace_folders
                and not next(client.workspace_folders or {})
        end
    end

    return opts
end

local adapt_legacy_config = function(config)
    if type(config.cmd) == "function" then
        local cmd = config.cmd

        config.cmd = function(dispatchers)
            -- Match the command callback signature introduced in Neovim 0.11.3.
            ---@diagnostic disable-next-line: redundant-parameter
            return cmd(dispatchers, config)
        end
    end

    if config.capabilities then
        config.capabilities = vim.tbl_deep_extend(
            "force",
            vim.lsp.protocol.make_client_capabilities(),
            config.capabilities
        )
    end
end

local start_legacy = function(bufnr, config, root_dir)
    if not vim.api.nvim_buf_is_loaded(bufnr) then return end
    if not is_file_buffer(bufnr) then return end

    if config.filetypes
        and not vim.tbl_contains(config.filetypes, vim.bo[bufnr].filetype)
    then
        return
    end

    config.root_dir = root_dir or M.get_legacy_root(bufnr, config.root_markers)

    local opts = get_legacy_start_opts(bufnr, config)
    if not opts then return end

    adapt_legacy_config(config)

    local ok, err = pcall(vim.lsp.start, config, opts)

    if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN, { title = "LSP: " .. config.name })
    end
end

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
    if not is_file_buffer(bufnr) then return end

    local filename = vim.api.nvim_buf_get_name(bufnr)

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
            local bufnr = args.buf

            if not is_file_buffer(bufnr) then return end
            if not can_start_cmd(config) then return end

            local client_config = vim.deepcopy(config)

            if type(client_config.root_dir) == "function" then
                client_config.root_dir(bufnr, vim.schedule_wrap(function(root_dir)
                    start_legacy(bufnr, client_config, root_dir)
                end))
            else
                start_legacy(bufnr, client_config, client_config.root_dir)
            end
        end,
    })
end

M.normalize_root_markers = function(markers)
    -- Neovim 0.11.0 - 0.11.2 does not support grouped root markers.
    if compat.has("0.11") and not compat.has("0.11.3") then
        local flattened = {}

        for _, marker in ipairs(markers) do
            if type(marker) == "table" then
                vim.list_extend(flattened, marker)
            else
                table.insert(flattened, marker)
            end
        end

        return flattened
    end

    return markers
end

M.get_clients = function(bufnr, method)
    if bufnr == 0 then
        bufnr = vim.api.nvim_get_current_buf()
    end

    if vim.lsp.get_clients then
        return vim.lsp.get_clients({ bufnr = bufnr, method = method })
    end

    -- Fallback for Neovim versions before 0.10.
    ---@diagnostic disable-next-line: deprecated
    local clients = vim.lsp.get_active_clients({ bufnr = bufnr })
    if not method then return clients end

    return vim.tbl_filter(function(client)
        return client.supports_method(method)
    end, clients)
end

return M
