local navigation = require("ceras.core.navigation")
local compat = require("ceras.environment.compat")
local config = require("ceras.config")
local lsp = require("ceras.core.lsp")
local keymap = require("ceras.lsp.keymap")
local pick_lsp = require("ceras.core.picker").lsp

local has_nvim_011 = compat.has("0.11")
local has_nvim_012 = compat.has("0.12")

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
        action = pick_lsp(vim.lsp.buf.definition),
        desc = "Go to definition",
    },
    ["<leader>lD"] = {
        method = "textDocument/declaration",
        action = pick_lsp(vim.lsp.buf.declaration),
        desc = "Go to declaration",
    },
    ["<leader>li"] = {
        method = "textDocument/implementation",
        action = pick_lsp(vim.lsp.buf.implementation),
        desc = "Go to implementation",
    },
    ["<leader>lt"] = {
        method = "textDocument/typeDefinition",
        action = pick_lsp(vim.lsp.buf.type_definition),
        desc = "Go to type definition",
    },
    ["<leader>lr"] = {
        method = "textDocument/references",
        action = pick_lsp(vim.lsp.buf.references),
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
        action = pick_lsp(vim.lsp.buf.document_symbol),
        desc = "List document symbols",
    },
    ["<leader>lw"] = {
        method = "workspace/symbol",
        action = pick_lsp(vim.lsp.buf.workspace_symbol),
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
    ["<leader>lc"] = {
        method = "textDocument/codeLens",
        action = vim.lsp.codelens.run,
        desc = "Run CodeLens",
    },
}

if has_nvim_012 then
    keymap_specs["<leader>tc"] = {
        method = "textDocument/codeLens",
        action = function()
            local filter = { bufnr = vim.api.nvim_get_current_buf() }
            vim.lsp.codelens.enable(not vim.lsp.codelens.is_enabled(filter), filter)
        end,
        desc = "Toggle CodeLens",
    }

    keymap_specs["<leader>ts"] = {
        method = "textDocument/semanticTokens",
        action = function()
            local filter = { bufnr = vim.api.nvim_get_current_buf() }
            vim.lsp.semantic_tokens.enable(not vim.lsp.semantic_tokens.is_enabled(filter), filter)
        end,
        desc = "Toggle semantic tokens",
    }
else
    keymap_specs["<leader>lC"] = {
        method = "textDocument/codeLens",
        action = function()
            ---@diagnostic disable-next-line: deprecated
            vim.lsp.codelens.refresh({ bufnr = 0 })
        end,
        desc = "Refresh CodeLens",
    }
end

if config.lsp.document_highlight then
    local references = require("ceras.lsp.references")

    -- Word matches are available even before an LSP client attaches.
    vim.keymap.set("n", "]r", navigation.motion("]r", references.next), { desc = "Next highlighted reference or word" })
    vim.keymap.set(
        "n",
        "[r",
        navigation.motion("[r", references.previous),
        { desc = "Previous highlighted reference or word" }
    )
end

keymap_specs["gd"] = keymap_specs["<leader>ld"]
keymap_specs["<leader>r"] = keymap_specs["<leader>lr"]

keymap.setup(keymap_specs)

if has_nvim_012 then
    vim.lsp.codelens.enable(config.lsp.codelens)
else
    if config.lsp.codelens then
        vim.api.nvim_create_autocmd({ "LspAttach", "BufEnter", "BufWritePost" }, {
            group = vim.api.nvim_create_augroup("CerasCodeLens", { clear = true }),
            desc = "Refresh CodeLens",
            callback = vim.schedule_wrap(function(args)
                local bufnr = args.buf

                if not vim.api.nvim_buf_is_loaded(bufnr) then return end
                if #lsp.get_clients(bufnr, "textDocument/codeLens") == 0 then return end

                ---@diagnostic disable-next-line: deprecated
                vim.lsp.codelens.refresh({ bufnr = bufnr })
            end),
        })
    end
end

vim.lsp.inlay_hint.enable(config.lsp.inlay_hint)

if has_nvim_012 then
    vim.lsp.semantic_tokens.enable(config.lsp.semantic_tokens)
end

local rename_capabilities = {
    workspace = {
        fileOperations = { willRename = true, didRename = true },
    },
}

for name, server in pairs(config.lsp.servers) do
    if server.enabled then
        local overrides = server.config

        if package.loaded["ceras.plugin.external.neotree"] then
            overrides = vim.tbl_deep_extend("keep", overrides or {}, { capabilities = rename_capabilities })
        end

        if has_nvim_011 then
            if overrides then
                vim.lsp.config(name, overrides)
            end

            vim.lsp.enable(name)
        else
            lsp.enable_legacy(name, overrides)
        end
    end
end
