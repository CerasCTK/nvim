local compat = require("ceras.environment.compat")
local blink = require("blink.cmp")
local icons = require("ceras.core.icons")

local config_dir = vim.fs.normalize(vim.fn.stdpath("config")) .. "/"

local filter_require = function(ctx, items)
    if vim.bo[ctx.bufnr].filetype ~= "lua" then return items end

    local before = ctx.line:sub(1, ctx.cursor[2])
    local prefix = before:match([[%f[%w_]require%s*%(?%s*["']([%w_%.%-]+%.)[%w_%-]*$]])

    if not prefix then return items end

    local path = vim.fs.normalize(vim.api.nvim_buf_get_name(ctx.bufnr))

    if not vim.startswith(path, config_dir) then return items end

    return vim.tbl_filter(function(item)
        return item.client_name ~= "lua_ls"
            or item.kind ~= vim.lsp.protocol.CompletionItemKind.File
            or vim.startswith(item.label, prefix)
    end, items)
end

local hex_color = function(text)
    if type(text) ~= "string" then return end

    local hex = text:match("#(%x+)%f[^%w_]")
    if not hex then return end

    if #hex == 3 then hex = hex:gsub(".", "%0%0") end
    if #hex == 6 then return hex:upper() end
end

local item_color = function(ctx)
    if ctx.kind ~= "Color" or ctx.item.kind_hl then return end

    local item = ctx.item
    local doc = item.documentation
    if type(doc) == "table" then doc = doc.value end

    local edit = item.textEdit

    return hex_color(item.label)
        or hex_color(item.detail)
        or hex_color(item.insertText)
        or hex_color(type(edit) == "table" and edit.newText)
        or hex_color(ctx.label_description)
        or hex_color(doc)
end

local kind_icon = {
    text = function(ctx)
        local icon = item_color(ctx) and icons.editor.color or ctx.kind_icon

        return icon .. ctx.icon_gap
    end,
    highlight = function(ctx)
        local group = ctx.kind_hl
        local color = item_color(ctx)

        if color then
            group = "CerasBlinkColor" .. color

            vim.api.nvim_set_hl(0, group, {
                fg = "#" .. color,
                default = true,
            })
        end

        return { { group = group, priority = 20000 } }
    end,
}

local rust_library = vim.api.nvim_get_runtime_file(
    "target/release/*blink_cmp_fuzzy.{dll,so,dylib}",
    false
)[1]

blink.setup({
    fuzzy = {
        implementation = rust_library and "prefer_rust" or "lua",
        prebuilt_binaries = { download = false },
    },
    sources = {
        providers = {
            lsp = {
                transform_items = filter_require,
            },
        },
    },
    cmdline = {
        keymap = {
            ["<Left>"] = false,
            ["<Right>"] = false,
        },
        completion = {
            list = {
                selection = { preselect = false },
            },
            menu = { auto_show = true },
            ghost_text = { enabled = false },
        },
    },
    completion = {
        accept = {
            auto_brackets = {
                semantic_token_resolution = {
                    blocked_filetypes = { "java", "lua" },
                },
            },
        },
        list = {
            selection = { preselect = false, auto_insert = false },
        },
        menu = {
            border = "rounded",
            max_height = vim.o.pumheight,
            winblend = vim.o.pumblend,
            draw = {
                columns = {
                    { "kind_icon" },
                    { "label", "label_description", gap = 1 },
                    { "kind" },
                },
                components = {
                    kind_icon = kind_icon,
                },
            },
        },
        documentation = {
            auto_show = true,
            window = {
                border = "rounded",
            },
        },
    },
})

-- Blink registers LSP capabilities automatically on Neovim 0.11+.
if not compat.has("0.11") then
    local servers = require("ceras.config").lsp.servers

    for _, server in pairs(servers) do
        if server.enabled then
            server.config = server.config or {}

            server.config.capabilities = blink.get_lsp_capabilities(server.config.capabilities)
        end
    end
end
