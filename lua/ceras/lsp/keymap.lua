local lsp = require("ceras.core.lsp")

local M = {}

local build_keymaps = function(specs)
    local keymaps = {}

    for key, spec in pairs(specs) do
        local callback = function()
            if #lsp.get_clients(0, spec.method) == 0 then
                vim.notify(
                    "No attached language server supports: " .. spec.desc,
                    vim.log.levels.WARN,
                    { title = "LSP" }
                )
                return
            end

            spec.action()
        end

        for _, mode in ipairs(spec.modes or { "n" }) do
            keymaps[mode] = keymaps[mode] or {}
            keymaps[mode][callback] = {
                lhs = key,
                desc = spec.desc,
            }
        end
    end

    return keymaps
end

local set_keymaps = function(bufnr, keymaps)
    vim.api.nvim_buf_call(bufnr, function()
        for mode, mappings in pairs(keymaps) do
            for callback, mapping in pairs(mappings) do
                if next(vim.fn.maparg(mapping.lhs, mode, false, true)) == nil then
                    vim.keymap.set(mode, mapping.lhs, callback, {
                        buffer = bufnr,
                        desc = mapping.desc,
                    })
                end
            end
        end
    end)
end

local remove_keymaps = function(bufnr, client_id, keymaps)
    if not vim.api.nvim_buf_is_valid(bufnr) then return end

    for _, client in ipairs(lsp.get_clients(bufnr)) do
        if client.id ~= client_id then return end
    end

    vim.api.nvim_buf_call(bufnr, function()
        for mode, mappings in pairs(keymaps) do
            for callback, spec in pairs(mappings) do
                local mapping = vim.fn.maparg(spec.lhs, mode, false, true)

                if mapping.buffer == 1 and mapping.callback == callback then
                    vim.keymap.del(mode, spec.lhs, { buffer = bufnr })
                end
            end
        end
    end)
end

M.setup = function(specs)
    local keymaps = build_keymaps(specs)
    local group = vim.api.nvim_create_augroup("CerasLspKeymaps", { clear = true })

    vim.api.nvim_create_autocmd("LspAttach", {
        group = group,
        desc = "Set LSP keymaps",
        callback = function(args)
            set_keymaps(args.buf, keymaps)
        end,
    })

    vim.api.nvim_create_autocmd("LspDetach", {
        group = group,
        desc = "Remove LSP keymaps after the last client detaches",
        callback = function(args)
            remove_keymaps(args.buf, args.data.client_id, keymaps)
        end,
    })
end

return M
