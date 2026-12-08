local compat = require("ceras.environment.compat")
local config = require("ceras.config")

if not compat.has("0.11") then return end

for name, server in pairs(config.lsp.servers) do
    if server.enabled then
        if server.config then
            vim.lsp.config(name, server.config)
        end

        vim.lsp.enable(name)
    end
end
