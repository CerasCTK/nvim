local compat = require("ceras.environment.compat")
local config = require("ceras.config")
local lsp = require("ceras.core.lsp")

local keymap_specs = {
    ["<leader>lh"] = {
        method = "textDocument/hover",
        action = vim.lsp.buf.hover,
        desc = "Show LSP hover documentation",
    },
    ["<leader>ls"] = {
        method = "textDocument/signatureHelp",
        action = vim.lsp.buf.signature_help,
        desc = "Show signature help",
    },
    ["<leader>ld"] = {
        method = "textDocument/definition",
        action = vim.lsp.buf.definition,
        desc = "Go to definition",
    },
    ["<leader>lD"] = {
        method = "textDocument/declaration",
        action = vim.lsp.buf.declaration,
        desc = "Go to declaration",
    },
    ["<leader>li"] = {
        method = "textDocument/implementation",
        action = vim.lsp.buf.implementation,
        desc = "Go to implementation",
    },
    ["<leader>lt"] = {
        method = "textDocument/typeDefinition",
        action = vim.lsp.buf.type_definition,
        desc = "Go to type definition",
    },
    ["<leader>lr"] = {
        method = "textDocument/references",
        action = vim.lsp.buf.references,
        desc = "Find symbol references",
    },
    ["<leader>ln"] = {
        method = "textDocument/rename",
        action = vim.lsp.buf.rename,
        desc = "Rename symbol",
    },
    ["<leader>la"] = {
        method = "textDocument/codeAction",
        action = vim.lsp.buf.code_action,
        desc = "Execute code action",
        modes = { "n", "x" },
    },
    ["<leader>lo"] = {
        method = "textDocument/documentSymbol",
        action = vim.lsp.buf.document_symbol,
        desc = "List document symbols",
    },
    ["<leader>lw"] = {
        method = "workspace/symbol",
        action = vim.lsp.buf.workspace_symbol,
        desc = "Search workspace symbols",
    },
    ["<leader>th"] = {
        method = "textDocument/inlayHint",
        action = function()
            local filter = { bufnr = vim.api.nvim_get_current_buf() }
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
        end,
        desc = "Toggle inlay hints",
    },
}

local keymaps = {}

for key, spec in pairs(keymap_specs) do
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

local set_keymaps = function(bufnr)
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

local group = vim.api.nvim_create_augroup("CerasLspKeymaps", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    desc = "Set LSP keymaps",
    callback = function(args)
        set_keymaps(args.buf)
    end,
})

vim.api.nvim_create_autocmd("LspDetach", {
    group = group,
    desc = "Remove LSP keymaps after the last client detaches",
    callback = function(args)
        local bufnr = args.buf

        if not vim.api.nvim_buf_is_valid(bufnr) then return end

        for _, client in ipairs(lsp.get_clients(bufnr)) do
            if client.id ~= args.data.client_id then return end
        end

        for mode, mappings in pairs(keymaps) do
            for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(bufnr, mode)) do
                if mapping.callback and mappings[mapping.callback] then
                    vim.keymap.del(mode, mapping.lhs, { buffer = bufnr })
                end
            end
        end
    end,
})

vim.lsp.inlay_hint.enable(config.lsp.inlay_hint)

for name, server in pairs(config.lsp.servers) do
    if server.enabled then
        if compat.has("0.11") then
            if server.config then
                vim.lsp.config(name, server.config)
            end

            vim.lsp.enable(name)
        else
            lsp.enable_legacy(name, server.config)
        end
    end
end
