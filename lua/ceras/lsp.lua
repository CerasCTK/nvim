local compat = require("ceras.environment.compat")
local config = require("ceras.config")
local lsp = require("ceras.core.lsp")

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
