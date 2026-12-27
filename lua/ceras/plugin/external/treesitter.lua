local platform = require("ceras.environment.platform")

if not platform.is_windows or vim.env.CC ~= nil then return end

local cc = require("ceras.environment.compiler").cc()

-- Leave MSVC detection to the Tree-sitter CLI.
if cc and cc ~= "cl.exe" then
    vim.env.CC = cc
end
