local compat = require("ceras.environment.compat")

if not compat.has("0.11") then return end

vim.lsp.enable("lua_ls")
