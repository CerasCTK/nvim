local platform = require("ceras.environment.platform")

if platform.is_windows
    and vim.env.CC == nil
    and vim.fn.executable("cl.exe") ~= 1
    and pcall(require, "nvim-treesitter")
then
    if vim.fn.executable("gcc") == 1 then
        vim.env.CC = "gcc"
    elseif vim.fn.executable("clang") == 1 then
        vim.env.CC = "clang"
    end
end
