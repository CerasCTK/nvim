local compat = require("ceras.environment.compat")
local config = require("ceras.config")

if not compat.has("0.11") then return end

for name, server in pairs(config.lsp.servers) do
    if server.enabled then
        vim.lsp.enable(name)
    end
end
