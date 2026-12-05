local platform = require("ceras.environment.platform")

if not platform.is_windows then return end
if vim.env.CC ~= nil then return end
if vim.fn.executable("cl.exe") == 1 then return end
if not pcall(require, "nvim-treesitter") then return end

if vim.fn.executable("gcc") == 1 then
    vim.env.CC = "gcc"
elseif vim.fn.executable("clang") == 1 then
    vim.env.CC = "clang"
end
