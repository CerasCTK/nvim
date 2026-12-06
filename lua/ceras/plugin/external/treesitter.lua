local platform = require("ceras.environment.platform")
local treesitter = require("ceras.core.treesitter")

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

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("TreesitterIndentation", { clear = true }),
    desc = "Enable Tree-sitter indentation for supported filetypes",
    callback = function(args)
        local bufnr = args.buf

        if not treesitter.get_supported_language(bufnr, "indents") then return end

        vim.bo[bufnr].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end,
})
