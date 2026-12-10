local compat = require("ceras.environment.compat")
local config = require("ceras.config")
local lsp = require("ceras.core.lsp")
local keymap = require("ceras.lsp.keymap")

keymap.setup({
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
