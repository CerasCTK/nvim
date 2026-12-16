local compat = require("ceras.environment.compat")
local blink = require("blink.cmp")

blink.setup({
    fuzzy = { implementation = "lua" },
    cmdline = { enabled = false },
    completion = {
        list = {
            selection = { preselect = false, auto_insert = false },
        },
        menu = {
            max_height = vim.o.pumheight,
            winblend = vim.o.pumblend,
        },
        documentation = {
            auto_show = true,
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
